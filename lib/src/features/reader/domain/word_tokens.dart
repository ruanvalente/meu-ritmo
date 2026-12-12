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
final RegExp _combiningMark = RegExp(r'\p{M}', unicode: true);
const String _internalJoiners = "-'’";
const String _numberSeparators = '.,';
const String _trailingPunctuation = '.,;:!?…)]»”’\'"';

/// Um caractere Unicode (code point) e onde ele começa no texto em
/// unidades UTF-16. Letras fora do BMP ocupam 2 unidades e mesmo
/// assim são uma palavra só.
class _Character {
  const _Character(this.rune, this.start);

  final int rune;
  final int start;

  int get end => start + (rune > 0xFFFF ? 2 : 1);
  String get text => String.fromCharCode(rune);
}

List<_Character> _charactersOf(String text) {
  final characters = <_Character>[];
  var start = 0;
  for (final rune in text.runes) {
    final character = _Character(rune, start);
    characters.add(character);
    start = character.end;
  }
  return characters;
}

bool _isWordCharacter(_Character character) {
  final rune = character.rune;
  if (rune < 128) {
    return (rune >= 0x30 && rune <= 0x39) ||
        (rune >= 0x41 && rune <= 0x5A) ||
        (rune >= 0x61 && rune <= 0x7A);
  }
  return _wordCharacter.hasMatch(character.text);
}

/// Acento decomposto (ex.: "cafe" + U+0301) pertence à palavra que o
/// precede; sozinho, não começa palavra.
bool _isCombiningMark(_Character character) {
  return character.rune >= 128 && _combiningMark.hasMatch(character.text);
}

bool _isDigit(_Character character) {
  return character.rune >= 0x30 && character.rune <= 0x39;
}

/// Divide [text] em palavras para o destaque e para a posição salva.
///
/// Hífen/apóstrofo internos ("bem-estar", "d'água") e separadores de
/// número ("1.000,50") não quebram a palavra; a pontuação colada ao
/// fim acompanha a palavra destacada. Símbolos e emoji não são
/// palavra, mas continuam no texto desenhado.
List<WordToken> tokenizeWords(String text) {
  final characters = _charactersOf(text);
  final tokens = <WordToken>[];
  var index = 0;
  while (index < characters.length) {
    if (!_isWordCharacter(characters[index])) {
      index++;
      continue;
    }
    final start = characters[index].start;
    index++;
    while (index < characters.length) {
      final character = characters[index];
      if (_isWordCharacter(character) || _isCombiningMark(character)) {
        index++;
        continue;
      }
      final nextIsWord =
          index + 1 < characters.length &&
          _isWordCharacter(characters[index + 1]);
      final internalJoiner =
          _internalJoiners.contains(character.text) && nextIsWord;
      final numberSeparator =
          _numberSeparators.contains(character.text) &&
          _isDigit(characters[index - 1]) &&
          index + 1 < characters.length &&
          _isDigit(characters[index + 1]);
      if (!internalJoiner && !numberSeparator) break;
      index++;
    }
    var end = characters[index - 1].end;
    while (index < characters.length &&
        _trailingPunctuation.contains(characters[index].text)) {
      end = characters[index].end;
      index++;
    }
    tokens.add(WordToken(start: start, end: end, index: tokens.length));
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
