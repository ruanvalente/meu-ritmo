import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/spacing.dart';
import 'package:meu_ritmo/src/features/library/presentation/screens/library_screen.dart';
import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';

import '../../fakes/fake_text_repository.dart';
import '../../fakes/library_fixtures.dart';

void main() {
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
      isSemantics(isButton: true),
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
