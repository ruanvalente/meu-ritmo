/// Palavra de um trecho com seu intervalo `[start, end)` em unidades
/// UTF-16 — os mesmos índices de `String` no Dart, no Android e no
/// `NSRange` do iOS, sem conversão de encoding.
class WordToken {
  const WordToken({
    required this.start,
    required this.end,
    required this.index,
  });

  final int start;
  final int end;
  final int index;

  @override
  bool operator ==(Object other) {
    return other is WordToken &&
        other.start == start &&
        other.end == end &&
        other.index == index;
  }

  @override
  int get hashCode => Object.hash(start, end, index);

  @override
  String toString() => 'WordToken($index, $start, $end)';
}

final RegExp _wordCharacter = RegExp(r'[\p{L}\p{N}]', unicode: true);
const String _internalJoiners = "-'’";
const String _numberSeparators = '.,';
const String _trailingPunctuation = '.,;:!?…)]»”’\'"';

bool _isWordCharacter(String text, int index) {
  final codeUnit = text.codeUnitAt(index);
  if (codeUnit < 128) {
    return (codeUnit >= 0x30 && codeUnit <= 0x39) ||
        (codeUnit >= 0x41 && codeUnit <= 0x5A) ||
        (codeUnit >= 0x61 && codeUnit <= 0x7A);
  }
  return _wordCharacter.hasMatch(text[index]);
}

bool _isDigit(String text, int index) {
  final codeUnit = text.codeUnitAt(index);
  return codeUnit >= 0x30 && codeUnit <= 0x39;
}

/// Divide [text] em palavras para o destaque e para a posição salva.
///
/// Hífen/apóstrofo internos ("bem-estar", "d'água") e separadores de
/// número ("1.000,50") não quebram a palavra; a pontuação colada ao
/// fim acompanha a palavra destacada. Símbolos e emoji não são
/// palavra, mas continuam no texto desenhado.
List<WordToken> tokenizeWords(String text) {
  final tokens = <WordToken>[];
  var index = 0;
  while (index < text.length) {
    if (!_isWordCharacter(text, index)) {
      index++;
      continue;
    }
    final start = index;
    index++;
    while (index < text.length) {
      if (_isWordCharacter(text, index)) {
        index++;
        continue;
      }
      final joiner = text[index];
      final nextIsWord =
          index + 1 < text.length && _isWordCharacter(text, index + 1);
      final internalJoiner = _internalJoiners.contains(joiner) && nextIsWord;
      final numberSeparator =
          _numberSeparators.contains(joiner) &&
          _isDigit(text, index - 1) &&
          index + 1 < text.length &&
          _isDigit(text, index + 1);
      if (!internalJoiner && !numberSeparator) break;
      index++;
    }
    var end = index;
    while (end < text.length && _trailingPunctuation.contains(text[end])) {
      end++;
    }
    tokens.add(WordToken(start: start, end: end, index: tokens.length));
    index = end;
  }
  return tokens;
}

/// Índice da palavra cujo intervalo contém [offset], ou `null` quando
/// o offset não cai em palavra alguma (fronteira não confiável).
int? tokenIndexAtOffset(List<WordToken> tokens, int offset) {
  var low = 0;
  var high = tokens.length - 1;
  while (low <= high) {
    final middle = (low + high) ~/ 2;
    final token = tokens[middle];
    if (offset < token.start) {
      high = middle - 1;
    } else if (offset >= token.end) {
      low = middle + 1;
    } else {
      return token.index;
    }
  }
  return null;
}
