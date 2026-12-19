import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/responsive_layout.dart';
import 'package:meu_ritmo/src/features/library/domain/library_text.dart';
import 'package:meu_ritmo/src/features/library/presentation/screens/library_screen.dart';
import 'package:meu_ritmo/src/features/library/presentation/widgets/text_card.dart';
import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';

import '../../fakes/fake_text_repository.dart';
import '../../fakes/library_fixtures.dart';

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required bool isWeb,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 2400);
  addTearDown(tester.view.reset);
  final viewModel = LibraryViewModel(
    FakeTextRepository(
      snapshot: librarySnapshot(
        myTexts: myFixtures(7),
        readyTexts: readyFixtures(10),
        continueText: myFixtures(1).first,
      ),
    ),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData.fromView(tester.view)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: ResponsiveColumn(
          isWeb: isWeb,
          child: LibraryScreen(
            viewModel: viewModel,
            isWeb: isWeb,
            onNewText: () {},
            onOpenText: (LibraryText _) {},
            onOpenProgress: () {},
            onOpenSupport: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('desktop web: grade de 3 colunas com todos os textos', (
    tester,
  ) async {
    await _pump(tester, width: 1440, isWeb: true);

    // Continuar (1) + Meus textos (7) + Textos prontos (10), sem
    // rolagem lateral e sem botão de expandir.
    expect(find.byType(TextCard), findsNWidgets(18));
    // A única rolagem lateral restante é a dos chips de filtro.
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ListView && widget.scrollDirection == Axis.horizontal,
      ),
      findsOneWidget,
    );
    expect(find.text('Ver todos'), findsNothing);
    expect(find.text('Ver os 10 textos'), findsNothing);

    // Primeira fileira de Meus textos: 3 cartões no mesmo topo,
    // dentro da coluna de 720; o quarto cai para a fileira seguinte.
    final cards = find.byType(TextCard);
    final first = tester.getTopLeft(cards.at(1));
    expect(tester.getTopLeft(cards.at(2)).dy, first.dy);
    expect(tester.getTopLeft(cards.at(3)).dy, first.dy);
    expect(tester.getTopLeft(cards.at(4)).dy, greaterThan(first.dy));
    expect(first.dx, greaterThanOrEqualTo((1440 - 720) / 2));
    expect(tester.getSize(cards.at(1)).width, closeTo((720 - 64) / 3, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet web: prateleira rolável como no app', (tester) async {
    await _pump(tester, width: 768, isWeb: true);

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ListView && widget.scrollDirection == Axis.horizontal,
      ),
      findsWidgets,
    );
    expect(find.text('Ver os 10 textos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nativo largo: prateleira, sem grade', (tester) async {
    await _pump(tester, width: 1440, isWeb: false);

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ListView && widget.scrollDirection == Axis.horizontal,
      ),
      findsWidgets,
    );
    expect(find.text('Ver os 10 textos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop web com fonte grande: 1 coluna, sem corte', (
    tester,
  ) async {
    await _pump(tester, width: 1440, isWeb: true, textScale: 2);

    final cards = find.byType(TextCard);
    expect(
      tester.getTopLeft(cards.at(2)).dy,
      greaterThan(tester.getTopLeft(cards.at(1)).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
