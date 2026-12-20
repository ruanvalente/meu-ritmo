import 'dart:async';

import '../../comprehension/domain/comprehension_record.dart';
import '../../comprehension/domain/comprehension_repository.dart';
import '../../focus/domain/session_record.dart';
import '../../focus/domain/session_repository.dart';
import '../../library/domain/text_repository.dart';
import 'coalescing_saver.dart';

typedef _PositionSnapshot = ({int block, int word, int completed});
typedef _AnswerSnapshot = ({ComprehensionRecord record, SessionRecord session});

/// Coordena as escritas da sessão sem depender do estado da interface.
class SessionPersistence {
  SessionPersistence({
    required String textId,
    required TextRepository positionSaver,
    required SessionRepository sessionRepository,
    required ComprehensionRepository comprehensionRepository,
  }) : _positions = CoalescingSaver<_PositionSnapshot>(
         save: (snapshot) => positionSaver.saveReadingPosition(
           textId: textId,
           blockPosition: snapshot.block,
           wordPosition: snapshot.word,
           completedBlocks: snapshot.completed,
         ),
       ),
       _sessions = CoalescingSaver<SessionRecord>(
         save: sessionRepository.saveSession,
         keyOf: (record) => record.id,
       ),
       _answers = CoalescingSaver<_AnswerSnapshot>(
         save: (snapshot) => comprehensionRepository.saveAnswer(
           snapshot.record,
           session: snapshot.session,
         ),
         keyOf: (snapshot) =>
             (snapshot.record.sessionId, snapshot.record.blockOrder),
       );

  final CoalescingSaver<_PositionSnapshot> _positions;
  final CoalescingSaver<SessionRecord> _sessions;
  final CoalescingSaver<_AnswerSnapshot> _answers;
  Future<void>? _answerRetry;

  bool get lastPositionFailed => _positions.lastFailed;

  void schedulePosition(({int block, int word, int completed}) snapshot) {
    _positions.schedule(snapshot);
  }

  void scheduleCheckpoint(SessionRecord session) {
    _sessions.schedule(session);
  }

  void scheduleAnswer(
    ComprehensionRecord record, {
    required SessionRecord session,
  }) {
    _answers.schedule((record: record, session: session));
  }

  // Uma resposta com falha é retentada sem interromper a leitura.
  void retryFailedAnswers() {
    if (!_answers.lastFailed || _answerRetry != null) return;
    _answerRetry = _answers.flush().whenComplete(() {
      _answerRetry = null;
    });
    unawaited(_answerRetry!);
  }

  Future<void> flush() async {
    await Future.wait([_positions.flush(), _sessions.flush()]);
    final retry = _answerRetry;
    if (retry != null) await retry;
    await _answers.flush();
  }
}
