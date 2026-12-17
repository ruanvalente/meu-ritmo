import 'package:material_ui/material_ui.dart';

/// Tokens de tipografia (DESIGN.md §3.3). Única fonte de valores no código.
class AppTypography {
  const AppTypography._();

  static const String fontFamily = 'Atkinson Hyperlegible';
  static const String dyslexiaFontFamily = 'OpenDyslexic';
  static const String displayFontFamily = 'Noto Serif Display';
  static const List<String> displayFontFallback = ['Georgia', 'serif'];

  static const double screenTitleSize = 22;
  static const double screenTitleLineHeight = 28;
  static const double cardTitleSize = 18;
  static const double cardTitleLineHeight = 26;
  static const double readingBodySize = 18;
  static const double readingBodyMaxSize = 24;
  static const double interfaceBodySize = 17;
  static const double interfaceBodyLineHeight = 26;
  static const double secondarySize = 15;
  static const double secondaryLineHeight = 22;
  static const double buttonSize = 17;

  static const double readingLineHeight = 1.7;
  static const double readingLineHeightWide = 1.9;
  static const double interfaceLineHeight = 1.5;
  static const double letterSpacing = 0.02;
  static const double letterSpacingWide = 0.05;

  static const FontWeight bodyWeight = FontWeight.w400;
  static const FontWeight emphasisWeight = FontWeight.w600;

  static const double minTouchTarget = 48;
  static const double buttonMinHeight = 56;
}

class AppTextStyles {
  const AppTextStyles._();

  /// Título serifado display (G-RD-02): só títulos e marca, nunca leitura
  /// nem botões. Noto Serif Display SemiBold 600 empacotada pelo gate da
  /// issue #27 (2026-12-16), com fallback serifado do sistema.
  static const TextStyle displayTitle = TextStyle(
    fontFamily: AppTypography.displayFontFamily,
    fontFamilyFallback: AppTypography.displayFontFallback,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: AppTypography.emphasisWeight,
  );

  /// Marca serifada "Meu Ritmo" (Splash, redesign v2 pág. 4; topo da
  /// Home, pág. 6): serifada display menor que a saudação.
  static const TextStyle displayBrand = TextStyle(
    fontFamily: AppTypography.displayFontFamily,
    fontFamilyFallback: AppTypography.displayFontFallback,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: AppTypography.emphasisWeight,
  );

  /// Título serifado grande da Splash (redesign v2, pág. 4).
  static const TextStyle displayHero = TextStyle(
    fontFamily: AppTypography.displayFontFamily,
    fontFamilyFallback: AppTypography.displayFontFallback,
    fontSize: 40,
    height: 46 / 40,
    fontWeight: AppTypography.emphasisWeight,
  );

  /// Título serifado do cartão preto da Home (G-RD-07): só o cartão
  /// preto usa serifada; os demais títulos de cartão são Atkinson.
  static const TextStyle displayCardTitle = TextStyle(
    fontFamily: AppTypography.displayFontFamily,
    fontFamilyFallback: AppTypography.displayFontFallback,
    fontSize: 18,
    height: 26 / 18,
    fontWeight: AppTypography.emphasisWeight,
  );

  static const TextStyle screenTitle = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: AppTypography.screenTitleSize,
    height: AppTypography.screenTitleLineHeight / AppTypography.screenTitleSize,
    fontWeight: AppTypography.emphasisWeight,
  );

  static const TextStyle cardTitle = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: AppTypography.cardTitleSize,
    height: AppTypography.cardTitleLineHeight / AppTypography.cardTitleSize,
    fontWeight: AppTypography.emphasisWeight,
  );

  static const TextStyle readingBody = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: AppTypography.readingBodySize,
    height: AppTypography.readingLineHeight,
    fontWeight: AppTypography.bodyWeight,
  );

  static const TextStyle interfaceBody = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: AppTypography.interfaceBodySize,
    height:
        AppTypography.interfaceBodyLineHeight / AppTypography.interfaceBodySize,
    fontWeight: AppTypography.bodyWeight,
  );

  static const TextStyle secondary = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: AppTypography.secondarySize,
    height: AppTypography.secondaryLineHeight / AppTypography.secondarySize,
    fontWeight: AppTypography.bodyWeight,
  );

  static const TextStyle button = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: AppTypography.buttonSize,
    fontWeight: AppTypography.emphasisWeight,
  );
}
