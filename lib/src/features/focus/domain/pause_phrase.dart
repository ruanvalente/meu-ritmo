import '../../library/domain/reading_progress.dart';
import '../../library/domain/reading_progress_format.dart';

/// Frases da tela Pausa (UX-MR07, seção 4): função pura, nenhuma
/// frase é montada dentro do widget. Omissão é `null` — nunca
/// "0 trechos", nunca "0 de Y", nunca "faltam/restam".
typedef PausePhrases = ({
  String? sessionPhrase,
  String? textPhrase,
  String semanticHeader,
});

const String pauseTitle = 'Respire. Você já leu bastante.';
const String pauseSuggestion =
    'Pausa sugerida de 1 minuto, sem obrigatoriedade.';

PausePhrases pausePhrases({
  required int completedInSession,
  required ReadingProgress progress,
}) {
  final sessionPhrase = completedInSession <= 0
      ? null
      : 'Você leu ${formatPtBrNumber(completedInSession)} '
            '${completedInSession == 1 ? 'trecho' : 'trechos'} nesta sessão';
  final textPhrase = switch (progress.state) {
    ReadingProgressState.inProgress => 'No texto: ${progressPhrase(progress)}',
    ReadingProgressState.finished => progressPhrase(progress),
    _ => null,
  };
  final semanticText = switch (progress.state) {
    ReadingProgressState.inProgress =>
      'No texto: ${progressSemanticPhrase(progress)}',
    ReadingProgressState.finished => progressSemanticPhrase(progress),
    _ => null,
  };
  final header = [
    pauseTitle,
    if (sessionPhrase != null) '$sessionPhrase.',
    ?semanticText,
    'Pausa sugerida de 1 minuto, sem obrigatoriedade.',
  ].join(' ');
  return (
    sessionPhrase: sessionPhrase,
    textPhrase: textPhrase,
    semanticHeader: header,
  );
}
