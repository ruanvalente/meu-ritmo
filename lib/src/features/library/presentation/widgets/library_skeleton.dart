import 'package:material_ui/material_ui.dart';

import '../../../../core/design/colors.dart';
import '../../../../core/design/library_layout.dart';
import '../../../../core/design/radius.dart';
import '../../../../core/design/spacing.dart';
import '../../../../core/design/typography.dart';

/// Skeleton estático: sem animação, com paddings, alturas e espaçamentos do
/// layout final (DESIGN.md §5).
///
/// Inclui um placeholder de cabeçalho de seção antes dos cartões para o
/// estado de carregamento não dar salto leve ao abrir a lista real.
class LibrarySkeleton extends StatelessWidget {
  const LibrarySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final blockColor = isDark ? AppColorsDark.surface : AppColors.surface2;
    return Semantics(
      label: 'Carregando sua biblioteca…',
      child: ListView(
        key: const Key('library-skeleton'),
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.betweenCards),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                key: const Key('library-skeleton-header'),
                width: LibraryLayout.skeletonHeaderWidth,
                height: AppTypography.cardTitleLineHeight,
                decoration: BoxDecoration(
                  color: blockColor,
                  borderRadius: BorderRadius.circular(AppRadius.wordHighlight),
                ),
              ),
            ),
          ),
          for (var index = 0; index < LibraryLayout.maxCardsPerList; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.betweenCards),
              child: Container(
                key: Key('library-skeleton-card-$index'),
                height: LibraryLayout.cardMinHeight,
                decoration: BoxDecoration(
                  color: blockColor,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
