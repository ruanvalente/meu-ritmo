import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_ritmo/src/features/import/domain/import_draft.dart';
import 'package:meu_ritmo/src/features/import/domain/import_files.dart';
import 'package:meu_ritmo/src/features/import/viewmodels/import_view_model.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';

import '../../fakes/fake_import.dart';

void main() {
  test('separa título e parágrafos do texto colado antes de gravar', () async {
    final store = FakeImportRepository();
    final model = ImportViewModel(store, FakeImportFiles());
    addTearDown(model.dispose);

    model.setPastedText('# Meu título\r\n\r\nComeço aqui.\r\nOutra linha.');
    expect(model.draft?.title, 'Meu título');
    expect(model.draft?.wordCount, 4);
    expect(model.draft?.toBlocks(), ['Começo aqui.', 'Outra linha.']);
    expect(store.saves, 0);
    expect(await model.save('Título final'), (
      id: 'novo-texto',
      title: 'Título final',
    ));
    expect(store.savedDraft?.origin, TextOrigin.pasted);
  });

  test('títulos Markdown subsequentes não viram bloco nem contam', () {
    final model = ImportViewModel(FakeImportRepository(), FakeImportFiles());
    addTearDown(model.dispose);

    model.setPastedText(
      '# Title\n\nFirst paragraph.\n\n## Section\n\nSecond paragraph.',
    );

    expect(model.draft?.title, 'Title');
    expect(model.draft?.body, isNot(contains('Section')));
    expect(model.draft?.wordCount, 4);
    expect(model.draft?.toBlocks(), ['First paragraph.', 'Second paragraph.']);
  });

  test('remove vários títulos, mas preserva hashtag sem espaço', () {
    final model = ImportViewModel(FakeImportRepository(), FakeImportFiles());
    addTearDown(model.dispose);

    model.setPastedText(
      'Começo aqui.\n## Meio\n#hashtag fica.\n### Fim\nÚltima linha.',
    );

    expect(model.draft?.wordCount, 6);
    expect(model.draft?.toBlocks(), [
      'Começo aqui.',
      '#hashtag fica.',
      'Última linha.',
    ]);
  });

  test(
    'PDF cancelado conserva a prévia e OCR sem texto oferece erro',
    () async {
      final files = FakeImportFiles(
        photo: () async =>
            throw const ImportFileException(ImportFileIssue.photoUnreadable),
      );
      final store = FakeImportRepository();
      final model = ImportViewModel(store, files);
      addTearDown(model.dispose);

      model.setPastedText('Rascunho para ler.');
      expect(await model.openPdf(), false);
      expect(model.draft?.body, 'Rascunho para ler.');
      expect(await model.photographPage(), true);
      expect(model.fileIssue, ImportFileIssue.photoUnreadable);
      expect(model.canSave('Título'), false);
      expect(store.saves, 0);
    },
  );

  test(
    'falha de gravação conserva o texto e confirmação concorrente é rejeitada',
    () async {
      final request = Completer<ImportedText>();
      final store = FakeImportRepository(write: (_, _) => request.future);
      final model = ImportViewModel(store, FakeImportFiles());
      addTearDown(model.dispose);
      model.setPastedText('Uma frase.');

      final pending = model.save('Título');
      expect(await model.save('Título'), isNull);
      request.completeError(Exception('falha simulada'));
      expect(await pending, isNull);
      expect(store.saves, 1);
      expect(model.saveFailed, true);
      expect(model.draft?.body, 'Uma frase.');
      expect(model.canSave('Título'), true);
    },
  );

  test('rejeita texto colado acima do limite sem gerar rascunho', () {
    final model = ImportViewModel(FakeImportRepository(), FakeImportFiles());
    addTearDown(model.dispose);
    model.setPastedText('a' * (maxImportTextLength + 1));
    expect(model.draft, isNull);
    expect(model.fileIssue, ImportFileIssue.textTooLong);
  });

  test('PDF arrastado acima do limite mostra a mesma recusa do seletor', () {
    final model = ImportViewModel(FakeImportRepository(), FakeImportFiles());
    addTearDown(model.dispose);
    model.setPastedText('Uma frase.');
    model.reportDroppedPdfTooLarge();
    expect(model.draft, isNull);
    expect(model.fileIssue, ImportFileIssue.fileTooLarge);
  });
}
