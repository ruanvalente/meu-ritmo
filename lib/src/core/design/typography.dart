import 'package:material_ui/material_ui.dart';

/// Tokens de tipografia de DESIGN.md §3.3.
///
/// Fonte padrão: Atkinson Hyperlegible. Fonte opcional para dislexia:
/// OpenDyslexic — como escolha do usuário, sem promessa de eficácia.
/// As licenças das fontes foram verificadas em MR-13 (T-05); o
/// empacotamento acontece na MR que introduzir a fonte no app (MR-05) ou
/// na página (MR-12).
class AppTypography {
  const AppTypography._();

  static const String fontFamily = 'Atkinson Hyperlegible';
  static const String dyslexiaFontFamily = 'OpenDyslexic';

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
