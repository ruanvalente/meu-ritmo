import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:meu_ritmo/src/features/library/data/memory_text_repository.dart';
import 'package:meu_ritmo/src/features/library/data/ready_text.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_source.dart';
import 'package:meu_ritmo/src/features/library/data/sqflite_text_repository.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/progress/domain/library_backup.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  _backupContract(
    'memória',
    () => MemoryTextRepository(readyTextsSource: _EmptyCatalog()),
  );
  _backupContract('SQLite FFI', () {
    final repository = SqfliteTextRepository(
      readyTextsSource: _EmptyCatalog(),
      databaseFactory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    addTearDown(repository.close);
    return repository;
  });
}

void _backupContract(String adapter, LibraryBackupStore Function() create) {
  group('contrato do backup: $adapter', () {
    late LibraryBackupStore store;

    setUp(() => store = create());

    test(
      'repetir a mesma importação não altera nem duplica registros',
      () async {
        final backup = _backup(
          texts: [_text()],
          sessions: [_session()],
          answers: [_answer()],
        );

        expect(_applied(await store.importLibrary(backup)), (1, 1, 1));
        final before = _records(await store.exportLibrary());
        expect(_applied(await store.importLibrary(backup)), (0, 0, 0));

        final after = await store.exportLibrary();
        expect(_records(after), before);
        expect(after.texts.single.id, 'texto-1');
        expect(after.sessions.single.textId, 'texto-1');
        final answer = after.answers.single;
        expect(
          (answer.sessionId, answer.textId, answer.blockOrder),
          ('sessao-1', 'texto-1', 0),
        );
      },
    );

    test('empates de relógio preservam posição e título locais', () async {
      await store.importLibrary(
        _backup(texts: [_text(titleClock: 4000, position: 1)]),
      );

      final incoming = _text(title: 'Título remoto', titleClock: 4000);
      final result = await store.importLibrary(_backup(texts: [incoming]));

      expect(_applied(result), (0, 0, 0));
      final text = (await store.exportLibrary()).texts.single;
      expect(
        (text.title, text.titleUpdatedAtMs, text.blockPosition),
        ('Título local', 4000, 1),
      );
    });

    test(
      'título e posição escolhem o vencedor de forma independente',
      () async {
        await store.importLibrary(
          _backup(texts: [_text(titleClock: 4000, position: 1)]),
        );

        await store.importLibrary(
          _backup(
            texts: [
              _text(title: 'Título editado', titleClock: 5000, readAt: 2000),
            ],
          ),
        );

        final renamed = (await store.exportLibrary()).texts.single;
        expect(
          (renamed.title, renamed.blockPosition, renamed.lastReadAtMs),
          ('Título editado', 1, 3000),
        );

        await store.importLibrary(
          _backup(texts: [_text(title: 'Cópia v1 sem relógio', readAt: 6000)]),
        );

        final merged = (await store.exportLibrary()).texts.single;
        expect(
          (
            merged.title,
            merged.titleUpdatedAtMs,
            merged.blockPosition,
            merged.lastReadAtMs,
          ),
          ('Título editado', 5000, 0, 6000),
        );
      },
    );

    test(
      'a marca de conclusão só cresce nos dois sentidos da mescla',
      () async {
        await store.importLibrary(
          _backup(texts: [_text(position: 1, completed: 1)]),
        );
        await store.importLibrary(
          _backup(texts: [_text(readAt: 2000, completed: 2)]),
        );

        final advanced = (await store.exportLibrary()).texts.single;
        expect((advanced.completedBlocks, advanced.blockPosition), (2, 1));

        await store.importLibrary(
          _backup(texts: [_text(readAt: 4000, completed: 0)]),
        );

        final merged = (await store.exportLibrary()).texts.single;
        expect((merged.completedBlocks, merged.blockPosition), (2, 0));
      },
    );

    test('sessão empatada ganha ao encerrar, sem trocar a associação das '
        'respostas', () async {
      final text = _text();
      await store.importLibrary(
        _backup(
          texts: [text],
          sessions: [
            _session(),
            _session(id: 'sessao-2'),
          ],
          answers: [
            _answer(),
            _answer(sessionId: 'sessao-2'),
          ],
        ),
      );

      final result = await store.importLibrary(
        _backup(
          texts: [text],
          sessions: [
            _session(outcome: 'tempo'),
            _session(id: 'sessao-2', readSeconds: 20),
          ],
          answers: [
            _answer(state: 'nao_entendi', updatedAt: 6000),
            _answer(
              sessionId: 'sessao-2',
              state: 'sem_resposta',
              updatedAt: 6000,
            ),
          ],
        ),
      );

      expect(_applied(result), (0, 1, 1));
      final merged = await store.exportLibrary();
      expect(
        {for (final session in merged.sessions) session.id: session.outcome},
        {'sessao-1': 'tempo', 'sessao-2': null},
      );
      expect(
        {
          for (final session in merged.sessions)
            session.id: session.readSeconds,
        },
        {'sessao-1': 30, 'sessao-2': 30},
      );
      expect(
        {
          for (final answer in merged.answers)
            (answer.sessionId, answer.textId, answer.blockOrder): answer.state,
        },
        {
          ('sessao-1', 'texto-1', 0): 'nao_entendi',
          ('sessao-2', 'texto-1', 0): 'entendi',
        },
      );
    });

    test('descarta resposta de trecho ausente no texto escolhido', () async {
      await store.importLibrary(
        _backup(
          texts: [
            _text(blocks: const ['Único trecho local.']),
          ],
        ),
      );

      final result = await store.importLibrary(
        _backup(
          texts: [_text(readAt: 2000)],
          sessions: [_session()],
          answers: [_answer(blockOrder: 1)],
        ),
      );

      expect(_applied(result), (0, 1, 0));
      final merged = await store.exportLibrary();
      expect(merged.texts.single.blocks, ['Único trecho local.']);
      expect(merged.sessions.single.textId, 'texto-1');
      expect(merged.answers, isEmpty);
    });
  });
}

(int, int, int) _applied(LibraryBackupImportResult result) =>
    (result.appliedTexts, result.appliedSessions, result.appliedAnswers);

String _records(LibraryBackup backup) => LibraryBackup(
  exportedAt: DateTime.utc(2026, 12, 20),
  texts: backup.texts,
  sessions: backup.sessions,
  answers: backup.answers,
).encode();

LibraryBackup _backup({
  required List<BackupText> texts,
  List<BackupSession> sessions = const [],
  List<BackupAnswer> answers = const [],
}) => LibraryBackup.parse(
  LibraryBackup(
    exportedAt: DateTime.utc(2026, 12, 20),
    texts: texts,
    sessions: sessions,
    answers: answers,
  ).encode(),
);

BackupText _text({
  String title = 'Título local',
  List<String> blocks = const ['Primeiro trecho.', 'Segundo trecho.'],
  int readAt = 3000,
  int position = 0,
  int completed = 0,
  int? titleClock,
}) => BackupText(
  id: 'texto-1',
  title: title,
  origin: TextOrigin.ready,
  blocks: blocks,
  createdAtMs: 1000,
  updatedAtMs: readAt,
  blockPosition: position,
  wordPosition: 0,
  completedBlocks: completed,
  lastReadAtMs: readAt,
  titleUpdatedAtMs: titleClock,
);

BackupSession _session({
  String id = 'sessao-1',
  int readSeconds = 30,
  String? outcome,
}) => BackupSession(
  id: id,
  textId: 'texto-1',
  startedAtMs: 3500,
  chosenDurationMinutes: 5,
  extensions: 0,
  readSeconds: readSeconds,
  stopBlock: 0,
  stopWord: 0,
  outcome: outcome,
);

BackupAnswer _answer({
  String sessionId = 'sessao-1',
  int blockOrder = 0,
  String state = 'entendi',
  int updatedAt = 5000,
}) => BackupAnswer(
  sessionId: sessionId,
  textId: 'texto-1',
  blockOrder: blockOrder,
  state: state,
  presentedAtMs: 4500,
  updatedAtMs: updatedAt,
);

class _EmptyCatalog implements ReadyTextsSource {
  @override
  Future<List<ReadyText>> load() async => const [];
}
