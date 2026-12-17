/// Medidas da tela Progresso/Relatório (MR-09, DESIGN.md §4.8).
/// Valores de cor/fonte continuam nos tokens; aqui só geometria
/// própria da tela.
class ProgressLayout {
  const ProgressLayout._();

  /// Número em destaque dos cartões de resumo, em Atkinson (nunca
  /// serifada: G-RD-02 reserva a serifada a títulos e marca).
  static const double summaryValueSize = 28;
  static const double summaryValueLineHeight = 34;

  static const double dayCircleDiameter = 36;
  static const double dayCircleBorderWidth = 2;
  static const double owlPanelWidth = 72;
  static const double owlPanelHeight = 72;
  static const double skeletonCardHeight = 96;
  static const double actionIconSize = 24;

  /// Largura de conteúdo abaixo da qual os cartões de resumo
  /// empilham: a 360 dp (conteúdo 320) e a 320 dp (conteúdo 280)
  /// ficam lado a lado sem cortar rótulo nem número; só abaixo
  /// de 260 de conteúdo cada cartão ficaria com menos de 124 dp.
  /// Fonte grande empilha por AppTextScale.isLarge, não por aqui.
  static const double summaryStackBelowWidth = 260;
}
