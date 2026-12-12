import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/core/tts/flutter_tts_speech_engine.dart';

void main() {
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
}
