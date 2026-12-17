import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/core/text/word_count.dart';

void main() {
  group('countWords', () {
    test('texto vazio conta 0', () {
      expect(countWords(''), 0);
    });

    test('só espaços em branco conta 0', () {
      expect(countWords('   \n\t  '), 0);
    });

    test('uma palavra conta 1', () {
      expect(countWords('palavra'), 1);
    });

    test('espaços múltiplos entre palavras não contam', () {
      expect(countWords('duas   palavras'), 2);
    });

    test('quebra de linha separa palavras', () {
      expect(countWords('linha\nquebrada'), 2);
    });

    test('pontuação não separa palavra', () {
      expect(countWords('Olá, mundo! Tudo bem?'), 4);
    });
  });
}
