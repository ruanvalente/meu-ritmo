/// Constantes de layout do leitor que não são tokens de `DESIGN.md` §3.
class ReaderLayout {
  const ReaderLayout._();

  /// Largura máxima da coluna de leitura em telas largas.
  static const double contentMaxWidth = 640;

  /// Botão central de voz (Play/Pausa).
  static const double voiceButtonSize = 72;
  static const double voiceIconSize = 36;

  /// Largura reservada para os lados do cabeçalho da Sessão.
  static const double topBarSideWidth = 72;

  /// Respiro interno do cartão de leitura.
  static const double readingCardPadding = 20;

  static const double screenBottomPadding = 32;

  /// Painel calmo do cartão de texto em Configurar Leitura.
  static const double textPanelWidth = 56;
  static const double textPanelHeight = 72;

  static const double titleGap = 4;
}
