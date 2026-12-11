import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/colors.dart';
import '../../../../core/design/spacing.dart';
import '../../domain/library_text.dart';

/// Rótulo do cartão de texto (DESIGN.md §4.2).
///
/// Lido mostra "Lido"; em progresso mostra o percentual e o restante; sem
/// progresso mostra só o tempo, nunca "0%".
String textCardLabel(LibraryText text, {required bool showProgress}) {
  if (text.lido || text.minutosRestantes == null) {
    return 'Lido';
  }
  if (showProgress && text.percentual > 0) {
    return '${text.percentual}% — ~${text.minutosRestantes} min restantes';
  }
  return '~${text.minutosRestantes} min';
}

class TextCard extends StatelessWidget {
  const TextCard({
    required this.text,
    required this.showProgress,
    required this.onTap,
    super.key,
  });

  final LibraryText text;
  final bool showProgress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.brightness == Brightness.dark
        ? AppColorsDark.textMuted
        : AppColors.textMuted;
    return TextButton(
      style: libraryCardStyle(theme),
      clipBehavior: Clip.none,
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text.titulo, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.grid / 2),
          Text(
            textCardLabel(text, showProgress: showProgress),
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ],
      ),
    );
  }
}
