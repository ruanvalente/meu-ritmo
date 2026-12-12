import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/library_layout.dart';
import '../../../../core/design/spacing.dart';
import '../../domain/library_filter.dart';

const _chipLabels = {
  LibraryFilter.all: 'Todos',
  LibraryFilter.continueReading: 'Continuar lendo',
  LibraryFilter.myTexts: 'Meus textos',
  LibraryFilter.readyTexts: 'Textos prontos',
};

/// Chips de filtro por situação (G-NI-04): fileira rolável, rótulo
/// nunca truncado, estado selecionado dito em texto.
class LibraryFilterChips extends StatelessWidget {
  const LibraryFilterChips({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final LibraryFilter selected;
  final ValueChanged<LibraryFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final scaledChipHeight = LibraryLayout.chipScaledHeight * textScale;
    final chipHeight = AppSpacing.minTouchTarget > scaledChipHeight
        ? AppSpacing.minTouchTarget
        : scaledChipHeight;
    final rowHeight = chipHeight + AppSpacing.grid * 2;
    return SizedBox(
      height: rowHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.marginPhone,
          vertical: AppSpacing.grid,
        ),
        itemCount: LibraryFilter.values.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: AppSpacing.minGapBetweenTargets),
        itemBuilder: (context, index) {
          final filter = LibraryFilter.values[index];
          final isSelected = filter == selected;
          return Semantics(
            button: true,
            selected: isSelected,
            label: _chipLabels[filter],
            onTap: () => onSelected(filter),
            child: ExcludeSemantics(
              child: TextButton(
                style: libraryChipStyle(
                  Theme.of(context),
                  selected: isSelected,
                ),
                clipBehavior: Clip.none,
                onPressed: () => onSelected(filter),
                child: Text(_chipLabels[filter]!),
              ),
            ),
          );
        },
      ),
    );
  }
}
