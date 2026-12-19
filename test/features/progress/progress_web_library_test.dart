import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/platform/web_library_notice.dart';
import 'package:meu_ritmo/src/features/import/presentation/import_screen.dart';
import 'package:meu_ritmo/src/features/import/viewmodels/import_view_model.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/progress/domain/library_backup.dart';
import 'package:meu_ritmo/src/features/progress/presentation/progress_screen.dart';

import '../../fakes/fake_import.dart';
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
  testWidgets('Importar na web: PDF do computador, foto honesta, aviso e '
      'área de arrastar no desktop', (tester) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ImportScreen(
          createViewModel: () =>
              ImportViewModel(FakeImportRepository(), FakeImportFiles()),
          isWeb: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Escolher um PDF'), findsOneWidget);
    expect(find.text('Arraste um PDF para cá'), findsOneWidget);
    expect(
      find.text('Foto da página por enquanto só no aplicativo do celular.'),
      findsOneWidget,
    );
    expect(find.text(browserLibraryNotice), findsOneWidget);
  });

  testWidgets('Progresso na web exporta e importa com resumo antes de '
      'aplicar', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = FakeLibraryBackupStore(backup: _backup());
    final files = FakeLibraryFiles(picked: utf8.encode(_backup().encode()));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ProgressScreen(
          viewModel: fakeProgressViewModel(
            backupStore: store,
            libraryFiles: files,
            clock: () => DateTime(2026, 12, 19, 12),
          ),
          isWeb: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sua biblioteca neste navegador'), findsOneWidget);
    expect(find.text(browserLibraryNotice), findsOneWidget);

    await tester.ensureVisible(find.text('Exportar minha biblioteca'));
    await tester.tap(find.text('Exportar minha biblioteca'));
    await tester.pumpAndSettle();
    expect(files.savedName, 'meu-ritmo-biblioteca-2026-12-19.json');

    await tester.ensureVisible(find.text('Importar biblioteca'));
    await tester.tap(find.text('Importar biblioteca'));
    await tester.pumpAndSettle();
    expect(find.text('Importar biblioteca?'), findsOneWidget);
    expect(find.textContaining('1 texto'), findsOneWidget);
    expect(find.textContaining('1 em andamento'), findsOneWidget);
    expect(store.imported, isNull);

    await tester.tap(find.text('Importar biblioteca').last);
    await tester.pumpAndSettle();
    expect(store.imported?.texts.single.id, 'import-1');
    expect(find.textContaining('Biblioteca importada'), findsOneWidget);
  });

  testWidgets('Progresso fora da web não mostra a seção da biblioteca', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ProgressScreen(viewModel: fakeProgressViewModel()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sua biblioteca neste navegador'), findsNothing);
  });
}
