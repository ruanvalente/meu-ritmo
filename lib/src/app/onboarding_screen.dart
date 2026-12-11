import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/design/spacing.dart';
import 'onboarding_view_model.dart';

/// Onboarding de 1 tela, pulável (DESIGN.md §4.1). Não coleta nada:
/// sem nome, idade, diagnóstico ou e-mail. Não reaparece depois da
/// primeira abertura — a flag é persistida em MR-01 (FirstRunStore).
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({required this.viewModel, super.key});

  final OnboardingViewModel viewModel;

  void _enter() {
    unawaited(viewModel.markSeen());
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
                  onPressed: _enter,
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
                onPressed: _enter,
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
class HomePlaceholder extends StatelessWidget {
  const HomePlaceholder({super.key});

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
