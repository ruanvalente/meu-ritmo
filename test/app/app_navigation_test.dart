import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/app/app.dart';
import 'package:meu_ritmo/src/app/greeting_name_view_model.dart';
import 'package:meu_ritmo/src/app/onboarding_view_model.dart';
import 'package:meu_ritmo/src/features/import/viewmodels/import_view_model.dart';
import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';

import '../fakes/fake_first_run_store.dart';
import '../fakes/fake_greeting_name_store.dart';
import '../fakes/fake_import.dart';
import '../fakes/fake_text_repository.dart';
import '../fakes/library_fixtures.dart';

MeuRitmoApp _buildApp() {
  return MeuRitmoApp(
    onboardingViewModel: OnboardingViewModel(FakeFirstRunStore(), seen: true),
    greetingNameViewModel: GreetingNameViewModel(FakeGreetingNameStore()),
    libraryViewModel: LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(2)),
      ),
    ),
    createImportViewModel: () =>
        ImportViewModel(FakeImportRepository(), FakeImportFiles()),
  );
}

void main() {
  testWidgets('tocar um texto abre Configurar Leitura (MR-05)', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Pronto 0'),
      100,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pronto 0'));
    await tester.pumpAndSettle();

    expect(
      find.text('Configurar Leitura — a implementar (MR-05).'),
      findsOneWidget,
    );
  });

  testWidgets('"+ Novo texto" abre Importar (MR-04)', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Novo texto'));
    await tester.pumpAndSettle();

    expect(find.text('Importar'), findsOneWidget);
    expect(find.text('Colar texto'), findsOneWidget);
    expect(find.text('Abrir PDF'), findsOneWidget);
    expect(find.text('Foto da página'), findsOneWidget);
    expect(find.text('Texto pronto'), findsOneWidget);
  });

  testWidgets('"Progresso" abre Progresso/Relatório (MR-09)', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Progresso'));
    await tester.pumpAndSettle();

    expect(
      find.text('Progresso/Relatório — a implementar (MR-09).'),
      findsOneWidget,
    );
  });

  testWidgets('"Apoie" abre Apoie (MR-10)', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Apoie'));
    await tester.pumpAndSettle();

    expect(find.text('Apoie — a implementar (MR-10).'), findsOneWidget);
  });

  testWidgets('a rota provisória abre e volta sem animar', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData.fromView(tester.view)
            .copyWith(disableAnimations: true),
        child: _buildApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Pronto 0'),
      100,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pronto 0'));
    await tester.pump();
    final placeholder = find.text(
      'Configurar Leitura — a implementar (MR-05).',
    );
    expect(placeholder, findsOneWidget);
    final route = ModalRoute.of(tester.element(placeholder))!;
    expect(route.transitionDuration, Duration.zero);
    expect(route.reverseTransitionDuration, Duration.zero);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Olá.'), findsOneWidget);
    expect(placeholder, findsNothing);
  });
}
