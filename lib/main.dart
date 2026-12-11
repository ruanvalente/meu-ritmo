import 'package:material_ui/material_ui.dart';

import 'src/app/app.dart';
import 'src/app/onboarding_view_model.dart';
import 'src/core/storage/first_run_store.dart';
import 'src/core/storage/shared_preferences_first_run_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const store = SharedPreferencesFirstRunStore();
  final seen = await _loadSeenFlag(store);
  runApp(MeuRitmoApp(viewModel: OnboardingViewModel(store, seen: seen)));
}

Future<bool> _loadSeenFlag(FirstRunStore store) async {
  try {
    return await store.hasSeenOnboarding();
  } on Exception {
    // Recuperação definida (T-04): se a leitura falhar no arranque,
    // mostra-se o Onboarding e o app segue — sem estado de erro visível.
    return false;
  }
}
