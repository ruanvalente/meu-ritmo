import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/comprehension/domain/sentence_split.dart';

List<String> _texts(String text) => [
  for (final segment in splitSentences(text)) segment.text,
];

void main() {
  group('splitSentences (MR-08)', () {
    test('frases simples, com terminadores em sequência como um só', () {
      expect(_texts('Um. Dois! Três?! Quatro…'), [
        'Um.',
        'Dois!',
        'Três?!',
        'Quatro…',
      ]);
      expect(
        splitSentences('Um. Dois!').every((segment) => segment.isComplete),
        isTrue,
      );
    });

    test('decimal e milhar não dividem; ponto após número divide', () {
      expect(_texts('Custou 1.000,50 reais. Depois pagou 3.14.'), [
        'Custou 1.000,50 reais.',
        'Depois pagou 3.14.',
      ]);
      expect(_texts('Custou 1.000. Depois saiu.'), [
        'Custou 1.000.',
        'Depois saiu.',
      ]);
    });

    test('abreviatura conhecida não encerra frase', () {
      expect(
        _texts('O Sr. Almeida e a Dra. Costa chegaram cedo. Eles leram.'),
        ['O Sr. Almeida e a Dra. Costa chegaram cedo.', 'Eles leram.'],
      );
      expect(_texts('Veja a pág. 10 e o cap. 3 do livro. Depois leia.'), [
        'Veja a pág. 10 e o cap. 3 do livro.',
        'Depois leia.',
      ]);
      expect(_texts('Ele mora na Av. Paulista, p. ex. perto daqui. Saiu.'), [
        'Ele mora na Av. Paulista, p. ex. perto daqui.',
        'Saiu.',
      ]);
    });

    test('etc. só encerra antes de maiúscula ou no fim', () {
      expect(_texts('Trouxe livros, cadernos etc. e saiu cedo.'), [
        'Trouxe livros, cadernos etc. e saiu cedo.',
      ]);
      expect(_texts('Trouxe livros etc. Depois saiu.'), [
        'Trouxe livros etc.',
        'Depois saiu.',
      ]);
      expect(_texts('Trouxe livros etc.'), ['Trouxe livros etc.']);
    });

    test('inicial de nome e sigla pontuada não encerram', () {
      expect(_texts('J. R. R. Tolkien escreveu o livro. Ele leu.'), [
        'J. R. R. Tolkien escreveu o livro.',
        'Ele leu.',
      ]);
      expect(_texts('Ele viajou aos E.U.A. no ano passado. Voltou.'), [
        'Ele viajou aos E.U.A. no ano passado.',
        'Voltou.',
      ]);
    });

    test('reticências só encerram antes de maiúscula ou no fim', () {
      expect(_texts('Ele pensou... e continuou lendo com calma.'), [
        'Ele pensou... e continuou lendo com calma.',
      ]);
      expect(_texts('Ele pensou... Depois continuou.'), [
        'Ele pensou...',
        'Depois continuou.',
      ]);
      expect(_texts('Ele pensou…'), ['Ele pensou…']);
    });

    test('fechos de aspas e parênteses acompanham o terminador', () {
      expect(_texts('Ele disse "vou ler." Depois saiu (com calma).'), [
        'Ele disse "vou ler."',
        'Depois saiu (com calma).',
      ]);
    });

    test('terminador colado em maiúscula divide, em minúscula não', () {
      expect(_texts('Acabou.Outra frase começa aqui.'), [
        'Acabou.',
        'Outra frase começa aqui.',
      ]);
      expect(_texts('Veja www.exemplo.com para saber mais. Depois leia.'), [
        'Veja www.exemplo.com para saber mais.',
        'Depois leia.',
      ]);
    });

    test('fragmento final sem terminador é incompleto', () {
      final segments = splitSentences('Frase completa. Fragmento solto');
      expect(segments, hasLength(2));
      expect(segments.first.isComplete, isTrue);
      expect(segments.last.text, 'Fragmento solto');
      expect(segments.last.isComplete, isFalse);
      expect(splitSentences('   '), isEmpty);
      expect(splitSentences('... — !!!').single.isComplete, isTrue);
    });
  });
}
