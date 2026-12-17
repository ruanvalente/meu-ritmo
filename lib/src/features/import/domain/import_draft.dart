import '../../../core/text/word_count.dart';
import '../../comprehension/domain/block_split.dart';
import '../../library/domain/reading_progress_format.dart';
import '../../library/domain/text_origin.dart';

const maxImportTextLength = 200000;
const maxImportTitleLength = 120;

class ImportDraft {
  ImportDraft({
    required this.origin,
    required this.title,
    required this.body,
    this.readyId,
  }) : wordCount = countWords(body),
       blockCount = _blocksOf(body).length;

  final TextOrigin origin;
  final String title;
  final String body;
  final String? readyId;
  final int wordCount;
  final int blockCount;

  List<String> toBlocks() => _blocksOf(body);

  static List<String> _blocksOf(String body) => [
    for (final paragraph in body.split('\n'))
      ...splitParagraphIntoBlocks(paragraph),
  ];
}

/// Tamanho do texto na prévia: "128 palavras · 2 trechos".
String importPreviewPhrase(ImportDraft draft) {
  return '${_words(draft.wordCount)} · ${_blocks(draft.blockCount)}';
}

/// Frase completa da prévia para leitor de tela.
String importPreviewSemanticPhrase(ImportDraft draft) {
  return '${_words(draft.wordCount)}, ${_blocks(draft.blockCount)}.';
}

String _words(int count) =>
    '${formatPtBrNumber(count)} ${count == 1 ? 'palavra' : 'palavras'}';

String _blocks(int count) =>
    '${formatPtBrNumber(count)} ${count == 1 ? 'trecho' : 'trechos'}';

typedef ImportedText = ({String id, String title});
