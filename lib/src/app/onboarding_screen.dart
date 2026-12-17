import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/design/button_styles.dart';
import '../core/design/colors.dart';
import '../core/design/mascot.dart';
import '../core/design/onboarding_layout.dart';
import '../core/design/palette.dart';
import '../core/design/radius.dart';
import '../core/design/spacing.dart';
import '../core/design/typography.dart';
import '../core/greeting/greeting_name_field.dart';
import '../core/greeting/greeting_name_view_model.dart';
import 'onboarding_view_model.dart';

class _OnboardingStep {
  const _OnboardingStep(this.variant, this.title, this.subtitle);

  final MascotVariant variant;
  final String title;
  final String subtitle;
}

const _steps = [
  _OnboardingStep(
    MascotVariant.boasVindas,
    'Leia no seu ritmo.',
    'Escolha um texto e leia por 5, 10 ou 15 minutos, sem pressa.',
  ),
  _OnboardingStep(
    MascotVariant.curiosa,
    'Ouça e acompanhe.',
    'A voz lê em português e destaca cada palavra. '
        'Você pode pausar quando quiser.',
  ),
  _OnboardingStep(
    MascotVariant.principal,
    'Como posso te chamar?',
    'Se quiser, eu te chamo pelo nome aqui no app. É opcional.',
  ),
];

/// Onboarding em 3 passos curtos, pulável em qualquer passo
/// (DESIGN.md §4.1, G-NI-01), no padrão visual do redesign v2
/// (págs. 4–5, issue #28): coruja em cartão bege de degradê calmo,
/// título serifado, saída visível e pílula primária de 56 dp. Sem
/// loop de motion — só a troca de expressão entre passos, com
/// crossfade curto que reduced motion torna instantâneo. Sem
/// cadastro nem coleta obrigatória: o passo 3 só convida ao
/// nome/apelido opcional local da saudação (D-06), com "Prefiro não
/// dizer" sempre visível. Não reaparece depois da primeira abertura
/// — a flag `onboarding_seen_v1` é a mesma de MR-01.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    required this.viewModel,
    required this.greetingNameViewModel,
    super.key,
  });

  final OnboardingViewModel viewModel;
  final GreetingNameViewModel greetingNameViewModel;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameController = TextEditingController();

  int _step = 0;
  bool _entering = false;

  bool get _isLastStep => _step == _steps.length - 1;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  /// Pular/"Prefiro não dizer" nunca escreve o nome; "Começar" guarda
  /// o nome informado (se houver) antes de entrar, sem bloquear a
  /// entrada se a gravação falhar.
  Future<void> _enter({required bool withName}) async {
    if (_entering) return;
    _entering = true;
    try {
      if (withName) {
        await widget.greetingNameViewModel.saveName(_nameController.text);
      }
    } finally {
      // A entrada acontece mesmo se guardar o nome lançar algo
      // inesperado: o erro continua a propagar (não é escondido), mas
      // ninguém fica preso no Onboarding com os botões mortos.
      try {
        await widget.viewModel.markSeen();
      } finally {
        _entering = false;
      }
    }
  }

  void _advance() {
    if (_isLastStep) {
      unawaited(_enter(withName: true));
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
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: AnimatedSwitcher(
                            duration: reduceMotion
                                ? Duration.zero
                                : OnboardingLayout.stepTransitionDuration,
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(
                                        0,
                                        OnboardingLayout.stepSlideFraction,
                                      ),
                                      end: Offset.zero,
                                    ).animate(animation),
                                    child: child,
                                  ),
                                ),
                            child: _StepContent(
                              key: ValueKey(_step),
                              step: step,
                              stepIndex: _step,
                              stepCount: _steps.length,
                              subtitleMaxWidth:
                                  OnboardingLayout.subtitleMaxWidth,
                              nameController: _isLastStep
                                  ? _nameController
                                  : null,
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
                onSkip: () => unawaited(_enter(withName: false)),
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
    required this.nameController,
    super.key,
  });

  final _OnboardingStep step;
  final int stepIndex;
  final int stepCount;
  final double subtitleMaxWidth;
  final TextEditingController? nameController;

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
        _MascotCard(step: step, compact: nameController != null),
        const SizedBox(height: AppSpacing.betweenSections),
        Text(
          step.title,
          textAlign: TextAlign.center,
          style: AppTextStyles.displayTitle.copyWith(color: palette.text),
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
        if (nameController != null) ...[
          const SizedBox(height: AppSpacing.betweenSections),
          GreetingNameField(controller: nameController!),
        ],
      ],
    );
  }
}

/// Cartão bege arredondado com a coruja do passo, sobre degradê
/// calmo e sem texto sobre o desenho (redesign v2, págs. 4–5).
/// Decorativo para o leitor de tela: o passo é dito em texto.
class _MascotCard extends StatelessWidget {
  const _MascotCard({required this.step, required this.compact});

  final _OnboardingStep step;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final mascotSize = compact
        ? OnboardingLayout.nameStepMascotSize
        : OnboardingLayout.mascotSize;
    final haloSize = mascotSize + AppSpacing.betweenSections;
    return Container(
      width: double.infinity,
      height: compact
          ? OnboardingLayout.nameStepCardHeight
          : OnboardingLayout.cardHeight,
      decoration: BoxDecoration(
        gradient: calmGradient(theme.brightness),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface.withValues(
              alpha: OnboardingLayout.haloOpacity,
            ),
            shape: BoxShape.circle,
          ),
          child: SizedBox(
            width: haloSize,
            height: haloSize,
            child: Center(
              child: Mascot(variant: step.variant, size: mascotSize),
            ),
          ),
        ),
      ),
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
    final indicators = _StepIndicators(
      stepIndex: stepIndex,
      stepCount: stepCount,
    );
    if (isLastStep) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    style: onboardingSkipStyle(theme, emphasized: true),
                    clipBehavior: Clip.none,
                    onPressed: onSkip,
                    child: const Text('Prefiro não dizer'),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.minGapBetweenTargets),
              indicators,
            ],
          ),
          const SizedBox(height: AppSpacing.grid),
          _advanceButton(theme),
        ],
      );
    }
    final skip = TextButton(
      style: onboardingSkipStyle(theme),
      clipBehavior: Clip.none,
      onPressed: onSkip,
      child: const Text('Pular'),
    );
    final advance = _advanceButton(theme);
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText =
            MediaQuery.textScalerOf(context).scale(1) >
            OnboardingLayout.largeTextScaleThreshold;
        if ((largeText &&
                constraints.maxWidth <
                    OnboardingLayout.controlsStackedMaxWidth) ||
            constraints.maxWidth < OnboardingLayout.controlsNarrowMaxWidth) {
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
            Expanded(
              child: Align(
                alignment: const Alignment(
                  OnboardingLayout.stepIndicatorAlignment,
                  0,
                ),
                child: indicators,
              ),
            ),
            advance,
          ],
        );
      },
    );
  }

  Widget _advanceButton(ThemeData theme) {
    return ElevatedButton(
      style: onboardingAdvanceStyle(theme),
      clipBehavior: Clip.none,
      onPressed: onAdvance,
      child: Text(
        isLastStep ? 'Começar' : 'Avançar',
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _StepIndicators extends StatelessWidget {
  const _StepIndicators({required this.stepIndex, required this.stepCount});

  final int stepIndex;
  final int stepCount;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < stepCount; index++) ...[
            if (index > 0)
              const SizedBox(width: OnboardingLayout.stepIndicatorGap),
            AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : OnboardingLayout.stepTransitionDuration,
              curve: Curves.easeOut,
              width: index == stepIndex
                  ? OnboardingLayout.stepIndicatorCurrentWidth
                  : OnboardingLayout.stepIndicatorDotSize,
              height: OnboardingLayout.stepIndicatorDotSize,
              decoration: BoxDecoration(
                color: index == stepIndex ? palette.primary : palette.surface2,
                borderRadius: BorderRadius.circular(
                  OnboardingLayout.stepIndicatorDotSize / 2,
                ),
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
