import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/progress/domain/library_backup.dart';
import 'package:meu_ritmo/src/features/progress/viewmodels/progress_view_model.dart';

import '../../fakes/fake_progress.dart';

LibraryBackup _backup() => LibraryBackup(
  exportedAt: DateTime.utc(2026, 12, 19),
  texts: const [
    BackupText(
      id: 'import-1',
      title: 'Meu texto',
      origin: TextOrigin.pasted,
      blocks: ['Um trecho.', 'Outro trecho.'],
      createdAtMs: 1000,
      updatedAtMs: 1000,
      blockPosition: 0,
      wordPosition: 0,
      completedBlocks: 1,
      lastReadAtMs: 1000,
    ),
  ],
  sessions: const [],
  answers: const [],
);

void main() {
  late FakeLibraryBackupStore store;
  late FakeLibraryFiles files;
  late ProgressViewModel viewModel;

  setUp(() {
    store = FakeLibraryBackupStore(backup: _backup());
    files = FakeLibraryFiles();
    viewModel = fakeProgressViewModel(
      backupStore: store,
      libraryFiles: files,
      clock: () => DateTime(2026, 12, 19, 12),
    );
  });

  test('exportar baixa um arquivo com nome e data legíveis', () async {
    await viewModel.exportLibrary();

    expect(files.savedName, 'meu-ritmo-biblioteca-2026-12-19.json');
    final parsed = LibraryBackup.parse(utf8.decode(files.savedBytes!));
    expect(parsed.texts.single.title, 'Meu texto');
    expect(viewModel.notice, contains('Cópia da biblioteca guardada'));
  });

  test('cancelar a exportação é silêncio', () async {
    files.saveResult = false;
    await viewModel.exportLibrary();
    expect(viewModel.notice, isNull);
  });

  test('importar só aplica depois da confirmação com a contagem', () async {
    files.picked = utf8.encode(_backup().encode());

    await viewModel.pickImportLibrary();
    expect(viewModel.pendingImport?.texts, hasLength(1));
    expect(viewModel.pendingImport?.inProgressCount, 1);
    expect(store.imported, isNull);

    await viewModel.confirmImportLibrary();
    expect(store.imported?.texts.single.id, 'import-1');
    expect(viewModel.pendingImport, isNull);
    expect(viewModel.notice, contains('Biblioteca importada'));
  });

  test('cancelar a confirmação não importa nada', () async {
    files.picked = utf8.encode(_backup().encode());
    await viewModel.pickImportLibrary();
    viewModel.cancelImportLibrary();

    expect(viewModel.pendingImport, isNull);
    expect(store.imported, isNull);
  });

  test('arquivo inválido e versão futura são recusados sem importar', () async {
    files.picked = utf8.encode('isto não é uma biblioteca');
    await viewModel.pickImportLibrary();
    expect(viewModel.pendingImport, isNull);
    expect(viewModel.notice, contains('Nada foi apagado'));

    files.picked = utf8.encode(
      _backup().encode().replaceAll('"versao": 1', '"versao": 99'),
    );
    await viewModel.pickImportLibrary();
    expect(viewModel.pendingImport, isNull);
    expect(viewModel.notice, contains('versão mais nova'));
    expect(store.imported, isNull);
  });
}
