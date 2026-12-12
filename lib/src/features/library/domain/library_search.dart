const _diacritics = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
};

/// Marcas diacríticas combinantes dos blocos latinos (ex.: o til de
/// "a" + U+0303 em "João" decomposto). Marcas de outras escritas
/// (niqqud, sinais devanágaris) vivem em blocos próprios e ficam.
bool _isCombiningDiacritic(int rune) {
  return (rune >= 0x0300 && rune <= 0x036F) ||
      (rune >= 0x1AB0 && rune <= 0x1AFF) ||
      (rune >= 0x1DC0 && rune <= 0x1DFF) ||
      (rune >= 0xFE20 && rune <= 0xFE2F);
}

/// Normaliza para busca local: minúsculas, sem acentos, espaços únicos.
///
/// Acentos compostos caem pelo mapa [_diacritics]; acentos decompostos
/// (letra + marca combinante) caem removendo a marca, para título e
/// busca casarem nas duas formas. Só a forma de busca muda — o título
/// guardado e exibido não é alterado.
String normalizeForSearch(String value) {
  final buffer = StringBuffer();
  for (final rune in value.toLowerCase().runes) {
    if (_isCombiningDiacritic(rune)) continue;
    final char = String.fromCharCode(rune);
    buffer.write(_diacritics[char] ?? char);
  }
  return buffer.toString().trim().replaceAll(RegExp(r'\s+'), ' ');
}

/// Busca local por título (G-NI-03): substring insensível a maiúsculas
/// e acentos. Consulta vazia casa com tudo.
bool titleMatchesSearch(String title, String query) {
  final normalizedQuery = normalizeForSearch(query);
  if (normalizedQuery.isEmpty) {
    return true;
  }
  return normalizeForSearch(title).contains(normalizedQuery);
}
