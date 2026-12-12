import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/palette.dart';
import '../../../../core/design/spacing.dart';

/// Topo fixo da Home/Biblioteca: ações com ícone e rótulo visível, e a
/// saudação neutra sem nome (DESIGN.md §4.2, G-NI-02).
class LibraryHeader extends StatelessWidget {
  const LibraryHeader({
    required this.onOpenProgress,
    required this.onOpenSupport,
    super.key,
  });

  final VoidCallback onOpenProgress;
  final VoidCallback onOpenSupport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          spacing: AppSpacing.minGapBetweenTargets,
          overflowSpacing: AppSpacing.minGapBetweenTargets,
          children: [
            TextButton.icon(
              style: libraryTextButtonStyle(),
              clipBehavior: Clip.none,
              onPressed: onOpenProgress,
              icon: const Icon(Icons.bar_chart),
              label: const Text('Progresso'),
            ),
            TextButton.icon(
              style: libraryTextButtonStyle(),
              clipBehavior: Clip.none,
              onPressed: onOpenSupport,
              icon: const Icon(Icons.volunteer_activism),
              label: const Text('Apoie'),
            ),
          ],
        ),
        Semantics(
          header: true,
          child: Text(
            'Olá',
            style: theme.textTheme.titleLarge?.copyWith(color: palette.text),
          ),
        ),
        Text(
          'O que você quer ler hoje?',
          style: theme.textTheme.bodySmall?.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}
