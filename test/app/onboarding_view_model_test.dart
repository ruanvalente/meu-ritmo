import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/app/onboarding_view_model.dart';

import '../fakes/fake_first_run_store.dart';

void main() {
  group('OnboardingViewModel', () {
    test('markSeen persiste true no store e notifica', () async {
      final store = FakeFirstRunStore();
      final viewModel = OnboardingViewModel(store, seen: false);
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      await viewModel.markSeen();

      expect(await store.hasSeenOnboarding(), isTrue);
      expect(viewModel.seen, isTrue);
      expect(notifications, 1);
    });

    test('falha do store não derruba o ViewModel', () async {
      final viewModel = OnboardingViewModel(
        ThrowingFirstRunStore(),
        seen: false,
      );
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      await viewModel.markSeen();

      expect(viewModel.seen, isFalse);
      expect(notifications, 1);
    });
  });
}
