import 'dart:math' as math;

/// Ritmo de leitura usado nas estimativas (~100 palavras por minuto).
const int estimatedWordsPerMinute = 100;

int _ceilMinutes(int words) {
  return (words + estimatedWordsPerMinute - 1) ~/ estimatedWordsPerMinute;
}

/// Minutos estimados para ler [words] palavras. Nunca devolve 0.
int estimateReadingMinutes(int words) {
  if (words <= 0) {
    return 1;
  }
  return _ceilMinutes(words);
}

/// Minutos restantes arredondados para cima; `null` quando o texto acabou.
///
/// Um texto por terminar tem sempre pelo menos 1 minuto restante.
int? remainingReadingMinutes({
  required int totalWords,
  required int wordsRead,
  required bool finished,
}) {
  if (finished) {
    return null;
  }
  final remaining = math.max(0, totalWords - wordsRead);
  return math.max(1, _ceilMinutes(remaining));
}
