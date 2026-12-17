import '../../library/domain/reading_progress_format.dart';
import 'progress_summary.dart';

/// Texto simples do relatório partilhável (RF-MR09-09), gerado na
/// hora e só por toque explícito. Recebe apenas [ReportFigures]:
/// nome, títulos, trechos por texto e conteúdo importado não
/// entram por construção.
String buildReportText(ReportFigures figures) {
  final lines = [
    'Meu Ritmo — relatório simples',
    'Esta semana: ${weekMinutesLabel(figures.weekReadSeconds)} de leitura.',
    'Textos terminados: ${formatPtBrNumber(figures.finishedTexts)}.',
    'Dias com leitura nesta semana: ${figures.daysReadInWeek} de 7.',
    if (figures.hasComprehension) ...[
      'Como foi a compreensão:',
      'Entendi: ${formatPtBrNumber(figures.comprehension.understood)}',
      'Mais ou menos: '
          '${formatPtBrNumber(figures.comprehension.partlyUnderstood)}',
      'Não entendi: ${formatPtBrNumber(figures.comprehension.notUnderstood)}',
      'Sem resposta: ${formatPtBrNumber(figures.comprehension.unanswered)}',
    ],
  ];
  return lines.join('\n');
}
