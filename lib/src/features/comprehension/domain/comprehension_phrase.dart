import 'comprehension_presentation.dart';

/// Frase única do cabeçalho semântico da Compreensão (UX-MR08-08):
/// título, rótulo, resumo quando houver e pergunta, ditos uma vez.
/// Nenhuma frase é montada dentro do widget.
String comprehensionSemanticHeader(ComprehensionPresentation presentation) {
  final summary = presentation.summary;
  final label = summary == null
      ? 'Você acabou de ler.'
      : 'Você acabou de ler: ${_withTerminalPunctuation(summary)}';
  return ['Compreensão.', label, ?presentation.question].join(' ');
}

String _withTerminalPunctuation(String summary) {
  const terminal = {'.', '!', '?', '…', '"', '”', '’', "'", ')', ']', '}'};
  return terminal.contains(summary[summary.length - 1]) ? summary : '$summary.';
}
