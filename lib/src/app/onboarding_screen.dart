import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/design/button_styles.dart';
import '../core/design/calm_visual.dart';
import '../core/design/palette.dart';
import '../core/design/spacing.dart';
import 'onboarding_view_model.dart';
import 'onboarding_visual.dart';

class _OnboardingStep {
  const _OnboardingStep(this.kind, this.title, this.subtitle);

  final CalmVisualKind kind;
  final String title;
  final String subtitle;
}

const _steps = [
  _OnboardingStep(
    CalmVisualKind.book,
    'Leia no seu ritmo.',
    'Escolha um texto e leia por 5, 10 ou 15 minutos, sem pressa.',
  ),
  _OnboardingStep(
    CalmVisualKind.bookWithSound,
    'Ouça e acompanhe.',
    'A voz lê em português e destaca cada palavra. '
        'Você pode pausar quando quiser.',
  ),
  _OnboardingStep(
    CalmVisualKind.shelf,
    'Tudo grátis, sem conta.',
    'Sem assinatura e sem anúncio. Apoiar é opcional, '
        'e nada muda se você não apoiar.',
  ),
];

/// Onboarding em 3 passos curtos, pulável em qualquer passo
/// (DESIGN.md §4.1, G-NI-01). Não coleta nada: sem nome, idade,
/// diagnóstico ou e-mail. Não reaparece depois da primeira abertura —
/// a flag `onboarding_seen_v1` é a mesma de MR-01.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({required this.viewModel, super.key});

  final OnboardingViewModel viewModel;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const double _subtitleMaxWidth = 280;

  int _step = 0;

  bool get _isLastStep => _step == _steps.length - 1;

  void _enter() {
    unawaited(widget.viewModel.markSeen());
  }

  void _advance() {
    if (_isLastStep) {
      _enter();
      return;
    }
    setState(() => _step++);
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_step];
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.marginPhone),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                                  opacity: animation,
                                  child: child,
                                ),
                            child: _StepContent(
                              key: ValueKey(_step),
                              step: step,
                              stepIndex: _step,
                              stepCount: _steps.length,
                              subtitleMaxWidth: _subtitleMaxWidth,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.betweenSections),
              _Controls(
                stepIndex: _step,
                stepCount: _steps.length,
                isLastStep: _isLastStep,
                onSkip: _enter,
                onAdvance: _advance,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepContent extends StatelessWidget {
  const _StepContent({
    required this.step,
    required this.stepIndex,
    required this.stepCount,
    required this.subtitleMaxWidth,
    super.key,
  });

  final _OnboardingStep step;
  final int stepIndex;
  final int stepCount;
  final double subtitleMaxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: 'Passo ${stepIndex + 1} de $stepCount',
          liveRegion: true,
          child: const SizedBox(width: 1, height: 1),
        ),
        OnboardingVisual(kind: step.kind),
        const SizedBox(height: AppSpacing.betweenSections),
        Text(
          step.title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(color: palette.text),
        ),
        const SizedBox(height: AppSpacing.betweenCards),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: subtitleMaxWidth),
          child: Text(
            step.subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.stepIndex,
    required this.stepCount,
    required this.isLastStep,
    required this.onSkip,
    required this.onAdvance,
  });

  final int stepIndex;
  final int stepCount;
  final bool isLastStep;
  final VoidCallback onSkip;
  final VoidCallback onAdvance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final skip = TextButton(
      style: onboardingSkipStyle(theme),
      clipBehavior: Clip.none,
      onPressed: onSkip,
      child: const Text('Pular'),
    );
    final indicators = _StepIndicators(
      stepIndex: stepIndex,
      stepCount: stepCount,
    );
    final advance = _advanceButton(theme);
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
        if (largeText && constraints.maxWidth < 420) {
          return Column(
            children: [
              indicators,
              const SizedBox(height: AppSpacing.grid),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  skip,
                  Flexible(child: advance),
                ],
              ),
            ],
          );
        }
        return Row(
          children: [
            skip,
            Expanded(child: Center(child: indicators)),
            advance,
          ],
        );
      },
    );
  }

  Widget _advanceButton(ThemeData theme) {
    if (isLastStep) {
      return ElevatedButton(
        style: onboardingAdvanceStyle(theme, pill: true),
        clipBehavior: Clip.none,
        onPressed: onAdvance,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text('Começar', textAlign: TextAlign.center)),
            SizedBox(width: AppSpacing.grid),
            Icon(Icons.arrow_forward),
          ],
        ),
      );
    }
    return Semantics(
      label: 'Avançar',
      button: true,
      onTap: onAdvance,
      child: ExcludeSemantics(
        child: ElevatedButton(
          style: onboardingAdvanceStyle(theme, pill: false),
          clipBehavior: Clip.none,
          onPressed: onAdvance,
          child: const Icon(Icons.arrow_forward),
        ),
      ),
    );
  }
}

class _StepIndicators extends StatelessWidget {
  const _StepIndicators({required this.stepIndex, required this.stepCount});

  final int stepIndex;
  final int stepCount;

  static const double _dotSize = 8;
  static const double _currentWidth = 20;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < stepCount; index++) ...[
            if (index > 0) const SizedBox(width: AppSpacing.grid),
            Container(
              width: index == stepIndex ? _currentWidth : _dotSize,
              height: _dotSize,
              decoration: BoxDecoration(
                color: index == stepIndex ? palette.primary : palette.surface2,
                borderRadius: BorderRadius.circular(_dotSize / 2),
                border: index == stepIndex
                    ? null
                    : Border.all(color: palette.border),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
