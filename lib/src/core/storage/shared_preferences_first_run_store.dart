import 'package:shared_preferences/shared_preferences.dart';

import 'first_run_store.dart';

class SharedPreferencesFirstRunStore implements FirstRunStore {
  const SharedPreferencesFirstRunStore();

  static const String _key = 'onboarding_seen_v1';

  @override
  Future<bool> hasSeenOnboarding() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_key) ?? false;
  }

  @override
  Future<void> markOnboardingSeen() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_key, true);
  }
}
