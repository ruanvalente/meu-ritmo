import 'dart:math' as math;

import '../../../core/text/word_count.dart';
import '../../comprehension/domain/comprehension_record.dart';
import '../../comprehension/domain/comprehension_repository.dart';
import '../../focus/domain/session_record.dart';
import '../../focus/domain/session_repository.dart';
import '../../import/domain/import_draft.dart';
import '../../import/domain/import_repository.dart';
import '../../progress/domain/library_backup.dart';
import '../../progress/domain/progress_data_eraser.dart';
import '../../reader/domain/reading_text.dart';
import '../../reader/domain/reading_text_repository.dart';
import '../domain/library_snapshot.dart';
import '../domain/library_text.dart';
import '../domain/reading_progress.dart';
import '../domain/text_origin.dart';
import '../domain/text_repository.dart';
import 'ready_texts_source.dart';

/// Biblioteca em memória com as mesmas interfaces e contratos do
/// repositório sqflite (marca d'água, upsert de sessão, resposta
/// idempotente, apagar reseta os prontos, mescla de biblioteca).
/// Foi a biblioteca efêmera da fundação web (#65); desde a #70 a
/// web persiste no navegador via sqflite e este arquivo fica como
/// contrato executável e reserva de plataforma desconhecida.
class MemoryTextRepository
    implements
        TextRepository,
        ImportRepository,
        ReadingTextRepository,
        SessionRepository,
        ComprehensionRepository,
        ProgressDataEraser,
        LibraryBackupStore {
  MemoryTextRepository({
    required this.readyTextsSource,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ReadyTextsSource readyTextsSource;
  final DateTime Function() _clock;

  final Map<String, _MemoryText> _texts = {};
  final Map<String, SessionRecord> _sessions = {};
  final Map<(String, int), ComprehensionRecord> _answers = {};
  Future<void>? _seeding;
  var _sequence = 0;
  var _importCounter = 0;

  DateTime _now() => _clock().toUtc();

  Future<void> _ensureSeeded() {
    return _seeding ??= _seed().onError((error, stackTrace) {
      _seeding = null;
      Error.throwWithStackTrace(error!, stackTrace);
    });
  }

  Future<void> _seed() async {
    final readyTexts = await readyTextsSource.load();
    final now = _now();
    for (var index = 0; index < readyTexts.length; index++) {
      final text = readyTexts[index];
      _insert(
        id: text.id,
        title: text.titulo,
        origin: TextOrigin.ready,
        blocks: text.blocos,
        words: text.palavras,
        createdAt: now.subtract(
          Duration(seconds: readyTexts.length - 1 - index),
        ),
      );
    }
  }

  void _insert({
    required String id,
    required String title,
    required TextOrigin origin,
    required List<String> blocks,
    required int words,
    required DateTime createdAt,
  }) {
    _texts[id] = _MemoryText(
      id: id,
      title: title,
      origin: origin,
      blocks: List.of(blocks),
      words: words,
      createdAt: createdAt,
      sequence: _sequence++,
    );
  }

  @override
  Future<List<ImportDraft>> loadReadyTexts() async {
    await _ensureSeeded();
    return [
      for (final text in _readyTexts())
        ImportDraft(
          origin: TextOrigin.ready,
          readyId: text.id,
          title: text.title,
          body: text.blocks.join('\n'),
        ),
    ];
  }

  List<_MemoryText> _readyTexts() {
    final ready = [
      for (final text in _texts.values)
        if (text.origin == TextOrigin.ready) text,
    ];
    ready.sort((a, b) {
      final byCreated = a.createdAt.compareTo(b.createdAt);
      if (byCreated != 0) return byCreated;
      final bySequence = a.sequence.compareTo(b.sequence);
      return bySequence != 0 ? bySequence : a.id.compareTo(b.id);
    });
    return ready;
  }

  @override
  Future<ImportedText> saveImport(ImportDraft draft, String title) async {
    await _ensureSeeded();
    if (draft.origin == TextOrigin.ready) {
      final id = draft.readyId;
      if (id == null) throw StateError('Texto pronto sem ID.');
      final text = _texts[id];
      if (text == null || text.origin != TextOrigin.ready) {
        throw const FormatException('Texto pronto indisponível.');
      }
      if (text.title != title) {
        text.title = title;
        text.titleUpdatedAtMs = math.max(
          _now().millisecondsSinceEpoch,
          (text.titleUpdatedAtMs ?? 0) + 1,
        );
      }
      return (id: id, title: title);
    }
    final now = _now();
    final id = 'import-${now.millisecondsSinceEpoch}-${_importCounter++}';
    _insert(
      id: id,
      title: title,
      origin: draft.origin,
      blocks: draft.toBlocks(),
      words: draft.wordCount,
      createdAt: now,
    );
    return (id: id, title: title);
  }

  @override
  Future<LibrarySnapshot> loadLibrary() async {
    await _ensureSeeded();
    final myTexts = [
      for (final text in _texts.values)
        if (text.origin != TextOrigin.ready) text,
    ]..sort(_newestFirst);
    final continueCandidates =
        [
          for (final text in _texts.values)
            if (text.lastReadAt != null && text.watermark < text.blocks.length)
              text,
        ]..sort((a, b) {
          final byLastRead = b.lastReadAt!.compareTo(a.lastReadAt!);
          return byLastRead != 0 ? byLastRead : _newestFirst(a, b);
        });
    return LibrarySnapshot(
      myTexts: [for (final text in myTexts) _toLibraryText(text)],
      readyTexts: [for (final text in _readyTexts()) _toLibraryText(text)],
      continueText: continueCandidates.isEmpty
          ? null
          : _toLibraryText(continueCandidates.first),
    );
  }

  int _newestFirst(_MemoryText a, _MemoryText b) {
    final byCreated = b.createdAt.compareTo(a.createdAt);
    if (byCreated != 0) return byCreated;
    final bySequence = b.sequence.compareTo(a.sequence);
    return bySequence != 0 ? bySequence : b.id.compareTo(a.id);
  }

  LibraryText _toLibraryText(_MemoryText text) {
    final totalBlocks = text.blocks.length;
    final wordsBeforeBlock = _wordsInBlocks(
      text,
      (order) => order < text.blockPosition,
    );
    final wordsUntilBlock = _wordsInBlocks(
      text,
      (order) => order <= text.blockPosition,
    );
    final progress = ReadingProgress.from(
      total: totalBlocks,
      completedWatermark: text.watermark,
      blockPosition: text.blockPosition,
      opened:
          text.lastReadAt != null ||
          text.blockPosition > 0 ||
          text.watermark > 0,
    );
    final wordsRead = readingWordsRead(
      wordsBeforeBlock: wordsBeforeBlock,
      wordsInCurrentBlock: wordsUntilBlock - wordsBeforeBlock,
      wordPosition: text.wordPosition,
      totalWords: text.words,
      finished: progress.isFinished,
    );
    return LibraryText(
      id: text.id,
      titulo: text.title,
      origem: text.origin,
      progress: progress,
      minutosRestantes: remainingMinutesFrom(
        totalWords: text.words,
        wordsRead: wordsRead,
        finished: progress.isFinished,
      ),
      minutosTotais: totalMinutesFrom(totalWords: text.words),
      lastReadAt: text.lastReadAt,
    );
  }

  int _wordsInBlocks(_MemoryText text, bool Function(int order) include) {
    var total = 0;
    for (var order = 0; order < text.blocks.length; order++) {
      if (include(order)) total += countWords(text.blocks[order]);
    }
    return total;
  }

  @override
  Future<void> saveReadingPosition({
    required String textId,
    required int blockPosition,
    required int wordPosition,
    required int completedBlocks,
  }) async {
    if (blockPosition < 0 || wordPosition < 0 || completedBlocks < 0) {
      throw ArgumentError('posição e concluídos não podem ser negativos');
    }
    await _ensureSeeded();
    final text = _texts[textId];
    if (text == null) {
      throw StateError('Texto indisponível para salvar a posição.');
    }
    text.blockPosition = blockPosition;
    text.wordPosition = wordPosition;
    text.watermark = math.max(
      text.watermark,
      math.min(completedBlocks, text.blocks.length),
    );
    text.lastReadAt = _now();
  }

  @override
  Future<ReadingText> loadReadingText(String textId) async {
    await _ensureSeeded();
    final text = _texts[textId];
    if (text == null || text.blocks.isEmpty) {
      throw const ReadingTextUnavailableException();
    }
    final blocks = <ReadingBlock>[];
    for (var order = 0; order < text.blocks.length; order++) {
      final content = text.blocks[order];
      if (content.trim().isEmpty) {
        throw const ReadingTextUnavailableException();
      }
      blocks.add(
        ReadingBlock(
          order: order,
          content: content,
          wordCount: countWords(content),
        ),
      );
    }
    final blockPosition = text.blockPosition
        .clamp(0, blocks.length - 1)
        .toInt();
    return ReadingText(
      id: text.id,
      title: text.title,
      blocks: blocks,
      blockPosition: blockPosition,
      wordPosition: text.wordPosition,
      progress: ReadingProgress.from(
        total: blocks.length,
        completedWatermark: text.watermark,
        blockPosition: blockPosition,
        opened:
            text.lastReadAt != null || blockPosition > 0 || text.watermark > 0,
      ),
      totalMinutes: totalMinutesFrom(totalWords: text.words),
    );
  }

  @override
  Future<void> saveSession(SessionRecord record) async {
    await _ensureSeeded();
    final existing = _sessions[record.id];
    if (existing == null) {
      _requireText(record.textId);
      _sessions[record.id] = record;
      return;
    }
    _sessions[record.id] = SessionRecord(
      id: existing.id,
      textId: existing.textId,
      startedAt: existing.startedAt,
      chosenDurationMinutes: existing.chosenDurationMinutes,
      extensions: record.extensions,
      readSeconds: record.readSeconds,
      stopBlock: record.stopBlock,
      stopWord: record.stopWord,
      outcome: record.outcome,
    );
  }

  void _requireText(String textId) {
    if (!_texts.containsKey(textId)) {
      throw StateError('Texto indisponível para registrar a sessão.');
    }
  }

  @override
  Future<List<SessionRecord>> loadSessions() async {
    await _ensureSeeded();
    final sessions = _sessions.values.toList()
      ..sort((a, b) {
        final byStarted = a.startedAt.compareTo(b.startedAt);
        return byStarted != 0 ? byStarted : a.id.compareTo(b.id);
      });
    return sessions;
  }

  @override
  Future<void> saveAnswer(
    ComprehensionRecord record, {
    required SessionRecord session,
  }) async {
    await _ensureSeeded();
    if (!_sessions.containsKey(session.id)) {
      _requireText(session.textId);
      _sessions[session.id] = session;
    }
    final key = (record.sessionId, record.blockOrder);
    final existing = _answers[key];
    if (existing == null) {
      _answers[key] = record;
    } else if (existing.answer == ComprehensionAnswer.unanswered &&
        record.answer != ComprehensionAnswer.unanswered) {
      _answers[key] = existing.resolved(record.answer, record.updatedAt);
    }
  }

  @override
  Future<List<ComprehensionRecord>> loadAnswers() async {
    await _ensureSeeded();
    final answers = _answers.values.toList()
      ..sort((a, b) {
        final byPresented = a.presentedAt.compareTo(b.presentedAt);
        if (byPresented != 0) return byPresented;
        final bySession = a.sessionId.compareTo(b.sessionId);
        return bySession != 0
            ? bySession
            : a.blockOrder.compareTo(b.blockOrder);
      });
    return answers;
  }

  @override
  Future<void> eraseProgressData() async {
    await _ensureSeeded();
    final readyTexts = await readyTextsSource.load();
    final now = _now();
    _answers.clear();
    _sessions.clear();
    _texts.removeWhere((_, text) => text.origin != TextOrigin.ready);
    for (final text in _texts.values) {
      text.resetProgress();
    }
    for (var index = 0; index < readyTexts.length; index++) {
      final ready = readyTexts[index];
      final existing = _texts[ready.id];
      if (existing != null && existing.origin == TextOrigin.ready) {
        existing.title = ready.titulo;
        existing.titleUpdatedAtMs = null;
      } else {
        _insert(
          id: ready.id,
          title: ready.titulo,
          origin: TextOrigin.ready,
          blocks: ready.blocos,
          words: ready.palavras,
          createdAt: now.subtract(
            Duration(seconds: readyTexts.length - 1 - index),
          ),
        );
      }
    }
  }

  @override
  Future<LibraryBackup> exportLibrary() async {
    await _ensureSeeded();
    final texts = _texts.values.toList()..sort(_oldestFirst);
    return LibraryBackup(
      exportedAt: _now(),
      texts: [for (final text in texts) _backupText(text)],
      sessions: [
        for (final session in await loadSessions()) _backupSession(session),
      ],
      answers: [
        for (final answer in await loadAnswers()) _backupAnswer(answer),
      ],
    );
  }

  int _oldestFirst(_MemoryText a, _MemoryText b) {
    final byCreated = a.createdAt.compareTo(b.createdAt);
    if (byCreated != 0) return byCreated;
    final bySequence = a.sequence.compareTo(b.sequence);
    return bySequence != 0 ? bySequence : a.id.compareTo(b.id);
  }

  BackupText _backupText(_MemoryText text) {
    final createdAt = text.createdAt.millisecondsSinceEpoch;
    final lastReadAt = text.lastReadAt?.millisecondsSinceEpoch;
    return BackupText(
      id: text.id,
      title: text.title,
      origin: text.origin,
      blocks: List.of(text.blocks),
      createdAtMs: createdAt,
      updatedAtMs:
          lastReadAt ?? (text.origin == TextOrigin.ready ? 0 : createdAt),
      blockPosition: text.blockPosition,
      wordPosition: text.wordPosition,
      completedBlocks: text.watermark,
      lastReadAtMs: lastReadAt,
      titleUpdatedAtMs: text.titleUpdatedAtMs,
    );
  }

  BackupSession _backupSession(SessionRecord session) => BackupSession(
    id: session.id,
    textId: session.textId,
    startedAtMs: session.startedAt.millisecondsSinceEpoch,
    chosenDurationMinutes: session.chosenDurationMinutes,
    extensions: session.extensions,
    readSeconds: session.readSeconds,
    stopBlock: session.stopBlock,
    stopWord: session.stopWord,
    outcome: switch (session.outcome) {
      SessionOutcome.time => 'tempo',
      SessionOutcome.text => 'texto',
      SessionOutcome.interrupted => 'interrompida',
      null => null,
    },
  );

  BackupAnswer _backupAnswer(ComprehensionRecord answer) => BackupAnswer(
    sessionId: answer.sessionId,
    textId: answer.textId,
    blockOrder: answer.blockOrder,
    state: switch (answer.answer) {
      ComprehensionAnswer.understood => 'entendi',
      ComprehensionAnswer.partlyUnderstood => 'mais_ou_menos',
      ComprehensionAnswer.notUnderstood => 'nao_entendi',
      ComprehensionAnswer.skipped => 'pulada',
      ComprehensionAnswer.unanswered => 'sem_resposta',
    },
    presentedAtMs: answer.presentedAt.millisecondsSinceEpoch,
    updatedAtMs: answer.updatedAt.millisecondsSinceEpoch,
  );

  @override
  Future<LibraryBackupImportResult> importLibrary(LibraryBackup backup) async {
    await _ensureSeeded();
    var appliedTexts = 0;
    final blockCounts = <String, int>{};
    for (final text in backup.texts) {
      final existing = _texts[text.id];
      final current = existing == null ? null : _backupText(existing);
      final titleSource = current == null
          ? text
          : text.titleWinnerAgainst(current);
      if (existing != null && current != null && !text.winsOver(current)) {
        if (identical(titleSource, text) &&
            (existing.title != text.title ||
                existing.titleUpdatedAtMs != text.titleUpdatedAtMs)) {
          existing.title = text.title;
          existing.titleUpdatedAtMs = text.titleUpdatedAtMs;
          appliedTexts++;
        }
        // Posição perde, mas a marca mescla monotonicamente.
        final merged = text.completedBlocks > existing.blocks.length
            ? existing.blocks.length
            : text.completedBlocks;
        if (merged > existing.watermark) existing.watermark = merged;
        blockCounts[text.id] = existing.blocks.length;
        continue;
      }
      final replacement =
          _MemoryText(
              id: text.id,
              title: titleSource.title,
              origin: text.origin,
              blocks: List.of(text.blocks),
              words: text.blocks.fold(
                0,
                (sum, block) => sum + countWords(block),
              ),
              createdAt: DateTime.fromMillisecondsSinceEpoch(
                text.createdAtMs,
                isUtc: true,
              ),
              sequence: existing?.sequence ?? _sequence++,
            )
            ..blockPosition = text.blockPosition
            ..wordPosition = text.wordPosition
            ..titleUpdatedAtMs = titleSource.titleUpdatedAtMs
            ..watermark = existing == null
                ? text.completedBlocks
                : (text.completedBlocks > existing.watermark
                      ? text.completedBlocks
                      : (existing.watermark > text.blocks.length
                            ? text.blocks.length
                            : existing.watermark))
            ..lastReadAt = text.lastReadAtMs == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(
                    text.lastReadAtMs!,
                    isUtc: true,
                  );
      _texts[text.id] = replacement;
      appliedTexts++;
      blockCounts[text.id] = text.blocks.length;
    }

    var appliedSessions = 0;
    for (final session in backup.sessions) {
      final existing = _sessions[session.id];
      if (existing != null && !session.winsOver(_backupSession(existing))) {
        continue;
      }
      _sessions[session.id] = SessionRecord(
        id: session.id,
        textId: session.textId,
        startedAt: DateTime.fromMillisecondsSinceEpoch(
          session.startedAtMs,
          isUtc: true,
        ),
        chosenDurationMinutes: session.chosenDurationMinutes,
        extensions: session.extensions,
        readSeconds: session.readSeconds,
        stopBlock: session.stopBlock,
        stopWord: session.stopWord,
        outcome: switch (session.outcome) {
          'tempo' => SessionOutcome.time,
          'texto' => SessionOutcome.text,
          'interrompida' => SessionOutcome.interrupted,
          _ => null,
        },
      );
      appliedSessions++;
    }

    var appliedAnswers = 0;
    for (final answer in backup.answers) {
      if (answer.blockOrder >= (blockCounts[answer.textId] ?? 0)) continue;
      final key = (answer.sessionId, answer.blockOrder);
      final existing = _answers[key];
      if (existing != null && !answer.winsOver(_backupAnswer(existing))) {
        continue;
      }
      _answers[key] = ComprehensionRecord(
        sessionId: answer.sessionId,
        textId: answer.textId,
        blockOrder: answer.blockOrder,
        answer: switch (answer.state) {
          'entendi' => ComprehensionAnswer.understood,
          'mais_ou_menos' => ComprehensionAnswer.partlyUnderstood,
          'nao_entendi' => ComprehensionAnswer.notUnderstood,
          'pulada' => ComprehensionAnswer.skipped,
          _ => ComprehensionAnswer.unanswered,
        },
        presentedAt: DateTime.fromMillisecondsSinceEpoch(
          answer.presentedAtMs,
          isUtc: true,
        ),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          answer.updatedAtMs,
          isUtc: true,
        ),
      );
      appliedAnswers++;
    }

    return LibraryBackupImportResult(
      appliedTexts: appliedTexts,
      appliedSessions: appliedSessions,
      appliedAnswers: appliedAnswers,
    );
  }
}

class _MemoryText {
  _MemoryText({
    required this.id,
    required this.title,
    required this.origin,
    required this.blocks,
    required this.words,
    required this.createdAt,
    required this.sequence,
  });

  final String id;
  String title;
  int? titleUpdatedAtMs;
  final TextOrigin origin;
  final List<String> blocks;
  final int words;
  final DateTime createdAt;
  final int sequence;
  var blockPosition = 0;
  var wordPosition = 0;
  var watermark = 0;
  DateTime? lastReadAt;

  void resetProgress() {
    blockPosition = 0;
    wordPosition = 0;
    watermark = 0;
    lastReadAt = null;
  }
}
