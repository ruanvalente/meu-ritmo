import 'speech_engine.dart';

/// Voz indisponível de forma honesta: plataforma sem motor de voz
/// conhecido. A leitura segue sem voz, como quando o aparelho não
/// tem voz local pt-BR.
class UnavailableSpeechEngine implements SpeechEngine {
  const UnavailableSpeechEngine();

  @override
  Stream<SpeechEvent> get events => const Stream.empty();

  @override
  Future<bool> probe() async => false;

  @override
  Future<bool> speak({
    required String text,
    required int baseOffset,
    required double rate,
    required int generation,
  }) async => false;

  @override
  Future<void> stop() async {}
}
