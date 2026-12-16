import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/comprehension/domain/extract_summary.dart';

String _sentence(int words, [String word = 'palavra']) {
  return '${List.filled(words, word).join(' ')}.';
}

void main() {
  group('extractSummary (MR-08, regra 18/40/2)', () {
    test('3 frases de 10/12/15: resumo com as 2 primeiras', () {
      final first = _sentence(10, 'um');
      final second = _sentence(12, 'dois');
      final third = _sentence(15, 'três');
      expect(extractSummary('$first $second $third'), '$first $second');
    });

    test('2 frases de 25/30: só a primeira, que já atinge o alvo', () {
      final first = _sentence(25, 'um');
      expect(extractSummary('$first ${_sentence(30, 'dois')}'), first);
    });

    test('2 frases de 10/10: sem resumo, sem retrocesso', () {
      expect(
        extractSummary('${_sentence(10, 'um')} ${_sentence(10, 'dois')}'),
        isNull,
      );
    });

    test('1 frase de 55 palavras: sem resumo, nunca corta a frase', () {
      expect(extractSummary(_sentence(55)), isNull);
    });

    test('4 frases de 6/6/6/20: teto de 2 frases para antes do alvo', () {
      final first = _sentence(6, 'um');
      final second = _sentence(6, 'dois');
      final block =
          '$first $second ${_sentence(6, 'três')} ${_sentence(20, 'quatro')}';
      expect(extractSummary(block), '$first $second');
    });

    test('segunda frase estouraria 40: fica o acumulado', () {
      final first = _sentence(10, 'um');
      final block = '$first ${_sentence(35, 'dois')} ${_sentence(10, 'três')}';
      expect(extractSummary(block), first);
    });

    test('fronteiras do teto: 40 entra, 41 não', () {
      final atCap = _sentence(40, 'um');
      expect(extractSummary('$atCap ${_sentence(5, 'dois')}'), atCap);
      expect(
        extractSummary('${_sentence(41, 'um')} ${_sentence(5, 'dois')}'),
        isNull,
      );
    });

    test('fronteira do alvo: 18 para, 17 acumula a seguinte', () {
      final exact = _sentence(18, 'um');
      expect(
        extractSummary(
          '$exact ${_sentence(10, 'dois')} ${_sentence(10, 'três')}',
        ),
        exact,
      );
      final short = _sentence(17, 'um');
      final next = _sentence(10, 'dois');
      expect(
        extractSummary('$short $next ${_sentence(10, 'três')}'),
        '$short $next',
      );
    });

    test('uma frase só ou sem terminador: só a pergunta', () {
      expect(extractSummary('Uma frase só neste trecho.'), isNull);
      expect(extractSummary('lista sem ponto final nenhum'), isNull);
      expect(extractSummary('   '), isNull);
    });

    test('frase completa mais fragmento: resumo é a frase completa', () {
      final first = _sentence(20, 'um');
      expect(extractSummary('$first fragmento solto sem ponto'), first);
    });

    test('abreviatura não corta o resumo no meio', () {
      const block =
          'O Sr. Almeida chegou cedo em casa hoje para ler o livro novo. '
          'Ele trouxe o livro novo para ler depois do almoço com calma. '
          'A tarde passou devagar na varanda da casa.';
      final summary = extractSummary(block);
      expect(summary, isNotNull);
      expect(summary, contains('O Sr. Almeida chegou'));
      expect(summary, isNot(endsWith('Sr.')));
    });

    test('decimal não corta e espaços são normalizados', () {
      const block =
          'O livro custou 1.000,50 reais na loja do bairro ontem cedo.\n'
          'Ela guardou o livro na mochila antes de sair de casa hoje.\n'
          'Depois ela leu um pouco no caminho.';
      final summary = extractSummary(block);
      expect(summary, contains('1.000,50'));
      expect(summary, isNot(contains('\n')));
    });

    test('resumo nunca repete o trecho inteiro nem acrescenta reticências', () {
      final block = '${_sentence(20, 'um')} ${_sentence(20, 'dois')}';
      final summary = extractSummary(block);
      expect(summary, isNot(block));
      expect(summary, isNot(contains('...')));
      expect(summary, isNot(contains('…')));
    });
  });
}
