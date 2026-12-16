import 'package:material_ui/material_ui.dart';

import 'colors.dart';

/// Tokens de cor resolvidos pelo brilho atual (DESIGN.md §3.1/§3.2).
class AppPalette {
  const AppPalette({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.text,
    required this.textMuted,
    required this.primary,
    required this.primaryText,
    required this.highlight,
    required this.border,
    required this.accent,
    required this.presentation,
  });

  factory AppPalette.of(BuildContext context) =>
      AppPalette.forBrightness(Theme.of(context).brightness);

  factory AppPalette.forBrightness(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const AppPalette(
        bg: AppColorsDark.bg,
        surface: AppColorsDark.surface,
        surface2: AppColorsDark.surface2,
        text: AppColorsDark.text,
        textMuted: AppColorsDark.textMuted,
        primary: AppColorsDark.primary,
        primaryText: AppColorsDark.primaryText,
        highlight: AppColorsDark.highlight,
        border: AppColorsDark.border,
        accent: AppColorsDark.accent,
        presentation: AppColorsDark.presentation,
      );
    }
    return const AppPalette(
      bg: AppColors.bg,
      surface: AppColors.surface,
      surface2: AppColors.surface2,
      text: AppColors.text,
      textMuted: AppColors.textMuted,
      primary: AppColors.primary,
      primaryText: AppColors.primaryText,
      highlight: AppColors.highlight,
      border: AppColors.border,
      accent: AppColors.accent,
      presentation: AppColors.presentation,
    );
  }

  final Color bg;
  final Color surface;
  final Color surface2;
  final Color text;
  final Color textMuted;
  final Color primary;
  final Color primaryText;
  final Color highlight;
  final Color border;
  final Color accent;
  final Color presentation;
}
