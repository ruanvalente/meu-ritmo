import 'package:material_ui/material_ui.dart';

import 'onboarding_screen.dart';
import 'theme/app_theme.dart';

class MeuRitmoApp extends StatelessWidget {
  const MeuRitmoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meu Ritmo',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const OnboardingScreen(),
    );
  }
}
