/// Saudação da Home: período do dia pelo relógio local e nome opcional
/// informado no Onboarding (D-06, exceção estreita aprovada em 2026-12-12).
library;

/// Limite do nome/apelido em caracteres percebidos (grafemas).
const int greetingNameMaxGraphemes = 30;

enum DayPeriod { morning, afternoon, evening }

/// Bom dia 05:00–11:59, Boa tarde 12:00–17:59, Boa noite 18:00–04:59.
/// Função pura da hora local; madrugada é "Boa noite", sem comentário.
DayPeriod dayPeriodForHour(int hour) {
  if (hour >= 5 && hour < 12) return DayPeriod.morning;
  if (hour >= 12 && hour < 18) return DayPeriod.afternoon;
  return DayPeriod.evening;
}

String dayPeriodGreeting(DayPeriod period) => switch (period) {
  DayPeriod.morning => 'Bom dia',
  DayPeriod.afternoon => 'Boa tarde',
  DayPeriod.evening => 'Boa noite',
};

/// Controles C0/C1 e quebras colados: viram espaço, para não juntar
/// duas palavras numa só ("Maria\nClara" → "Maria Clara").
final RegExp _whitespaceControls = RegExp(
  r'[\u0000-\u001F\u007F-\u009F\u2028\u2029]+',
);

/// Invisíveis sem largura visível: zero-width space/joiner, BOM e
/// controles bidirecionais. O ZWJ (U+200D) fica, porque compõe emoji;
/// o ZWNJ (U+200C) também, porque é letra em escritas como o persa.
final RegExp _invisibleControls = RegExp(
  r'[\u061C\u200B\u200E\u200F\u202A-\u202E\u2060\u2066-\u2069\uFEFF]',
);

/// Quebra de linha e controles de espaçamento colados viram um espaço
/// só ("Maria\nClara" → "Maria Clara", nunca "MariaClara"); controles
/// invisíveis somem. É a mesma regra no campo e ao guardar/ler.
String sanitizeGreetingNameInput(String raw) =>
    raw.replaceAll(_whitespaceControls, ' ').replaceAll(_invisibleControls, '');

/// Normaliza o nome como a pessoa escreveu: apara as pontas e colapsa
/// espaços repetidos (incluindo tab/quebra colados) num espaço só.
/// Acentos, hífen, apóstrofo e capitalização ficam como digitados.
/// Vazio após normalizar = sem nome (`null`).
String? normalizeGreetingName(String raw) {
  final normalized = sanitizeGreetingNameInput(raw)
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (normalized.isEmpty) return null;
  final truncated = truncateToGraphemes(
    normalized,
    greetingNameMaxGraphemes,
  ).trimRight();
  return truncated.isEmpty ? null : truncated;
}

final RegExp _combiningMark = RegExp(r'[\p{Mn}\p{Me}\p{Mc}]', unicode: true);

bool _joinsPrevious(int rune, int previousRune, int regionalRun) {
  if (rune == 0x200D || previousRune == 0x200D) return true;
  if (rune >= 0xFE00 && rune <= 0xFE0F) return true;
  if (rune >= 0xE0100 && rune <= 0xE01EF) return true;
  if (rune >= 0x1F3FB && rune <= 0x1F3FF) return true;
  if (rune >= 0x1F1E6 && rune <= 0x1F1FF) return regionalRun.isOdd;
  return _combiningMark.hasMatch(String.fromCharCode(rune));
}

/// Grafemas (caracteres percebidos) de [text], sem biblioteca externa:
/// marcas combinantes, seletores de variação, tons de pele, sequências
/// com ZWJ e pares de indicadores regionais contam como um só.
List<String> graphemeClusters(String text) {
  final clusters = <String>[];
  var current = StringBuffer();
  var previousRune = -1;
  var regionalRun = 0;
  for (final rune in text.runes) {
    final isRegional = rune >= 0x1F1E6 && rune <= 0x1F1FF;
    if (current.isNotEmpty &&
        !_joinsPrevious(rune, previousRune, regionalRun)) {
      clusters.add(current.toString());
      current = StringBuffer();
    }
    current.writeCharCode(rune);
    regionalRun = isRegional ? regionalRun + 1 : 0;
    previousRune = rune;
  }
  if (current.isNotEmpty) clusters.add(current.toString());
  return clusters;
}

int graphemeCount(String text) => graphemeClusters(text).length;

String truncateToGraphemes(String text, int maxGraphemes) {
  final clusters = graphemeClusters(text);
  if (clusters.length <= maxGraphemes) return text;
  return clusters.take(maxGraphemes).join();
}
