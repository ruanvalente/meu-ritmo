import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/core/text/reading_time.dart';

void main() {
  group('estimateReadingMinutes', () {
    test('0 palavras ainda estima 1 minuto', () {
      expect(estimateReadingMinutes(0), 1);
    });

    test('1 palavra estima 1 minuto', () {
      expect(estimateReadingMinutes(1), 1);
    });

    test('100 palavras estimam 1 minuto', () {
      expect(estimateReadingMinutes(100), 1);
    });

    test('101 palavras estimam 2 minutos', () {
      expect(estimateReadingMinutes(101), 2);
    });

    test('200 palavras estimam 2 minutos', () {
      expect(estimateReadingMinutes(200), 2);
    });

    test('201 palavras estimam 3 minutos', () {
      expect(estimateReadingMinutes(201), 3);
    });
  });

  group('remainingReadingMinutes', () {
    test('nada lido: restam os minutos do texto inteiro', () {
      expect(
        remainingReadingMinutes(
          totalWords: 1400,
          wordsRead: 0,
          finished: false,
        ),
        14,
      );
    });

    test('parcial arredonda para cima', () {
      expect(
        remainingReadingMinutes(
          totalWords: 1400,
          wordsRead: 630,
          finished: false,
        ),
        8,
      );
    });

    test('tudo lido mas não terminado: mínimo de 1 minuto', () {
      expect(
        remainingReadingMinutes(
          totalWords: 1400,
          wordsRead: 1400,
          finished: false,
        ),
        1,
      );
    });

    test('terminado não tem minutos restantes', () {
      expect(
        remainingReadingMinutes(
          totalWords: 1400,
          wordsRead: 1400,
          finished: true,
        ),
        isNull,
      );
    });
  });
}
