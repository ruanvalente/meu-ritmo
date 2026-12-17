import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/colors.dart';
import '../../../../core/design/radius.dart';
import '../../../../core/design/spacing.dart';

/// Erro suave da Home/Biblioteca: sem título vermelho, sem ícone de alerta.
class LibraryErrorState extends StatelessWidget {
  const LibraryErrorState({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final background = isDark ? AppColorsDark.errorBg : AppColors.errorBg;
    final foreground = isDark ? AppColorsDark.errorText : AppColors.errorText;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.betweenSections),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Não consegui abrir sua biblioteca. Tente de novo.',
              style: theme.textTheme.bodyMedium?.copyWith(color: foreground),
            ),
            const SizedBox(height: AppSpacing.betweenCards),
            TextButton(
              style: libraryTextButtonStyle(),
              clipBehavior: Clip.none,
              onPressed: onRetry,
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      ),
    );
  }
}
