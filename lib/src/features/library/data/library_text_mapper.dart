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

  final wordsInCurrentBlock = wordsUntilBlock - wordsBeforeBlock;
  final finished = isFinished(
    blockPosition: blockPosition,
    totalBlocks: totalBlocks,
  );
  final wordsRead = readingWordsRead(
    wordsBeforeBlock: wordsBeforeBlock,
    wordsInCurrentBlock: wordsInCurrentBlock,
    wordPosition: wordPosition,
    totalWords: totalWords,
    finished: finished,
  );
  final percentual = readingPercent(
    wordsRead: wordsRead,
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
    percentual: percentual,
    minutosRestantes: minutosRestantes,
    lido: finished,
  );
}
