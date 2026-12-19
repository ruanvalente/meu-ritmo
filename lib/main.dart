import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'src/app/app.dart';
import 'src/app/onboarding_view_model.dart';
import 'src/core/greeting/greeting_name_view_model.dart';
import 'src/core/platform/report_sharer.dart';
import 'src/core/storage/database_backup_exclusion.dart';
import 'src/core/storage/first_run_store.dart';
import 'src/core/storage/greeting_name_store.dart';
import 'src/core/storage/shared_preferences_first_run_store.dart';
import 'src/core/storage/shared_preferences_greeting_name_store.dart';
import 'src/core/theme/appearance_preference.dart';
import 'src/core/theme/appearance_store.dart';
import 'src/core/theme/appearance_view_model.dart';
import 'src/core/theme/shared_preferences_appearance_store.dart';
import 'src/core/tts/flutter_tts_speech_engine.dart';
import 'src/core/tts/lazy_speech_engine.dart';
import 'src/core/tts/speech_engine.dart';
import 'src/core/tts/unavailable_speech_engine.dart';
import 'src/features/import/data/import_files_factory.dart';
import 'src/features/import/viewmodels/import_view_model.dart';
import 'src/features/library/data/ready_texts_source.dart';
import 'src/features/library/data/text_repository_factory.dart';
import 'src/features/library/viewmodels/library_view_model.dart';
import 'src/features/progress/viewmodels/progress_view_model.dart';
import 'src/features/reader/viewmodels/configure_reading_view_model.dart';
import 'src/features/reader/viewmodels/session_view_model.dart';
import 'src/features/settings/data/shared_preferences_reading_preferences_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final importBundle = createImportFiles();
  final importFiles = importBundle.files;
  await importBundle.discardInterruptedCapture();
  const store = SharedPreferencesFirstRunStore();
  const nameStore = SharedPreferencesGreetingNameStore();
  const appearanceStore = SharedPreferencesAppearanceStore();
  // Flag e nome lidos no mesmo bootstrap: a primeira tela já nasce com
  // a saudação certa, sem piscar de "Olá." para "Olá, Maria.".
  final (seen, greetingName, appearance) = await (
    _loadSeenFlag(store),
    // Fail-closed: sem exclusão de backup confirmada, o nome não é
    // exibido nesta sessão e tenta-se remover o conteúdo guardado.
    loadGreetingNameForSession(
      store: nameStore,
      excludeFromBackup: excludePreferencesFromBackup,
    ),
    // Aparência lida no bootstrap (#69): a primeira tela já nasce
    // no tema escolhido, sem piscar. Só na web; o nativo segue o
    // sistema, sem seletor nesta etapa.
    kIsWeb
        ? _loadAppearance(appearanceStore)
        : Future.value(AppearancePreference.system),
  ).wait;
  final repository = createTextRepository(
    readyTextsSource: AssetReadyTextsSource(),
    prepareStorage: excludeDatabaseFromBackup,
  );
  const preferencesStore = SharedPreferencesReadingPreferencesStore();
  // Preguiçoso: o motor só nasce na primeira abertura de Configurar
  // Leitura; abrir o app/Home não inicializa TTS. Na web a voz fica
  // indisponível nesta fatia (#65): o navegador não garante voz
  // local, e texto nenhum sai do aparelho por esse caminho.
  final SpeechEngine speechEngine = kIsWeb
      ? const UnavailableSpeechEngine()
      : LazySpeechEngine(FlutterTtsSpeechEngine.new);
  final greetingNameViewModel = GreetingNameViewModel(
    nameStore,
    initialName: greetingName,
  );
  runApp(
    MeuRitmoApp(
      appearanceViewModel: AppearanceViewModel(
        appearanceStore,
        initial: appearance,
      ),
      onboardingViewModel: OnboardingViewModel(store, seen: seen),
      greetingNameViewModel: greetingNameViewModel,
      libraryViewModel: LibraryViewModel(repository),
      createImportViewModel: () => ImportViewModel(repository, importFiles),
      createConfigureViewModel: (textId) => ConfigureReadingViewModel(
        textId: textId,
        readerRepository: repository,
        preferencesStore: preferencesStore,
        speechEngine: speechEngine,
      ),
      createSessionViewModel: (opening) => SessionViewModel(
        opening: opening,
        positionSaver: repository,
        sessionRepository: repository,
        comprehensionRepository: repository,
        speechEngine: speechEngine,
        preferencesStore: preferencesStore,
      ),
      createProgressViewModel: () => ProgressViewModel(
        textRepository: repository,
        sessionRepository: repository,
        comprehensionRepository: repository,
        dataEraser: repository,
        reportSharer: const SharePlusReportSharer(),
        greetingNameViewModel: greetingNameViewModel,
        preferencesStore: preferencesStore,
      ),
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

Future<AppearancePreference> _loadAppearance(AppearanceStore store) async {
  try {
    return await store.read();
  } on Exception {
    // Sem leitura, vale Sistema e o app abre — sem estado de erro.
    return AppearancePreference.system;
  }
}
