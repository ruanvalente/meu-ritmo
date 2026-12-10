/// Divisão de parágrafo em blocos (D-11, PRODUCT.md §5.2, DESIGN.md §2.1).
///
/// 1 bloco = 1 parágrafo, limitado a [maxWords] palavras (padrão ~120).
/// Parágrafo maior divide na frase mais próxima do limite, sem cortar
/// frase. Parágrafo menor é 1 bloco. Título e cabeçalho não contam como
/// bloco — quem chama já os separou do parágrafo.
///
/// Regra pura, sem Flutter: testável sem renderizar nada.
List<String> splitParagraphIntoBlocks(String paragraph, {int maxWords = 120}) {
  final trimmed = paragraph.trim();
  if (trimmed.isEmpty) {
    return const [];
  }

  final sentences = _splitIntoSentences(trimmed);
  if (_wordCount(trimmed) <= maxWords) {
    return [trimmed];
  }

  final blocks = <String>[];
  var current = <String>[];
  var currentWords = 0;

  for (final sentence in sentences) {
    final sentenceWords = _wordCount(sentence);
    if (current.isEmpty) {
      current.add(sentence);
      currentWords = sentenceWords;
      continue;
    }
    final withSentence = currentWords + sentenceWords;
    final withoutSentence = currentWords;
    final closerWith = (withSentence - maxWords).abs();
    final closerWithout = (maxWords - withoutSentence).abs();
    if (withSentence <= maxWords || closerWith < closerWithout) {
      current.add(sentence);
      currentWords = withSentence;
    } else {
      blocks.add(current.join(' '));
      current = [sentence];
      currentWords = sentenceWords;
    }
  }
  if (current.isNotEmpty) {
    blocks.add(current.join(' '));
  }
  return blocks;
}

List<String> _splitIntoSentences(String paragraph) {
  final matches = RegExp(r'[^.!?…]+[.!?…]+').allMatches(paragraph).toList();
  if (matches.isEmpty) {
    return [paragraph.trim()];
  }
  final sentences = matches.map((m) => m.group(0)!.trim()).toList();
  final tail = paragraph.substring(matches.last.end).trim();
  if (tail.isNotEmpty) {
    sentences.add(tail);
  }
  return sentences;
}

int _wordCount(String text) {
  return text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
}
