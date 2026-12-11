import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/library/domain/reading_progress.dart';

void main() {
  group('readingWordsRead', () {
    test('sem deslocamento dentro do bloco conta só o bloco anterior', () {
      expect(
        readingWordsRead(
          wordsBeforeBlock: 300,
          wordsInCurrentBlock: 200,
          wordPosition: 0,
          totalWords: 1000,
          finished: false,
        ),
        300,
      );
    });

    test('soma o deslocamento dentro do bloco', () {
      expect(
        readingWordsRead(
          wordsBeforeBlock: 300,
          wordsInCurrentBlock: 200,
          wordPosition: 50,
          totalWords: 1000,
          finished: false,
        ),
        350,
      );
    });

    test('deslocamento acima do bloco é limitado ao tamanho do bloco', () {
      expect(
        readingWordsRead(
          wordsBeforeBlock: 300,
          wordsInCurrentBlock: 200,
          wordPosition: 500,
          totalWords: 1000,
          finished: false,
        ),
        500,
      );
    });

    test('texto terminado conta todas as palavras', () {
      expect(
        readingWordsRead(
          wordsBeforeBlock: 300,
          wordsInCurrentBlock: 200,
          wordPosition: 0,
          totalWords: 1000,
          finished: true,
        ),
        1000,
      );
    });
  });

  group('readingPercent', () {
    test('nada lido é 0%', () {
      expect(
        readingPercent(wordsRead: 0, totalWords: 1000, finished: false),
        0,
      );
    });

    test('percentual usa divisão inteira (piso)', () {
      expect(
        readingPercent(wordsRead: 333, totalWords: 1000, finished: false),
        33,
      );
    });

    test('último bloco aberto nunca mostra 100%', () {
      expect(
        readingPercent(wordsRead: 999, totalWords: 1000, finished: false),
        99,
      );
    });

    test('texto terminado é 100%', () {
      expect(
        readingPercent(wordsRead: 1000, totalWords: 1000, finished: true),
        100,
      );
    });

    test('sem palavras é 0%', () {
      expect(readingPercent(wordsRead: 0, totalWords: 0, finished: false), 0);
    });
  });

  group('isFinished', () {
    test('termina quando a posição alcança o total de blocos', () {
      expect(isFinished(blockPosition: 3, totalBlocks: 3), isTrue);
    });

    test('ainda não terminou antes do último bloco', () {
      expect(isFinished(blockPosition: 2, totalBlocks: 3), isFalse);
    });

    test('zero blocos nunca conta como terminado', () {
      expect(isFinished(blockPosition: 0, totalBlocks: 0), isFalse);
    });
  });
}
