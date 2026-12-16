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
    required this.progress,
    required this.presentation,
    required this.progressFill,
    required this.chipBackground,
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
        progress: AppColorsDark.marigold,
        presentation: AppColorsDark.presentation,
        progressFill: AppColorsDark.marigold,
        chipBackground: AppColorsDark.surface2,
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
      progress: AppColors.accent,
      presentation: AppColors.presentation,
      progressFill: AppColors.accent,
      chipBackground: AppColors.surface,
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

  /// Preenchimento das barras de tempo/progresso (DESIGN.md §3.4):
  /// terracota no claro, marigold no escuro.
  final Color progress;
  final Color presentation;

  /// Preenchimento da barra de progresso em trechos: terracota no
  /// claro, marigold no escuro (PDF v2, páginas 6 e 12).
  final Color progressFill;

  /// Fundo do chip não selecionado: superfície clara no claro,
  /// `surface-2` no escuro (PDF v2, páginas 6 e 12).
  final Color chipBackground;
}
