import 'radius.dart';
import 'spacing.dart';
import 'typography.dart';

/// Constantes de layout da Home/Biblioteca (DESIGN.md §4.2).
class LibraryLayout {
  const LibraryLayout._();

  /// Altura mínima de um cartão de texto.
  static const double cardMinHeight = 72;

  static const double skeletonHeaderWidth = 160;

  /// Fração da largura do cabeçalho do skeleton nas linhas curtas.
  static const double skeletonHeaderShortWidthFraction = 0.6;

  /// Altura-base do chip de filtro que escala com a fonte; o alvo
  /// nunca fica abaixo do mínimo de toque (DESIGN.md §4.2).
  static const double chipScaledHeight = 40;

  /// Cartões visíveis por lista antes de expandir.
  static const int maxCardsPerList = 3;

  static const double shelfCardWidth = 152;
  static const double shelfPanelHeight = 88;
  static const double widePanelWidth = 72;
  static const double widePanelHeight = 96;
  static const double cardPadding = AppSpacing.grid * 2;

  /// Altura do cartão vertical da prateleira para uma escala de fonte.
  ///
  /// Reserva título de 2 linhas e linha secundária de 3 linhas na escala
  /// atual, para a fileira crescer a 200% em vez de cortar texto.
  static double shelfCardHeight(double textScale) {
    final title = AppTypography.cardTitleLineHeight * 2 * textScale;
    final secondary = AppTypography.secondaryLineHeight * 3 * textScale;
    return cardPadding * 2 +
        shelfPanelHeight +
        AppSpacing.betweenCards +
        title +
        AppSpacing.grid / 2 +
        secondary +
        AppSpacing.grid +
        AppRadius.timeBarHeight;
  }
}
