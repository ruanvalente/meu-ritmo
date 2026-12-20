import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/comprehension/domain/block_split.dart';

String _sentence(int words, [String ending = '.']) {
  return List.filled(words, 'palavra').join(' ') + ending;
}

String _sentenceWithDecimal(int words, String decimal) {
  final body = List.filled(words - 4, 'palavra').join(' ');
  return '$body o valor é $decimal.';
}

int _wordCount(String text) {
  return text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
}

void main() {
  group('splitParagraphIntoBlocks (D-11)', () {
    test('parágrafo curto é 1 bloco, sem alteração', () {
      const paragraph = 'Um parágrafo curto, com poucas palavras.';
      expect(splitParagraphIntoBlocks(paragraph), [paragraph]);
    });

    test('parágrafo com exatamente 120 palavras é 1 bloco', () {
      final paragraph = _sentence(120);
      final blocks = splitParagraphIntoBlocks(paragraph);
      expect(blocks, hasLength(1));
      expect(_wordCount(blocks.first), 120);
    });

    test('no limite, preserva pontuação, grafemas e espaços internos', () {
      final words = List.filled(118, 'palavra').join(' ');
      final paragraph = '  Cafe\u0301,   $words  fim.  ';
      expect(_wordCount(paragraph.trim()), 120);
      expect(splitParagraphIntoBlocks(paragraph), [paragraph.trim()]);
    });

    test('parágrafo de 3 frases de 60 palavras divide em 2 blocos', () {
      final paragraph = '${_sentence(60)} ${_sentence(60)} ${_sentence(60)}';
      final blocks = splitParagraphIntoBlocks(paragraph);
      expect(blocks, hasLength(2));
      expect(_wordCount(blocks[0]), 120);
      expect(_wordCount(blocks[1]), 60);
    });

    test('nenhum bloco corta frase: cada bloco termina com pontuação', () {
      final paragraph =
          '${_sentence(50)} ${_sentence(50)} ${_sentence(50)} ${_sentence(50)}';
      final blocks = splitParagraphIntoBlocks(paragraph);
      for (final block in blocks) {
        expect(RegExp(r'[.!?…]$').hasMatch(block.trim()), isTrue);
      }
      expect(blocks.join(' '), paragraph);
    });

    test('a divisão cai na frase mais próxima do limite', () {
      final paragraph = '${_sentence(100)} ${_sentence(30)}';
      final blocks = splitParagraphIntoBlocks(paragraph);
      expect(blocks, hasLength(1));
      expect(_wordCount(blocks.first), 130);
    });

    test('uma única frase maior que o limite não é cortada', () {
      final paragraph = _sentence(150);
      final blocks = splitParagraphIntoBlocks(paragraph);
      expect(blocks, hasLength(1));
      expect(blocks.first, paragraph);
    });

    test('abreviatura não corta frase ao dividir (MR-08)', () {
      // Sem a segmentação endurecida, o corte cairia depois de
      // "Sr." e o bloco começaria no meio da frase.
      final first = 'O Sr. ${_sentence(100)}';
      final paragraph = '$first ${_sentence(60)}';
      final blocks = splitParagraphIntoBlocks(paragraph);
      expect(blocks.join(' '), paragraph);
      for (final block in blocks) {
        expect(block.trim(), isNot(endsWith('Sr.')));
      }
      expect(blocks.first, contains('O Sr. palavra'));
    });

    test('decimais permanecem intactos após o split', () {
      final paragraph =
          '${_sentenceWithDecimal(60, '3.14')} '
          '${_sentenceWithDecimal(60, '2.5')} '
          '${_sentenceWithDecimal(60, '1.000,50')}';
      final blocks = splitParagraphIntoBlocks(paragraph);

      expect(blocks.length, greaterThan(1));
      final joined = blocks.join(' ');
      expect(joined, contains('3.14'));
      expect(joined, contains('2.5'));
      expect(joined, contains('1.000,50'));
      expect(joined, isNot(contains('3. 14')));
      expect(joined, isNot(contains('2. 5')));
      expect(joined, isNot(contains('1. 000,50')));
    });

    test('parágrafo curto com decimal é 1 bloco, sem alteração', () {
      const paragraph = 'O valor é 3.14 e o outro é 2.5.';
      expect(splitParagraphIntoBlocks(paragraph), [paragraph]);
    });

    test('decimal no fim da frase não some com o ponto final', () {
      final paragraph =
          '${_sentenceWithDecimal(60, '3.14')} ${_sentence(60)} ${_sentence(60)}';
      final blocks = splitParagraphIntoBlocks(paragraph);
      expect(blocks.join(' '), contains('3.14.'));
    });
    test('parágrafo vazio não gera bloco', () {
      expect(splitParagraphIntoBlocks(''), isEmpty);
      expect(splitParagraphIntoBlocks('   '), isEmpty);
    });

    test('parágrafo sem pontuação final é 1 bloco', () {
      const paragraph = 'Um parágrafo sem ponto final';
      expect(splitParagraphIntoBlocks(paragraph), [paragraph]);
    });
  });
}
