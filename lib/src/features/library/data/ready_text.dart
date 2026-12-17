import '../../../core/text/word_count.dart';
import '../../comprehension/domain/block_split.dart';

/// Texto pronto aprovado (F-01), já dividido em blocos (D-11).
///
/// [blocos] concatena a divisão de cada parágrafo; [palavras] conta as
/// palavras dos parágrafos, antes da divisão.
class ReadyText {
  ReadyText({required this.id, required this.titulo, required this.paragrafos})
    : blocos = _splitBlocks(paragrafos),
      palavras = _countParagraphWords(paragrafos);

  final String id;
  final String titulo;
  final List<String> paragrafos;
  final List<String> blocos;
  final int palavras;

  static List<String> _splitBlocks(List<String> paragraphs) {
    return [
      for (final paragraph in paragraphs)
        ...splitParagraphIntoBlocks(paragraph),
    ];
  }

  static int _countParagraphWords(List<String> paragraphs) {
    return paragraphs.fold(0, (sum, word) => sum + countWords(word));
  }
}
