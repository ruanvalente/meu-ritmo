/// Segmentação de frases partilhada pela divisão em blocos (D-11)
/// e pelo resumo por extração (D-07). Na dúvida, funde com a frase
/// seguinte em vez de cortar um fragmento: abreviatura conhecida,
/// inicial de nome e sigla pontuada nunca encerram frase.
typedef SentenceSegment = ({String text, bool isComplete});

const Set<String> _abbreviations = {
  'sr',
  'sra',
  'dr',
  'dra',
  'prof',
  'profa',
  'pe',
  'av',
  'pág',
  'pag',
  'cap',
  'art',
  'fig',
  'vol',
  'ed',
  'ex',
  'p',
};

List<SentenceSegment> splitSentences(String text) {
  final segments = <SentenceSegment>[];
  var start = 0;
  var i = 0;
  while (i < text.length) {
    if (!_isTerminator(text[i])) {
      i++;
      continue;
    }
    var end = i;
    while (end < text.length && _isTerminator(text[end])) {
      end++;
    }
    var closeEnd = end;
    while (closeEnd < text.length && _isCloser(text[closeEnd])) {
      closeEnd++;
    }
    if (!_endsSentence(text, i, end, closeEnd)) {
      i = end;
      continue;
    }
    _addSegment(segments, text.substring(start, closeEnd), complete: true);
    start = closeEnd;
    i = closeEnd;
  }
  _addSegment(segments, text.substring(start), complete: false);
  return segments;
}

void _addSegment(
  List<SentenceSegment> segments,
  String raw, {
  required bool complete,
}) {
  final trimmed = raw.trim();
  if (trimmed.isNotEmpty) {
    segments.add((text: trimmed, isComplete: complete));
  }
}

bool _endsSentence(String text, int start, int end, int closeEnd) {
  final nextIndex = _nextMeaningful(text, closeEnd);
  if (nextIndex >= text.length) return true;
  final sequence = text.substring(start, end);
  if (sequence == '.') {
    if (_isDigitAt(text, start - 1) && _isDigitAt(text, end)) return false;
    final word = _wordBefore(text, start);
    if (word == 'etc') {
      return _isUppercaseLetter(text[nextIndex]);
    }
    if (_abbreviations.contains(word)) return false;
    if (_isInitial(text, start)) return false;
  }
  if (_isEllipsis(sequence)) {
    return _isUppercaseLetter(text[nextIndex]);
  }
  final glued = closeEnd < text.length && !_isSpace(text[closeEnd]);
  if (glued && !_isUppercaseLetter(text[nextIndex])) return false;
  return true;
}

bool _isEllipsis(String sequence) =>
    sequence.contains('…') ||
    (sequence.length >= 2 && sequence.split('').every((char) => char == '.'));

int _nextMeaningful(String text, int from) {
  var index = from;
  while (index < text.length &&
      (_isSpace(text[index]) || _isOpener(text[index]))) {
    index++;
  }
  return index;
}

String _wordBefore(String text, int dotIndex) {
  var start = dotIndex;
  while (start > 0 && _isLetter(text[start - 1])) {
    start--;
  }
  return text.substring(start, dotIndex).toLowerCase();
}

bool _isInitial(String text, int dotIndex) {
  if (dotIndex == 0 || !_isUppercaseLetter(text[dotIndex - 1])) return false;
  if (dotIndex == 1) return true;
  final before = text[dotIndex - 2];
  return _isSpace(before) || before == '.' || _isOpener(before);
}

bool _isTerminator(String char) => '.!?…'.contains(char);

const Set<String> _closers = {'"', '”', '’', "'", ')', ']', '}'};

bool _isCloser(String char) => _closers.contains(char);

bool _isOpener(String char) => '"“‘\'([{'.contains(char);

bool _isSpace(String char) => char.trim().isEmpty;

bool _isDigitAt(String text, int index) {
  if (index < 0 || index >= text.length) return false;
  final char = text[index];
  return char.compareTo('0') >= 0 && char.compareTo('9') <= 0;
}

final _letterPattern = RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿ]');

bool _isLetter(String char) => _letterPattern.hasMatch(char);

bool _isUppercaseLetter(String char) =>
    _isLetter(char) && char == char.toUpperCase() && char != char.toLowerCase();
