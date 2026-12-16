/// Medidas da Pausa imersiva (redesign v2, página 10; issue #31).
class FocusLayout {
  const FocusLayout._();

  static const double topPadding = 40;
  static const double mascotSize = 168;
  static const double mascotHaloSize = 208;
  static const double mascotSizeLargeText = 128;
  static const double mascotHaloSizeLargeText = 160;
  static const double floatingBarPadding = 20;
  static const double progressBarHeight = 8;
  static const double bottomPadding = 24;

  /// Abaixo desta altura disponível (paisagem curta), a barra de
  /// ações compacta: respiros menores e botões lado a lado quando
  /// a largura permite, para nada cortar a 200% de fonte.
  static const double compactHeightThreshold = 480;
  static const double actionsRowMinWidth = 560;
}
