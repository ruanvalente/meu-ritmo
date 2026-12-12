import '../../library/domain/reading_progress.dart';

class ReadingBlock {
  const ReadingBlock({
    required this.order,
    required this.content,
    required this.wordCount,
  });

  final int order;
  final String content;
  final int wordCount;
}

/// Texto carregado para Configurar Leitura e Sessão: conteúdo em
/// trechos, posição salva e o objeto de progresso único.
class ReadingText {
  const ReadingText({
    required this.id,
    required this.title,
    required this.blocks,
    required this.blockPosition,
    required this.wordPosition,
    required this.progress,
    required this.totalMinutes,
  });

  final String id;
  final String title;
  final List<ReadingBlock> blocks;
  final int blockPosition;
  final int wordPosition;
  final ReadingProgress progress;
  final int totalMinutes;

  int get totalBlocks => blocks.length;
}

/// Texto sem trechos legíveis ou inexistente: vira mensagem calma,
/// nunca crash nem "0 de 0" (RF-22).
class ReadingTextUnavailableException implements Exception {
  const ReadingTextUnavailableException();

  @override
  String toString() => 'Texto indisponível para leitura.';
}
