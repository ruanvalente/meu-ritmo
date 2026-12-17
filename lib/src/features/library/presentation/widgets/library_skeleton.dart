import 'package:material_ui/material_ui.dart';

import '../../../../core/design/library_layout.dart';
import '../../../../core/design/palette.dart';
import '../../../../core/design/radius.dart';
import '../../../../core/design/spacing.dart';
import '../../../../core/design/typography.dart';

/// Skeleton estático no formato biblioteca: sem animação, com os
/// espaçamentos do layout final (DESIGN.md §4.2).
class LibrarySkeleton extends StatelessWidget {
  const LibrarySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final blockColor = AppPalette.of(context).surface2;

    Widget block({
      Key? key,
      double? width,
      required double height,
      required double radius,
    }) {
      return Container(
        key: key,
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: blockColor,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
    }

    Widget scrollRow(List<Widget> children) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      );
    }

    return Semantics(
      label: 'Carregando sua biblioteca…',
      child: Padding(
        key: const Key('library-skeleton'),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.marginPhone),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            block(
              key: const Key('library-skeleton-search'),
              height: AppSpacing.primaryButtonMinHeight,
              radius: AppRadius.pill,
            ),
            const SizedBox(height: AppSpacing.betweenCards),
            scrollRow([
              for (var index = 0; index < 3; index++) ...[
                if (index > 0)
                  const SizedBox(width: AppSpacing.minGapBetweenTargets),
                block(
                  width:
                      LibraryLayout.skeletonHeaderWidth *
                      LibraryLayout.skeletonHeaderShortWidthFraction,
                  height: AppSpacing.minTouchTarget,
                  radius: AppRadius.pill,
                ),
              ],
            ]),
            const SizedBox(height: AppSpacing.betweenSections),
            Align(
              alignment: Alignment.centerLeft,
              child: block(
                key: const Key('library-skeleton-header'),
                width: LibraryLayout.skeletonHeaderWidth,
                height: AppTypography.cardTitleLineHeight,
                radius: AppRadius.wordHighlight,
              ),
            ),
            const SizedBox(height: AppSpacing.betweenCards),
            scrollRow([
              for (
                var index = 0;
                index < LibraryLayout.maxCardsPerList;
                index++
              ) ...[
                if (index > 0) const SizedBox(width: AppSpacing.betweenCards),
                block(
                  key: Key('library-skeleton-card-$index'),
                  width: LibraryLayout.shelfCardWidth,
                  height: LibraryLayout.shelfCardHeight(1),
                  radius: AppRadius.card,
                ),
              ],
            ]),
          ],
        ),
      ),
    );
  }
}
