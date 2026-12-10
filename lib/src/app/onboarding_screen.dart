import 'package:material_ui/material_ui.dart';

import '../core/design/spacing.dart';

/// Onboarding de 1 tela, pulável (DESIGN.md §4.1). Não coleta nada:
/// sem nome, idade, diagnóstico ou e-mail. Não reaparece depois da
/// primeira abertura — a persistência dessa flag é de MR-01/MR-03.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  void _enter(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const _HomePlaceholder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.marginPhone),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _enter(context),
                  child: const Text('Pular'),
                ),
              ),
              const Spacer(),
              Text(
                'Leia no seu ritmo.',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.betweenCards),
              const Text('Escolha 5, 10 ou 15 minutos.'),
              const Text('Tudo grátis. Apoiar é opcional.'),
              const Spacer(),
              ElevatedButton(
                onPressed: () => _enter(context),
                child: const Text('Começar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Marcador temporário da Home/Biblioteca até MR-03 (F-01).
class _HomePlaceholder extends StatelessWidget {
  const _HomePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Center(
          child: Text('Home/Biblioteca — a implementar (MR-03).'),
        ),
      ),
    );
  }
}
