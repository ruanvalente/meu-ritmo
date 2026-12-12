/// Constantes de layout do Onboarding (DESIGN.md §4.1).
///
/// Única fonte dessas dimensões no código (AGENTS.md §5): a tela e a
/// zona visual só citam os nomes, nunca repetem os valores.
class OnboardingLayout {
  const OnboardingLayout._();

  /// Largura máxima do subtítulo centrado de cada passo.
  static const double subtitleMaxWidth = 280;

  /// Bolha calma dos passos 1–2: largura máxima e altura.
  static const double bubbleMaxWidth = 280;
  static const double bubbleHeight = 190;

  /// Bolha menor no passo do nome, para caber o campo sem apertar.
  static const double nameStepBubbleMaxWidth = 200;
  static const double nameStepBubbleHeight = 150;

  /// Fração da largura disponível que a bolha ocupa, até o máximo.
  static const double bubbleWidthFraction = 0.8;

  /// Indicadores de passo: ponto comum e pílula alongada do atual.
  static const double stepIndicatorDotSize = 8;
  static const double stepIndicatorCurrentWidth = 20;

  /// Transição entre passos: só opacidade, no máximo 200 ms
  /// (nenhuma com reduced motion).
  static const Duration stepTransitionDuration = Duration(milliseconds: 200);

  /// Abaixo desta largura, com fonte grande, os controles empilham
  /// (indicadores acima de "Pular"/avançar) em vez de espremer.
  static const double controlsStackedMaxWidth = 420;

  /// Escala de fonte a partir da qual o texto conta como grande
  /// para o empilhamento dos controles.
  static const double largeTextScaleThreshold = 1.3;
}
