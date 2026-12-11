import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';

/// Topo fixo da Home/Biblioteca: ações com ícone e rótulo visível, e a
/// saudação neutra sem nome.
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            TextButton.icon(
              style: libraryTextButtonStyle(),
              clipBehavior: Clip.none,
              onPressed: onOpenProgress,
              icon: const Icon(Icons.bar_chart),
              label: const Text('Progresso'),
            ),
            const Spacer(),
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
          child: Text('Olá', style: theme.textTheme.titleLarge),
        ),
      ],
    );
  }
}
