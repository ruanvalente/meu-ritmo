import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/library_layout.dart';
import '../../../../core/design/mascot.dart';
import '../../../../core/design/palette.dart';
import '../../../../core/design/radius.dart';
import '../../../../core/design/spacing.dart';
import '../../domain/library_text.dart';
import 'text_card.dart';

/// Prateleira por situação (G-NI-04): cabeçalho + fileira horizontal de
/// cartões verticais, ou coluna de cartões largos quando expandida ou
/// com busca ativa (caminho sem gesto que alcança tudo).
class LibraryShelf extends StatelessWidget {
  const LibraryShelf({
    required this.title,
    required this.texts,
    required this.asColumn,
    this.isContinueReading = false,
    required this.onOpenText,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final List<LibraryText> texts;
  final bool asColumn;
  final bool isContinueReading;
  final ValueChanged<LibraryText> onOpenText;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    // Fonte grande: a prateleira vira lista de 1 coluna, sem perder
    // textos nem ordem (DESIGN.md §4.2).
    final largeText =
        MediaQuery.textScalerOf(context).scale(1) >=
        LibraryLayout.largeTextScaleThreshold;
    final column = asColumn || largeText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ShelfHeader(
          title: title,
          actionLabel: actionLabel,
          onAction: onAction,
        ),
        if (column)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.marginPhone,
            ),
            child: Column(
              children: [
                for (var index = 0; index < texts.length; index++) ...[
                  if (index > 0)
                    const SizedBox(height: AppSpacing.betweenCards),
                  TextCard(
                    text: texts[index],
                    isContinueReading: isContinueReading,
                    onTap: () => onOpenText(texts[index]),
                  ),
                ],
              ],
            ),
          )
        else
          _ShelfRow(texts: texts, onOpenText: onOpenText),
      ],
    );
  }
}

class _ShelfHeader extends StatelessWidget {
  const _ShelfHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.marginPhone),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppPalette.of(context).text,
                    ),
                  ),
                ),
              ),
              if (actionLabel case final label?)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth / 2,
                  ),
                  child: TextButton(
                    style: libraryExpandButtonStyle(),
                    clipBehavior: Clip.none,
                    onPressed: onAction,
                    child: Text(label, textAlign: TextAlign.center),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ShelfRow extends StatelessWidget {
  const _ShelfRow({required this.texts, required this.onOpenText});

  final List<LibraryText> texts;
  final ValueChanged<LibraryText> onOpenText;

  double _measuredCardHeight(BuildContext context) {
    final theme = Theme.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final innerWidth =
        LibraryLayout.shelfCardWidth - LibraryLayout.cardPadding * 2;
    var tallest = 0.0;
    for (final text in texts) {
      final titlePainter = TextPainter(
        text: TextSpan(text: text.titulo, style: theme.textTheme.titleMedium),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 2,
      )..layout(maxWidth: innerWidth);
      final labelPainter = TextPainter(
        text: TextSpan(
          text: textCardShelfLines(text).join('\n'),
          style: theme.textTheme.bodySmall,
        ),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
      )..layout(maxWidth: innerWidth);
      // Desenho mais alto da prateleira: painel da coruja + faixa
      // preta com respiro, título, metadados e barra (G-RD-07).
      final height =
          LibraryLayout.shelfPanelHeight +
          LibraryLayout.cardPadding * 2 +
          titlePainter.height +
          AppSpacing.grid / 2 +
          labelPainter.height +
          AppSpacing.grid +
          LibraryLayout.shelfProgressBarHeight;
      if (height > tallest) {
        tallest = height;
      }
    }
    final minimum = LibraryLayout.shelfCardHeight(textScaler.scale(1));
    return tallest > minimum ? tallest : minimum;
  }

  @override
  Widget build(BuildContext context) {
    final cardHeight = _measuredCardHeight(context);
    return SizedBox(
      height: cardHeight + AppSpacing.grid * 2,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.marginPhone,
          vertical: AppSpacing.grid,
        ),
        itemCount: texts.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: AppSpacing.betweenCards),
        itemBuilder: (context, index) {
          return SizedBox(
            width: LibraryLayout.shelfCardWidth,
            child: TextCard(
              text: texts[index],
              layout: TextCardLayout.shelf,
              shelfIndex: index,
              onTap: () => onOpenText(texts[index]),
            ),
          );
        },
      ),
    );
  }
}

/// Cartão calmo de mensagem da Home (vazio, sem retomada). No vazio,
/// a coruja preta acompanha a frase calma (PDF v2, página 6).
class LibraryCalmMessage extends StatelessWidget {
  const LibraryCalmMessage({
    required this.message,
    this.showMascot = false,
    super.key,
  });

  final String message;
  final bool showMascot;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final text = Text(
      message,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: palette.text),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.marginPhone),
      child: Container(
        padding: const EdgeInsets.all(LibraryLayout.cardPadding),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: palette.border),
        ),
        child: showMascot
            ? Row(
                children: [
                  const Mascot(
                    variant: MascotVariant.pretaCards,
                    size: LibraryLayout.widePanelWidth,
                  ),
                  const SizedBox(width: AppSpacing.betweenCards),
                  Expanded(child: text),
                ],
              )
            : text,
      ),
    );
  }
}
