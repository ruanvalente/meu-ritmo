import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import 'speech_engine.dart';

/// Velocidade do produto para a escala normalizada do plugin:
/// 0,5 é o ritmo padrão nas duas plataformas.
double pluginSpeechRate(double productRate) => productRate / 2;

/// Voz local pt-BR já instalada, a partir da lista do motor.
///
/// Rejeita voz de outro idioma, voz que exige rede
/// (`network_required`) e voz não instalada
/// (`KEY_FEATURE_NOT_INSTALLED`): sem voz local, a voz é
/// indisponível — o app não baixa voz nem pede rede.
Map<String, String>? selectLocalPtBrVoice(Object? voices) {
  if (voices is! List) return null;
  for (final entry in voices) {
    if (entry is! Map) continue;
    final voice = <String, String>{
      for (final item in entry.entries)
        item.key.toString(): item.value.toString(),
    };
    final locale = (voice['locale'] ?? '').replaceAll('_', '-');
    if (locale.toLowerCase() != 'pt-br') continue;
    if (voice['network_required'] == '1') continue;
    final features = voice['features'] ?? '';
    if (features.contains('notInstalled')) continue;
    if ((voice['name'] ?? '').isEmpty) continue;
    return voice;
  }
  return null;
}

/// Divide [text] em partes de até [maxLength] por fronteira de frase
/// e, se uma frase ainda exceder, por palavra. Cada parte carrega
/// onde começa dentro de [text].
List<({String text, int offset})> splitUtterance(String text, int maxLength) {
  if (maxLength <= 0 || text.length <= maxLength) {
    return [(text: text, offset: 0)];
  }
  final parts = <({String text, int offset})>[];
  var start = 0;
  while (text.length - start > maxLength) {
    final windowEnd = start + maxLength;
    var cut = _lastSentenceEnd(text, start, windowEnd);
    cut ??= _lastSpace(text, start, windowEnd);
    cut ??= windowEnd;
    parts.add((text: text.substring(start, cut), offset: start));
    start = cut;
    while (start < text.length && text[start] == ' ') {
      start++;
    }
  }
  if (start < text.length) {
    parts.add((text: text.substring(start), offset: start));
  }
  return parts;
}

int? _lastSentenceEnd(String text, int start, int end) {
  for (var index = end - 1; index > start; index--) {
    if ('.!?…'.contains(text[index])) return index + 1;
  }
  return null;
}

int? _lastSpace(String text, int start, int end) {
  for (var index = end - 1; index > start; index--) {
    if (text[index] == ' ') return index;
  }
  return null;
}

/// Adaptador do `flutter_tts` (aprovado no gate G-MR05-02) atrás do
/// contrato [SpeechEngine]. Pausar é parar e retomar da palavra —
/// o `pause()` do plugin não é usado.
class FlutterTtsSpeechEngine implements SpeechEngine {
  FlutterTtsSpeechEngine({FlutterTts? tts}) : _tts = tts ?? FlutterTts() {
    _tts.setProgressHandler(_onProgress);
    _tts.setCompletionHandler(_onPartCompleted);
    _tts.setErrorHandler(_onError);
    _tts.setCancelHandler(_onCancel);
  }

  final FlutterTts _tts;
  final StreamController<SpeechEvent> _events =
      StreamController<SpeechEvent>.broadcast();

  Map<String, String>? _voice;
  bool? _available;
  int _generation = -1;
  int _baseOffset = 0;
  List<({String text, int offset})> _parts = const [];
  int _partIndex = 0;
  double _rate = 1.0;
  bool _speaking = false;

  @override
  Stream<SpeechEvent> get events => _events.stream;

  @override
  Future<bool> probe() async {
    try {
      final voices = await _tts.getVoices.timeout(const Duration(seconds: 5));
      _voice = selectLocalPtBrVoice(voices);
      _available = _voice != null;
    } on Exception {
      _voice = null;
      _available = false;
    }
    return _available ?? false;
  }

  @override
  Future<bool> speak({
    required String text,
    required int baseOffset,
    required double rate,
    required int generation,
  }) async {
    if (_available != true && !await probe()) return false;
    _generation = generation;
    _baseOffset = baseOffset;
    _rate = rate;
    final maxLength = await _maxInputLength();
    _parts = splitUtterance(text, maxLength);
    _partIndex = 0;
    return _speakPart();
  }

  Future<int> _maxInputLength() async {
    try {
      return await _tts.getMaxSpeechInputLength ?? 0;
    } on Exception {
      return 0;
    }
  }

  Future<bool> _speakPart() async {
    final part = _parts[_partIndex];
    try {
      final voice = _voice!;
      await _tts.setVoice({
        'name': voice['name']!,
        'locale': voice['locale']!,
        if (voice['identifier'] != null) 'identifier': voice['identifier']!,
      });
      await _tts.setSpeechRate(pluginSpeechRate(_rate));
      _speaking = true;
      final result = await _tts.speak(part.text, focus: true);
      if (result != 1) {
        _speaking = false;
        return false;
      }
      return true;
    } on Exception {
      _speaking = false;
      return false;
    }
  }

  @override
  Future<void> stop() async {
    _speaking = false;
    _generation = -1;
    try {
      await _tts.stop();
    } on Exception {
      // Parar é o estado desejado; motor já parado não é erro visível.
    }
  }

  void _onProgress(String text, int start, int end, String word) {
    if (!_speaking || _generation < 0) return;
    final offset = _baseOffset + _parts[_partIndex].offset;
    _events.add(SpeechWordBoundary(_generation, offset + start, offset + end));
  }

  void _onPartCompleted() {
    if (!_speaking || _generation < 0) return;
    if (_partIndex + 1 < _parts.length) {
      _partIndex++;
      unawaited(
        _speakPart().then((started) {
          if (!started && _generation >= 0) {
            _events.add(SpeechFailed(_generation));
          }
        }),
      );
      return;
    }
    _speaking = false;
    _events.add(SpeechCompleted(_generation));
  }

  void _onError(dynamic message) {
    if (!_speaking || _generation < 0) return;
    _speaking = false;
    _available = null;
    _events.add(SpeechFailed(_generation));
  }

  void _onCancel() {
    // Cancelamento é o nosso próprio stop(); quem pediu já sabe.
    _speaking = false;
  }
}
