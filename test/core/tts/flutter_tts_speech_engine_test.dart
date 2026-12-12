import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/core/tts/flutter_tts_speech_engine.dart';
import 'package:meu_ritmo/src/core/tts/speech_engine.dart';

class _FakeFlutterTts extends FlutterTts {
  void Function()? cancelCallback;
  void Function()? completionCallback;
  void Function(dynamic)? errorCallback;
  Completer<dynamic>? setVoiceGate;
  Completer<dynamic>? speakGate;
  final List<String> spoken = [];
  int stops = 0;

  @override
  void setCancelHandler(void Function() callback) => cancelCallback = callback;

  @override
  void setCompletionHandler(void Function() callback) =>
      completionCallback = callback;

  @override
  void setProgressHandler(void Function(String, int, int, String) callback) {}

  @override
  void setErrorHandler(void Function(dynamic) handler) =>
      errorCallback = handler;

  @override
  Future<dynamic> get getVoices async => [
    {'name': 'voz', 'locale': 'pt-BR', 'network_required': '0'},
  ];

  @override
  Future<int?> get getMaxSpeechInputLength async => 0;

  @override
  Future<dynamic> setVoice(Map<String, String> voice) async {
    final gate = setVoiceGate;
    if (gate != null) {
      setVoiceGate = null;
      await gate.future;
    }
    return 1;
  }

  @override
  Future<dynamic> setSpeechRate(double rate) async => 1;

  @override
  Future<dynamic> speak(String text, {bool focus = false}) async {
    spoken.add(text);
    final gate = speakGate;
    if (gate != null) {
      speakGate = null;
      await gate.future;
    }
    return 1;
  }

  @override
  Future<dynamic> stop() async {
    stops++;
    return 1;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('pluginSpeechRate', () {
    test('mapeia as 4 velocidades do produto', () {
      expect(pluginSpeechRate(0.75), 0.375);
      expect(pluginSpeechRate(1.0), 0.5);
      expect(pluginSpeechRate(1.25), 0.625);
      expect(pluginSpeechRate(1.5), 0.75);
    });
  });

  group('selectLocalPtBrVoice', () {
    test('escolhe a voz pt-BR local', () {
      final voice = selectLocalPtBrVoice([
        {'name': 'en-us-x', 'locale': 'en-US', 'network_required': '0'},
        {
          'name': 'pt-br-x-afs-local',
          'locale': 'pt-BR',
          'network_required': '0',
          'features': '',
        },
      ]);
      expect(voice?['name'], 'pt-br-x-afs-local');
    });

    test('rejeita voz de rede e voz não instalada', () {
      expect(
        selectLocalPtBrVoice([
          {'name': 'rede', 'locale': 'pt-BR', 'network_required': '1'},
        ]),
        isNull,
      );
      expect(
        selectLocalPtBrVoice([
          {
            'name': 'baixar',
            'locale': 'pt-BR',
            'network_required': '0',
            'features': 'notInstalled',
          },
        ]),
        isNull,
      );
    });

    test('sem voz pt-BR é indisponível, mesmo com pt-PT', () {
      expect(
        selectLocalPtBrVoice([
          {'name': 'pt-pt', 'locale': 'pt-PT', 'network_required': '0'},
        ]),
        isNull,
      );
      expect(selectLocalPtBrVoice(null), isNull);
      expect(selectLocalPtBrVoice('lixo'), isNull);
      expect(
        selectLocalPtBrVoice([
          42,
          {'locale': 'pt-BR'},
        ]),
        isNull,
      );
    });

    test('aceita locale com sublinhado e identifier do iOS', () {
      final voice = selectLocalPtBrVoice([
        {
          'name': 'Luciana',
          'locale': 'pt_BR',
          'identifier': 'com.apple.voice.pt-BR',
        },
      ]);
      expect(voice?['name'], 'Luciana');
    });
  });

  group('splitUtterance', () {
    test('texto curto não divide', () {
      expect(splitUtterance('Oi.', 100), [(text: 'Oi.', offset: 0)]);
      expect(splitUtterance('Oi.', 0), [(text: 'Oi.', offset: 0)]);
    });

    test('divide por frase respeitando o limite e os offsets', () {
      const text = 'Primeira frase aqui. Segunda frase também. Terceira.';
      final parts = splitUtterance(text, 25);
      expect(parts.length, greaterThan(1));
      for (final part in parts) {
        expect(part.text.length, lessThanOrEqualTo(25));
        expect(
          text.substring(part.offset, part.offset + part.text.length),
          part.text,
        );
      }
    });

    test('frase gigante divide por palavra', () {
      final text = List.filled(30, 'palavra').join(' ');
      final parts = splitUtterance(text, 40);
      for (final part in parts) {
        expect(part.text.length, lessThanOrEqualTo(40));
      }
      expect(parts.map((part) => part.text).join(' '), text);
    });
  });

  group('FlutterTtsSpeechEngine cancelamento (F1)', () {
    test('pausa durante o setup impede a fala de começar', () async {
      final tts = _FakeFlutterTts();
      final engine = FlutterTtsSpeechEngine(tts: tts);
      expect(await engine.probe(), isTrue);

      final gate = Completer<dynamic>();
      tts.setVoiceGate = gate;
      final speaking = engine.speak(
        text: 'Um trecho.',
        baseOffset: 0,
        rate: 1,
        generation: 1,
      );
      await Future<void>.delayed(Duration.zero);
      final stopping = engine.stop();
      gate.complete(1);

      expect(await speaking, isFalse);
      await stopping;
      expect(tts.spoken, isEmpty);
    });

    test('cancelamento tardio não mata a fala nova', () async {
      final tts = _FakeFlutterTts();
      final engine = FlutterTtsSpeechEngine(tts: tts);
      final events = <SpeechEvent>[];
      final subscription = engine.events.listen(events.add);
      expect(await engine.probe(), isTrue);

      expect(
        await engine.speak(
          text: 'Primeiro.',
          baseOffset: 0,
          rate: 1,
          generation: 1,
        ),
        isTrue,
      );
      await engine.stop();
      expect(
        await engine.speak(
          text: 'Segundo.',
          baseOffset: 0,
          rate: 1,
          generation: 2,
        ),
        isTrue,
      );
      // O onCancel da primeira fala só chega agora, com a segunda tocando.
      tts.cancelCallback!();
      tts.completionCallback!();
      await Future<void>.delayed(Duration.zero);

      expect(events.whereType<SpeechCompleted>().single.generation, 2);
      await subscription.cancel();
    });

    test(
      'cancelamento genuíno após stop, fala nova e cancel tardio vira falha',
      () async {
        final tts = _FakeFlutterTts();
        final engine = FlutterTtsSpeechEngine(tts: tts);
        final events = <SpeechEvent>[];
        final subscription = engine.events.listen(events.add);
        expect(await engine.probe(), isTrue);

        expect(
          await engine.speak(
            text: 'Primeiro.',
            baseOffset: 0,
            rate: 1,
            generation: 1,
          ),
          isTrue,
        );
        await engine.stop();
        expect(
          await engine.speak(
            text: 'Segundo.',
            baseOffset: 0,
            rate: 1,
            generation: 2,
          ),
          isTrue,
        );
        // O onCancel da primeira fala só chega agora, com a segunda tocando.
        tts.cancelCallback!();
        tts.completionCallback!();
        await Future<void>.delayed(Duration.zero);
        expect(events.whereType<SpeechCompleted>().single.generation, 2);

        expect(
          await engine.speak(
            text: 'Terceiro.',
            baseOffset: 0,
            rate: 1,
            generation: 3,
          ),
          isTrue,
        );
        // Cancelamento externo da fala corrente: não é resíduo do stop().
        tts.cancelCallback!();
        await Future<void>.delayed(Duration.zero);

        expect(events.whereType<SpeechFailed>().single.generation, 3);
        await subscription.cancel();
      },
    );

    test(
      'cancelamento genuíno após pausa durante a aceitação vira falha',
      () async {
        final tts = _FakeFlutterTts();
        final engine = FlutterTtsSpeechEngine(tts: tts);
        final events = <SpeechEvent>[];
        final subscription = engine.events.listen(events.add);
        expect(await engine.probe(), isTrue);

        final gate = Completer<dynamic>();
        tts.speakGate = gate;
        final speaking = engine.speak(
          text: 'Primeiro.',
          baseOffset: 0,
          rate: 1,
          generation: 1,
        );
        await Future<void>.delayed(Duration.zero);
        final stopping = engine.stop();
        gate.complete(1);

        expect(await speaking, isFalse);
        await stopping;
        // O onCancel da fala pausada só chega agora.
        tts.cancelCallback!();
        await Future<void>.delayed(Duration.zero);
        expect(events.whereType<SpeechFailed>(), isEmpty);

        expect(
          await engine.speak(
            text: 'Segundo.',
            baseOffset: 0,
            rate: 1,
            generation: 2,
          ),
          isTrue,
        );
        tts.cancelCallback!();
        await Future<void>.delayed(Duration.zero);

        expect(events.whereType<SpeechFailed>().single.generation, 2);
        await subscription.cancel();
      },
    );

    test(
      'conclusão da fala parada não engole o cancelamento genuíno seguinte',
      () async {
        final tts = _FakeFlutterTts();
        final engine = FlutterTtsSpeechEngine(tts: tts);
        final events = <SpeechEvent>[];
        final subscription = engine.events.listen(events.add);
        expect(await engine.probe(), isTrue);

        expect(
          await engine.speak(
            text: 'Primeiro.',
            baseOffset: 0,
            rate: 1,
            generation: 1,
          ),
          isTrue,
        );
        await engine.stop();
        // O motor reporta a conclusão da fala parada, não o cancelamento.
        tts.completionCallback!();
        await Future<void>.delayed(Duration.zero);
        expect(events, isEmpty);

        expect(
          await engine.speak(
            text: 'Segundo.',
            baseOffset: 0,
            rate: 1,
            generation: 2,
          ),
          isTrue,
        );
        // Cancelamento externo da fala corrente: não é resíduo do stop().
        tts.cancelCallback!();
        await Future<void>.delayed(Duration.zero);

        expect(events.whereType<SpeechFailed>().single.generation, 2);
        await subscription.cancel();
      },
    );

    test(
      'erro da fala parada não engole o cancelamento genuíno seguinte',
      () async {
        final tts = _FakeFlutterTts();
        final engine = FlutterTtsSpeechEngine(tts: tts);
        final events = <SpeechEvent>[];
        final subscription = engine.events.listen(events.add);
        expect(await engine.probe(), isTrue);

        expect(
          await engine.speak(
            text: 'Primeiro.',
            baseOffset: 0,
            rate: 1,
            generation: 1,
          ),
          isTrue,
        );
        await engine.stop();
        // O motor reporta o erro da fala parada, não o cancelamento.
        tts.errorCallback!('erro do motor');
        await Future<void>.delayed(Duration.zero);
        expect(events, isEmpty);

        expect(
          await engine.speak(
            text: 'Segundo.',
            baseOffset: 0,
            rate: 1,
            generation: 2,
          ),
          isTrue,
        );
        // Cancelamento externo da fala corrente: não é resíduo do stop().
        tts.cancelCallback!();
        await Future<void>.delayed(Duration.zero);

        expect(events.whereType<SpeechFailed>().single.generation, 2);
        await subscription.cancel();
      },
    );
  });

  group('FlutterTtsSpeechEngine terminal tardio (F1)', () {
    test('conclusão tardia da fala parada não conclui a fala nova', () async {
      final tts = _FakeFlutterTts();
      final engine = FlutterTtsSpeechEngine(tts: tts);
      final events = <SpeechEvent>[];
      final subscription = engine.events.listen(events.add);
      expect(await engine.probe(), isTrue);

      expect(
        await engine.speak(
          text: 'Primeiro.',
          baseOffset: 0,
          rate: 1,
          generation: 1,
        ),
        isTrue,
      );
      await engine.stop();
      expect(
        await engine.speak(
          text: 'Segundo.',
          baseOffset: 0,
          rate: 1,
          generation: 2,
        ),
        isTrue,
      );
      // A conclusão da fala parada só chega agora, com a fala nova tocando:
      // não pode ser atribuída à geração nova.
      tts.completionCallback!();
      await Future<void>.delayed(Duration.zero);
      expect(events, isEmpty);

      // A conclusão genuína da fala nova continua valendo.
      tts.completionCallback!();
      await Future<void>.delayed(Duration.zero);
      expect(events.whereType<SpeechCompleted>().single.generation, 2);
      await subscription.cancel();
    });

    test('erro tardio da fala parada não falha a fala nova', () async {
      final tts = _FakeFlutterTts();
      final engine = FlutterTtsSpeechEngine(tts: tts);
      final events = <SpeechEvent>[];
      final subscription = engine.events.listen(events.add);
      expect(await engine.probe(), isTrue);

      expect(
        await engine.speak(
          text: 'Primeiro.',
          baseOffset: 0,
          rate: 1,
          generation: 1,
        ),
        isTrue,
      );
      await engine.stop();
      expect(
        await engine.speak(
          text: 'Segundo.',
          baseOffset: 0,
          rate: 1,
          generation: 2,
        ),
        isTrue,
      );
      // O erro da fala parada só chega agora, com a fala nova tocando.
      tts.errorCallback!('erro do motor');
      await Future<void>.delayed(Duration.zero);
      expect(events, isEmpty);

      // O erro genuíno da fala nova continua virando falha.
      tts.errorCallback!('erro do motor');
      await Future<void>.delayed(Duration.zero);
      expect(events.whereType<SpeechFailed>().single.generation, 2);
      await subscription.cancel();
    });
  });
}
