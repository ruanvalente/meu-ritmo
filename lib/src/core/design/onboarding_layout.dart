class OnboardingLayout {
  const OnboardingLayout._();

  static const double subtitleMaxWidth = 280;

  /// Cartão bege de apresentação da coruja (redesign v2, págs. 4–5).
  /// O passo do nome usa cartão menor para o campo caber sem rolar
  /// na altura comum; a 200% o conteúdo rola como antes.
  static const double cardHeight = 320;
  static const double nameStepCardHeight = 232;
  static const double mascotSize = 216;
  static const double nameStepMascotSize = 152;
  static const double haloOpacity = 0.45;
  static const double bubbleMaxWidth = 280;
  static const double bubbleHeight = 190;
  static const double nameStepBubbleMaxWidth = 200;
  static const double nameStepBubbleHeight = 150;
  static const double bubbleWidthFraction = 0.8;
  static const double stepIndicatorDotSize = 8;
  static const double stepIndicatorCurrentWidth = 20;
  static const double stepIndicatorGap = 6;
  static const double stepIndicatorAlignment = 0.5;
  static const double stepSlideFraction = 0.01;
  static const Duration stepTransitionDuration = Duration(milliseconds: 200);
  static const double controlsStackedMaxWidth = 420;
  static const double controlsNarrowMaxWidth = 320;
  static const double largeTextScaleThreshold = 1.3;
}
