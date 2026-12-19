import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_record.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_record.dart';
import 'package:meu_ritmo/src/features/import/domain/import_draft.dart';
import 'package:meu_ritmo/src/features/import/domain/import_repository.dart';
import 'package:meu_ritmo/src/features/library/domain/text_repository.dart';
import 'package:meu_ritmo/src/features/library/data/memory_text_repository.dart';
import 'package:meu_ritmo/src/features/library/data/ready_text.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_source.dart';
import 'package:meu_ritmo/src/features/library/data/sqflite_text_repository.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/progress/domain/library_backup.dart';

class _ReadySource implements ReadyTextsSource {
  @override
  Future<List<ReadyText>> load() async => [
    ReadyText(
      id: 'pronto-1',
      titulo: 'Texto pronto',
      paragrafos: const ['Primeiro trecho pronto.', 'Segundo trecho pronto.'],
    ),
  ];
}

void main() {
  late Directory tempDir;

  setUpAll(sqfliteFfiInit);

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('meu_ritmo_backup');
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  SqfliteTextRepository repository(String name) => SqfliteTextRepository(
    readyTextsSource: _ReadySource(),
    databaseFactory: databaseFactoryFfi,
    databasePath: '${tempDir.path}/$name.db',
  );

  test('exportar e importar em perfil limpo restaura textos, progresso, '
      'sessões e respostas, inclusive texto pronto', () async {
    final origin = repository('origem');
    final imported = await origin.saveImport(
      ImportDraft(
        origin: TextOrigin.pasted,
        title: 'Meu texto',
        body: 'Primeiro trecho meu.\nSegundo trecho meu.',
      ),
      'Meu texto',
    );
    await origin.saveReadingPosition(
      textId: imported.id,
      blockPosition: 1,
      wordPosition: 0,
      completedBlocks: 1,
    );
    await origin.saveReadingPosition(
      textId: 'pronto-1',
      blockPosition: 1,
      wordPosition: 0,
      completedBlocks: 1,
    );
    final startedAt = DateTime.utc(2026, 12, 19, 10);
    final session = SessionRecord(
      id: 'sessao-1',
      textId: imported.id,
      startedAt: startedAt,
      chosenDurationMinutes: 10,
      extensions: 0,
      readSeconds: 300,
      stopBlock: 1,
      stopWord: 0,
      outcome: SessionOutcome.time,
    );
    await origin.saveSession(session);
    await origin.saveAnswer(
      ComprehensionRecord(
        sessionId: session.id,
        textId: imported.id,
        blockOrder: 0,
        answer: ComprehensionAnswer.understood,
        presentedAt: startedAt,
        updatedAt: startedAt,
      ),
      session: session,
    );
    final backup = await origin.exportLibrary();
    await origin.close();

    final restored = repository('destino');
    await restored.loadLibrary();
    final result = await restored.importLibrary(
      LibraryBackup.parse(backup.encode()),
    );

    expect(result.appliedTexts, 2);
    final library = await restored.loadLibrary();
    expect(library.myTexts.single.titulo, 'Meu texto');
    expect(library.myTexts.single.progress.completed, 1);
    expect(library.readyTexts, hasLength(1));
    expect(library.readyTexts.single.progress.completed, 1);
    expect(await restored.loadSessions(), hasLength(1));
    expect(await restored.loadAnswers(), hasLength(1));
    await restored.close();
  });

  test('reimportar o mesmo arquivo não duplica nem muda nada', () async {
    final repo = repository('mesmo');
    await repo.saveImport(
      ImportDraft(
        origin: TextOrigin.pasted,
        title: 'Meu texto',
        body: 'Um trecho só.',
      ),
      'Meu texto',
    );
    final backup = LibraryBackup.parse((await repo.exportLibrary()).encode());

    final result = await (repo as LibraryBackupStore).importLibrary(backup);

    expect(result.appliedTexts, 0);
    final library = await repo.loadLibrary();
    expect(library.myTexts, hasLength(1));
    expect(library.readyTexts, hasLength(1));
    await repo.close();
  });

  test(
    'mescla mantém o mais recente e nunca apaga o que só existe aqui',
    () async {
      final repo = repository('mescla');
      final mine = await repo.saveImport(
        ImportDraft(
          origin: TextOrigin.pasted,
          title: 'Só daqui',
          body: 'Trecho daqui.',
        ),
        'Só daqui',
      );
      await repo.saveReadingPosition(
        textId: 'pronto-1',
        blockPosition: 1,
        wordPosition: 0,
        completedBlocks: 2,
      );

      final oldBackup = LibraryBackup(
        exportedAt: DateTime.utc(2026, 12, 18),
        texts: const [
          BackupText(
            id: 'pronto-1',
            title: 'Texto pronto',
            origin: TextOrigin.ready,
            blocks: ['Primeiro trecho pronto.', 'Segundo trecho pronto.'],
            createdAtMs: 1000,
            updatedAtMs: 1000,
            blockPosition: 0,
            wordPosition: 0,
            completedBlocks: 0,
            lastReadAtMs: 1000,
          ),
          BackupText(
            id: 'import-de-outro',
            title: 'De outro navegador',
            origin: TextOrigin.pdf,
            blocks: ['Trecho de outro.'],
            createdAtMs: 1000,
            updatedAtMs: 1000,
            blockPosition: 0,
            wordPosition: 0,
            completedBlocks: 0,
            lastReadAtMs: null,
          ),
        ],
        sessions: const [],
        answers: const [],
      );
      final result = await repo.importLibrary(oldBackup);

      expect(result.appliedTexts, 1);
      final library = await repo.loadLibrary();
      expect(
        library.myTexts.map((text) => text.id),
        containsAll([mine.id, 'import-de-outro']),
      );
      expect(library.readyTexts.single.progress.completed, 2);
      await repo.close();
    },
  );

  test('arquivo inválido é recusado antes de tocar no banco', () async {
    final repo = repository('invalido');
    await repo.loadLibrary();
    expect(
      () => LibraryBackup.parseBytes(utf8.encode('{"formato":"x"}')),
      throwsA(isA<LibraryBackupException>()),
    );
    final library = await repo.loadLibrary();
    expect(library.readyTexts, hasLength(1));
    await repo.close();
  });

  test('biblioteca em memória exporta e o sqflite importa', () async {
    final memory = MemoryTextRepository(readyTextsSource: _ReadySource());
    final imported = await memory.saveImport(
      ImportDraft(
        origin: TextOrigin.pasted,
        title: 'Da memória',
        body: 'Trecho da memória.',
      ),
      'Da memória',
    );
    await memory.saveReadingPosition(
      textId: imported.id,
      blockPosition: 0,
      wordPosition: 0,
      completedBlocks: 1,
    );

    final repo = repository('cruzado');
    await repo.importLibrary(
      LibraryBackup.parse((await memory.exportLibrary()).encode()),
    );
    final library = await repo.loadLibrary();
    expect(library.myTexts.single.titulo, 'Da memória');
    expect(library.myTexts.single.progress.completed, 1);
    await repo.close();
  });

  test('mescla nunca diminui a marca de conclusão', () async {
    for (final make in <Object Function()>[
      () => repository('marca'),
      () => MemoryTextRepository(readyTextsSource: _ReadySource()),
    ]) {
      final repo = make();
      final imported = await (repo as ImportRepository).saveImport(
        ImportDraft(
          origin: TextOrigin.pasted,
          title: 'Terminado aqui',
          body: 'Primeiro trecho.\nSegundo trecho.',
        ),
        'Terminado aqui',
      );
      await (repo as TextRepository).saveReadingPosition(
        textId: imported.id,
        blockPosition: 1,
        wordPosition: 0,
        completedBlocks: 2,
      );
      // Outro navegador leu depois, mas só concluiu 1 trecho.
      final backup = LibraryBackup(
        exportedAt: DateTime.utc(2026, 12, 19, 12),
        texts: [
          BackupText(
            id: imported.id,
            title: 'Terminado aqui',
            origin: TextOrigin.pasted,
            blocks: const ['Primeiro trecho.', 'Segundo trecho.'],
            createdAtMs: 1000,
            updatedAtMs: 4102444800000,
            blockPosition: 1,
            wordPosition: 0,
            completedBlocks: 1,
            lastReadAtMs: 4102444800000,
          ),
        ],
        sessions: const [],
        answers: const [],
      );

      await (repo as LibraryBackupStore).importLibrary(backup);

      final library = await (repo as TextRepository).loadLibrary();
      expect(library.myTexts.single.progress.completed, 2);
      if (repo is SqfliteTextRepository) await repo.close();
    }
  });
}
