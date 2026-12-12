import 'package:material_ui/material_ui.dart';

import '../../../../core/design/palette.dart';
import '../../../../core/design/typography.dart';
import '../../../settings/domain/reading_preferences.dart';

/// Estilo do corpo de leitura: o mesmo construtor na prévia e na
/// Sessão, para o que a prévia mostra ser o que a Sessão desenha.
/// O espaçamento entre letras dos tokens é em "em"; aqui vira dp.
TextStyle readingTextStyle(
  AppPalette palette,
  ReadingPreferences preferences, {
  bool muted = false,
}) {
  final wide = preferences.spacing == ReadingSpacing.wide;
  final size = preferences.fontSize.toDouble();
  return TextStyle(
    fontFamily: preferences.font == ReadingFont.dyslexia
        ? AppTypography.dyslexiaFontFamily
        : AppTypography.fontFamily,
    fontSize: size,
    height: wide
        ? AppTypography.readingLineHeightWide
        : AppTypography.readingLineHeight,
    letterSpacing:
        (wide ? AppTypography.letterSpacingWide : AppTypography.letterSpacing) *
        size,
    fontWeight: AppTypography.bodyWeight,
    color: muted ? palette.textMuted : palette.text,
  );
}
