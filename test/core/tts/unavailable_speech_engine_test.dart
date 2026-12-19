import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/core/tts/unavailable_speech_engine.dart';

void main() {
  test('voz indisponível não finge sucesso nem emite evento', () async {
    const engine = UnavailableSpeechEngine();
    expect(await engine.probe(), isFalse);
    expect(
      await engine.speak(text: 'Olá.', baseOffset: 0, rate: 1, generation: 1),
      isFalse,
    );
    await engine.stop();
    expect(await engine.events.toList(), isEmpty);
  });
}
