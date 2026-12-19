import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_record.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_record.dart';
import 'package:meu_ritmo/src/features/import/domain/import_draft.dart';
import 'package:meu_ritmo/src/features/library/data/memory_text_repository.dart';
import 'package:meu_ritmo/src/features/library/data/ready_text.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_source.dart';
import 'package:meu_ritmo/src/features/library/domain/reading_progress.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/reader/domain/reading_text.dart';

class _Source implements ReadyTextsSource {
  _Source(this.texts);

  List<ReadyText> texts;
  var failuresRemaining = 0;
  var loads = 0;

  @override
  Future<List<ReadyText>> load() async {
    loads++;
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw const FormatException('fonte indisponível');
    }
    return texts;
  }
}

ReadyText _ready(String id, String titulo, List<String> paragrafos) =>
    ReadyText(id: id, titulo: titulo, paragrafos: paragrafos);

void main() {
  late _Source source;
  late MemoryTextRepository repository;
  var now = DateTime.utc(2026, 12, 19, 10);

  setUp(() {
    now = DateTime.utc(2026, 12, 19, 10);
    source = _Source([
      _ready('pronto-1', 'Primeiro', ['Um parágrafo calmo.', 'Outro trecho.']),
      _ready('pronto-2', 'Segundo', ['Só um parágrafo.']),
    ]);
    repository = MemoryTextRepository(
      readyTextsSource: source,
      clock: () => now,
    );
  });

  SessionRecord session({
    String id = 'sessao-1',
    String textId = 'pronto-1',
    int readSeconds = 60,
    SessionOutcome? outcome,
  }) => SessionRecord(
    id: id,
    textId: textId,
    startedAt: now,
    chosenDurationMinutes: 5,
    extensions: 0,
    readSeconds: readSeconds,
    stopBlock: 1,
    stopWord: 0,
    outcome: outcome,
  );

  test('semeia prontos na ordem do catálogo, sem meus textos', () async {
    final snapshot = await repository.loadLibrary();
    expect(snapshot.myTexts, isEmpty);
    expect(snapshot.readyTexts.map((text) => text.id), [
      'pronto-1',
      'pronto-2',
    ]);
    expect(snapshot.continueText, isNull);
    expect(
      snapshot.readyTexts.first.progress.state,
      ReadingProgressState.notStarted,
    );
    expect(snapshot.readyTexts.first.progress.total, 2);
  });

  test('falha ao semear não fica cacheada: próxima tentativa relê', () async {
    source.failuresRemaining = 1;
    await expectLater(repository.loadLibrary(), throwsFormatException);
    final snapshot = await repository.loadLibrary();
    expect(snapshot.readyTexts, hasLength(2));
    expect(source.loads, 2);
  });

  test('loadReadyTexts devolve rascunhos com corpo dos trechos', () async {
    final drafts = await repository.loadReadyTexts();
    expect(drafts.map((draft) => draft.readyId), ['pronto-1', 'pronto-2']);
    expect(drafts.first.title, 'Primeiro');
    expect(drafts.first.body, 'Um parágrafo calmo.\nOutro trecho.');
    expect(drafts.first.origin, TextOrigin.ready);
  });

  test('importar colado entra em meus textos e abre no leitor', () async {
    final saved = await repository.saveImport(
      ImportDraft(
        origin: TextOrigin.pasted,
        title: 'Colado',
        body: 'Primeiro parágrafo.\nSegundo parágrafo.',
      ),
      'Colado',
    );
    final snapshot = await repository.loadLibrary();
    expect(snapshot.myTexts.single.id, saved.id);
    expect(snapshot.myTexts.single.origem, TextOrigin.pasted);

    final reading = await repository.loadReadingText(saved.id);
    expect(reading.title, 'Colado');
    expect(reading.blocks.map((block) => block.content), [
      'Primeiro parágrafo.',
      'Segundo parágrafo.',
    ]);
    expect(reading.blockPosition, 0);
  });

  test('ids de importação não colidem no mesmo instante', () async {
    final draft = ImportDraft(
      origin: TextOrigin.pasted,
      title: 'Um',
      body: 'Texto.',
    );
    final first = await repository.saveImport(draft, 'Um');
    final second = await repository.saveImport(draft, 'Um');
    expect(first.id, isNot(second.id));
    expect((await repository.loadLibrary()).myTexts, hasLength(2));
  });

  test('salvar pronto renomeia; pronto ausente ou sem id falha', () async {
    final saved = await repository.saveImport(
      ImportDraft(
        origin: TextOrigin.ready,
        readyId: 'pronto-1',
        title: 'Primeiro',
        body: 'Um parágrafo calmo.\nOutro trecho.',
      ),
      'Renomeado',
    );
    expect(saved, (id: 'pronto-1', title: 'Renomeado'));
    expect(
      (await repository.loadLibrary()).readyTexts.first.titulo,
      'Renomeado',
    );

    await expectLater(
      repository.saveImport(
        ImportDraft(origin: TextOrigin.ready, title: 'X', body: 'Texto.'),
        'X',
      ),
      throwsStateError,
    );
    await expectLater(
      repository.saveImport(
        ImportDraft(
          origin: TextOrigin.ready,
          readyId: 'sumiu',
          title: 'X',
          body: 'Texto.',
        ),
        'X',
      ),
      throwsFormatException,
    );
  });

  test('marca d\'água nunca diminui e terminar sai do continuar', () async {
    await repository.saveReadingPosition(
      textId: 'pronto-1',
      blockPosition: 1,
      wordPosition: 2,
      completedBlocks: 1,
    );
    var snapshot = await repository.loadLibrary();
    expect(snapshot.continueText?.id, 'pronto-1');
    expect(snapshot.readyTexts.first.progress.completed, 1);
    expect(snapshot.readyTexts.first.progress.percent, 50);

    await repository.saveReadingPosition(
      textId: 'pronto-1',
      blockPosition: 0,
      wordPosition: 0,
      completedBlocks: 0,
    );
    snapshot = await repository.loadLibrary();
    expect(snapshot.readyTexts.first.progress.completed, 1);

    await repository.saveReadingPosition(
      textId: 'pronto-1',
      blockPosition: 1,
      wordPosition: 0,
      completedBlocks: 99,
    );
    snapshot = await repository.loadLibrary();
    expect(snapshot.readyTexts.first.progress.isFinished, isTrue);
    expect(snapshot.readyTexts.first.minutosRestantes, isNull);
    expect(snapshot.continueText, isNull);
  });

  test('posição negativa e texto ausente falham sem gravar', () async {
    await expectLater(
      repository.saveReadingPosition(
        textId: 'pronto-1',
        blockPosition: -1,
        wordPosition: 0,
        completedBlocks: 0,
      ),
      throwsArgumentError,
    );
    await expectLater(
      repository.saveReadingPosition(
        textId: 'sumiu',
        blockPosition: 0,
        wordPosition: 0,
        completedBlocks: 0,
      ),
      throwsStateError,
    );
    await expectLater(
      repository.loadReadingText('sumiu'),
      throwsA(isA<ReadingTextUnavailableException>()),
    );
  });

  test('sessão é upsert pelo id, preservando início e duração', () async {
    await repository.saveSession(session());
    await repository.saveSession(
      session(readSeconds: 300, outcome: SessionOutcome.time),
    );
    final sessions = await repository.loadSessions();
    expect(sessions, hasLength(1));
    expect(sessions.single.readSeconds, 300);
    expect(sessions.single.outcome, SessionOutcome.time);
    expect(sessions.single.startedAt, now);
    expect(sessions.single.chosenDurationMinutes, 5);
  });

  test('sessão de texto ausente falha', () async {
    await expectLater(
      repository.saveSession(session(textId: 'sumiu')),
      throwsStateError,
    );
    expect(await repository.loadSessions(), isEmpty);
  });

  test('resposta é monotônica e idempotente por sessão/trecho', () async {
    final presented = now;
    ComprehensionRecord answer(
      ComprehensionAnswer state, {
      int block = 0,
      DateTime? updated,
    }) => ComprehensionRecord(
      sessionId: 'sessao-1',
      textId: 'pronto-1',
      blockOrder: block,
      answer: state,
      presentedAt: presented,
      updatedAt: updated ?? presented,
    );

    await repository.saveAnswer(
      answer(ComprehensionAnswer.unanswered),
      session: session(),
    );
    await repository.saveAnswer(
      answer(
        ComprehensionAnswer.understood,
        updated: presented.add(const Duration(minutes: 1)),
      ),
      session: session(),
    );
    await repository.saveAnswer(
      answer(
        ComprehensionAnswer.notUnderstood,
        updated: presented.add(const Duration(minutes: 2)),
      ),
      session: session(),
    );
    await repository.saveAnswer(
      answer(ComprehensionAnswer.unanswered),
      session: session(),
    );

    final answers = await repository.loadAnswers();
    expect(answers, hasLength(1));
    expect(answers.single.answer, ComprehensionAnswer.understood);
    expect(answers.single.presentedAt, presented);
    expect(answers.single.updatedAt, presented.add(const Duration(minutes: 1)));
    expect(await repository.loadSessions(), hasLength(1));
  });

  test('apagar remove importados/sessões/respostas e reseta prontos', () async {
    final saved = await repository.saveImport(
      ImportDraft(origin: TextOrigin.pasted, title: 'Colado', body: 'Texto.'),
      'Colado',
    );
    await repository.saveImport(
      ImportDraft(
        origin: TextOrigin.ready,
        readyId: 'pronto-1',
        title: 'Primeiro',
        body: 'Um parágrafo calmo.\nOutro trecho.',
      ),
      'Renomeado',
    );
    await repository.saveReadingPosition(
      textId: 'pronto-1',
      blockPosition: 1,
      wordPosition: 0,
      completedBlocks: 1,
    );
    await repository.saveSession(session(textId: saved.id));
    await repository.saveAnswer(
      ComprehensionRecord(
        sessionId: 'sessao-1',
        textId: saved.id,
        blockOrder: 0,
        answer: ComprehensionAnswer.understood,
        presentedAt: now,
        updatedAt: now,
      ),
      session: session(textId: saved.id),
    );

    await repository.eraseProgressData();
    await repository.eraseProgressData();

    final snapshot = await repository.loadLibrary();
    expect(snapshot.myTexts, isEmpty);
    expect(snapshot.continueText, isNull);
    expect(snapshot.readyTexts.map((text) => text.titulo), [
      'Primeiro',
      'Segundo',
    ]);
    expect(
      snapshot.readyTexts.first.progress.state,
      ReadingProgressState.notStarted,
    );
    expect(await repository.loadSessions(), isEmpty);
    expect(await repository.loadAnswers(), isEmpty);
  });

  test('apagar ressemeia pronto que sumiu do estado', () async {
    await repository.loadLibrary();
    source.texts = [
      ...source.texts,
      _ready('pronto-3', 'Terceiro', ['Novo no catálogo.']),
    ];
    await repository.eraseProgressData();
    final snapshot = await repository.loadLibrary();
    expect(snapshot.readyTexts.map((text) => text.id), [
      'pronto-1',
      'pronto-2',
      'pronto-3',
    ]);
  });
}
