import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/onboarding_screen.dart';
import 'package:meu_ritmo/src/app/onboarding_view_model.dart';
import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/spacing.dart';
import 'package:meu_ritmo/src/core/greeting/greeting_name_view_model.dart';

import '../fakes/fake_first_run_store.dart';
import '../fakes/fake_greeting_name_store.dart';

Widget _buildApp(
  OnboardingViewModel viewModel, {
  double textScale = 1,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    builder: (context, child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
        ),
        child: child!,
      );
    },
    home: OnboardingScreen(
      viewModel: viewModel,
      greetingNameViewModel: GreetingNameViewModel(FakeGreetingNameStore()),
    ),
  );
}

Future<void> _advance(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Avançar'));
  await tester.pumpAndSettle();
}

void main() {
  group('Onboarding em 3 passos (DESIGN.md §4.1, G-NI-01)', () {
    testWidgets('passos com textos exatos, avançar até Começar marca seen', (
      tester,
    ) async {
      final store = FakeFirstRunStore();
      final viewModel = OnboardingViewModel(store, seen: false);
      await tester.pumpWidget(_buildApp(viewModel));
      await tester.pumpAndSettle();

      expect(find.text('Leia no seu ritmo.'), findsOneWidget);
      expect(
        find.text(
          'Escolha um texto e leia por 5, 10 ou 15 minutos, sem pressa.',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Passo 1 de 3'), findsOneWidget);
      expect(find.text('Pular'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(viewModel.seen, isFalse);

      await _advance(tester);
      expect(find.text('Ouça e acompanhe.'), findsOneWidget);
      expect(
        find.text(
          'A voz lê em português e destaca cada palavra. '
          'Você pode pausar quando quiser.',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Passo 2 de 3'), findsOneWidget);
      expect(find.text('Pular'), findsOneWidget);

      await _advance(tester);
      expect(find.text('Como posso te chamar?'), findsOneWidget);
      expect(
        find.text('Se quiser, eu te chamo pelo nome aqui no app. É opcional.'),
        findsOneWidget,
      );
      expect(find.text('Nome ou apelido (opcional)'), findsOneWidget);
      expect(
        find.text(
          'Fica só neste aparelho, sem conta e sem envio. '
          'Você pode apagar quando quiser.',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Passo 3 de 3'), findsOneWidget);
      expect(find.text('Prefiro não dizer'), findsOneWidget);
      expect(find.text('Começar'), findsOneWidget);

      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();

      expect(viewModel.seen, isTrue);
      expect(store.seen, isTrue);
    });

    for (var step = 0; step < 3; step++) {
      testWidgets('Pular no passo ${step + 1} marca seen direto', (
        tester,
      ) async {
        final store = FakeFirstRunStore();
        final viewModel = OnboardingViewModel(store, seen: false);
        await tester.pumpWidget(_buildApp(viewModel));
        await tester.pumpAndSettle();

        for (var index = 0; index < step; index++) {
          await _advance(tester);
        }
        await tester.tap(find.text(step == 2 ? 'Prefiro não dizer' : 'Pular'));
        await tester.pumpAndSettle();

        expect(viewModel.seen, isTrue);
        expect(store.seen, isTrue);
      });
    }

    testWidgets('falha de escrita da flag não bloqueia a entrada', (
      tester,
    ) async {
      final viewModel = OnboardingViewModel(
        FailingWriteFirstRunStore(),
        seen: false,
      );
      await tester.pumpWidget(_buildApp(viewModel));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pular'));
      await tester.pumpAndSettle();

      expect(viewModel.seen, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'alvos: Pular ≥ 48, Avançar pílula de 56, Começar ≥ 56 de altura',
      (tester) async {
        final viewModel = OnboardingViewModel(FakeFirstRunStore(), seen: false);
        await tester.pumpWidget(_buildApp(viewModel));
        await tester.pumpAndSettle();

        final skip = tester.getSize(find.widgetWithText(TextButton, 'Pular'));
        expect(skip.width, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
        expect(skip.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));

        final advance = tester.getSize(
          find.widgetWithText(ElevatedButton, 'Avançar'),
        );
        expect(advance.width, greaterThan(AppSpacing.primaryButtonMinHeight));
        expect(advance.height, AppSpacing.primaryButtonMinHeight);

        await _advance(tester);
        await _advance(tester);
        final start = tester.getSize(
          find.widgetWithText(ElevatedButton, 'Começar'),
        );
        expect(start.height, greaterThanOrEqualTo(56));
        final labelCenter = tester.getCenter(find.text('Começar'));
        final buttonCenter = tester.getCenter(
          find.widgetWithText(ElevatedButton, 'Começar'),
        );
        expect((labelCenter.dy - buttonCenter.dy).abs(), lessThanOrEqualTo(1));
      },
    );

    testWidgets('reduced motion: troca de passo sem animação pendente', (
      tester,
    ) async {
      final viewModel = OnboardingViewModel(FakeFirstRunStore(), seen: false);
      await tester.pumpWidget(_buildApp(viewModel, disableAnimations: true));
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('Avançar'));
      await tester.pump();

      expect(find.text('Ouça e acompanhe.'), findsOneWidget);
      expect(find.text('Leia no seu ritmo.'), findsNothing);
    });
  });

  group('Onboarding rolável (DESIGN.md §6, UX-18)', () {
    testWidgets(
      'paisagem com texto a 200%: rola e os controles são alcançáveis',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.physicalSize = const Size(800, 320);
        tester.view.devicePixelRatio = 1;

        final viewModel = OnboardingViewModel(FakeFirstRunStore(), seen: false);
        await tester.pumpWidget(_buildApp(viewModel, textScale: 2));
        await tester.pumpAndSettle();

        expect(find.text('Pular'), findsOneWidget);
        expect(find.bySemanticsLabel('Avançar'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _advance(tester);
        await _advance(tester);
        expect(find.text('Começar'), findsOneWidget);
        await tester.tap(find.text('Começar'));
        await tester.pumpAndSettle();

        expect(viewModel.seen, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('360 dp a 200% no passo 3 sem transbordar', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;

    final viewModel = OnboardingViewModel(FakeFirstRunStore(), seen: false);
    await tester.pumpWidget(_buildApp(viewModel, textScale: 2));
    await tester.pumpAndSettle();
    await _advance(tester);
    await _advance(tester);

    expect(find.text('Começar'), findsOneWidget);
    expect(find.text('Prefiro não dizer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
