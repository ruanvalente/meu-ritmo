import 'dart:async';

import 'package:meu_ritmo/src/features/focus/domain/session_record.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_repository.dart';

/// Registro de sessões dublê: guarda cada escrita (checkpoint e
/// fechamento) e o estado final por id, como o upsert real.
class FakeSessionRepository implements SessionRepository {
  FakeSessionRepository({this.failuresRemaining = 0});

  int failuresRemaining;

  /// Quando posto, a próxima escrita só conclui quando o teste
  /// liberar (disco travado na saída).
  Completer<void>? saveGate;

  final List<SessionRecord> saves = [];
  final Map<String, SessionRecord> _byId = {};

  List<SessionRecord> get records => _byId.values.toList();

  void clear() {
    saves.clear();
    _byId.clear();
  }

  SessionRecord? get lastRecord => saves.isEmpty ? null : saves.last;

  @override
  Future<void> saveSession(SessionRecord record) async {
    final gate = saveGate;
    if (gate != null) {
      saveGate = null;
      await gate.future;
    }
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw Exception('falha simulada ao registrar a sessão');
    }
    saves.add(record);
    _byId[record.id] = record;
  }

  @override
  Future<List<SessionRecord>> loadSessions() async {
    final all = records..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return all;
  }
}
