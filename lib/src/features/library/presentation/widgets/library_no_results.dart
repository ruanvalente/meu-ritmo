import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/library_layout.dart';
import '../../../../core/design/palette.dart';
import '../../../../core/design/radius.dart';
import '../../../../core/design/spacing.dart';

/// Busca sem resultado (DESIGN.md §4.2): mensagem calma, sem vermelho,
/// com caminho de volta.
class LibraryNoResults extends StatelessWidget {
  const LibraryNoResults({
    required this.onClearSearch,
    required this.showBackToAll,
    required this.onBackToAll,
    super.key,
  });

  final VoidCallback onClearSearch;
  final bool showBackToAll;
  final VoidCallback onBackToAll;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.marginPhone),
      child: Semantics(
        liveRegion: true,
        child: Container(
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
                'Não encontrei esse texto. Tente outro nome ou veja os '
                'textos prontos.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: palette.text),
              ),
              const SizedBox(height: AppSpacing.betweenCards),
              Wrap(
                spacing: AppSpacing.minGapBetweenTargets,
                children: [
                  TextButton(
                    style: libraryTextButtonStyle(),
                    clipBehavior: Clip.none,
                    onPressed: onClearSearch,
                    child: const Text('Limpar busca'),
                  ),
                  if (showBackToAll)
                    TextButton(
                      style: libraryTextButtonStyle(),
                      clipBehavior: Clip.none,
                      onPressed: onBackToAll,
                      child: const Text('Voltar a Todos'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
