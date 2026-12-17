import '../domain/library_text.dart';
import '../domain/reading_progress.dart';
import '../domain/text_origin.dart';

/// Converte uma linha de `textos` (com as colunas derivadas da consulta)
/// em [LibraryText]. [origem] inválida lança [FormatException].
LibraryText libraryTextFromRow(Map<String, Object?> row) {
  final totalWords = row['palavras'] as int;
  final blockPosition = row['posicao_bloco'] as int;
  final wordPosition = row['posicao_palavra'] as int;
  final totalBlocks = row['total_blocos'] as int;
  final wordsBeforeBlock = row['palavras_antes_do_bloco'] as int;
  final wordsUntilBlock = row['palavras_ate_bloco'] as int;

  final watermark = row['maior_posicao_bloco'] as int? ?? blockPosition;
  final progress = ReadingProgress.from(
    total: totalBlocks,
    completedWatermark: watermark,
    blockPosition: blockPosition,
    opened:
        row['ultima_leitura_em'] != null || blockPosition > 0 || watermark > 0,
  );
  final wordsInCurrentBlock = wordsUntilBlock - wordsBeforeBlock;
  final finished = progress.isFinished;
  final wordsRead = readingWordsRead(
    wordsBeforeBlock: wordsBeforeBlock,
    wordsInCurrentBlock: wordsInCurrentBlock,
    wordPosition: wordPosition,
    totalWords: totalWords,
    finished: finished,
  );
  final minutosRestantes = remainingMinutesFrom(
    totalWords: totalWords,
    wordsRead: wordsRead,
    finished: finished,
  );

  return LibraryText(
    id: row['id'] as String,
    titulo: row['titulo'] as String,
    origem: TextOrigin.fromDb(row['origem'] as String),
    progress: progress,
    minutosRestantes: minutosRestantes,
    minutosTotais: totalMinutesFrom(totalWords: totalWords),
    lastReadAt: switch (row['ultima_leitura_em']) {
      final int millis => DateTime.fromMillisecondsSinceEpoch(
        millis,
        isUtc: true,
      ),
      _ => null,
    },
  );
}
