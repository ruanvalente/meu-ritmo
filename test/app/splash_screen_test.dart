import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/onboarding_screen.dart';
import 'package:meu_ritmo/src/app/onboarding_view_model.dart';
import 'package:meu_ritmo/src/app/splash_screen.dart';
import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/mascot.dart';
import 'package:meu_ritmo/src/core/design/motion.dart';
import 'package:meu_ritmo/src/core/design/splash_layout.dart';
import 'package:meu_ritmo/src/core/design/typography.dart';
import 'package:meu_ritmo/src/core/greeting/greeting_name_view_model.dart';

import '../fakes/fake_first_run_store.dart';
import '../fakes/fake_greeting_name_store.dart';

Widget _splashApp(
  VoidCallback onDone, {
  ThemeData? theme,
  bool disableAnimations = false,
  double textScale = 1,
}) {
  return MaterialApp(
    theme: theme ?? AppTheme.light,
    builder: (context, child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: disableAnimations,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      );
    },
    home: SplashScreen(onDone: onDone),
  );
}

void main() {
  group('Splash (redesign v2, pág. 4; issue #28)', () {
    testWidgets('textos do PDF, coruja respirando e nenhum botão', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_splashApp(() {}));
      await tester.pump();

      expect(find.text('Meu Ritmo'), findsOneWidget);
      expect(find.text('Terminar um texto, no seu ritmo.'), findsOneWidget);
      expect(
        find.text(
          'Importe o seu texto, escolha 5, 10 ou 15 minutos, '
          'ouça e acompanhe palavra por palavra.',
        ),
        findsOneWidget,
      );
      expect(find.text('Importar · Configurar · Ler · Pausar'), findsOneWidget);
      expect(find.text('Grátis · sem assinatura · sem conta'), findsOneWidget);
      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.byType(TextButton), findsNothing);
      expect(find.byType(CalmBreathing), findsOneWidget);
      expect(find.bySemanticsLabel('coruja lendo um livro'), findsOneWidget);
      expect(find.bySemanticsLabel('Pular abertura'), findsOneWidget);

      final title = tester.widget<Text>(
        find.text('Terminar um texto, no seu ritmo.'),
      );
      expect(title.style?.fontFamily, AppTypography.displayFontFamily);

      await tester.pump(SplashLayout.holdDuration);
      await tester.pump(SplashLayout.exitFadeDuration);
      handle.dispose();
    });

    testWidgets('sai sozinha depois da espera breve, com fade', (tester) async {
      var done = false;
      await tester.pumpWidget(_splashApp(() => done = true));
      await tester.pump(SplashLayout.holdDuration);
      expect(done, isFalse);
      await tester.pump(SplashLayout.exitFadeDuration);
      expect(done, isTrue);
    });

    testWidgets('tocar salta sem esperar a espera terminar', (tester) async {
      var done = false;
      await tester.pumpWidget(_splashApp(() => done = true));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Meu Ritmo'));
      await tester.pump(SplashLayout.exitFadeDuration);
      expect(done, isTrue);
    });

    testWidgets('reduced motion: coruja parada e saída instantânea', (
      tester,
    ) async {
      var done = false;
      await tester.pumpWidget(
        _splashApp(() => done = true, disableAnimations: true),
      );
      await tester.pump(const Duration(seconds: 2));
      final transform = tester.widget<Transform>(
        find
            .descendant(
              of: find.byType(CalmBreathing),
              matching: find.byType(Transform),
            )
            .first,
      );
      expect(transform.transform.getMaxScaleOnAxis(), 1.0);

      await tester.tap(find.text('Meu Ritmo'));
      await tester.pump();
      expect(done, isTrue);
    });

    testWidgets('360×640 com fonte a 130% sem transbordar', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(_splashApp(() {}, textScale: 1.3));
      await tester.pump();
      expect(find.text('Terminar um texto, no seu ritmo.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pump(SplashLayout.holdDuration);
      await tester.pump(SplashLayout.exitFadeDuration);
    });

    testWidgets('escuro quente e fonte a 200% sem transbordar', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        _splashApp(() {}, theme: AppTheme.dark, textScale: 2),
      );
      await tester.pump();
      expect(find.text('Terminar um texto, no seu ritmo.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pump(SplashLayout.holdDuration);
      await tester.pump(SplashLayout.exitFadeDuration);
    });
  });

  group('Onboarding no novo padrão (redesign v2, págs. 4–5)', () {
    testWidgets('coruja por passo, título serifado e Avançar com rótulo', (
      tester,
    ) async {
      final viewModel = OnboardingViewModel(FakeFirstRunStore(), seen: false);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: OnboardingScreen(
            viewModel: viewModel,
            greetingNameViewModel: GreetingNameViewModel(
              FakeGreetingNameStore(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      MascotVariant variant() =>
          tester.widget<Mascot>(find.byType(Mascot)).variant;
      expect(variant(), MascotVariant.boasVindas);
      expect(find.byType(CalmBreathing), findsNothing);
      expect(find.text('Avançar'), findsOneWidget);
      final title = tester.widget<Text>(find.text('Leia no seu ritmo.'));
      expect(title.style?.fontFamily, AppTypography.displayFontFamily);

      await tester.tap(find.text('Avançar'));
      await tester.pumpAndSettle();
      expect(variant(), MascotVariant.curiosa);

      await tester.tap(find.text('Avançar'));
      await tester.pumpAndSettle();
      expect(variant(), MascotVariant.principal);
      expect(find.text('Prefiro não dizer'), findsOneWidget);
      expect(find.text('Começar'), findsOneWidget);
    });

    testWidgets('escuro quente renderiza os 3 passos', (tester) async {
      final viewModel = OnboardingViewModel(FakeFirstRunStore(), seen: false);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: OnboardingScreen(
            viewModel: viewModel,
            greetingNameViewModel: GreetingNameViewModel(
              FakeGreetingNameStore(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Avançar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Avançar'));
      await tester.pumpAndSettle();
      expect(find.text('Como posso te chamar?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
