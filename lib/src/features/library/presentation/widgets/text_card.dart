import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/calm_visual.dart';
import '../../../../core/design/library_layout.dart';
import '../../../../core/design/palette.dart';
import '../../../../core/design/radius.dart';
import '../../../../core/design/spacing.dart';
import '../../domain/library_text.dart';

/// Rótulo do cartão de texto (DESIGN.md §4.2).
///
/// Lido mostra "Lido"; em progresso mostra o percentual e o restante; sem
/// progresso mostra só o tempo, nunca "0%".
String textCardLabel(
  LibraryText text, {
  required bool showProgress,
  bool compact = false,
}) {
  if (text.lido || text.minutosRestantes == null) {
    return 'Lido';
  }
  if (showProgress && text.percentual > 0) {
    return compact
        ? '${text.percentual}% · ~${text.minutosRestantes} min'
        : '${text.percentual}% · ~${text.minutosRestantes} min restantes';
  }
  return '~${text.minutosRestantes} min';
}

enum TextCardLayout { shelf, wide }

/// Cartão grande com painel calmo igual para todos os textos (G-NI-06).
class TextCard extends StatelessWidget {
  const TextCard({
    required this.text,
    required this.showProgress,
    required this.onTap,
    this.layout = TextCardLayout.wide,
    super.key,
  });

  final LibraryText text;
  final bool showProgress;
  final VoidCallback onTap;
  final TextCardLayout layout;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      style: libraryShelfCardStyle(Theme.of(context)),
      clipBehavior: Clip.none,
      onPressed: onTap,
      child: layout == TextCardLayout.shelf
          ? _ShelfContent(text: text, showProgress: showProgress)
          : _WideContent(text: text, showProgress: showProgress),
    );
  }

  // Mantém a regra de progresso num lugar só para as duas variantes.
  static bool hasProgress(LibraryText text, bool showProgress) =>
      showProgress && text.percentual > 0 && !text.lido;
}

class _ShelfContent extends StatelessWidget {
  const _ShelfContent({required this.text, required this.showProgress});

  final LibraryText text;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _CalmPanel(
          width: double.infinity,
          height: LibraryLayout.shelfPanelHeight,
        ),
        const SizedBox(height: AppSpacing.betweenCards),
        _CardTitle(text.titulo),
        const SizedBox(height: AppSpacing.grid / 2),
        _CardLabel(text: text, showProgress: showProgress, compact: true),
        const Spacer(),
        if (TextCard.hasProgress(text, showProgress))
          _ProgressBar(percentual: text.percentual),
      ],
    );
  }
}

class _WideContent extends StatelessWidget {
  const _WideContent({required this.text, required this.showProgress});

  final LibraryText text;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _CalmPanel(
          width: LibraryLayout.widePanelWidth,
          height: LibraryLayout.widePanelHeight,
        ),
        const SizedBox(width: AppSpacing.betweenCards),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardTitle(text.titulo),
              const SizedBox(height: AppSpacing.grid / 2),
              _CardLabel(text: text, showProgress: showProgress),
              if (TextCard.hasProgress(text, showProgress)) ...[
                const SizedBox(height: AppSpacing.grid),
                _ProgressBar(percentual: text.percentual),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CalmPanel extends StatelessWidget {
  const _CalmPanel({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: palette.surface2,
          borderRadius: BorderRadius.circular(AppRadius.panel),
        ),
        child: const Padding(
          padding: EdgeInsets.all(AppSpacing.betweenCards),
          child: CalmVisual(kind: CalmVisualKind.book, showBubble: false),
        ),
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(color: AppPalette.of(context).text),
    );
  }
}

class _CardLabel extends StatelessWidget {
  const _CardLabel({
    required this.text,
    required this.showProgress,
    this.compact = false,
  });

  final LibraryText text;
  final bool showProgress;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Text(
      textCardLabel(text, showProgress: showProgress, compact: compact),
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: AppPalette.of(context).textMuted),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.percentual});

  final int percentual;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.timeBar),
        child: SizedBox(
          height: AppRadius.timeBarHeight,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: palette.surface2)),
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: (percentual / 100).clamp(0, 1).toDouble(),
                    heightFactor: 1,
                    child: ColoredBox(color: palette.primary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
