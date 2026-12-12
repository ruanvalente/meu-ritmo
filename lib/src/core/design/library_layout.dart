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

  /// Painel do cartão vertical (G-PA-08): 72 dp para caber o bloco
  /// de progresso de 2 linhas sem alongar a Home.
  static const double shelfPanelHeight = 72;
  static const double widePanelWidth = 72;
  static const double widePanelHeight = 96;
  static const double cardPadding = AppSpacing.grid * 2;

  /// Barra de progresso em trechos: 8 dp no cartão vertical,
  /// 12 dp no cartão largo (DESIGN.md §4.2).
  static const double shelfProgressBarHeight = 8;
  static const double wideProgressBarHeight = AppRadius.timeBarHeight;

  /// Preenchimento mínimo visível da barra quando há trecho lido,
  /// para a fração de um texto longo não parecer zero.
  static const double progressBarMinFillWidth = 4;

  /// Cartão largo em tela de 320–359 dp: painel reduzido, frase em
  /// 2 linhas desenhadas e tempo fora (largura interna do cartão).
  static const double narrowWidePanelWidth = 56;
  static const double narrowWidePanelHeight = 80;
  static const double wideCardNarrowBelowInnerWidth = 288;
  static const double wideCardNarrowBelowWidth = 320;

  /// Abaixo de 320 dp de tela o cartão largo empilha: painel vira
  /// faixa no topo com esta altura.
  static const double stackedPanelHeight = 64;
  static const double wideCardStackBelowInnerWidth = 248;

  /// A partir desta escala de fonte as prateleiras viram lista de
  /// 1 coluna e o cartão largo empilha, sem truncar a frase.
  static const double largeTextScaleThreshold = 1.5;

  /// Tempo estimado no Continuar lendo só abaixo deste limite
  /// (G-PA-10); o tempo continua em Configurar Leitura.
  static const int continueTimeLimitMinutes = 60;

  /// Altura do cartão vertical da prateleira para uma escala de fonte.
  ///
  /// Com os tokens reais (respiro e título atuais) fica em torno de
  /// 232 dp na escala 1 — condição C2 do protótipo v3, sem encolher
  /// respiro/fonte. Reserva título de 2 linhas e metadados de
  /// 2 linhas; a prateleira mede e cresce se a frase quebrar para
  /// 3 linhas (total de 3 dígitos) ou a fonte crescer.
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
