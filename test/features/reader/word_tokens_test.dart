import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/reader/domain/word_tokens.dart';

List<String> _words(String text) {
  return [
    for (final token in tokenizeWords(text))
      text.substring(token.start, token.end),
  ];
}

void main() {
  group('tokenizeWords', () {
    test('palavras simples com pontuação colada', () {
      expect(_words('Olá, mundo! Tudo bem?'), [
        'Olá,',
        'mundo!',
        'Tudo',
        'bem?',
      ]);
    });

    test('hífen e apóstrofo internos são uma palavra só', () {
      expect(_words("bem-estar e d'água"), ['bem-estar', 'e', "d'água"]);
    });

    test('número com separadores é uma palavra só', () {
      expect(_words('São 1.000,50 reais e 3,14.'), [
        'São',
        '1.000,50',
        'reais',
        'e',
        '3,14.',
      ]);
    });

    test('aspas de abertura ficam fora da palavra', () {
      expect(_words('Ele disse "vem cá".'), ['Ele', 'disse', 'vem', 'cá".']);
    });

    test('emoji e símbolo não são palavra', () {
      expect(_words('Oi 👋 tudo * bem'), ['Oi', 'tudo', 'bem']);
    });

    test('trecho só de pontuação não tem palavra', () {
      expect(tokenizeWords('... — !!!'), isEmpty);
      expect(tokenizeWords(''), isEmpty);
    });

    test('offsets são UTF-16 com caractere fora do BMP', () {
      const text = 'a 😀 b';
      final tokens = tokenizeWords(text);
      expect(tokens.length, 2);
      expect(tokens[1].start, 5);
      expect(text.substring(tokens[1].start, tokens[1].end), 'b');
    });

    test('acento decomposto fica dentro da palavra (F7)', () {
      const text = 'cafe\u0301 com leite';
      expect(_words(text), ['cafe\u0301', 'com', 'leite']);
      final token = tokenizeWords(text).first;
      expect(token.end, 5);
    });

    test('letra fora do BMP é palavra (F7)', () {
      // 𝐀 = U+1D400 (letra maiúscula matemática), 2 unidades UTF-16.
      const text = 'a \u{1D400}b c';
      expect(_words(text), ['a', '\u{1D400}b', 'c']);
      final token = tokenizeWords(text)[1];
      expect(token.start, 2);
      expect(token.end, 5);
    });

    test('índices são sequenciais a partir de 0', () {
      final tokens = tokenizeWords('um dois três');
      expect([for (final token in tokens) token.index], [0, 1, 2]);
    });
  });

  group('tokenIndexAtOffset', () {
    test('acha a palavra do offset e rejeita espaço', () {
      final tokens = tokenizeWords('um dois três');
      expect(tokenIndexAtOffset(tokens, 0), 0);
      expect(tokenIndexAtOffset(tokens, 3), 1);
      expect(tokenIndexAtOffset(tokens, 6), 1);
      expect(tokenIndexAtOffset(tokens, 2), isNull);
      expect(tokenIndexAtOffset(tokens, 99), isNull);
    });
  });
}
