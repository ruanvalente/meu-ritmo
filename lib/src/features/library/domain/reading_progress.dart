import 'dart:math' as math;

import '../../../core/text/reading_time.dart';

/// Palavras lidas a partir da posição de bloco/palavra salvos.
///
/// [wordPosition] é limitado ao bloco atual; o total é limitado a
/// [totalWords]. Texto terminado conta todas as palavras.
int readingWordsRead({
  required int wordsBeforeBlock,
  required int wordsInCurrentBlock,
  required int wordPosition,
  required int totalWords,
  required bool finished,
}) {
  if (finished) {
    return totalWords;
  }
  final position = wordPosition.clamp(0, wordsInCurrentBlock).toInt();
  return (wordsBeforeBlock + position).clamp(0, totalWords).toInt();
}

/// Percentual lido (0–99) enquanto o texto não termina; 100 ao terminar.
///
/// O último bloco aberto nunca mostra 100%.
int readingPercent({
  required int wordsRead,
  required int totalWords,
  required bool finished,
}) {
  if (finished) {
    return 100;
  }
  if (totalWords <= 0) {
    return 0;
  }
  return math.min(99, wordsRead * 100 ~/ totalWords);
}

/// Um texto terminou quando todos os blocos foram lidos.
bool isFinished({required int blockPosition, required int totalBlocks}) {
  return totalBlocks > 0 && blockPosition >= totalBlocks;
}

/// Minutos restantes a partir da posição; `null` quando terminou.
int? remainingMinutesFrom({
  required int totalWords,
  required int wordsRead,
  required bool finished,
}) {
  return remainingReadingMinutes(
    totalWords: totalWords,
    wordsRead: wordsRead,
    finished: finished,
  );
}
