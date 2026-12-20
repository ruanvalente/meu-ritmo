import 'dart:async';
import 'dart:js_interop';

import 'speech_engine.dart';
import 'web_voice_selection.dart';

@JS('speechSynthesis')
external _SpeechSynthesis? get _synth;

@JS()
extension type _SpeechSynthesis._(JSObject _) implements JSObject {
  external void cancel();
  external JSArray<_SpeechSynthesisVoice> getVoices();
  external void speak(_SpeechSynthesisUtterance utterance);
  external set onvoiceschanged(JSFunction? listener);
}

@JS()
extension type _SpeechSynthesisVoice._(JSObject _) implements JSObject {
  external String get name;
  external String get lang;
  external bool get localService;
  @JS('default')
  external bool get isDefault;
}

// O nome JS precisa ser o do construtor do navegador: com `@JS()`
// vazio, o construtor externo ligaria em `_SpeechSynthesisUtterance`,
// que não existe no navegador, e a voz nunca começaria.
@JS('SpeechSynthesisUtterance')
extension type _SpeechSynthesisUtterance._(JSObject _) implements JSObject {
  external _SpeechSynthesisUtterance(String text);
  external set lang(String value);
  external set rate(double value);
  external set voice(_SpeechSynthesisVoice value);
  external set onend(JSFunction? listener);
  external set onerror(JSFunction? listener);
  external set onboundary(JSFunction? listener);
}

@JS()
extension type _SpeechSynthesisEvent._(JSObject _) implements JSObject {
  external int? get charIndex;
  external int? get charLength;
  external String? get name;
  external String? get error;
}

/// Voz do navegador (`speechSynthesis`) atrás do contrato
/// [SpeechEngine] (#67). O `flutter_tts` na web não expõe
/// `localService`, então este adaptador próprio seleciona só voz
/// local pt-BR: texto nenhum sai do aparelho por este caminho.
/// Sem voz local, [probe] devolve `false` e a leitura segue sem
/// voz, como no aparelho sem voz pt-BR.
///
/// Cada fala é uma utterance nova; eventos de utterance substituída
/// ou parada são ignorados por identidade, sem contagem de
/// cancelamentos. Pausar é parar e retomar da palavra, como no
/// mobile — `pause()` do navegador não é usado.
class WebSpeechEngine implements SpeechEngine {
  final StreamController<SpeechEvent> _events =
      StreamController<SpeechEvent>.broadcast();

  _SpeechSynthesisVoice? _voice;
  _SpeechSynthesisUtterance? _current;
  int _generation = -1;
  int _baseOffset = 0;
  String _text = '';
  bool _stopped = true;

  @override
  Stream<SpeechEvent> get events => _events.stream;

  @override
  Future<bool> probe() async {
    final synth = _synth;
    if (synth == null) return false;
    var voices = synth.getVoices().toDart;
    if (voices.isEmpty) {
      // Alguns navegadores carregam as vozes de forma assíncrona e
      // avisam por `voiceschanged`; espera curta, sem travar a tela.
      await _waitForVoices(synth);
      voices = synth.getVoices().toDart;
    }
    final index = selectLocalPtBrWebVoiceIndex([
      for (final voice in voices)
        WebVoiceInfo(
          name: voice.name,
          lang: voice.lang,
          localService: voice.localService,
          isDefault: voice.isDefault,
        ),
    ]);
    _voice = index == null ? null : voices[index];
    return _voice != null;
  }

  Future<void> _waitForVoices(_SpeechSynthesis synth) {
    final completer = Completer<void>();
    synth.onvoiceschanged = ((JSAny _) {
      if (!completer.isCompleted) completer.complete();
    }).toJS;
    return completer.future.timeout(
      const Duration(seconds: 2),
      onTimeout: () {},
    );
  }

  @override
  Future<bool> speak({
    required String text,
    required int baseOffset,
    required double rate,
    required int generation,
  }) async {
    final synth = _synth;
    if (synth == null) return false;
    if (_voice == null && !await probe()) return false;
    final voice = _voice;
    if (voice == null) return false;
    synth.cancel();
    final utterance = _SpeechSynthesisUtterance(text)
      ..lang = 'pt-BR'
      ..rate = rate
      ..voice = voice;
    _current = utterance;
    _generation = generation;
    _baseOffset = baseOffset;
    _text = text;
    _stopped = false;
    utterance.onboundary = ((JSAny event) {
      _onBoundary(utterance, event as _SpeechSynthesisEvent);
    }).toJS;
    utterance.onend = ((JSAny _) {
      if (!_isCurrent(utterance)) return;
      _stopped = true;
      _events.add(SpeechCompleted(_generation));
    }).toJS;
    utterance.onerror = ((JSAny event) {
      if (!_isCurrent(utterance)) return;
      _stopped = true;
      final error = (event as _SpeechSynthesisEvent).error;
      // Cancelamento do nosso próprio stop() não é falha da voz.
      if (error == 'canceled' || error == 'interrupted') return;
      _voice = null;
      _events.add(SpeechFailed(_generation));
    }).toJS;
    synth.speak(utterance);
    return true;
  }

  bool _isCurrent(_SpeechSynthesisUtterance utterance) =>
      identical(_current, utterance) && !_stopped;

  void _onBoundary(
    _SpeechSynthesisUtterance utterance,
    _SpeechSynthesisEvent event,
  ) {
    if (!_isCurrent(utterance)) return;
    if (event.name == 'sentence') return;
    final charIndex = event.charIndex;
    if (charIndex == null || charIndex < 0 || charIndex >= _text.length) {
      return;
    }
    final charLength = event.charLength;
    final end = charLength != null && charLength > 0
        ? charIndex + charLength
        : boundaryWordEnd(_text, charIndex);
    if (end <= charIndex || end > _text.length) return;
    _events.add(
      SpeechWordBoundary(
        _generation,
        _baseOffset + charIndex,
        _baseOffset + end,
      ),
    );
  }

  @override
  Future<void> stop() async {
    _stopped = true;
    _current = null;
    _generation = -1;
    _synth?.cancel();
  }
}
