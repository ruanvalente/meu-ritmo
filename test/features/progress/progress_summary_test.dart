import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_record.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_record.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/progress/domain/progress_summary.dart';

import '../../fakes/library_fixtures.dart';

SessionRecord _session({
  required DateTime startedLocal,
  int readSeconds = 600,
  String id = 'sessao',
  String textId = 'texto',
}) {
  return SessionRecord(
    id: id,
    textId: textId,
    startedAt: startedLocal.toUtc(),
    chosenDurationMinutes: 10,
    extensions: 0,
    readSeconds: readSeconds,
    stopBlock: 0,
    stopWord: 0,
    outcome: SessionOutcome.time,
  );
}

ComprehensionRecord _answer(ComprehensionAnswer answer, int block) {
  final at = DateTime.utc(2026, 12, 10, 12);
  return ComprehensionRecord(
    sessionId: 'sessao',
    textId: 'texto',
    blockOrder: block,
    answer: answer,
    presentedAt: at,
    updatedAt: at,
  );
}

ProgressSummary _summarize({
  List<SessionRecord> sessions = const [],
  List<ComprehensionRecord> answers = const [],
  DateTime? now,
}) {
  return summarizeProgress(
    sessions: sessions,
    answers: answers,
    library: librarySnapshot(),
    now: now ?? DateTime(2026, 12, 17, 12),
  );
}

void main() {
  group('janela móvel de 7 dias (RF-MR09-01/02/06)', () {
    test('hoje e há 6 dias entram; há 7 dias e futuro ficam fora', () {
      final summary = _summarize(
        sessions: [
          _session(
            id: 'hoje',
            startedLocal: DateTime(2026, 12, 17, 9),
            readSeconds: 600,
          ),
          _session(
            id: 'seis',
            startedLocal: DateTime(2026, 12, 11, 23, 59),
            readSeconds: 300,
          ),
          _session(
            id: 'sete',
            startedLocal: DateTime(2026, 12, 10, 23, 59),
            readSeconds: 900,
          ),
          _session(
            id: 'futuro',
            startedLocal: DateTime(2026, 12, 18, 9),
            readSeconds: 900,
          ),
        ],
      );

      expect(summary.weekReadSeconds, 900);
      expect(summary.days, hasLength(7));
      expect(summary.days.first.date, DateTime(2026, 12, 11));
      expect(summary.days.first.read, isTrue);
      expect(summary.days.last.date, DateTime(2026, 12, 17));
      expect(summary.days.last.isToday, isTrue);
      expect(summary.days.last.read, isTrue);
      expect(summary.figures.daysReadInWeek, 2);
    });

    test('segunda-feira não zera a semana', () {
      final summary = _summarize(
        now: DateTime(2026, 12, 21, 8),
        sessions: [
          _session(
            id: 'domingo',
            startedLocal: DateTime(2026, 12, 20, 20),
            readSeconds: 600,
          ),
          _session(
            id: 'terca-passada',
            startedLocal: DateTime(2026, 12, 15, 20),
            readSeconds: 600,
          ),
        ],
      );

      expect(summary.weekReadSeconds, 1200);
      expect(weekMinutesLabel(summary.weekReadSeconds), '20 min');
    });

    test('sessão que cruza a meia-noite conta no dia em que começou', () {
      final summary = _summarize(
        sessions: [
          _session(
            startedLocal: DateTime(2026, 12, 16, 23, 50),
            readSeconds: 1200,
          ),
        ],
      );

      final yesterday = summary.days[5];
      expect(yesterday.date, DateTime(2026, 12, 16));
      expect(yesterday.read, isTrue);
      expect(summary.days.last.read, isFalse);
      expect(summary.weekReadSeconds, 1200);
    });

    test('dia sem leitura no meio é vazio neutro e nada zera', () {
      final summary = _summarize(
        sessions: [
          _session(id: 'a', startedLocal: DateTime(2026, 12, 15, 9)),
          _session(id: 'b', startedLocal: DateTime(2026, 12, 17, 9)),
        ],
      );

      expect(summary.days.map((day) => day.read), [
        false,
        false,
        false,
        false,
        true,
        false,
        true,
      ]);
      expect(summary.weekReadSeconds, 1200);
    });

    test('sessão com 0 segundos não marca o dia como lido', () {
      final summary = _summarize(
        sessions: [
          _session(startedLocal: DateTime(2026, 12, 17, 9), readSeconds: 0),
        ],
      );

      expect(summary.hasSessions, isTrue);
      expect(summary.days.last.read, isFalse);
      expect(weekMinutesLabel(summary.weekReadSeconds), '0 min');
    });
  });

  group('minutos por piso, nunca para cima (RF-MR09-02)', () {
    test('59 s é "menos de 1 min", nunca "0 min"', () {
      expect(weekMinutesLabel(59), 'menos de 1 min');
      expect(weekMinutesSemanticLabel(59), 'menos de 1 minuto lido');
    });

    test('60 s é 1 min; 119 s continua 1 min', () {
      expect(weekMinutesLabel(60), '1 min');
      expect(weekMinutesLabel(119), '1 min');
      expect(weekMinutesSemanticLabel(119), '1 minuto lido');
    });

    test('soma das sessões da janela, com milhar pt-BR', () {
      expect(weekMinutesLabel(42 * 60 + 30), '42 min');
      expect(weekMinutesLabel(1200 * 60), '1.200 min');
      expect(weekMinutesSemanticLabel(0), 'nenhum minuto lido');
    });
  });

  group('textos terminados e em andamento (RF-MR09-03/04)', () {
    test('terminado conta uma vez, desde sempre, sem duplicar', () {
      final finished = libraryText(
        id: 'fim',
        totalTrechos: 4,
        trechosConcluidos: 4,
      );
      final summary = summarizeProgress(
        sessions: [
          _session(
            id: 'releitura',
            textId: 'fim',
            startedLocal: DateTime(2026, 12, 17, 9),
          ),
        ],
        answers: const [],
        library: librarySnapshot(myTexts: [finished], readyTexts: [finished]),
        now: DateTime(2026, 12, 17, 12),
      );

      expect(summary.finishedTexts, 1);
      expect(summary.inProgress, isEmpty);
    });

    test('em andamento por recência; aberto/não começado/terminado fora', () {
      final older = libraryText(
        id: 'velho',
        origem: TextOrigin.pasted,
        totalTrechos: 40,
        trechosConcluidos: 30,
        lastReadAt: DateTime.utc(2026, 12, 14),
      );
      final newer = libraryText(
        id: 'novo',
        origem: TextOrigin.pasted,
        totalTrechos: 40,
        trechosConcluidos: 2,
        lastReadAt: DateTime.utc(2026, 12, 17),
      );
      final noRecord = libraryText(
        id: 'sem-registro',
        origem: TextOrigin.pasted,
        totalTrechos: 40,
        trechosConcluidos: 10,
      );
      final opened = libraryText(id: 'aberto', aberto: true);
      final notStarted = libraryText(id: 'parado');
      final finished = libraryText(
        id: 'fim',
        totalTrechos: 4,
        trechosConcluidos: 4,
      );
      final summary = summarizeProgress(
        sessions: const [],
        answers: const [],
        library: librarySnapshot(
          myTexts: [older, noRecord, newer, opened, notStarted, finished],
        ),
        now: DateTime(2026, 12, 17, 12),
      );

      expect(summary.inProgress.map((text) => text.id), [
        'novo',
        'velho',
        'sem-registro',
      ]);
      expect(summary.hasSessions, isFalse);
    });
  });

  group('compreensão desde sempre (RF-MR09-05)', () {
    test('quatro categorias; pulada fora da contagem', () {
      final summary = _summarize(
        answers: [
          _answer(ComprehensionAnswer.understood, 0),
          _answer(ComprehensionAnswer.understood, 1),
          _answer(ComprehensionAnswer.partlyUnderstood, 2),
          _answer(ComprehensionAnswer.notUnderstood, 3),
          _answer(ComprehensionAnswer.unanswered, 4),
          _answer(ComprehensionAnswer.skipped, 5),
        ],
      );

      expect(summary.comprehension.understood, 2);
      expect(summary.comprehension.partlyUnderstood, 1);
      expect(summary.comprehension.notUnderstood, 1);
      expect(summary.comprehension.unanswered, 1);
      expect(summary.hasComprehension, isTrue);
    });

    test('só pulada não vira placar zerado', () {
      final summary = _summarize(
        answers: [_answer(ComprehensionAnswer.skipped, 0)],
      );

      expect(summary.hasComprehension, isFalse);
    });
  });
}
