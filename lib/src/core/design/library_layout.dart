import 'radius.dart';
import 'spacing.dart';
import 'typography.dart';

class LibraryLayout {
  const LibraryLayout._();

  static const double cardMinHeight = 72;
  static const double headerActionHorizontalPadding = AppSpacing.grid;
  static const double skeletonHeaderWidth = 160;
  static const double skeletonHeaderShortWidthFraction = 0.6;
  static const double chipScaledHeight = 40;
  static const int maxCardsPerList = 3;

  /// Colunas da grade de textos no desktop web (#66, D-WEB-03).
  static const int desktopGridColumns = 3;
  static const double shelfCardWidth = 152;
  static const double shelfPanelHeight = 72;
  static const double widePanelWidth = 72;
  static const double widePanelHeight = 96;
  static const double cardPadding = AppSpacing.grid * 2;
  static const double shelfProgressBarHeight = 8;
  static const double wideProgressBarHeight = AppRadius.timeBarHeight;
  static const double progressBarMinFillWidth = 4;
  static const double narrowWidePanelWidth = 56;
  static const double narrowWidePanelHeight = 80;
  static const double wideCardNarrowBelowInnerWidth = 288;
  static const double wideCardNarrowBelowWidth = 320;
  static const double stackedPanelHeight = 64;
  static const double wideCardStackBelowInnerWidth = 248;
  static const double largeTextScaleThreshold = 1.5;
  static const double menuBrandMascotSize = 32;
  static const double menuItemRadius = 16;
  static const double menuButtonIconSize = 20;
  static const double menuItemIconSize = 24;
  static const double menuItemIconGap = AppSpacing.grid + 4;
  static const double menuSlideDistance = 6;
  static const int continueTimeLimitMinutes = 60;

  static double shelfCardHeight(double textScale) {
    final title = AppTypography.cardTitleLineHeight * 2 * textScale;
    final secondary = AppTypography.secondaryLineHeight * 2 * textScale;
    return cardPadding * 2 +
        shelfPanelHeight +
        AppSpacing.betweenCards +
        title +
        AppSpacing.grid / 2 +
        secondary +
        AppSpacing.grid +
        shelfProgressBarHeight;
  }
}
