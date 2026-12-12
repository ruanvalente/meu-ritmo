import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/core/tts/lazy_speech_engine.dart';

import '../../fakes/fake_reader.dart';

void main() {
  group('LazySpeechEngine (F8)', () {
    test('não cria o motor antes do primeiro uso', () async {
      var created = 0;
      final fake = FakeSpeechEngine();
      final engine = LazySpeechEngine(() {
        created++;
        return fake;
      });
      expect(created, 0);
      await engine.stop();
      expect(created, 0);
      expect(await engine.probe(), isTrue);
      expect(created, 1);
      await engine.speak(text: 'Oi.', baseOffset: 0, rate: 1, generation: 1);
      expect(created, 1);
      expect(fake.spoken.single.text, 'Oi.');
    });
  });
}
