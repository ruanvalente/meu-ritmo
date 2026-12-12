import 'package:material_ui/material_ui.dart';

/// Tokens de cor de DESIGN.md §3.1 (modo claro) e §3.2 (modo escuro suave).
///
/// Única fonte de valores de cor no código (AGENTS.md §5). Nenhum outro
/// arquivo repete um valor hex.
class AppColors {
  const AppColors._();

  static const Color bg = Color(0xFFF7F1E3);
  static const Color surface = Color(0xFFFFFDF6);
  static const Color surface2 = Color(0xFFEFE7D3);
  static const Color text = Color(0xFF26241F);
  static const Color textMuted = Color(0xFF5C564A);
  static const Color primary = Color(0xFF33665A);
  static const Color primaryText = Color(0xFFFFFFFF);
  static const Color highlight = Color(0xFFFFE9A8);
  static const Color focusRing = Color(0xFF1F4D44);
  static const Color successBg = Color(0xFFE6F0E8);
  static const Color successText = Color(0xFF2F6B4A);
  static const Color errorBg = Color(0xFFF7E6E1);
  static const Color errorText = Color(0xFF8A3D2E);
  static const Color warningBg = Color(0xFFFBF0D3);
  static const Color warningText = Color(0xFF6B5518);
  static const Color border = Color(0xFFE3DAC2);

  static const BoxShadow shadow = BoxShadow(
    color: Color(0x1426241F),
    offset: Offset(0, 1),
    blurRadius: 2,
  );
}

/// Tokens de cor do modo escuro suave (DESIGN.md §3.2).
class AppColorsDark {
  const AppColorsDark._();

  static const Color bg = Color(0xFF1E1E1A);
  static const Color surface = Color(0xFF2A2A25);
  static const Color surface2 = Color(0xFF35352E);
  static const Color border = surface2;
  static const Color text = Color(0xFFF2EEE3);
  static const Color textMuted = Color(0xFFC9C2B0);
  static const Color primary = Color(0xFF7FB5A6);

  /// Anel de foco no escuro (DESIGN.md §3.2): alias do primário, sem valor novo.
  static const Color focusRing = primary;
  // Texto escuro sobre o primário claro: o texto claro sobre este verde
  // fica em ~2:1, abaixo do mínimo de 4,5:1 (DESIGN.md §7, item 12);
  // o texto escuro chega a ~6,7:1 sem mudar o primário do modo escuro.
  static const Color primaryText = AppColors.text;
  static const Color highlight = Color(0xFF5A4D1F);
  static const Color errorText = Color(0xFFE8AFA3);
  static const Color errorBg = Color(0xFF3A2320);
}
