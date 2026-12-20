/// Geometria do aviso de arrastar e soltar PDF na web (issue
/// #70, DESIGN.md §4.3): painel calmo sobre a tela de Importar,
/// quase opaco para o texto "Solte para importar" continuar
/// legível, com borda de destaque mais grossa que a borda comum
/// dos cartões para o alvo do arquivo ficar evidente sem piscar.
class ImportLayout {
  const ImportLayout._();

  static const double dropOverlayAlpha = 0.94;
  static const double dropOverlayBorderWidth = 2;
}
