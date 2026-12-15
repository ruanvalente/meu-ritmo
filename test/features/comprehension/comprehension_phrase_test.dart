import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_phrase.dart';
import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_presentation.dart';

void main() {
  group('comprehensionSemanticHeader (MR-08)', () {
    test('com resumo: frase completa exata', () {
      const presentation = ComprehensionPresentation(
        summary: 'A menina guardou o livro. Ela queria ler depois.',
        question: comprehensionQuestion,
        blockOrder: 17,
      );
      expect(
        comprehensionSemanticHeader(presentation),
        'Compreensão. Você acabou de ler: '
        'A menina guardou o livro. Ela queria ler depois. '
        'O que você achou deste trecho?',
      );
    });

    test('sem resumo: rótulo vira pausa de frase', () {
      const presentation = ComprehensionPresentation(
        summary: null,
        question: comprehensionQuestion,
        blockOrder: 0,
      );
      expect(
        comprehensionSemanticHeader(presentation),
        'Compreensão. Você acabou de ler. O que você achou deste trecho?',
      );
    });

    test('sem pergunta (defensivo): só título, rótulo e resumo', () {
      const presentation = ComprehensionPresentation(
        summary: 'A menina guardou o livro.',
        question: null,
        blockOrder: 0,
      );
      expect(
        comprehensionSemanticHeader(presentation),
        'Compreensão. Você acabou de ler: A menina guardou o livro.',
      );
    });

    test('apresentação do trecho usa pergunta fixa e resumo da regra', () {
      final presentation = ComprehensionPresentation.forBlock(
        content:
            'A menina guardou o livro na mochila antes de sair de casa. '
            'Ela queria continuar a leitura depois do almoço com calma. '
            'A tarde passou devagar.',
        blockOrder: 2,
      );
      expect(presentation.question, 'O que você achou deste trecho?');
      expect(presentation.blockOrder, 2);
      expect(presentation.summary, isNotNull);
      expect(presentation.isEmpty, isFalse);
    });
  });
}
