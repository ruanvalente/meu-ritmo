import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import 'speech_engine.dart';

/// Velocidade do plugin para o ritmo 1× do produto: 0,5 é o ritmo
/// padrão nas duas plataformas.
const double _pluginNormalRate = 0.5;

double pluginSpeechRate(double productRate) => productRate * _pluginNormalRate;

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
///
/// Falar e parar são serializados numa fila e cada pedido carrega
/// uma época: parar durante o setup assíncrono de uma fala invalida
/// a época dela, e a fala aborta antes de chegar ao motor. O
/// cancelamento do motor não traz identificação da fala, então os
/// cancelamentos esperados (dos nossos próprios `stop()`) são
/// contados: um cancelamento tardio da fala anterior não derruba a
/// fala nova que já começou.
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
  int _epoch = 0;
  int _activeUtterances = 0;
  int _expectedCancels = 0;
  Future<void> _queue = Future<void>.value();

  @override
  Stream<SpeechEvent> get events => _events.stream;

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    final result = _queue.then((_) => operation());
    _queue = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  @override
  Future<bool> probe() => _enqueue(_probe);

  Future<bool> _probe() async {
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
  }) {
    final epoch = ++_epoch;
    return _enqueue(
      () => _speak(
        epoch: epoch,
        text: text,
        baseOffset: baseOffset,
        rate: rate,
        generation: generation,
      ),
    );
  }

  Future<bool> _speak({
    required int epoch,
    required String text,
    required int baseOffset,
    required double rate,
    required int generation,
  }) async {
    if (epoch != _epoch) return false;
    if (_available != true && !await _probe()) return false;
    if (epoch != _epoch) return false;
    if (_activeUtterances > 0) {
      await _stopMotor();
      if (epoch != _epoch) return false;
    }
    _generation = generation;
    _baseOffset = baseOffset;
    _rate = rate;
    final maxLength = await _maxInputLength();
    if (epoch != _epoch) return false;
    _parts = splitUtterance(text, maxLength);
    _partIndex = 0;
    return _speakPart(epoch);
  }

  Future<int> _maxInputLength() async {
    try {
      return await _tts.getMaxSpeechInputLength ?? 0;
    } on Exception {
      return 0;
    }
  }

  Future<bool> _speakPart(int epoch) async {
    final part = _parts[_partIndex];
    var sentToMotor = false;
    try {
      final voice = _voice!;
      await _tts.setVoice({
        'name': voice['name']!,
        'locale': voice['locale']!,
        if (voice['identifier'] != null) 'identifier': voice['identifier']!,
      });
      if (epoch != _epoch) return false;
      await _tts.setSpeechRate(pluginSpeechRate(_rate));
      if (epoch != _epoch) return false;
      _speaking = true;
      _activeUtterances++;
      sentToMotor = true;
      final result = await _tts.speak(part.text, focus: true);
      if (epoch != _epoch) {
        // Pararam enquanto o motor aceitava a fala: para de novo
        // para a fala não continuar depois do stop().
        await _stopMotor();
        return false;
      }
      if (result != 1) {
        _speaking = false;
        _releaseUtterance();
        return false;
      }
      return true;
    } on Exception {
      if (sentToMotor) _releaseUtterance();
      if (epoch == _epoch) _speaking = false;
      return false;
    }
  }

  void _releaseUtterance() {
    if (_activeUtterances > 0) _activeUtterances--;
  }

  @override
  Future<void> stop() {
    _epoch++;
    _speaking = false;
    _generation = -1;
    return _enqueue(_stopMotor);
  }

  Future<void> _stopMotor() async {
    // Teto, não soma: parar de novo a mesma utterance ainda não
    // reportada não cria outro cancelamento esperado. Sem o teto,
    // o resíduo engoliria o próximo cancelamento genuíno.
    if (_expectedCancels < _activeUtterances) {
      _expectedCancels = _activeUtterances;
    }
    try {
      await _tts.stop();
    } on Exception {
      // Parar é o estado desejado; motor já parado não é erro visível.
    }
  }

  void _onProgress(String text, int start, int end, String word) {
    if (!_speaking || _generation < 0) return;
    if (text != _parts[_partIndex].text) return;
    final offset = _baseOffset + _parts[_partIndex].offset;
    _events.add(SpeechWordBoundary(_generation, offset + start, offset + end));
  }

  // O motor pode reportar a conclusão ou o erro da fala já parada
  // em vez do cancelamento: esse reporte quita o cancelamento
  // esperado, senão o resíduo engoliria o próximo cancelamento
  // genuíno e a fala seguinte ficaria tocando sem nunca falhar.
  bool _consumeExpectedCancel() {
    if (_expectedCancels == 0) return false;
    _expectedCancels--;
    return true;
  }

  void _onPartCompleted() {
    _releaseUtterance();
    // O terminal da fala parada pode chegar só depois de a fala nova
    // começar: quita o cancelamento esperado antes de atribuir a
    // conclusão à geração corrente, senão a fala nova seria dada
    // como concluída sem ter terminado.
    if (_consumeExpectedCancel()) return;
    if (!_speaking || _generation < 0) return;
    if (_partIndex + 1 < _parts.length) {
      _partIndex++;
      final epoch = _epoch;
      final generation = _generation;
      unawaited(
        _enqueue(() => _speakPart(epoch)).then((started) {
          if (!started && epoch == _epoch && generation == _generation) {
            _speaking = false;
            _events.add(SpeechFailed(generation));
          }
        }),
      );
      return;
    }
    _speaking = false;
    _events.add(SpeechCompleted(_generation));
  }

  void _onError(dynamic message) {
    _releaseUtterance();
    if (_consumeExpectedCancel()) return;
    if (!_speaking || _generation < 0) return;
    _speaking = false;
    _available = null;
    _events.add(SpeechFailed(_generation));
  }

  void _onCancel() {
    _releaseUtterance();
    if (_consumeExpectedCancel()) {
      // Cancelamento do nosso próprio stop(), possivelmente tardio:
      // não derruba a fala nova que já começou.
      return;
    }
    if (!_speaking || _generation < 0) return;
    _speaking = false;
    _events.add(SpeechFailed(_generation));
  }
}
