import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/app/app.dart';
import 'package:meu_ritmo/src/app/onboarding_view_model.dart';
import 'package:meu_ritmo/src/core/greeting/greeting_name_view_model.dart';
import 'package:meu_ritmo/src/core/storage/first_run_store.dart';
import 'package:meu_ritmo/src/features/import/viewmodels/import_view_model.dart';
import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/configure_reading_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/session_view_model.dart';

import 'fakes/fake_comprehension_repository.dart';
import 'fakes/fake_first_run_store.dart';
import 'fakes/fake_greeting_name_store.dart';
import 'fakes/fake_import.dart';
import 'fakes/fake_progress.dart';
import 'fakes/fake_reader.dart';
import 'fakes/fake_session_repository.dart';
import 'fakes/fake_text_repository.dart';
import 'fakes/library_fixtures.dart';

MeuRitmoApp _app({required bool seen, FirstRunStore? store}) {
  return MeuRitmoApp(
    onboardingViewModel: OnboardingViewModel(
      store ?? FakeFirstRunStore(),
      seen: seen,
    ),
    greetingNameViewModel: GreetingNameViewModel(FakeGreetingNameStore()),
    libraryViewModel: LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(1)),
      ),
    ),
    createImportViewModel: () =>
        ImportViewModel(FakeImportRepository(), FakeImportFiles()),
    createConfigureViewModel: (textId) => ConfigureReadingViewModel(
      textId: textId,
      readerRepository: FakeReadingTextRepository(),
      preferencesStore: FakeReadingPreferencesStore(),
      speechEngine: FakeSpeechEngine(),
    ),
    createSessionViewModel: (opening) => SessionViewModel(
      opening: opening,
      positionSaver: FakeTextRepository(),
      sessionRepository: FakeSessionRepository(),
      comprehensionRepository: FakeComprehensionRepository(),
      speechEngine: FakeSpeechEngine(),
    ),
    createProgressViewModel: fakeProgressViewModel,
  );
}

void main() {
  testWidgets('flag false: Splash e depois Onboarding sem erro', (
    tester,
  ) async {
    await tester.pumpWidget(_app(seen: false));

    expect(find.text('Terminar um texto, no seu ritmo.'), findsOneWidget);
    await tester.tap(find.text('Meu Ritmo'));
    await tester.pumpAndSettle();

    expect(find.text('Leia no seu ritmo.'), findsOneWidget);
    expect(find.text('Pular'), findsOneWidget);
    expect(find.bySemanticsLabel('Avançar'), findsOneWidget);
    expect(find.text('Começar'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('flag true: depois da Splash abre na Home/Biblioteca', (
    tester,
  ) async {
    await tester.pumpWidget(_app(seen: true));
    await tester.pumpAndSettle();

    expect(find.text('Olá.'), findsOneWidget);
    expect(find.text('Textos prontos'), findsNWidgets(2));
    expect(find.text('Leia no seu ritmo.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pular leva à Home/Biblioteca', (tester) async {
    await tester.pumpWidget(_app(seen: false));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pular'));
    await tester.pumpAndSettle();

    expect(find.text('Olá.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pular leva à Home mesmo que a escrita falhe', (tester) async {
    await tester.pumpWidget(_app(seen: false, store: ThrowingFirstRunStore()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pular'));
    await tester.pumpAndSettle();

    expect(find.text('Olá.'), findsOneWidget);
    expect(find.text('Leia no seu ritmo.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Começar leva à Home mesmo que a escrita falhe', (tester) async {
    await tester.pumpWidget(_app(seen: false, store: ThrowingFirstRunStore()));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Avançar'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Avançar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();

    expect(find.text('Olá.'), findsOneWidget);
    expect(find.text('Leia no seu ritmo.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Começar leva à Home/Biblioteca', (tester) async {
    await tester.pumpWidget(_app(seen: false));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Avançar'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Avançar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();

    expect(find.text('Olá.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
