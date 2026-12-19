import 'package:flutter_test/flutter_test.dart';
import 'package:meu_ritmo/src/core/tts/web_voice_selection.dart';

WebVoiceInfo voice(
  String name,
  String lang, {
  bool local = true,
  bool isDefault = false,
}) => WebVoiceInfo(
  name: name,
  lang: lang,
  localService: local,
  isDefault: isDefault,
);

void main() {
  group('selectLocalPtBrWebVoiceIndex (#67)', () {
    test('seleciona voz local pt-BR', () {
      expect(
        selectLocalPtBrWebVoiceIndex([
          voice('English', 'en-US'),
          voice('Maria', 'pt-BR'),
        ]),
        1,
      );
    });

    test('nunca seleciona voz remota, mesmo pt-BR e padrão', () {
      expect(
        selectLocalPtBrWebVoiceIndex([
          voice('Google português', 'pt-BR', local: false, isDefault: true),
        ]),
        isNull,
      );
    });

    test('prefere a padrão entre as locais pt-BR', () {
      expect(
        selectLocalPtBrWebVoiceIndex([
          voice('Maria', 'pt-BR'),
          voice('João', 'pt_BR', isDefault: true),
        ]),
        1,
      );
    });

    test('rejeita outro idioma e nome vazio', () {
      expect(
        selectLocalPtBrWebVoiceIndex([
          voice('Português europeu', 'pt-PT'),
          voice('', 'pt-BR'),
        ]),
        isNull,
      );
    });
  });

  group('boundaryWordEnd (#67)', () {
    test('fim da palavra sem charLength', () {
      expect(boundaryWordEnd('Era uma vez', 4), 7);
      expect(boundaryWordEnd('Era uma vez.', 8), 11);
      expect(boundaryWordEnd('fim', 0), 3);
    });

    test('índice fora do texto devolve o próprio índice', () {
      expect(boundaryWordEnd('abc', 3), 3);
      expect(boundaryWordEnd('abc', -1), -1);
    });
  });
}
