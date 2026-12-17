import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/progress/domain/progress_summary.dart';
import 'package:meu_ritmo/src/features/progress/domain/report_text.dart';

void main() {
  test('texto exato do relatório simples (RF-MR09-09)', () {
    const figures = ReportFigures(
      weekReadSeconds: 42 * 60 + 30,
      finishedTexts: 3,
      daysReadInWeek: 4,
      comprehension: (
        understood: 5,
        partlyUnderstood: 2,
        notUnderstood: 1,
        unanswered: 1,
      ),
    );

    expect(
      buildReportText(figures),
      'Meu Ritmo — relatório simples\n'
      'Esta semana: 42 min de leitura.\n'
      'Textos terminados: 3.\n'
      'Dias com leitura nesta semana: 4 de 7.\n'
      'Como foi a compreensão:\n'
      'Entendi: 5\n'
      'Mais ou menos: 2\n'
      'Não entendi: 1\n'
      'Sem resposta: 1',
    );
  });

  test('menos de 1 min e sem compreensão: seção some, sem placar', () {
    const figures = ReportFigures(
      weekReadSeconds: 45,
      finishedTexts: 0,
      daysReadInWeek: 1,
      comprehension: (
        understood: 0,
        partlyUnderstood: 0,
        notUnderstood: 0,
        unanswered: 0,
      ),
    );

    final text = buildReportText(figures);
    expect(
      text,
      'Meu Ritmo — relatório simples\n'
      'Esta semana: menos de 1 min de leitura.\n'
      'Textos terminados: 0.\n'
      'Dias com leitura nesta semana: 1 de 7.',
    );
    expect(text, isNot(contains('compreensão')));
  });
}
