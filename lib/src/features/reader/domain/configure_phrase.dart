import '../../library/domain/reading_progress.dart';
import '../../library/domain/reading_progress_format.dart';
import 'reading_text.dart';

/// Frase do cartão em Configurar Leitura (PDF v3, tabela da UX §3.2).
///
/// Difere da frase do cartão da Home: texto novo mostra tamanho e
/// tempo estimado, sem "Ainda não começou". A fórmula e os estados
/// vêm do objeto de progresso único; aqui só se formata.
String configurePhrase(ReadingText text) {
  final progress = text.progress;
  return switch (progress.state) {
    ReadingProgressState.notStarted =>
      '${progressSizePhrase(progress)} · ~${text.totalMinutes} min no total',
    ReadingProgressState.openedWithoutCompleted =>
      'Você parou no trecho ${formatPtBrNumber(progress.position)} '
          'de ${formatPtBrNumber(progress.total)}',
    ReadingProgressState.inProgress => progressPhrase(progress),
    ReadingProgressState.finished => progressPhrase(progress),
  };
}

/// A mesma frase como um nó completo para o leitor de tela, com a
/// porcentagem por extenso.
String configureSemanticPhrase(ReadingText text) {
  final progress = text.progress;
  if (progress.state == ReadingProgressState.notStarted) {
    final unit = text.totalMinutes == 1 ? 'minuto' : 'minutos';
    return '${progressSizePhrase(progress)}, '
        'cerca de ${text.totalMinutes} $unit no total.';
  }
  return progressSemanticPhrase(progress);
}

/// "Trecho N de M" da Sessão: só posição, sem porcentagem.
String sessionPositionPhrase(int blockIndex, int totalBlocks) {
  return 'Trecho ${formatPtBrNumber(blockIndex + 1)} '
      'de ${formatPtBrNumber(totalBlocks)}';
}

/// Confirmação calma de fim do texto, com o total de trechos.
String finishedPhrase(int totalBlocks) {
  final total = formatPtBrNumber(totalBlocks);
  final noun = totalBlocks == 1 ? 'trecho' : 'trechos';
  return 'Leitura terminada · $total de $total $noun';
}

String finishedSemanticPhrase(int totalBlocks) {
  final total = formatPtBrNumber(totalBlocks);
  final noun = totalBlocks == 1 ? 'trecho' : 'trechos';
  return 'Leitura terminada. $total de $total $noun.';
}
