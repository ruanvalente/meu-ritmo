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
  final sentences = <String>[];
  var start = 0;
  var i = 0;
  while (i < paragraph.length) {
    if (!_isSentenceTerminator(paragraph[i])) {
      i++;
      continue;
    }
    var end = i;
    while (end < paragraph.length &&
        _isSentenceTerminator(paragraph[end])) {
      end++;
    }
    // Um único ponto entre dígitos é separador decimal/milhar
    // (3.14, 1.000,50), não fim de frase: não divide aqui.
    if (end - i == 1 &&
        paragraph[i] == '.' &&
        _isDigit(paragraph, i - 1) &&
        _isDigit(paragraph, end)) {
      i = end;
      continue;
    }
    sentences.add(paragraph.substring(start, end).trim());
    start = end;
    i = end;
  }
  final tail = paragraph.substring(start).trim();
  if (tail.isNotEmpty) {
    sentences.add(tail);
  }
  return sentences;
}

bool _isSentenceTerminator(String char) => '.!?…'.contains(char);

bool _isDigit(String text, int index) {
  if (index < 0 || index >= text.length) {
    return false;
  }
  final char = text[index];
  return char.compareTo('0') >= 0 && char.compareTo('9') <= 0;
}

int _wordCount(String text) {
  return text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
}
