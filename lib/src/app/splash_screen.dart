import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/design/button_styles.dart';
import '../core/design/mascot.dart';
import '../core/design/palette.dart';
import '../core/design/spacing.dart';
import '../core/design/splash_layout.dart';
import '../core/design/typography.dart';

/// Abertura transitória (redesign v2, pág. 4; G-NI-08): coruja
/// lendo sobre fundo papel, título serifado e barra branca flutuante
/// com o percurso. Breve, sem botão e sem som; tocar salta. A coruja
/// respira durante a espera e a saída é um fade curto, sem esperar o
/// ciclo terminar (anotação de motion da issue #28). Com reduced
/// motion, tudo estático e a troca é instantânea.
class SplashScreen extends StatefulWidget {
  const SplashScreen({required this.onDone, super.key});

  final VoidCallback onDone;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _holdTimer;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _holdTimer = Timer(SplashLayout.holdDuration, _leave);
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  void _leave() {
    if (_leaving) return;
    _leaving = true;
    _holdTimer?.cancel();
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.onDone();
      return;
    }
    setState(() {});
    Timer(SplashLayout.exitFadeDuration, () {
      if (mounted) widget.onDone();
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: Semantics(
        button: true,
        label: 'Pular abertura',
        onTap: _leave,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _leave,
          child: AnimatedOpacity(
            opacity: _leaving ? 0 : 1,
            duration: reduceMotion
                ? Duration.zero
                : SplashLayout.exitFadeDuration,
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Acima de 105% de fonte (ou em tela baixa) o
                  // conteúdo pode passar da altura: rola em vez de
                  // cortar a barra flutuante (fonte até 200% sem
                  // corte, DESIGN.md §6).
                  final largeText =
                      MediaQuery.textScalerOf(context).scale(1) >
                      SplashLayout.largeTextScaleThreshold;
                  final scrollable =
                      largeText ||
                      constraints.maxHeight < SplashLayout.scrollableMaxHeight;
                  final content = _SplashContent(
                    scrollable: scrollable,
                    haloSize: SplashLayout.haloSizeFor(constraints.maxHeight),
                    compact:
                        constraints.maxHeight < SplashLayout.compactMaxHeight,
                  );
                  if (scrollable) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.marginPhone),
                      child: content,
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.marginPhone),
                    child: SizedBox(
                      height:
                          constraints.maxHeight - AppSpacing.marginPhone * 2,
                      child: content,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashContent extends StatelessWidget {
  const _SplashContent({
    required this.scrollable,
    required this.haloSize,
    required this.compact,
  });

  /// Com fonte grande ou tela baixa o conteúdo rola com respiros
  /// fixos; senão os respiros distribuem a altura da tela.
  final bool scrollable;
  final double haloSize;
  final bool compact;

  Widget get _breathingSpace => scrollable
      ? const SizedBox(height: AppSpacing.betweenSections)
      : const Spacer();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Meu Ritmo',
          style: AppTextStyles.displayBrand.copyWith(color: palette.text),
        ),
        SizedBox(
          height: compact
              ? AppSpacing.betweenSections
              : AppSpacing.betweenSections * 2,
        ),
        Text(
          'Terminar um texto, no seu ritmo.',
          style: AppTextStyles.displayHero.copyWith(color: palette.text),
        ),
        const SizedBox(height: AppSpacing.betweenSections),
        ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: SplashLayout.subtitleMaxWidth,
          ),
          child: Text(
            'Importe o seu texto, escolha 5, 10 ou 15 minutos, '
            'ouça e acompanhe palavra por palavra.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.textMuted,
            ),
          ),
        ),
        _breathingSpace,
        Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.presentation,
              shape: BoxShape.circle,
            ),
            child: SizedBox(
              width: haloSize,
              height: haloSize,
              child: Center(
                child: Mascot(
                  size: haloSize - AppSpacing.betweenSections * 2,
                  semanticLabel: 'coruja lendo um livro',
                  breathing: true,
                ),
              ),
            ),
          ),
        ),
        _breathingSpace,
        Container(
          width: double.infinity,
          decoration: floatingBarDecoration(theme),
          padding: const EdgeInsets.all(AppSpacing.marginPhone),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Importar · Configurar · Ler · Pausar',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.text,
                  fontWeight: AppTypography.emphasisWeight,
                ),
              ),
              const SizedBox(height: AppSpacing.grid),
              Text(
                'Grátis · sem assinatura · sem conta',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
