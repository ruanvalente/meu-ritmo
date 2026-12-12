import 'dart:math' as math;

import '../../../core/text/reading_time.dart';

/// Estado de leitura de um texto (G-PA-01..10).
enum ReadingProgressState {
  notStarted,
  openedWithoutCompleted,
  inProgress,
  finished,
}

/// Progresso absoluto em trechos de um texto: fonte única de total,
/// concluídos, posição, estado, porcentagem e fração da barra.
///
/// [completed] nasce da marca d'água persistida (nunca diminui ao
/// voltar/reler); [position] é o trecho atual, começando em 1, e só a
/// Sessão o mostra. [percent] só existe em andamento, travado em
/// 1–99: 0% nunca é exibido e o terminado não mostra %.
class ReadingProgress {
  const ReadingProgress._({
    required this.total,
    required this.completed,
    required this.position,
    required this.state,
    required this.percent,
  });

  factory ReadingProgress.from({
    required int total,
    required int completedWatermark,
    required int blockPosition,
    required bool opened,
  }) {
    if (total <= 0) {
      throw ArgumentError.value(
        total,
        'total',
        'texto sem trechos é inválido e nunca mostra "0 de 0"',
      );
    }
    final completed = completedWatermark.clamp(0, total).toInt();
    final position = (blockPosition + 1).clamp(1, total).toInt();
    final state = switch ((completed, opened)) {
      _ when completed >= total => ReadingProgressState.finished,
      _ when completed > 0 => ReadingProgressState.inProgress,
      (_, true) => ReadingProgressState.openedWithoutCompleted,
      _ => ReadingProgressState.notStarted,
    };
    return ReadingProgress._(
      total: total,
      completed: completed,
      position: position,
      state: state,
      percent: state == ReadingProgressState.inProgress
          ? (completed * 100 / total).round().clamp(1, 99).toInt()
          : null,
    );
  }

  final int total;
  final int completed;
  final int position;
  final ReadingProgressState state;
  final int? percent;

  /// Fração exata concluídos/total para a barra.
  double get fraction => completed / total;

  bool get isFinished => state == ReadingProgressState.finished;

  bool get showBar => state == ReadingProgressState.inProgress || isFinished;

  @override
  bool operator ==(Object other) {
    return other is ReadingProgress &&
        other.total == total &&
        other.completed == completed &&
        other.position == position &&
        other.state == state &&
        other.percent == percent;
  }

  @override
  int get hashCode => Object.hash(total, completed, position, state, percent);
}

/// Palavras lidas a partir da posição de bloco/palavra salvos.
///
/// Só alimenta a estimativa de tempo em minutos; a porcentagem do
/// texto é por trechos concluídos ([ReadingProgress.percent]).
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

/// Minutos estimados do texto inteiro, para o tamanho antes de ler.
int totalMinutesFrom({required int totalWords}) {
  return estimateReadingMinutes(math.max(0, totalWords));
}
