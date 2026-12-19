import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/design/responsive_layout.dart';
import '../core/greeting/greeting_name_view_model.dart';
import '../core/theme/appearance_panel.dart';
import '../core/theme/appearance_view_model.dart';
import '../core/theme/shared_preferences_appearance_store.dart';
import '../features/focus/presentation/pause_screen.dart';
import '../features/import/domain/import_draft.dart';
import '../features/import/presentation/import_screen.dart';
import '../features/import/viewmodels/import_view_model.dart';
import '../features/library/domain/library_text.dart';
import '../features/library/presentation/screens/library_screen.dart';
import '../features/library/viewmodels/library_view_model.dart';
import '../features/progress/presentation/progress_screen.dart';
import '../features/progress/viewmodels/progress_view_model.dart';
import '../features/reader/presentation/configure_reading_screen.dart';
import '../features/reader/presentation/session_screen.dart';
import '../features/reader/viewmodels/configure_reading_view_model.dart';
import '../features/reader/viewmodels/session_view_model.dart';
import '../features/support/presentation/support_screen.dart';
import 'onboarding_screen.dart';
import 'onboarding_view_model.dart';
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
    required this.createProgressViewModel,
    this.appearanceViewModel,
    this.isWeb = kIsWeb,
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
  final ProgressViewModel Function() createProgressViewModel;

  /// Escolha de aparência da web (#69), lida antes da primeira
  /// tela; sem injeção, Sistema — o padrão e o comportamento
  /// nativo de hoje.
  final AppearanceViewModel? appearanceViewModel;

  /// Liga o shell responsivo e o aviso da Home só na web (#65);
  /// injetável para teste, nativo intacto por padrão fora dela.
  final bool isWeb;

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

  late final AppearanceViewModel _appearanceViewModel =
      widget.appearanceViewModel ??
      AppearanceViewModel(const SharedPreferencesAppearanceStore());

  @override
  void dispose() {
    if (widget.appearanceViewModel == null) {
      _appearanceViewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _appearanceViewModel,
      builder: (context, _) => MaterialApp(
        title: 'Meu Ritmo',
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        // Sistema segue o aparelho mudando junto; Claro/Escuro
        // fixam a escolha (#69). Troca imediata, sem animação
        // piscando — movimento reduzido respeitado por construção.
        themeMode: _appearanceViewModel.preference.themeMode,
        themeAnimationDuration: Duration.zero,
        navigatorObservers: [_routeObserver],
        builder: (context, child) =>
            ResponsiveColumn(isWeb: widget.isWeb, child: child!),
        home: _splashDone
            ? _home()
            : SplashScreen(onDone: () => setState(() => _splashDone = true)),
      ),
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
            isWeb: widget.isWeb,
            routeObserver: _routeObserver,
            onNewText: () => _openImport(context),
            onOpenText: (text) => _openLibraryText(context, text),
            onOpenProgress: () => _openProgress(context),
            onOpenSupport: () => _openSupport(context),
            // "Aparência" só na web e nunca na Sessão (#69); no
            // celular, a entrada se move para o hambúrguer do #68
            // ao integrar — o painel é o mesmo.
            onOpenAppearance: widget.isWeb
                ? () => showAppearancePanel(context, _appearanceViewModel)
                : null,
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
        ImportScreen(
          createViewModel: widget.createImportViewModel,
          isWeb: widget.isWeb,
        ),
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

  /// Progresso é push sobre a Home; ao voltar, a biblioteca
  /// SEMPRE recarrega (leitura local barata) e a saudação lê o
  /// nome atual do ViewModel compartilhado (D-MR09-07/08).
  /// Recarregar só no apagar com sucesso deixaria a Home
  /// incoerente se o apagar falhasse depois do banco já apagado
  /// (nome/preferências): a Home mostraria texto que já saiu.
  Future<void> _openProgress(BuildContext context) async {
    await Navigator.of(context).push<void>(
      _route(
        'Progresso/Relatório',
        ProgressScreen(
          viewModel: widget.createProgressViewModel(),
          isWeb: widget.isWeb,
        ),
      ),
    );
    await widget.libraryViewModel.load();
  }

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
