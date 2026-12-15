import 'package:material_ui/material_ui.dart';

import '../../../core/design/calm_visual.dart';
import '../../../core/design/onboarding_layout.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/reader_layout.dart';
import '../../../core/design/spacing.dart';
import '../../../core/design/text_scale.dart';
import '../../../core/design/typography.dart';
import '../../library/domain/reading_progress.dart';
import '../../reader/presentation/widgets/reader_widgets.dart';
import '../domain/pause_phrase.dart';

/// Tela Pausa (MR-07): quase vazia, sem contador nem obrigação.
/// Tela burra — renderiza os dados da sessão fechada e chama os
/// callbacks; quem navega é o `app.dart`.
class PauseScreen extends StatefulWidget {
  const PauseScreen({
    required this.completedInSession,
    required this.progress,
    required this.onResume,
    required this.onFinish,
    super.key,
  });

  final int completedInSession;
  final ReadingProgress progress;

  /// "Voltar a ler": sessão nova do mesmo texto.
  final VoidCallback onResume;

  /// "Terminar por hoje" (e voltar do sistema): Home atualizada.
  final VoidCallback onFinish;

  @override
  State<PauseScreen> createState() => _PauseScreenState();
}

class _PauseScreenState extends State<PauseScreen> {
  bool _leaving = false;

  void _leave(VoidCallback destination) {
    if (_leaving) return;
    _leaving = true;
    destination();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final phrases = pausePhrases(
      completedInSession: widget.completedInSession,
      progress: widget.progress,
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(widget.onFinish);
      },
      child: Scaffold(
        backgroundColor: palette.bg,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ReaderLayout.contentMaxWidth,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: readerMargin(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _content(context, phrases)),
                    _footer(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Zona visual/frases: centrada na vertical e rolável por dentro
  /// só quando não cabe (fonte a 200%, tela baixa).
  Widget _content(BuildContext context, PausePhrases phrases) {
    final palette = AppPalette.of(context);
    final largeText = AppTextScale.isLarge(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: largeText
                  ? AppSpacing.grid
                  : AppSpacing.betweenSections,
            ),
            child: Semantics(
              header: true,
              label: phrases.semanticHeader,
              child: ExcludeSemantics(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CalmVisualZone(
                      kind: CalmVisualKind.book,
                      height: largeText
                          ? OnboardingLayout.nameStepBubbleHeight
                          : null,
                      maxWidth: largeText
                          ? OnboardingLayout.nameStepBubbleMaxWidth
                          : null,
                    ),
                    SizedBox(
                      height: largeText
                          ? AppSpacing.betweenCards
                          : AppSpacing.betweenSections,
                    ),
                    Text(
                      pauseTitle,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.screenTitle.copyWith(
                        color: palette.text,
                      ),
                    ),
                    if (phrases.sessionPhrase != null) ...[
                      const SizedBox(height: AppSpacing.betweenCards),
                      Text(
                        phrases.sessionPhrase!,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.interfaceBody.copyWith(
                          color: palette.text,
                          fontWeight: AppTypography.emphasisWeight,
                        ),
                      ),
                    ],
                    if (phrases.textPhrase != null) ...[
                      SizedBox(
                        height: phrases.sessionPhrase != null
                            ? AppSpacing.grid
                            : AppSpacing.betweenCards,
                      ),
                      Text(
                        phrases.textPhrase!,
                        textAlign: TextAlign.center,
                        style: secondaryStyle(palette),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Rodapé fixo: sugestão e os dois botões sempre visíveis, sem
  /// rolagem, funcionando no primeiro segundo.
  Widget _footer(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            pauseSuggestion,
            textAlign: TextAlign.center,
            style: secondaryStyle(palette),
          ),
        ),
        const SizedBox(height: AppSpacing.betweenCards),
        PrimaryReaderButton(
          label: 'Voltar a ler',
          onPressed: () => _leave(widget.onResume),
        ),
        const SizedBox(height: AppSpacing.betweenCards),
        SecondaryReaderButton(
          label: 'Terminar por hoje',
          onPressed: () => _leave(widget.onFinish),
        ),
        const SizedBox(height: AppSpacing.cardPadding),
      ],
    );
  }
}
