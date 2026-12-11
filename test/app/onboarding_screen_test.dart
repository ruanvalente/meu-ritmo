import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/onboarding_screen.dart';
import 'package:meu_ritmo/src/app/onboarding_view_model.dart';
import 'package:meu_ritmo/src/app/theme/app_theme.dart';

import '../fakes/fake_first_run_store.dart';

void main() {
  group('Onboarding rolável (DESIGN.md §6, UX-18)', () {
    testWidgets(
      'paisagem com texto a 200%: rola e o botão Começar é alcançável',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.physicalSize = const Size(800, 320);
        tester.view.devicePixelRatio = 1;

        final viewModel = OnboardingViewModel(FakeFirstRunStore(), seen: false);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(2),
                ),
                child: child!,
              );
            },
            home: OnboardingScreen(viewModel: viewModel),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(find.text('Começar'), 100);
        await tester.tap(find.text('Começar'));
        await tester.pumpAndSettle();

        expect(viewModel.seen, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
