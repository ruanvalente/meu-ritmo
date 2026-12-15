import 'extract_summary.dart';

const String comprehensionQuestion = 'O que você achou deste trecho?';

/// O que a Compreensão mostra de um trecho concluído. A pergunta é
/// a fixa de autoavaliação; anulável só para o estado defensivo
/// "sem pergunta pronta" de DESIGN.md §4.6 ser testável.
class ComprehensionPresentation {
  const ComprehensionPresentation({
    required this.summary,
    required this.question,
    required this.blockOrder,
  });

  factory ComprehensionPresentation.forBlock({
    required String content,
    required int blockOrder,
  }) {
    return ComprehensionPresentation(
      summary: extractSummary(content),
      question: comprehensionQuestion,
      blockOrder: blockOrder,
    );
  }

  final String? summary;
  final String? question;
  final int blockOrder;

  bool get isEmpty => summary == null && question == null;
}
