import 'package:material_ui/material_ui.dart';

import '../core/design/library_layout.dart';
import '../core/design/palette.dart';
import '../core/design/radius.dart';
import '../core/design/spacing.dart';

/// Tela honesta para uma parte que ainda não existe, alinhada ao novo
/// layout sem virar feature (DESIGN.md §4.2, issue #19). Não é regra de
/// negócio: só mostra o nome fixo e a issue responsável.
class PendingScreen extends StatelessWidget {
  const PendingScreen({
    required this.title,
    required this.mr,
    this.detail,
    super.key,
  });

  final String title;
  final String mr;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: palette.bg,
        foregroundColor: palette.text,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.marginPhone),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(LibraryLayout.cardPadding),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$title — a implementar ($mr).',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.text,
                  ),
                ),
                if (detail case final detail?) ...[
                  const SizedBox(height: AppSpacing.betweenCards),
                  Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
