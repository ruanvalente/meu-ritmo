import 'speech_engine.dart';

/// Voz indisponível de forma honesta (#65): na web, o motor do
/// navegador não distingue voz local de remota, e aceitar uma voz
/// remota enviaria o texto para fora do aparelho. Até a fatia da
/// voz web (#67), a leitura segue sem voz, como quando o aparelho
/// não tem voz local pt-BR.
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
