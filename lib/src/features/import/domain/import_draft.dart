import '../../../core/text/word_count.dart';
import '../../comprehension/domain/block_split.dart';
import '../../library/domain/text_origin.dart';

const maxImportTextLength = 200000;
const maxImportTitleLength = 120;

class ImportDraft {
  ImportDraft({
    required this.origin,
    required this.title,
    required this.body,
    this.readyId,
  }) : wordCount = countWords(body);

  final TextOrigin origin;
  final String title;
  final String body;
  final String? readyId;
  final int wordCount;

  List<String> toBlocks() => [
    for (final paragraph in body.split('\n'))
      ...splitParagraphIntoBlocks(paragraph),
  ];
}

typedef ImportedText = ({String id, String title});
