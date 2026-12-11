import 'package:material_ui/material_ui.dart';

import '../features/library/presentation/screens/library_screen.dart';
import '../features/library/viewmodels/library_view_model.dart';
import 'onboarding_screen.dart';
import 'onboarding_view_model.dart';
import 'pending_screen.dart';
import 'theme/app_theme.dart';

class MeuRitmoApp extends StatelessWidget {
  const MeuRitmoApp({
    required this.onboardingViewModel,
    required this.libraryViewModel,
    super.key,
  });

  final OnboardingViewModel onboardingViewModel;
  final LibraryViewModel libraryViewModel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meu Ritmo',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: ListenableBuilder(
        listenable: onboardingViewModel,
        builder: (context, _) {
          if (onboardingViewModel.seen) {
            return LibraryScreen(
              viewModel: libraryViewModel,
              onNewText: () => _open(context, 'Importar', 'MR-04'),
              onOpenText: (_) => _open(context, 'Configurar Leitura', 'MR-05'),
              onOpenProgress: () =>
                  _open(context, 'Progresso/Relatório', 'MR-09'),
              onOpenSupport: () => _open(context, 'Apoie', 'MR-10'),
            );
          }
          return OnboardingScreen(viewModel: onboardingViewModel);
        },
      ),
    );
  }

  void _open(BuildContext context, String title, String mr) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => PendingScreen(title: title, mr: mr),
      ),
    );
  }
}
