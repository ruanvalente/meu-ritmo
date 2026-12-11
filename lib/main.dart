import 'package:material_ui/material_ui.dart';

import 'src/app/app.dart';
import 'src/app/onboarding_view_model.dart';
import 'src/core/storage/database_backup_exclusion.dart';
import 'src/core/storage/first_run_store.dart';
import 'src/core/storage/shared_preferences_first_run_store.dart';
import 'src/features/library/data/ready_texts_source.dart';
import 'src/features/library/data/sqflite_text_repository.dart';
import 'src/features/library/viewmodels/library_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const store = SharedPreferencesFirstRunStore();
  final seen = await _loadSeenFlag(store);
  final libraryViewModel = LibraryViewModel(
    SqfliteTextRepository(
      readyTextsSource: AssetReadyTextsSource(),
      prepareStorage: excludeDatabaseFromBackup,
    ),
  );
  runApp(
    MeuRitmoApp(
      onboardingViewModel: OnboardingViewModel(store, seen: seen),
      libraryViewModel: libraryViewModel,
    ),
  );
}

Future<bool> _loadSeenFlag(FirstRunStore store) async {
  try {
    return await store.hasSeenOnboarding();
  } on Exception {
    // Se a leitura da flag falhar no arranque, mostra-se o Onboarding e o
    // app segue — sem estado de erro visível.
    return false;
  }
}
