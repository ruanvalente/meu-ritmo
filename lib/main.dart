import 'package:material_ui/material_ui.dart';

import 'src/app/app.dart';
import 'src/app/greeting_name_view_model.dart';
import 'src/app/onboarding_view_model.dart';
import 'src/core/storage/database_backup_exclusion.dart';
import 'src/core/storage/first_run_store.dart';
import 'src/core/storage/greeting_name_store.dart';
import 'src/core/storage/shared_preferences_first_run_store.dart';
import 'src/core/storage/shared_preferences_greeting_name_store.dart';
import 'src/features/import/data/mobile_import_files.dart';
import 'src/features/import/viewmodels/import_view_model.dart';
import 'src/features/library/data/ready_texts_source.dart';
import 'src/features/library/data/sqflite_text_repository.dart';
import 'src/features/library/viewmodels/library_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final importFiles = MobileImportFiles();
  await importFiles.discardInterruptedCapture();
  const store = SharedPreferencesFirstRunStore();
  const nameStore = SharedPreferencesGreetingNameStore();
  // Flag e nome lidos no mesmo bootstrap: a primeira tela já nasce com
  // a saudação certa, sem piscar de "Olá." para "Olá, Maria.".
  final (seen, greetingName) = await (
    _loadSeenFlag(store),
    _loadGreetingName(nameStore),
  ).wait;
  final repository = SqfliteTextRepository(
    readyTextsSource: AssetReadyTextsSource(),
    prepareStorage: excludeDatabaseFromBackup,
  );
  runApp(
    MeuRitmoApp(
      onboardingViewModel: OnboardingViewModel(store, seen: seen),
      greetingNameViewModel: GreetingNameViewModel(
        nameStore,
        initialName: greetingName,
      ),
      libraryViewModel: LibraryViewModel(repository),
      createImportViewModel: () => ImportViewModel(repository, importFiles),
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

Future<String?> _loadGreetingName(GreetingNameStore store) async {
  try {
    final name = await store.readGreetingName();
    if (name != null) {
      // Reafirma a exclusão de backup do nome já guardado (A-NS-01);
      // se falhar, o app abre na mesma, sem tela de erro por um nome.
      try {
        await excludePreferencesFromBackup();
      } on Exception {
        // Recuperação definida: segue sem bloquear a abertura.
      }
    }
    return name;
  } on Exception {
    // Falha de leitura = sem nome e o app abre com "Olá.".
    return null;
  }
}
