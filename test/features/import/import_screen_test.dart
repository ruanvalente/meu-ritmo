import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/features/import/domain/import_draft.dart';
import 'package:meu_ritmo/src/features/import/domain/import_files.dart';
import 'package:meu_ritmo/src/features/import/presentation/import_screen.dart';
import 'package:meu_ritmo/src/features/import/viewmodels/import_view_model.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';

import '../../fakes/fake_import.dart';

void main() {
  Future<void> mount(
    WidgetTester tester,
    FakeImportFiles files, {
    FakeImportRepository? repository,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<ImportedText>(
                MaterialPageRoute(
                  builder: (_) => ImportScreen(
                    createViewModel: () => ImportViewModel(
                      repository ?? FakeImportRepository(),
                      files,
                    ),
                  ),
                ),
              ),
              child: const Text('Biblioteca de teste'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Biblioteca de teste'));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String title) async {
    await tester.ensureVisible(find.text(title));
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  Future<void> chooseSource(WidgetTester tester, String title) async {
    await choose(tester, title);
    await choose(tester, 'Continuar');
  }

  testWidgets('prévia do PDF avisa sobre duas colunas e oferece câmera', (
    tester,
  ) async {
    final files = FakeImportFiles(
      pdf: () async => 'Primeira linha.\nSegunda linha.',
      photo: () async =>
          throw const ImportFileException(ImportFileIssue.photoUnreadable),
    );
    await mount(tester, files);
    await chooseSource(tester, 'Abrir PDF');

    expect(find.text('Confira o texto'), findsOneWidget);
    expect(
      find.textContaining('O texto é dividido em trechos curtos.'),
      findsOneWidget,
    );
    expect(find.text('4 palavras · 2 trechos'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('4 palavras · 2 trechos')).semanticsLabel,
      '4 palavras, 2 trechos.',
    );
    expect(find.textContaining('%'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(
      find.text(
        'Em PDFs com duas colunas, o texto pode aparecer fora de ordem.',
      ),
      findsOneWidget,
    );
    await choose(tester, 'Fotografar a página');
    expect(find.text('Tentar outra foto'), findsOneWidget);
    expect(find.text('Colar texto'), findsOneWidget);
  });

  testWidgets('PDF só-imagem conserva Importar com a alternativa de foto', (
    tester,
  ) async {
    final files = FakeImportFiles(
      pdf: () async =>
          throw const ImportFileException(ImportFileIssue.pdfWithoutText),
    );
    await mount(tester, files);
    await chooseSource(tester, 'Abrir PDF');
    expect(find.text('Importar'), findsOneWidget);
    expect(find.text('Fotografar a página'), findsOneWidget);
  });

  testWidgets('PDF ilegível volta à Biblioteca pelo botão de erro', (
    tester,
  ) async {
    final files = FakeImportFiles(
      pdf: () async =>
          throw const ImportFileException(ImportFileIssue.pdfUnreadable),
    );
    await mount(tester, files);
    await chooseSource(tester, 'Abrir PDF');
    expect(find.textContaining('Não consegui abrir esse PDF.'), findsOneWidget);
    await choose(tester, 'Voltar à Biblioteca');
    expect(find.text('Biblioteca de teste'), findsOneWidget);
  });

  testWidgets(
    'colagem descarta o rascunho ao voltar, com texto do sistema a 200%',
    (tester) async {
      tester.view.physicalSize = const Size(320, 560);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => call.method == 'Clipboard.getData'
            ? {'text': 'Texto colado.'}
            : null,
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final store = FakeImportRepository();

      await mount(tester, FakeImportFiles(), repository: store, textScale: 2);
      await chooseSource(tester, 'Colar texto');
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -800),
      );
      await tester.pumpAndSettle();
      expect(find.text('2 palavras · 1 trecho'), findsOneWidget);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -800),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voltar').hitTestable().last);
      await tester.pumpAndSettle();
      expect(find.text('Biblioteca de teste'), findsOneWidget);
      expect(store.saves, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('prévia longa limita grafemas sem cortar o último símbolo', (
    tester,
  ) async {
    const family = '👩‍👩‍👧‍👦';
    await mount(tester, FakeImportFiles(pdf: () async => family * 400));
    await chooseSource(tester, 'Abrir PDF');

    expect(find.text('${family * 240}…'), findsOneWidget);
    expect(find.text(family * 400), findsNothing);
  });

  testWidgets('título inferido respeita a edição manual ao digitar', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await mount(tester, FakeImportFiles());
    await chooseSource(tester, 'Colar texto');
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    final title = fields.at(0);
    final body = fields.at(1);
    await tester.enterText(body, '# Título do texto\nParágrafo.');
    await tester.pump();
    expect(tester.widget<TextField>(title).controller?.text, 'Título do texto');

    await tester.enterText(title, 'Meu título escolhido');
    await tester.enterText(body, '# Título da fonte\nOutro parágrafo.');
    await tester.pump();
    expect(
      tester.widget<TextField>(title).controller?.text,
      'Meu título escolhido',
    );
  });

  testWidgets('colagem atrasada não sobrescreve a prévia do PDF', (
    tester,
  ) async {
    final clipboard = Completer<Map<String, String>>();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async =>
          call.method == 'Clipboard.getData' ? clipboard.future : null,
    );
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await mount(tester, FakeImportFiles(pdf: () async => 'Texto do arquivo.'));
    await chooseSource(tester, 'Colar texto');
    await chooseSource(tester, 'Abrir PDF');

    final title = find.byType(TextField);
    expect(tester.widget<TextField>(title).controller?.text, 'Texto do PDF');
    expect(find.text('Texto do arquivo.'), findsOneWidget);

    clipboard.complete({'text': 'Texto atrasado da área de transferência.'});
    await tester.pumpAndSettle();

    expect(title, findsOneWidget);
    expect(tester.widget<TextField>(title).controller?.text, 'Texto do PDF');
    expect(find.text('Texto do arquivo.'), findsOneWidget);
  });

  testWidgets('só a colagem mais recente pode atualizar o formulário', (
    tester,
  ) async {
    final firstRead = Completer<Map<String, String>>();
    final secondRead = Completer<Map<String, String>>();
    var reads = 0;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method != 'Clipboard.getData') return null;
      return ++reads == 1 ? firstRead.future : secondRead.future;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await mount(tester, FakeImportFiles());
    await chooseSource(tester, 'Colar texto');
    await choose(tester, 'Continuar');
    expect(reads, 2);

    secondRead.complete({'text': 'Texto mais recente.'});
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'Meu título');
    await tester.pump();

    firstRead.complete({'text': 'Conteúdo antigo.'});
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(fields.first).controller?.text,
      'Meu título',
    );
    expect(
      tester.widget<TextField>(fields.last).controller?.text,
      'Texto mais recente.',
    );
  });

  testWidgets('colar texto vazio não mostra contagem zerada', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async =>
          call.method == 'Clipboard.getData' ? {'text': '  '} : null,
    );
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await mount(tester, FakeImportFiles());
    await chooseSource(tester, 'Colar texto');
    expect(find.text('0 palavras · 0 trechos'), findsNothing);
    expect(find.text('Prévia'), findsNothing);
  });

  testWidgets('Texto pronto no catálogo usa a mesma entrada após continuar', (
    tester,
  ) async {
    final draft = ImportDraft(
      origin: TextOrigin.ready,
      title: 'Texto do catálogo',
      readyId: 'catalogo-1',
      body: 'Uma frase.',
    );
    final store = FakeImportRepository(catalog: [draft]);
    await mount(tester, FakeImportFiles(), repository: store);
    final continueButton = find.widgetWithText(ElevatedButton, 'Continuar');
    expect(tester.widget<ElevatedButton>(continueButton).onPressed, isNull);
    await chooseSource(tester, 'Texto pronto');
    await choose(tester, draft.title);
    await choose(tester, 'Continuar');
    expect(store.saves, 1);
    expect(store.savedDraft?.readyId, draft.readyId);
  });

  testWidgets('origens no padrão v2: escolha dita em texto e Continuar', (
    tester,
  ) async {
    await mount(tester, FakeImportFiles());
    expect(find.text('De onde vem o texto?'), findsOneWidget);
    for (final subtitle in [
      'Colar um texto copiado',
      'Um arquivo do aparelho',
      'Fotografar uma página',
      'Um dos textos do app',
    ]) {
      expect(find.text(subtitle), findsOneWidget, reason: subtitle);
    }
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('PDF de 2 colunas: a ordem de leitura'),
      findsOneWidget,
    );
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('Escolhido'), findsNothing);
    final next = find.widgetWithText(ElevatedButton, 'Continuar');
    expect(tester.widget<ElevatedButton>(next).onPressed, isNull);

    await choose(tester, 'Abrir PDF');
    expect(find.text('Escolhido'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(next).onPressed, isNotNull);
    final semantics = tester.getSemantics(find.text('Abrir PDF'));
    expect(semantics.label, contains('Escolhido'));
  });
}
