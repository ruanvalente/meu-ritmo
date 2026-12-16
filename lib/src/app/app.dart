import 'package:material_ui/material_ui.dart';

import '../features/focus/presentation/pause_screen.dart';
import '../features/import/domain/import_draft.dart';
import '../features/import/presentation/import_screen.dart';
import '../features/import/viewmodels/import_view_model.dart';
import '../features/library/domain/library_text.dart';
import '../features/library/presentation/screens/library_screen.dart';
import '../features/library/viewmodels/library_view_model.dart';
import '../features/reader/presentation/configure_reading_screen.dart';
import '../features/reader/presentation/session_screen.dart';
import '../features/reader/viewmodels/configure_reading_view_model.dart';
import '../features/reader/viewmodels/session_view_model.dart';
import '../features/support/presentation/support_screen.dart';
import 'greeting_name_view_model.dart';
import 'onboarding_screen.dart';
import 'onboarding_view_model.dart';
import 'pending_screen.dart';
import 'splash_screen.dart';
import 'theme/app_theme.dart';

class MeuRitmoApp extends StatefulWidget {
  const MeuRitmoApp({
    required this.onboardingViewModel,
    required this.greetingNameViewModel,
    required this.libraryViewModel,
    required this.createImportViewModel,
    required this.createConfigureViewModel,
    required this.createSessionViewModel,
    super.key,
  });

  final OnboardingViewModel onboardingViewModel;
  final GreetingNameViewModel greetingNameViewModel;
  final LibraryViewModel libraryViewModel;
  final ImportViewModel Function() createImportViewModel;
  final ConfigureReadingViewModel Function(String textId)
  createConfigureViewModel;
  final SessionViewModel Function(SessionOpening opening)
  createSessionViewModel;

  @override
  State<MeuRitmoApp> createState() => _MeuRitmoAppState();
}

class _MeuRitmoAppState extends State<MeuRitmoApp> {
  /// Avisa a Home quando ela volta a ser mostrada, para a saudação
  /// atualizar o período em silêncio, sem Timer. Vive no State: um
  /// observador novo a cada rebuild perderia as inscrições da Home.
  final RouteObserver<PageRoute<dynamic>> _routeObserver =
      RouteObserver<PageRoute<dynamic>>();

  /// Splash transitória a cada abertura (issue #28): depois dela,
  /// primeira abertura vai ao Onboarding e as demais à Home.
  bool _splashDone = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meu Ritmo',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      navigatorObservers: [_routeObserver],
      home: _splashDone
          ? _home()
          : SplashScreen(onDone: () => setState(() => _splashDone = true)),
    );
  }

  Widget _home() {
    return ListenableBuilder(
      listenable: widget.onboardingViewModel,
      builder: (context, _) {
        if (widget.onboardingViewModel.seen) {
          return LibraryScreen(
            viewModel: widget.libraryViewModel,
            greetingName: widget.greetingNameViewModel,
            routeObserver: _routeObserver,
            onNewText: () => _openImport(context),
            onOpenText: (text) => _openLibraryText(context, text),
            onOpenProgress: () =>
                _open(context, 'Progresso/Relatório', 'MR-09'),
            onOpenSupport: () => _openSupport(context),
          );
        }
        return OnboardingScreen(
          viewModel: widget.onboardingViewModel,
          greetingNameViewModel: widget.greetingNameViewModel,
        );
      },
    );
  }

  Future<void> _openImport(BuildContext context) async {
    final text = await Navigator.of(context).push<ImportedText>(
      _route(
        'Importar',
        ImportScreen(createViewModel: widget.createImportViewModel),
      ),
    );
    if (text == null || !context.mounted) return;
    await widget.libraryViewModel.load();
    if (context.mounted) _openReading(context, text);
  }

  void _openLibraryText(BuildContext context, LibraryText text) =>
      _openReading(context, (id: text.id, title: text.titulo));

  void _openReading(BuildContext context, ImportedText text) {
    const title = 'Configurar Leitura';
    Navigator.of(context).push<void>(
      _route(
        title,
        ConfigureReadingScreen(
          viewModel: widget.createConfigureViewModel(text.id),
          onStart: (opening) => _openSession(context, opening),
        ),
        arguments: text.id,
      ),
    );
  }

  /// Pilha sempre [Home, tela atual]: Sessão ↔ Pausa ↔ Sessão por
  /// substituição, nunca empilhando (MR-07).
  void _openSession(BuildContext context, SessionOpening opening) {
    Navigator.of(context).pushReplacement<void, void>(
      _route(
        'Sessão',
        SessionScreen(
          viewModel: widget.createSessionViewModel(opening),
          autoSpeak: opening.autoSpeak,
          onExit: () => _backHome(context),
          onPause: (pause) => _openPause(context, pause),
        ),
        arguments: opening.text.id,
      ),
    );
  }

  void _openPause(BuildContext context, PauseOpening pause) {
    Navigator.of(context).pushReplacement<void, void>(
      _route(
        'Pausa',
        PauseScreen(
          completedInSession: pause.completedInSession,
          progress: pause.progress,
          onResume: () => _openSession(context, pause.nextSession),
          onFinish: () => _backHome(context),
        ),
        arguments: pause.nextSession.text.id,
      ),
    );
  }

  void _backHome(BuildContext context) {
    Navigator.of(context).pop();
    widget.libraryViewModel.load();
  }

  /// Sem destino definido pelo Ruan (gate MR-10): a tela abre no
  /// estado honesto, com os botões inativos e nenhum link inventado.
  void _openSupport(BuildContext context) =>
      Navigator.of(context).push<void>(_route('Apoie', const SupportScreen()));

  void _open(BuildContext context, String title, String mr) =>
      Navigator.of(context)
          .push<void>(_route(title, PendingScreen(title: title, mr: mr)));

  PageRouteBuilder<T> _route<T>(
    String title,
    Widget page, {
    Object? arguments,
  }) => PageRouteBuilder<T>(
    settings: RouteSettings(name: title, arguments: arguments),
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (_, _, _) => page,
  );
}
