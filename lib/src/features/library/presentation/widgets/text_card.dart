import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/colors.dart';
import '../../../../core/design/library_layout.dart';
import '../../../../core/design/mascot.dart';
import '../../../../core/design/palette.dart';
import '../../../../core/design/radius.dart';
import '../../../../core/design/spacing.dart';
import '../../../../core/design/typography.dart';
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

/// Desenho do cartão vertical da prateleira (G-RD-07): alterna pela
/// posição, só decoração — a cor nunca carrega significado.
enum _ShelfCardDesign { blackSerif, owlBand }

/// Cartão da Home no novo padrão visual (PDF v2, página 6): largo com
/// painel da coruja preta; vertical preto com título serifado ou com
/// painel da coruja e faixa preta do título (G-RD-07).
class TextCard extends StatelessWidget {
  const TextCard({
    required this.text,
    required this.onTap,
    this.layout = TextCardLayout.wide,
    this.isContinueReading = false,
    this.shelfIndex = 0,
    super.key,
  });

  final LibraryText text;
  final VoidCallback onTap;
  final TextCardLayout layout;

  /// Cartão de destaque do Continuar lendo: único com linha de tempo.
  final bool isContinueReading;

  /// Posição na prateleira: decide o desenho decorativo do cartão
  /// vertical (par preto serifado, ímpar coruja com faixa preta).
  final int shelfIndex;

  _ShelfCardDesign get _shelfDesign => shelfIndex.isEven
      ? _ShelfCardDesign.blackSerif
      : _ShelfCardDesign.owlBand;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final largeText = textScale >= LibraryLayout.largeTextScaleThreshold;
    final shelf = layout == TextCardLayout.shelf;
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
              style: libraryShelfCardStyle(
                Theme.of(context),
                background: shelf ? AppColors.primary : null,
                padding: shelf ? EdgeInsets.zero : null,
              ),
              clipBehavior: Clip.none,
              onPressed: onTap,
              child: ExcludeSemantics(
                child: shelf
                    ? _ShelfContent(text: text, design: _shelfDesign)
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
  const _ShelfContent({required this.text, required this.design});

  final LibraryText text;
  final _ShelfCardDesign design;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: switch (design) {
        _ShelfCardDesign.blackSerif => _BlackShelfContent(text: text),
        _ShelfCardDesign.owlBand => _OwlBandShelfContent(text: text),
      },
    );
  }
}

/// Cartão preto com título serifado (G-RD-07): título e progresso em
/// faixa sólida preta, metadados ancorados na base.
class _BlackShelfContent extends StatelessWidget {
  const _BlackShelfContent({required this.text});

  final LibraryText text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(LibraryLayout.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text.titulo,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.displayCardTitle.copyWith(
              color: AppColors.primaryText,
            ),
          ),
          const Spacer(),
          _OnBlackMetadata(text: text),
        ],
      ),
    );
  }
}

/// Painel calmo com a coruja preta sobre a faixa preta do título
/// (G-RD-07): título sempre em faixa sólida legível.
class _OwlBandShelfContent extends StatelessWidget {
  const _OwlBandShelfContent({required this.text});

  final LibraryText text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OwlPanel(
          height: LibraryLayout.shelfPanelHeight,
          topOnlyRadius: true,
          mascotSize: LibraryLayout.shelfPanelHeight - AppSpacing.grid * 2,
          background: text.origem == TextOrigin.ready
              ? AppColors.highlight
              : AppColors.presentation,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(LibraryLayout.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text.titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: AppColors.primaryText),
                ),
                const Spacer(),
                _OnBlackMetadata(text: text),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Metadados e barra sobre o preto do cartão: texto creme secundário
/// e barra marigold, nos dois temas (PDF v2, páginas 6 e 12).
class _OnBlackMetadata extends StatelessWidget {
  const _OnBlackMetadata({required this.text});

  final LibraryText text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          textCardShelfLines(text).join('\n'),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColorsDark.textMuted),
        ),
        const SizedBox(height: AppSpacing.grid),
        if (text.progress.showBar)
          _ProgressBar(
            fraction: text.progress.fraction,
            height: LibraryLayout.shelfProgressBarHeight,
            fill: AppColors.marigold,
            track: AppColorsDark.surface2,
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
              const _OwlPanel(
                width: double.infinity,
                height: LibraryLayout.stackedPanelHeight,
                mascotSize:
                    LibraryLayout.stackedPanelHeight - AppSpacing.grid * 2,
              ),
              const SizedBox(height: AppSpacing.betweenCards),
              column,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _OwlPanel(
              width: narrow
                  ? LibraryLayout.narrowWidePanelWidth
                  : LibraryLayout.widePanelWidth,
              height: narrow
                  ? LibraryLayout.narrowWidePanelHeight
                  : LibraryLayout.widePanelHeight,
              mascotSize:
                  (narrow
                      ? LibraryLayout.narrowWidePanelWidth
                      : LibraryLayout.widePanelWidth) -
                  AppSpacing.grid * 2,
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

/// Painel calmo bege com a coruja preta pequena (G-RD-07): decorativa
/// para leitor de tela, nunca atrás de texto. O fundo claro fica nos
/// dois temas, como na página 12 do PDF v2.
class _OwlPanel extends StatelessWidget {
  const _OwlPanel({
    this.width,
    required this.height,
    required this.mascotSize,
    this.background = AppColors.presentation,
    this.topOnlyRadius = false,
  });

  final double? width;
  final double height;
  final double mascotSize;
  final Color background;

  /// Na faixa do cartão vertical, só os cantos de cima arredondam.
  final bool topOnlyRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: background,
        borderRadius: topOnlyRadius
            ? const BorderRadius.vertical(top: Radius.circular(AppRadius.panel))
            : BorderRadius.circular(AppRadius.panel),
      ),
      child: Center(
        child: Mascot(variant: MascotVariant.pretaCards, size: mascotSize),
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
  const _ProgressBar({
    required this.fraction,
    required this.height,
    this.fill,
    this.track,
  });

  final double fraction;
  final double height;
  final Color? fill;
  final Color? track;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final trackColor = track ?? palette.surface2;
    final fillColor = fill ?? palette.progressFill;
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
                Positioned.fill(child: ColoredBox(color: trackColor)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: fill,
                    height: height,
                    child: ColoredBox(color: fillColor),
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
