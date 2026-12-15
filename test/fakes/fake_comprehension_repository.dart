import 'dart:async';

import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_record.dart';
import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_repository.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_record.dart';

/// Registro de respostas dublê: guarda cada escrita e o estado
/// final por identidade (sessão, trecho), com a mesma monotonia
/// da escrita real — primeiro estado resolvido vence e
/// `sem_resposta` atrasado nunca sobrescreve resposta.
class FakeComprehensionRepository implements ComprehensionRepository {
  FakeComprehensionRepository({this.failuresRemaining = 0});

  int failuresRemaining;

  /// Quando posto, a próxima escrita só conclui quando o teste
  /// liberar (disco travado na saída).
  Completer<void>? saveGate;

  final List<ComprehensionRecord> saves = [];
  final Map<(String, int), ComprehensionRecord> _byIdentity = {};

  List<ComprehensionRecord> get records => _byIdentity.values.toList();

  ComprehensionRecord? recordFor(String sessionId, int blockOrder) =>
      _byIdentity[(sessionId, blockOrder)];

  @override
  Future<void> saveAnswer(
    ComprehensionRecord record, {
    required SessionRecord session,
  }) async {
    final gate = saveGate;
    if (gate != null) {
      saveGate = null;
      await gate.future;
    }
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw Exception('falha simulada ao registrar a resposta');
    }
    saves.add(record);
    final key = (record.sessionId, record.blockOrder);
    final existing = _byIdentity[key];
    if (existing == null ||
        existing.answer == ComprehensionAnswer.unanswered &&
            record.answer != ComprehensionAnswer.unanswered) {
      _byIdentity[key] = record;
    }
  }

  @override
  Future<List<ComprehensionRecord>> loadAnswers() async {
    final all = records
      ..sort((a, b) {
        final byPresented = a.presentedAt.compareTo(b.presentedAt);
        if (byPresented != 0) return byPresented;
        final bySession = a.sessionId.compareTo(b.sessionId);
        if (bySession != 0) return bySession;
        return a.blockOrder.compareTo(b.blockOrder);
      });
    return all;
  }
}
