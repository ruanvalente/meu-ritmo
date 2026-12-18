import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' show deleteDatabase;

import 'package:meu_ritmo/src/app/app.dart';
import 'package:meu_ritmo/src/app/onboarding_view_model.dart';
import 'package:meu_ritmo/src/core/greeting/greeting_name_view_model.dart';
import 'package:meu_ritmo/src/core/storage/database_backup_exclusion.dart';
import 'package:meu_ritmo/src/core/storage/shared_preferences_first_run_store.dart';
import 'package:meu_ritmo/src/core/storage/shared_preferences_greeting_name_store.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_timer.dart';
import 'package:meu_ritmo/src/features/import/viewmodels/import_view_model.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_source.dart';
import 'package:meu_ritmo/src/features/library/data/sqflite_text_repository.dart';
import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';
import 'package:meu_ritmo/src/features/progress/viewmodels/progress_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/configure_reading_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/session_view_model.dart';
import 'package:meu_ritmo/src/features/settings/data/shared_preferences_reading_preferences_store.dart';

import 'fakes.dart';
import 'fixtures.dart';

const testTimeout = Timeout(Duration(minutes: 3));

/// App montado pelo harness, com os controles que o teste dirige:
/// o relógio falso da sessão e os timers criados a cada Sessão.
class TestApp {
  const TestApp({
    required this.clock,
    required this.sessionTimers,
    required this.reportSharer,
  });

  final FakeClock clock;
  final List<SessionTimer> sessionTimers;
  final FakeReportSharer reportSharer;

  SessionTimer get currentTimer => sessionTimers.last;

  void expireCurrentSession() {
    clock.advance(const Duration(minutes: 5));
    currentTimer.checkNow();
  }
}

/// Limpa o estado local real antes de cada teste: preferências,
/// banco com nome próprio do teste e área de transferência vazia
/// (colar nunca depende do que o aparelho tinha copiado).
Future<void> resetLocalData({
  required String databaseName,
  bool seenOnboarding = false,
  String? greetingName,
}) async {
  final preferences = await SharedPreferences.getInstance();
  await preferences.clear();
  await deleteDatabase(databaseName);
  await Clipboard.setData(const ClipboardData(text: ''));
  if (seenOnboarding) {
    await const SharedPreferencesFirstRunStore().markOnboardingSeen();
  }
  if (greetingName != null) {
    await const SharedPreferencesGreetingNameStore().saveGreetingName(
      greetingName,
    );
  }
}

/// `disableAnimations` de verdade no `MediaQuery` do app: um
/// `MediaQuery` por fora do `MaterialApp` seria substituído pelo
/// `View` interno, então o valor entra pela plataforma, que é de
/// onde o `MediaQueryData.fromView` lê.
void disableAnimations(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Monta o app espelhando `lib/main.dart`, com banco sqflite e
/// `shared_preferences` reais e só as bordas do aparelho falsas
/// (voz, arquivos, partilha e relógio da sessão). Deixa o app na
/// Home, já passado o Splash.
Future<TestApp> pumpTestApp(
  WidgetTester tester, {
  required String databaseName,
  String? greetingName,
}) async {
  disableAnimations(tester);
  await resetLocalData(
    databaseName: databaseName,
    seenOnboarding: true,
    greetingName: greetingName,
  );
  final clock = FakeClock();
  final sessionTimers = <SessionTimer>[];
  final reportSharer = FakeReportSharer();
  final speechEngine = FakeSpeechEngine();
  const nameStore = SharedPreferencesGreetingNameStore();
  const preferencesStore = SharedPreferencesReadingPreferencesStore();
  final repository = SqfliteTextRepository(
    readyTextsSource: AssetReadyTextsSource(),
    databasePath: databaseName,
    prepareStorage: excludeDatabaseFromBackup,
  );
  final greetingNameViewModel = GreetingNameViewModel(
    nameStore,
    initialName: greetingName,
  );
  await tester.pumpWidget(
    MeuRitmoApp(
      onboardingViewModel: OnboardingViewModel(
        const SharedPreferencesFirstRunStore(),
        seen: true,
      ),
      greetingNameViewModel: greetingNameViewModel,
      libraryViewModel: LibraryViewModel(repository),
      createImportViewModel: () =>
          ImportViewModel(repository, FakeImportFiles()),
      createConfigureViewModel: (textId) => ConfigureReadingViewModel(
        textId: textId,
        readerRepository: repository,
        preferencesStore: preferencesStore,
        speechEngine: speechEngine,
      ),
      createSessionViewModel: (opening) {
        final timer = SessionTimer(
          duration: Duration(minutes: opening.preferences.durationMinutes),
          clock: clock.call,
          tickInterval: const Duration(days: 1),
        );
        sessionTimers.add(timer);
        return SessionViewModel(
          opening: opening,
          positionSaver: repository,
          sessionRepository: repository,
          comprehensionRepository: repository,
          speechEngine: speechEngine,
          preferencesStore: preferencesStore,
          timer: timer,
        );
      },
      createProgressViewModel: () => ProgressViewModel(
        textRepository: repository,
        sessionRepository: repository,
        comprehensionRepository: repository,
        dataEraser: repository,
        reportSharer: reportSharer,
        greetingNameViewModel: greetingNameViewModel,
        preferencesStore: preferencesStore,
      ),
    ),
  );
  await skipSplash(
    tester,
    nextScreenText: greetingName == null ? 'Olá.' : 'Olá, $greetingName.',
  );
  await waitForHome(tester, greetingName: greetingName);
  return TestApp(
    clock: clock,
    sessionTimers: sessionTimers,
    reportSharer: reportSharer,
  );
}

/// Salta a Splash se ela ainda estiver na tela. Num arranque frio
/// lento ela sai sozinha (segura só 1,2 s) antes do primeiro pump
/// do teste: esperar só o texto dela penduraria o teste já na tela
/// seguinte. Por isso espera a Splash OU o marcador da tela
/// seguinte e só toca se a Splash estiver presente.
Future<void> skipSplash(
  WidgetTester tester, {
  required String nextScreenText,
}) async {
  final splash = find.text('Terminar um texto, no seu ritmo.');
  final nextScreen = find.text(nextScreenText);
  await pumpUntilCondition(
    tester,
    () => splash.evaluate().isNotEmpty || nextScreen.evaluate().isNotEmpty,
    description: 'Splash ou "$nextScreenText"',
  );
  if (splash.evaluate().isEmpty) return;
  await tester.tap(splash, warnIfMissed: false);
  await tester.pump();
}

Future<void> waitForHome(WidgetTester tester, {String? greetingName}) async {
  await waitForText(
    tester,
    greetingName == null ? 'Olá.' : 'Olá, $greetingName.',
  );
  await waitForText(tester, 'Textos prontos');
}

/// Espera ativa curta em vez de `pumpAndSettle`, proibido aqui: o
/// respiro calmo da coruja anima sem parar e nunca assenta.
Future<void> pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Não apareceu em $timeout: $finder');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pump();
}

/// Mesma espera ativa do [pumpUntil], para condições que não são
/// um [Finder] (Splash ou tela seguinte, teclado fechado, partilha
/// registrada no fake).
Future<void> pumpUntilCondition(
  WidgetTester tester,
  bool Function() condition, {
  required String description,
  Duration timeout = const Duration(seconds: 10),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Não aconteceu em $timeout: $description');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pump();
}

Future<void> pumpUntilGone(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (finder.evaluate().isNotEmpty) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Não saiu em $timeout: $finder');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pump();
}

Future<void> waitForText(
  WidgetTester tester,
  String text, {
  Duration timeout = const Duration(seconds: 10),
}) => pumpUntil(tester, find.text(text), timeout: timeout);

/// Traz o alvo para a vista antes de tocar: já visível não rola;
/// fora da vista, revela na rolagem que o contém.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  await pumpUntil(tester, finder);
  if (finder.hitTestable().evaluate().isNotEmpty) return;
  await tester.ensureVisible(finder.first);
  await tester.pump();
  if (finder.hitTestable().evaluate().isNotEmpty) return;
  await tester.scrollUntilVisible(
    finder.first,
    120,
    scrollable: find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        )
        .last,
  );
  await tester.pump();
}

Future<void> tapFinder(WidgetTester tester, Finder finder) async {
  await reveal(tester, finder);
  // Com vários candidatos (ex.: o mesmo texto em dois cartões),
  // toca no primeiro que de fato recebe o toque; sem nenhum
  // atingível (semântica fora da vista), mantém o primeiro.
  final hitTestable = finder.hitTestable();
  await tester.tap(
    hitTestable.evaluate().isNotEmpty ? hitTestable.first : finder.first,
  );
  await tester.pump();
}

Future<void> tapText(WidgetTester tester, String text) =>
    tapFinder(tester, find.text(text));

Future<void> typeText(WidgetTester tester, Finder finder, String text) async {
  await reveal(tester, finder);
  await tester.enterText(finder, text);
  await tester.pump();
}

/// Fecha o teclado e espera os insets zerarem de verdade, em vez
/// de um pump fixo: a animação de saída varia por aparelho e um
/// toque durante ela pode cair no teclado ou fora do alvo.
Future<void> dismissKeyboard(WidgetTester tester) async {
  tester.binding.focusManager.primaryFocus?.unfocus();
  await pumpUntilCondition(
    tester,
    () => tester.view.viewInsets.bottom == 0,
    description: 'teclado fechado (viewInsets zerado)',
  );
}

/// Da Home ao Configurar Leitura importando o texto fictício
/// colado, pelo caminho que a pessoa faz.
Future<void> importFixtureText(WidgetTester tester) async {
  await tapText(tester, '+ Novo texto');
  await waitForText(tester, 'Importar');
  await tapText(tester, 'Colar texto');
  await tapText(tester, 'Continuar');
  await waitForText(tester, 'Confira o texto');
  final fields = find.byType(TextField);
  await typeText(tester, fields.at(1), fixtureBody);
  await typeText(tester, fields.at(0), fixtureTitle);
  await dismissKeyboard(tester);
  await reveal(tester, find.textContaining('· 3 trechos'));
  await tapText(tester, 'Continuar');
  await waitForText(tester, 'Configurar Leitura');
  // No smoke a voz é a real e a sondagem dela pode levar segundos.
  await waitForText(tester, fixtureTitle, timeout: const Duration(seconds: 20));
}

Future<void> startReading(
  WidgetTester tester, {
  String position = 'Trecho 1 de 3',
}) async {
  await tapText(tester, 'Começar a ler');
  await waitForText(tester, position);
}
