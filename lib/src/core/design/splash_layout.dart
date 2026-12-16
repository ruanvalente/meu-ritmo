/// Dimensões e tempos da Splash transitória (redesign v2, pág. 4;
/// anotação de motion da issue #28).
class SplashLayout {
  const SplashLayout._();

  /// Breve: sai sozinha sem esperar o ciclo de respiro terminar.
  static const Duration holdDuration = Duration(milliseconds: 1200);
  static const Duration exitFadeDuration = Duration(milliseconds: 180);
  static const double haloSize = 248;

  /// Halo menor em telas baixas, para a barra flutuante continuar
  /// visível sem rolar na fonte padrão.
  static double haloSizeFor(double availableHeight) {
    if (availableHeight >= 760) return haloSize;
    if (availableHeight >= 680) return 208;
    return 136;
  }

  static const double subtitleMaxWidth = 320;
}
