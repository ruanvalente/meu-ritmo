import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/library/domain/reading_progress.dart';
import 'package:meu_ritmo/src/features/library/domain/reading_progress_format.dart';

ReadingProgress _progress({
  required int total,
  int completed = 0,
  int blockPosition = 0,
  bool opened = false,
}) {
  return ReadingProgress.from(
    total: total,
    completedWatermark: completed,
    blockPosition: blockPosition,
    opened: opened,
  );
}

void main() {
  group('ReadingProgress — tabela PO/UX', () {
    final cases = <(int, int, int)>[
      (18, 40, 45),
      (12, 200, 6),
      (3, 6, 50),
      (1, 200, 1),
      (199, 200, 99),
      (1, 6, 17),
      (2, 6, 33),
    ];
    for (final (completed, total, percent) in cases) {
      test('$completed de $total = $percent%', () {
        final progress = _progress(
          total: total,
          completed: completed,
          blockPosition: completed,
          opened: true,
        );
        expect(progress.state, ReadingProgressState.inProgress);
        expect(progress.percent, percent);
        expect(progress.fraction, completed / total);
        expect(
          progressPhrase(progress),
          completed == 1
              ? '$completed de $total trecho lido · $percent%'
              : '$completed de $total trechos lidos · $percent%',
        );
      });
    }

    test('posição é o trecho atual e difere de 1 dos concluídos', () {
      final progress = _progress(
        total: 40,
        completed: 18,
        blockPosition: 18,
        opened: true,
      );
      expect(progress.position, 19);
      expect(progress.completed, 18);
    });

    test('não iniciado: sem %, sem barra, sem 0 de 40', () {
      final progress = _progress(total: 40);
      expect(progress.state, ReadingProgressState.notStarted);
      expect(progress.percent, isNull);
      expect(progress.showBar, isFalse);
      expect(progressPhrase(progress), 'Ainda não começou · 40 trechos');
      expect(progressShelfLines(progress), ['Não começou', '40 trechos']);
      expect(
        progressSemanticPhrase(progress),
        'Ainda não começou. 40 trechos.',
      );
    });

    test('aberto sem concluído: posição, sem % e sem barra', () {
      final progress = _progress(total: 40, opened: true);
      expect(progress.state, ReadingProgressState.openedWithoutCompleted);
      expect(progress.percent, isNull);
      expect(progress.showBar, isFalse);
      expect(progressPhrase(progress), 'Você parou no trecho 1 de 40');
      expect(progressShelfLines(progress), ['Você parou no', 'trecho 1 de 40']);
    });

    test('terminado: frase sem %, barra cheia', () {
      final progress = _progress(
        total: 40,
        completed: 40,
        blockPosition: 40,
        opened: true,
      );
      expect(progress.state, ReadingProgressState.finished);
      expect(progress.percent, isNull);
      expect(progress.fraction, 1);
      expect(progress.showBar, isTrue);
      expect(progressPhrase(progress), 'Leitura terminada · 40 de 40 trechos');
      expect(progressShelfLines(progress), [
        'Leitura terminada',
        '40 de 40 trechos',
      ]);
      expect(
        progressSemanticPhrase(progress),
        'Leitura terminada. 40 de 40 trechos.',
      );
    });

    test('reler terminado não apaga: marca manda, posição volta', () {
      final progress = _progress(
        total: 6,
        completed: 6,
        blockPosition: 0,
        opened: true,
      );
      expect(progress.state, ReadingProgressState.finished);
      expect(progress.position, 1);
    });

    test('voltar não diminui concluídos', () {
      final progress = _progress(
        total: 40,
        completed: 18,
        blockPosition: 2,
        opened: true,
      );
      expect(progress.completed, 18);
      expect(progress.percent, 45);
    });

    test('marca acima do total é limitada ao total', () {
      final progress = _progress(total: 6, completed: 99, opened: true);
      expect(progress.completed, 6);
      expect(progress.state, ReadingProgressState.finished);
    });

    test('total zero é inválido, nunca 0 de 0', () {
      expect(() => _progress(total: 0), throwsArgumentError);
    });
  });

  group('texto de 1 trecho nos três estados', () {
    test('não iniciado é singular e nunca 100% ao abrir', () {
      expect(
        progressPhrase(_progress(total: 1)),
        'Ainda não começou · 1 trecho',
      );
      final opened = _progress(total: 1, opened: true);
      expect(progressPhrase(opened), 'Você parou no trecho 1 de 1');
      expect(opened.percent, isNull);
    });

    test('terminado é singular', () {
      final finished = _progress(total: 1, completed: 1, opened: true);
      expect(progressPhrase(finished), 'Leitura terminada · 1 de 1 trecho');
      expect(progressShelfLines(finished), [
        'Leitura terminada',
        '1 de 1 trecho',
      ]);
    });
  });

  group('formatador pt-BR', () {
    test('sem zero à esquerda e com milhar', () {
      expect(formatPtBrNumber(1), '1');
      expect(formatPtBrNumber(200), '200');
      expect(formatPtBrNumber(1200), '1.200');
      expect(formatPtBrNumber(1234567), '1.234.567');
      final progress = _progress(
        total: 1200,
        completed: 600,
        blockPosition: 600,
        opened: true,
      );
      expect(progressPhrase(progress), '600 de 1.200 trechos lidos · 50%');
      expect(progressShelfLines(progress), [
        '600 de 1.200 trechos',
        'lidos · 50%',
      ]);
    });

    test('frase semântica completa', () {
      final progress = _progress(
        total: 40,
        completed: 18,
        blockPosition: 18,
        opened: true,
      );
      expect(
        progressSemanticPhrase(progress),
        '18 de 40 trechos lidos, 45 por cento.',
      );
      expect(progressShelfLines(progress), ['18 de 40 trechos', 'lidos · 45%']);
    });

    test('tamanho + tempo do pronto, singular', () {
      expect(readySizeTimePhrase(_progress(total: 6), 5), '6 trechos · ~5 min');
      expect(readySizeTimePhrase(_progress(total: 1), 1), '1 trecho · ~1 min');
      expect(
        readySizeTimeSemanticPhrase(_progress(total: 6), 5),
        '6 trechos, cerca de 5 minutos.',
      );
    });
  });

  group('readingWordsRead (só estimativa de tempo)', () {
    test('soma o deslocamento dentro do bloco, limitado ao bloco', () {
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
}
