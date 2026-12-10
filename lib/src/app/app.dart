import 'package:material_ui/material_ui.dart';

import 'onboarding_screen.dart';
import 'onboarding_view_model.dart';
import 'theme/app_theme.dart';

class MeuRitmoApp extends StatelessWidget {
  const MeuRitmoApp({required this.viewModel, super.key});

  final OnboardingViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meu Ritmo',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          if (viewModel.seen) {
            return const HomePlaceholder();
          }
          return OnboardingScreen(viewModel: viewModel);
        },
      ),
    );
  }
}
