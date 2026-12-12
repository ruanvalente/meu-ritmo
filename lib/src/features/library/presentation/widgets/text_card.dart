import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/calm_visual.dart';
import '../../../../core/design/library_layout.dart';
import '../../../../core/design/palette.dart';
import '../../../../core/design/radius.dart';
import '../../../../core/design/spacing.dart';
import '../../domain/library_text.dart';
import '../../domain/reading_progress.dart';
import '../../domain/reading_progress_format.dart';
import '../../domain/text_origin.dart';

enum TextCardLayout { shelf, wide }

/// Texto pronto ainda não começado mostra tamanho + tempo; nos
/// demais estados o cartão segue o estado do próprio texto.
bool _isReadyNotStarted(LibraryText text) {
  return text.origem == TextOrigin.ready &&
      text.progress.state == ReadingProgressState.notStarted;
}

/// Linhas de metadados do cartão vertical (bloco desenhado).
List<String> textCardShelfLines(LibraryText text) {
  if (_isReadyNotStarted(text)) {
    return [readySizeTimePhrase(text.progress, text.minutosTotais)];
  }
  return progressShelfLines(text.progress);
}

/// Frase de metadados do cartão largo, sem a linha de tempo.
String textCardWidePhrase(LibraryText text) {
  if (_isReadyNotStarted(text)) {
    return readySizeTimePhrase(text.progress, text.minutosTotais);
  }
  return progressPhrase(text.progress);
}

/// Tempo do Continuar lendo, ou `null` quando ele sai do cartão
/// (estimativa de 60 min ou mais, G-PA-10).
String? textCardContinueTime(LibraryText text) {
  final opened =
      text.progress.state == ReadingProgressState.openedWithoutCompleted;
  final minutes = opened ? text.minutosTotais : text.minutosRestantes;
  if (minutes == null || minutes >= LibraryLayout.continueTimeLimitMinutes) {
    return null;
  }
  if (opened) {
    return '~$minutes min no total';
  }
  return minutes == 1 ? '~1 min restante' : '~$minutes min restantes';
}

String _continueTimeSemantic(LibraryText text) {
  final opened =
      text.progress.state == ReadingProgressState.openedWithoutCompleted;
  final minutes = opened ? text.minutosTotais : text.minutosRestantes!;
  if (opened) {
    return minutes == 1
        ? 'Cerca de 1 minuto no total.'
        : 'Cerca de $minutes minutos no total.';
  }
  return minutes == 1
      ? 'Cerca de 1 minuto restante.'
      : 'Cerca de $minutes minutos restantes.';
}

/// Rótulo completo do cartão para leitor de tela: título, frase de
/// progresso inteira e tempo só onde ele aparece na tela.
String textCardSemanticLabel(
  LibraryText text, {
  required bool isContinueReading,
  required bool showContinueTime,
}) {
  final phrase = _isReadyNotStarted(text)
      ? readySizeTimeSemanticPhrase(text.progress, text.minutosTotais)
      : progressSemanticPhrase(text.progress);
  final time = isContinueReading && showContinueTime
      ? ' ${_continueTimeSemantic(text)}'
      : '';
  return '${text.titulo}. $phrase$time';
}

/// Cartão grande com painel calmo igual para todos os textos (G-NI-06).
class TextCard extends StatelessWidget {
  const TextCard({
    required this.text,
    required this.onTap,
    this.layout = TextCardLayout.wide,
    this.isContinueReading = false,
    super.key,
  });

  final LibraryText text;
  final VoidCallback onTap;
  final TextCardLayout layout;

  /// Cartão de destaque do Continuar lendo: único com linha de tempo.
  final bool isContinueReading;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final largeText = textScale >= LibraryLayout.largeTextScaleThreshold;
    return LayoutBuilder(
      builder: (context, constraints) {
        final showTime =
            isContinueReading &&
            !largeText &&
            constraints.maxWidth >= LibraryLayout.wideCardNarrowBelowWidth &&
            textCardContinueTime(text) != null;
        return MergeSemantics(
          child: Semantics(
            label: textCardSemanticLabel(
              text,
              isContinueReading: isContinueReading,
              showContinueTime: showTime,
            ),
            child: TextButton(
              style: libraryShelfCardStyle(Theme.of(context)),
              clipBehavior: Clip.none,
              onPressed: onTap,
              child: ExcludeSemantics(
                child: layout == TextCardLayout.shelf
                    ? _ShelfContent(text: text)
                    : _WideContent(
                        text: text,
                        showTime: showTime,
                        largeText: largeText,
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ShelfContent extends StatelessWidget {
  const _ShelfContent({required this.text});

  final LibraryText text;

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
        const Spacer(),
        _MetadataText(textCardShelfLines(text).join('\n')),
        const SizedBox(height: AppSpacing.grid),
        if (text.progress.showBar)
          _ProgressBar(
            fraction: text.progress.fraction,
            height: LibraryLayout.shelfProgressBarHeight,
          )
        else
          const SizedBox(height: LibraryLayout.shelfProgressBarHeight),
      ],
    );
  }
}

class _WideContent extends StatelessWidget {
  const _WideContent({
    required this.text,
    required this.showTime,
    required this.largeText,
  });

  final LibraryText text;
  final bool showTime;
  final bool largeText;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            largeText ||
            constraints.maxWidth < LibraryLayout.wideCardStackBelowInnerWidth;
        final narrow =
            !stacked &&
            constraints.maxWidth < LibraryLayout.wideCardNarrowBelowInnerWidth;
        final phrase = _phrase(stacked: stacked, narrow: narrow);
        final column = _TextColumn(
          text: text,
          phrase: phrase,
          showTime: showTime,
        );
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const _CalmPanel(
                width: double.infinity,
                height: LibraryLayout.stackedPanelHeight,
              ),
              const SizedBox(height: AppSpacing.betweenCards),
              column,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CalmPanel(
              width: narrow
                  ? LibraryLayout.narrowWidePanelWidth
                  : LibraryLayout.widePanelWidth,
              height: narrow
                  ? LibraryLayout.narrowWidePanelHeight
                  : LibraryLayout.widePanelHeight,
            ),
            const SizedBox(width: AppSpacing.betweenCards),
            Expanded(child: column),
          ],
        );
      },
    );
  }

  String _phrase({required bool stacked, required bool narrow}) {
    final twoLines = narrow || (stacked && largeText);
    if (twoLines &&
        text.progress.state == ReadingProgressState.inProgress &&
        !_isReadyNotStarted(text)) {
      return progressShelfLines(text.progress).join('\n');
    }
    return textCardWidePhrase(text);
  }
}

class _TextColumn extends StatelessWidget {
  const _TextColumn({
    required this.text,
    required this.phrase,
    required this.showTime,
  });

  final LibraryText text;
  final String phrase;
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    final time = showTime ? textCardContinueTime(text) : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CardTitle(text.titulo),
        const SizedBox(height: AppSpacing.grid / 2),
        _MetadataText(phrase),
        if (time != null) ...[
          const SizedBox(height: AppSpacing.grid / 4),
          _MetadataText(time),
        ],
        if (text.progress.showBar) ...[
          const SizedBox(height: AppSpacing.betweenCards),
          _ProgressBar(
            fraction: text.progress.fraction,
            height: LibraryLayout.wideProgressBarHeight,
          ),
        ],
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
    return Container(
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

class _MetadataText extends StatelessWidget {
  const _MetadataText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: AppPalette.of(context).textMuted),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.fraction, required this.height});

  final double fraction;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.timeBar),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final exact = constraints.maxWidth * fraction.clamp(0, 1);
            final fill = fraction <= 0
                ? 0.0
                : math.min(
                    constraints.maxWidth,
                    math.max(LibraryLayout.progressBarMinFillWidth, exact),
                  );
            return Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: palette.surface2)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: fill,
                    height: height,
                    child: ColoredBox(color: palette.primary),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
