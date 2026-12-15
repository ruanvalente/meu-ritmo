import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_record.dart';

ComprehensionRecord _record(
  ComprehensionAnswer answer, {
  int blockOrder = 0,
  DateTime? presentedAt,
}) {
  final presented = presentedAt ?? DateTime.utc(2026, 12, 15, 10);
  return ComprehensionRecord(
    sessionId: 'sessao-1',
    textId: 'texto',
    blockOrder: blockOrder,
    answer: answer,
    presentedAt: presented,
    updatedAt: presented,
  );
}

void main() {
  group('ComprehensionRecord (MR-08)', () {
    test('validação: ids, ordem e instantes', () {
      expect(
        () => ComprehensionRecord(
          sessionId: '',
          textId: 'texto',
          blockOrder: 0,
          answer: ComprehensionAnswer.unanswered,
          presentedAt: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
        ),
        throwsArgumentError,
      );
      expect(
        () => _record(ComprehensionAnswer.skipped, blockOrder: -1),
        throwsArgumentError,
      );
      expect(
        () => ComprehensionRecord(
          sessionId: 'sessao-1',
          textId: 'texto',
          blockOrder: 0,
          answer: ComprehensionAnswer.understood,
          presentedAt: DateTime.utc(2026, 12, 15, 11),
          updatedAt: DateTime.utc(2026, 12, 15, 10),
        ),
        throwsArgumentError,
      );
    });

    test('resolver mantém apresentação e trava relógio que volta', () {
      final record = _record(ComprehensionAnswer.unanswered);
      final resolved = record.resolved(
        ComprehensionAnswer.notUnderstood,
        DateTime.utc(2026, 12, 15, 9),
      );
      expect(resolved.answer, ComprehensionAnswer.notUnderstood);
      expect(resolved.presentedAt, record.presentedAt);
      expect(resolved.updatedAt, record.presentedAt);
    });

    test('contagem honesta: pulada fora, nunca apresentado ausente', () {
      final records = [
        _record(ComprehensionAnswer.understood, blockOrder: 0),
        _record(ComprehensionAnswer.understood, blockOrder: 1),
        _record(ComprehensionAnswer.partlyUnderstood, blockOrder: 2),
        _record(ComprehensionAnswer.notUnderstood, blockOrder: 3),
        _record(ComprehensionAnswer.skipped, blockOrder: 4),
        _record(ComprehensionAnswer.skipped, blockOrder: 5),
        _record(ComprehensionAnswer.unanswered, blockOrder: 6),
      ];
      final counts = countComprehensionAnswers(records);
      expect(counts.understood, 2);
      expect(counts.partlyUnderstood, 1);
      expect(counts.notUnderstood, 1);
      expect(counts.unanswered, 1);
    });

    test('período pelo instante separa semanas diferentes', () {
      final thisWeek = _record(
        ComprehensionAnswer.understood,
        presentedAt: DateTime.utc(2026, 12, 15),
      );
      final lastWeek = _record(
        ComprehensionAnswer.understood,
        blockOrder: 1,
        presentedAt: DateTime.utc(2026, 12, 7),
      );
      final filtered = [thisWeek, lastWeek].where(
        (record) => !record.presentedAt.isBefore(DateTime.utc(2026, 12, 14)),
      );
      expect(countComprehensionAnswers(filtered).understood, 1);
    });
  });
}
