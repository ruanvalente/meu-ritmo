/// Geometria do seletor de aparência (issue #69, protótipo web
/// p. 10): painel calmo, seletor segmentado de alvos grandes e
/// empilhamento em linhas quando a largura ou a fonte não deixam
/// os três rótulos caberem sem cortar.
class AppearanceLayout {
  const AppearanceLayout._();

  static const double panelMaxWidth = 520;
  static const double segmentedHeight = 60;
  static const double optionHeight = 52;
  static const double stackedOptionHeight = 56;
  static const double stackedMaxWidth = 420;
  static const double largeTextScaleThreshold = 1.3;
  static const double iconSize = 22;
}
