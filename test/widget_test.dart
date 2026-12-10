import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/app/app.dart';
import 'package:meu_ritmo/src/app/onboarding_view_model.dart';

import 'fakes/fake_first_run_store.dart';

void main() {
  testWidgets('flag false abre no Onboarding sem erro', (tester) async {
    await tester.pumpWidget(
      MeuRitmoApp(
        viewModel: OnboardingViewModel(FakeFirstRunStore(), seen: false),
      ),
    );

    expect(find.text('Leia no seu ritmo.'), findsOneWidget);
    expect(find.text('Pular'), findsOneWidget);
    expect(find.text('Começar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('flag true abre direto na Home/Biblioteca', (tester) async {
    await tester.pumpWidget(
      MeuRitmoApp(
        viewModel: OnboardingViewModel(FakeFirstRunStore(), seen: true),
      ),
    );

    expect(
      find.text('Home/Biblioteca — a implementar (MR-03).'),
      findsOneWidget,
    );
    expect(find.text('Leia no seu ritmo.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pular leva à Home/Biblioteca', (tester) async {
    await tester.pumpWidget(
      MeuRitmoApp(
        viewModel: OnboardingViewModel(FakeFirstRunStore(), seen: false),
      ),
    );

    await tester.tap(find.text('Pular'));
    await tester.pumpAndSettle();

    expect(
      find.text('Home/Biblioteca — a implementar (MR-03).'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pular leva à Home mesmo que a escrita falhe', (tester) async {
    await tester.pumpWidget(
      MeuRitmoApp(
        viewModel: OnboardingViewModel(ThrowingFirstRunStore(), seen: false),
      ),
    );

    await tester.tap(find.text('Pular'));
    await tester.pumpAndSettle();

    expect(
      find.text('Home/Biblioteca — a implementar (MR-03).'),
      findsOneWidget,
    );
    expect(find.text('Leia no seu ritmo.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Começar leva à Home mesmo que a escrita falhe', (tester) async {
    await tester.pumpWidget(
      MeuRitmoApp(
        viewModel: OnboardingViewModel(ThrowingFirstRunStore(), seen: false),
      ),
    );

    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Home/Biblioteca — a implementar (MR-03).'),
      findsOneWidget,
    );
    expect(find.text('Leia no seu ritmo.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Começar leva à Home/Biblioteca', (tester) async {
    await tester.pumpWidget(
      MeuRitmoApp(
        viewModel: OnboardingViewModel(FakeFirstRunStore(), seen: false),
      ),
    );

    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Home/Biblioteca — a implementar (MR-03).'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
