import 'sentence_split.dart';

const int summaryTargetWords = 18;
const int summaryMaxWords = 40;
const int summaryMaxSentences = 2;

/// Resumo por extração (D-07): prefixo de frases inteiras do
/// próprio trecho, sem reescrever e sem reticências acrescentadas.
/// Sem resumo pronto devolve `null` e a tela mostra só a pergunta
/// (fallback C-05) — nunca um resumo inventado ou truncado.
String? extractSummary(String blockContent) {
  final normalized = blockContent.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (normalized.isEmpty) return null;
  final segments = splitSentences(normalized);
  final taken = <String>[];
  var words = 0;
  for (final segment in segments) {
    if (!segment.isComplete || taken.length >= summaryMaxSentences) break;
    final segmentWords = _countWordsCapped(segment.text);
    if (words + segmentWords > summaryMaxWords) break;
    taken.add(segment.text);
    words += segmentWords;
    if (words >= summaryTargetWords) break;
  }
  if (taken.isEmpty || taken.length >= segments.length) return null;
  return taken.join(' ');
}

int _countWordsCapped(String text) {
  return RegExp(r'\S+').allMatches(text).take(summaryMaxWords + 1).length;
}
