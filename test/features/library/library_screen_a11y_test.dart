import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/spacing.dart';
import 'package:meu_ritmo/src/features/library/presentation/screens/library_screen.dart';
import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';

import '../../fakes/app_fonts.dart';
import '../../fakes/fake_text_repository.dart';
import '../../fakes/library_fixtures.dart';

void main() {
  setUpAll(loadAppFonts);
  testWidgets('headers, botões e cartões expõem semântica', (tester) async {
    final handle = tester.ensureSemantics();

    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(2)),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: LibraryScreen(
          viewModel: viewModel,
          onNewText: () {},
          onOpenText: (_) {},
          onOpenProgress: () {},
          onOpenSupport: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final greeting = tester.getSemantics(find.text('Olá.'));
    expect(greeting.getSemanticsData().flagsCollection.isHeader, isTrue);
    expect(
      greeting.label,
      matches(
        RegExp(
          r'^Olá\. (Bom dia|Boa tarde|Boa noite)\. '
          r'O que você quer ler hoje\?$',
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text('Textos prontos').last),
      isSemantics(isHeader: true, label: 'Textos prontos'),
    );
    expect(
      tester.getSemantics(find.widgetWithText(TextButton, 'Progresso')),
      isSemantics(isButton: true, label: 'Progresso'),
    );
    expect(
      tester.getSemantics(find.widgetWithText(TextButton, 'Apoie')),
      isSemantics(isButton: true, label: 'Apoie'),
    );
    expect(
      tester.getSemantics(find.widgetWithText(TextButton, 'Pronto 0')),
      isSemantics(
        isButton: true,
        isFocusable: true,
        hasTapAction: true,
        label: 'Pronto 0. 6 trechos, cerca de 2 minutos.',
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Todos')),
      isSemantics(isButton: true, isSelected: true, label: 'Todos'),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Meus textos').first),
      isSemantics(isButton: true, isSelected: false, label: 'Meus textos'),
    );

    handle.dispose();
  });

  testWidgets('ações do cabeçalho cabem em celular com texto a 200%', (
    tester,
  ) async {
    const phoneSize = Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = phoneSize;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final viewModel = LibraryViewModel(
      FakeTextRepository(snapshot: librarySnapshot()),
    );
    addTearDown(viewModel.dispose);
    final opened = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: LibraryScreen(
          viewModel: viewModel,
          onNewText: () {},
          onOpenText: (_) {},
          onOpenProgress: () => opened.add('Progresso'),
          onOpenSupport: () => opened.add('Apoie'),
        ),
      ),
    );
    expect(find.byKey(const Key('library-skeleton')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('library-skeleton')), findsNothing);
    expect(tester.takeException(), isNull);

    for (final label in ['Progresso', 'Apoie']) {
      final button = find.widgetWithText(TextButton, label);
      final bounds = tester.getRect(button);
      expect(bounds.left, greaterThanOrEqualTo(0));
      expect(bounds.right, lessThanOrEqualTo(phoneSize.width));
      expect(bounds.width, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      expect(bounds.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      await tester.tap(button);
    }
    expect(opened, ['Progresso', 'Apoie']);
  });

  // QA-19-NS-01: rolagem vertical única — a saudação cresce a 200%
  // empurrando busca/chips/prateleiras, sem corte nem scroll aninhado;
  // só o "+ Novo texto" fica fixo.
  for (final name in <String?>['Maria Clara de Souza', null]) {
    testWidgets(
      '360×800 a 200% ${name == null ? 'sem nome' : 'com nome longo'}: '
      'saudação inteira, busca e chips alcançáveis na rolagem principal',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final viewModel = LibraryViewModel(
          FakeTextRepository(
            snapshot: librarySnapshot(
              continueText: libraryText(
                id: 'continuar',
                titulo: 'A Cigarra e a Formiga',
                totalTrechos: 40,
                trechosConcluidos: 18,
                posicaoBloco: 18,
                minutosRestantes: 11,
                minutosTotais: 20,
              ),
              myTexts: myFixtures(2),
              readyTexts: readyFixtures(2),
            ),
          ),
        );
        addTearDown(viewModel.dispose);
        var newText = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: LibraryScreen(
              viewModel: viewModel,
              greetingName: ValueNotifier<String?>(name),
              clock: () => DateTime(2026, 12, 12, 15),
              onNewText: () => newText++,
              onOpenText: (_) {},
              onOpenProgress: () {},
              onOpenSupport: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final verticalScrollables = find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        );
        expect(verticalScrollables, findsOneWidget);

        final firstLine = tester.getRect(
          find.text(name == null ? 'Olá.' : 'Olá, Maria Clara de Souza.'),
        );
        final secondLine = tester.getRect(
          find.text('Boa tarde. O que você quer ler hoje?'),
        );
        final search = tester.getRect(find.byType(TextField));
        final chip = tester.getRect(find.widgetWithText(TextButton, 'Todos'));
        final shelf = tester.getRect(find.text('Continuar lendo').last);
        final novoTexto = find.widgetWithText(ElevatedButton, '+ Novo texto');
        final novoRect = tester.getRect(novoTexto);

        // Sem corte nem sobreposição: cada bloco começa depois do
        // anterior na rolagem única. Com a marca e a saudação
        // serifada do novo padrão (issue #29), a 200% e nome longo a
        // saudação empurra busca/chips para baixo da primeira tela —
        // a fonte de teste é bem mais larga que a Atkinson/Noto do
        // aparelho — e tudo continua alcançável rolando, como
        // verificado abaixo.
        expect(secondLine.top, greaterThanOrEqualTo(firstLine.bottom));
        expect(search.top, greaterThanOrEqualTo(secondLine.bottom));
        expect(chip.top, greaterThanOrEqualTo(search.bottom));
        expect(shelf.top, greaterThanOrEqualTo(chip.bottom));
        expect(
          novoRect.height,
          greaterThanOrEqualTo(AppSpacing.primaryButtonMinHeight),
        );

        // Busca e chips alcançáveis rolando a região principal e
        // tocáveis quando visíveis, sem scroll aninhado.
        await tester.scrollUntilVisible(
          find.byType(TextField),
          100,
          scrollable: verticalScrollables,
        );
        await tester.pumpAndSettle();
        final visibleSearch = tester.getRect(find.byType(TextField));
        expect(visibleSearch.top, greaterThanOrEqualTo(0));
        expect(visibleSearch.bottom, lessThanOrEqualTo(novoRect.top));
        await tester.scrollUntilVisible(
          find.widgetWithText(TextButton, 'Todos'),
          100,
          scrollable: verticalScrollables,
        );
        await tester.pumpAndSettle();
        final visibleChip = tester.getRect(
          find.widgetWithText(TextButton, 'Todos'),
        );
        expect(visibleChip.top, greaterThanOrEqualTo(0));
        expect(visibleChip.bottom, lessThanOrEqualTo(novoRect.top));
        await tester.tap(find.widgetWithText(TextButton, 'Todos'));
        await tester.pumpAndSettle();

        // Prateleiras alcançáveis na mesma rolagem, com o
        // "+ Novo texto" parado no mesmo lugar e tocável.
        await tester.scrollUntilVisible(
          find.text('Textos prontos').last,
          200,
          scrollable: verticalScrollables,
        );
        await tester.pumpAndSettle();
        final readyShelf = tester.getRect(find.text('Textos prontos').last);
        expect(readyShelf.top, lessThan(novoRect.top));
        expect(readyShelf.bottom, greaterThan(0));
        expect(tester.getRect(novoTexto), novoRect);
        await tester.tap(novoTexto);
        expect(newText, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('360×800 a 100%: layout normal preservado e botão fixo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(
          continueText: libraryText(
            id: 'continuar',
            titulo: 'A Cigarra e a Formiga',
            totalTrechos: 40,
            trechosConcluidos: 18,
            posicaoBloco: 18,
            minutosRestantes: 11,
            minutosTotais: 20,
          ),
          myTexts: myFixtures(2),
          readyTexts: readyFixtures(2),
        ),
      ),
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: LibraryScreen(
          viewModel: viewModel,
          greetingName: ValueNotifier<String?>('Maria'),
          clock: () => DateTime(2026, 12, 12, 9),
          onNewText: () {},
          onOpenText: (_) {},
          onOpenProgress: () {},
          onOpenSupport: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final greeting = tester.getRect(find.text('Olá, Maria.'));
    final search = tester.getRect(find.byType(TextField));
    final chip = tester.getRect(find.widgetWithText(TextButton, 'Todos'));
    final shelf = tester.getRect(find.text('Continuar lendo').last);
    final novoRect = tester.getRect(
      find.widgetWithText(ElevatedButton, '+ Novo texto'),
    );
    expect(greeting.left, AppSpacing.marginPhone);
    expect(search.left, AppSpacing.marginPhone);
    expect(search.top, greaterThan(greeting.bottom));
    expect(chip.top, greaterThanOrEqualTo(search.bottom));
    expect(shelf.top, greaterThanOrEqualTo(chip.bottom));
    expect(shelf.bottom, lessThanOrEqualTo(novoRect.top));
    expect(novoRect.height, AppSpacing.primaryButtonMinHeight);
    expect(novoRect.bottom, 800 - AppSpacing.marginPhone);
    expect(tester.takeException(), isNull);
  });

  testWidgets('360 dp a 200% e modo escuro sem transbordar', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(
          myTexts: myFixtures(5),
          readyTexts: readyFixtures(10),
        ),
      ),
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: LibraryScreen(
          viewModel: viewModel,
          onNewText: () {},
          onOpenText: (_) {},
          onOpenProgress: () {},
          onOpenSupport: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
