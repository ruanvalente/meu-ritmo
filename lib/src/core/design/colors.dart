import 'package:material_ui/material_ui.dart';

/// Tokens de cor do novo padrão visual (DESIGN.md §3.1/§3.2, issue #27).
/// Única fonte de valores no código.
class AppColors {
  const AppColors._();

  static const Color bg = Color(0xFFFAF6EE);
  static const Color surface = Color(0xFFFFFCF5);
  static const Color surface2 = Color(0xFFE9DFD0);
  static const Color presentation = surface2;
  static const Color text = Color(0xFF2B2620);
  static const Color textMuted = Color(0xFF5C5246);
  static const Color primary = Color(0xFF1A1815);
  static const Color primaryText = Color(0xFFFFFFFF);
  static const Color accent = Color(0xFF92421C);
  static const Color marigold = Color(0xFFE89B1C);
  static const Color highlight = Color(0xFFFFE9A8);
  static const Color focusRing = accent;
  static const Color floatingBar = Color(0xFFFFFFFF);
  static const Color gradientStart = Color(0xFFF3E9D7);
  static const Color gradientEnd = Color(0xFFE6D5B8);
  static const Color successBg = Color(0xFFE6F0E8);
  static const Color successText = Color(0xFF2F6B4A);
  static const Color errorBg = Color(0xFFF7E6E1);
  static const Color errorText = Color(0xFF8A3D2E);
  static const Color warningBg = Color(0xFFFBF0D3);
  static const Color warningText = Color(0xFF6B5518);
  static const Color border = Color(0xFFDED2C0);

  static const BoxShadow shadow = BoxShadow(
    color: Color(0x142B2620),
    offset: Offset(0, 1),
    blurRadius: 2,
  );

  static const BoxShadow floatingBarShadow = BoxShadow(
    color: Color(0x1F2B2620),
    offset: Offset(0, 4),
    blurRadius: 16,
  );
}

class AppColorsDark {
  const AppColorsDark._();

  static const Color bg = Color(0xFF201B16);
  static const Color surface = Color(0xFF2A241E);
  static const Color surface2 = Color(0xFF372E25);
  static const Color presentation = surface2;
  static const Color border = surface2;
  static const Color text = Color(0xFFF2EEE3);
  static const Color textMuted = Color(0xFFD8CBB6);
  static const Color primary = Color(0xFFF2EEE3);
  static const Color primaryText = Color(0xFF1A1815);
  static const Color accent = Color(0xFFE0A37E);
  static const Color marigold = AppColors.marigold;
  static const Color focusRing = primary;
  static const Color floatingBar = surface;
  static const Color gradientStart = Color(0xFF2A241E);
  static const Color gradientEnd = Color(0xFF372E25);
  static const Color highlight = Color(0xFF4A4420);
  static const Color errorText = Color(0xFFE8AFA3);
  static const Color errorBg = Color(0xFF3A2320);
}

/// Degradê calmo bege/creme (G-RD-03): fundo de apresentação, nunca atrás
/// do texto da Sessão e sem folha/floral.
LinearGradient calmGradient(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: dark
        ? const [AppColorsDark.gradientStart, AppColorsDark.gradientEnd]
        : const [AppColors.gradientStart, AppColors.gradientEnd],
  );
}
