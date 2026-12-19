import 'dart:math' as math;

import '../../../core/text/word_count.dart';
import '../../comprehension/domain/comprehension_record.dart';
import '../../comprehension/domain/comprehension_repository.dart';
import '../../focus/domain/session_record.dart';
import '../../focus/domain/session_repository.dart';
import '../../import/domain/import_draft.dart';
import '../../import/domain/import_repository.dart';
import '../../progress/domain/progress_data_eraser.dart';
import '../../reader/domain/reading_text.dart';
import '../../reader/domain/reading_text_repository.dart';
import '../domain/library_snapshot.dart';
import '../domain/library_text.dart';
import '../domain/reading_progress.dart';
import '../domain/text_origin.dart';
import '../domain/text_repository.dart';
import 'ready_texts_source.dart';

/// Biblioteca efêmera da versão web nesta fatia (#65): mesmas seis
/// interfaces e mesmos contratos do repositório sqflite (marca
/// d'água, upsert de sessão, resposta idempotente, apagar reseta os
/// prontos), sem persistência — fechar a página apaga tudo, e a
/// Home avisa isso. O armazenamento local no navegador chega na
/// fatia de dados web (#70), que substitui este arquivo; os testes
/// daqui viram o contrato dela.
class MemoryTextRepository
    implements
        TextRepository,
        ImportRepository,
        ReadingTextRepository,
        SessionRepository,
        ComprehensionRepository,
        ProgressDataEraser {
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
      text.title = title;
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
