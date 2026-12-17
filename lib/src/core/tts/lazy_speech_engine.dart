import 'speech_engine.dart';

/// Cria o motor de voz só no primeiro uso (abertura de Configurar
/// Leitura): abrir o app e a Home não inicializa TTS nem pede nada.
class LazySpeechEngine implements SpeechEngine {
  LazySpeechEngine(this._create);

  final SpeechEngine Function() _create;
  SpeechEngine? _delegate;

  SpeechEngine get _engine => _delegate ??= _create();

  @override
  Stream<SpeechEvent> get events => _engine.events;

  @override
  Future<bool> probe() => _engine.probe();

  @override
  Future<bool> speak({
    required String text,
    required int baseOffset,
    required double rate,
    required int generation,
  }) {
    return _engine.speak(
      text: text,
      baseOffset: baseOffset,
      rate: rate,
      generation: generation,
    );
  }

  @override
  Future<void> stop() {
    final delegate = _delegate;
    if (delegate == null) return Future<void>.value();
    return delegate.stop();
  }
}
