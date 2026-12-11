import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:meu_ritmo/src/core/storage/shared_preferences_first_run_store.dart';

void main() {
  test('flag começa false e markOnboardingSeen grava true', () async {
    SharedPreferences.setMockInitialValues({});
    const store = SharedPreferencesFirstRunStore();

    expect(await store.hasSeenOnboarding(), isFalse);

    await store.markOnboardingSeen();

    expect(await store.hasSeenOnboarding(), isTrue);
    expect(await store.hasSeenOnboarding(), isTrue);
  });
}
