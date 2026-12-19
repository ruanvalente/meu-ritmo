import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/app.dart';
import 'package:meu_ritmo/src/app/onboarding_view_model.dart';
import 'package:meu_ritmo/src/core/design/colors.dart';
import 'package:meu_ritmo/src/core/greeting/greeting_name_view_model.dart';
import 'package:meu_ritmo/src/core/theme/appearance_preference.dart';
import 'package:meu_ritmo/src/core/theme/appearance_store.dart';
import 'package:meu_ritmo/src/core/theme/appearance_view_model.dart';
import 'package:meu_ritmo/src/features/import/viewmodels/import_view_model.dart';
import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/configure_reading_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/session_view_model.dart';

import '../fakes/fake_comprehension_repository.dart';
import '../fakes/fake_first_run_store.dart';
import '../fakes/fake_greeting_name_store.dart';
import '../fakes/fake_import.dart';
import '../fakes/fake_progress.dart';
import '../fakes/fake_reader.dart';
import '../fakes/fake_session_repository.dart';
import '../fakes/fake_text_repository.dart';
import '../fakes/library_fixtures.dart';

class _FakeAppearanceStore implements AppearanceStore {
  AppearancePreference stored = AppearancePreference.system;

  @override
  Future<AppearancePreference> read() async => stored;

  @override
  Future<void> save(AppearancePreference preference) async {
    stored = preference;
  }
}

MeuRitmoApp _app(AppearanceViewModel appearance, {required bool isWeb}) {
  return MeuRitmoApp(
    appearanceViewModel: appearance,
    isWeb: isWeb,
    onboardingViewModel: OnboardingViewModel(FakeFirstRunStore(), seen: true),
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

Color _scaffoldBackground(WidgetTester tester) {
  final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
  return scaffold.backgroundColor ??
      Theme.of(tester.element(find.byType(Scaffold).first))
          .scaffoldBackgroundColor;
}

void main() {
  // Janela de desktop web: no tamanho padrão do teste (800x600) a
  // prateleira da Home estoura com a fonte de teste, sem relação
  // com o tema.
  void desktopWindow(WidgetTester tester) {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('Sistema segue o tema da plataforma e muda junto (#69)', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    desktopWindow(tester);
    final appearance = AppearanceViewModel(
      _FakeAppearanceStore(),
      syncShell: (_) {},
    );
    addTearDown(appearance.dispose);

    await tester.pumpWidget(_app(appearance, isWeb: true));
    await tester.pumpAndSettle();
    expect(_scaffoldBackground(tester), AppColorsDark.bg);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(_scaffoldBackground(tester), AppColors.bg);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Escuro fixa mesmo com a plataforma clara; Aparência na '
      'Home web troca para Claro (#69)', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    desktopWindow(tester);
    final appearance = AppearanceViewModel(
      _FakeAppearanceStore(),
      initial: AppearancePreference.dark,
      syncShell: (_) {},
    );
    addTearDown(appearance.dispose);

    await tester.pumpWidget(_app(appearance, isWeb: true));
    await tester.pumpAndSettle();
    expect(_scaffoldBackground(tester), AppColorsDark.bg);
    expect(find.bySemanticsLabel('Aparência'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Aparência'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Claro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();

    expect(appearance.preference, AppearancePreference.light);
    expect(_scaffoldBackground(tester), AppColors.bg);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fora da web não há entrada Aparência (#69)', (tester) async {
    final appearance = AppearanceViewModel(
      _FakeAppearanceStore(),
      syncShell: (_) {},
    );
    addTearDown(appearance.dispose);

    await tester.pumpWidget(_app(appearance, isWeb: false));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Aparência'), findsNothing);
    expect(find.bySemanticsLabel('Progresso'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
