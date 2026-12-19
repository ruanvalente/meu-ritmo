import 'package:material_ui/material_ui.dart';

import '../../../core/design/button_styles.dart';
import '../../../core/design/colors.dart';
import '../../../core/design/focus_layout.dart';
import '../../../core/design/mascot.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/reader_layout.dart';
import '../../../core/design/spacing.dart';
import '../../../core/design/text_scale.dart';
import '../../../core/design/typography.dart';
import '../../library/domain/reading_progress.dart';
import '../../reader/presentation/widgets/reader_widgets.dart';
import '../domain/pause_phrase.dart';

/// Tela Pausa no novo padrão visual (redesign v2, página 10;
/// issue #31): degradê calmo, coruja de olhos fechados e barra
/// branca flutuante com os trechos e os dois botões. Sem contador
/// nem obrigação. Tela burra — quem navega é o `app.dart`.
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
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: calmGradient(Theme.of(context).brightness),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: ReaderLayout.contentMaxWidthFor(
                    MediaQuery.sizeOf(context).width,
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: readerMargin(context),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final compact =
                          constraints.maxHeight <
                          FocusLayout.compactHeightThreshold;
                      final bottomPadding = compact
                          ? AppSpacing.cardPadding
                          : FocusLayout.bottomPadding;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _content(context, phrases)),
                          if (compact)
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight:
                                    constraints.maxHeight - bottomPadding,
                              ),
                              child: SingleChildScrollView(
                                child: _floatingBar(
                                  context,
                                  phrases,
                                  compact: true,
                                ),
                              ),
                            )
                          else
                            _floatingBar(context, phrases, compact: false),
                          SizedBox(height: bottomPadding),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Título serifado, sugestão e coruja: rolável por dentro só
  /// quando não cabe (fonte a 200%, tela baixa). A barra flutuante
  /// fica fixa embaixo, com os botões sempre visíveis.
  Widget _content(BuildContext context, PausePhrases phrases) {
    final palette = AppPalette.of(context);
    final largeText = AppTextScale.isLarge(context);
    return SingleChildScrollView(
      child: Semantics(
        header: true,
        label: phrases.semanticHeader,
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: largeText
                    ? AppSpacing.betweenSections
                    : FocusLayout.topPadding,
              ),
              Text(
                pauseTitle,
                style: AppTextStyles.displayTitle.copyWith(color: palette.text),
              ),
              const SizedBox(height: AppSpacing.betweenSections),
              Text(
                pauseSuggestion,
                style: interfaceStyle(palette, muted: true),
              ),
              const SizedBox(height: AppSpacing.cardPadding),
              _mascot(context, largeText: largeText),
              const SizedBox(height: AppSpacing.betweenSections),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mascot(BuildContext context, {required bool largeText}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final haloSize = largeText
        ? FocusLayout.mascotHaloSizeLargeText
        : FocusLayout.mascotHaloSize;
    return Center(
      child: SizedBox(
        width: haloSize,
        height: haloSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: haloSize,
              height: haloSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (dark ? AppColorsDark.surface2 : AppColors.surface)
                    .withValues(alpha: 0.55),
              ),
            ),
            Mascot(
              variant: MascotVariant.pausa,
              size: largeText
                  ? FocusLayout.mascotSizeLargeText
                  : FocusLayout.mascotSize,
              breathing: true,
            ),
          ],
        ),
      ),
    );
  }

  /// Barra branca flutuante (G-RD-09): trechos da sessão e do
  /// texto, barra de progresso e os dois botões, na ordem da
  /// página 10. Frase omitida não deixa buraco. Em altura curta
  /// ([compact]), respiros menores e ações lado a lado; quem a
  /// envolve limita a altura à disponível e rola só se ainda não
  /// couber, para a ação inferior nunca cortar.
  Widget _floatingBar(
    BuildContext context,
    PausePhrases phrases, {
    required bool compact,
  }) {
    final palette = AppPalette.of(context);
    final hasPhrases =
        phrases.sessionPhrase != null || phrases.textPhrase != null;
    return Container(
      padding: EdgeInsets.all(
        compact ? AppSpacing.cardPadding : FocusLayout.floatingBarPadding,
      ),
      decoration: floatingBarDecoration(Theme.of(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasPhrases)
            ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (phrases.sessionPhrase != null)
                    Text(
                      phrases.sessionPhrase!,
                      style: AppTextStyles.interfaceBody.copyWith(
                        color: palette.text,
                        fontWeight: AppTypography.emphasisWeight,
                      ),
                    ),
                  if (phrases.textPhrase != null) ...[
                    if (phrases.sessionPhrase != null)
                      const SizedBox(height: AppSpacing.grid),
                    Text(phrases.textPhrase!, style: secondaryStyle(palette)),
                  ],
                  if (widget.progress.showBar) ...[
                    const SizedBox(height: AppSpacing.betweenCards),
                    ReaderProgressBar(
                      fraction: widget.progress.fraction,
                      height: FocusLayout.progressBarHeight,
                      minimumFill: AppSpacing.betweenCards,
                      capBeforeFull:
                          widget.progress.state ==
                          ReadingProgressState.inProgress,
                    ),
                  ],
                ],
              ),
            ),
          if (hasPhrases)
            SizedBox(
              height: compact
                  ? AppSpacing.betweenCards
                  : AppSpacing.cardPadding,
            ),
          _actions(compact: compact),
        ],
      ),
    );
  }

  Widget _actions({required bool compact}) {
    final resume = PrimaryReaderButton(
      label: 'Voltar a ler',
      onPressed: () => _leave(widget.onResume),
    );
    final finish = SecondaryReaderButton(
      label: 'Terminar por hoje',
      onPressed: () => _leave(widget.onFinish),
    );
    final stacked = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        resume,
        const SizedBox(height: AppSpacing.betweenCards),
        finish,
      ],
    );
    if (!compact) return stacked;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < FocusLayout.actionsRowMinWidth) {
          return stacked;
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: resume),
            const SizedBox(width: AppSpacing.betweenCards),
            Expanded(child: finish),
          ],
        );
      },
    );
  }
}
