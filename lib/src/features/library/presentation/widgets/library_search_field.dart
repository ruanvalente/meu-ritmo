import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/palette.dart';
import '../../../../core/design/radius.dart';
import '../../../../core/design/spacing.dart';

/// Busca local por título (G-NI-03): só no aparelho, sem histórico,
/// sem sugestões, sem rede.
class LibrarySearchField extends StatelessWidget {
  const LibrarySearchField({
    required this.controller,
    required this.focusNode,
    required this.hasText,
    required this.onChanged,
    required this.onClear,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      borderSide: BorderSide(color: palette.border, width: restingBorderWidth),
    );
    return Semantics(
      label: 'Buscar nos meus textos',
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: theme.textTheme.bodyMedium?.copyWith(color: palette.text),
        decoration: InputDecoration(
          hintText: 'Buscar nos meus textos',
          hintStyle: theme.textTheme.bodyMedium?.copyWith(
            color: palette.textMuted,
          ),
          filled: true,
          fillColor: palette.surface,
          prefixIcon: Icon(Icons.search, color: palette.textMuted),
          suffixIcon: hasText
              ? IconButton(
                  tooltip: 'Limpar busca',
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.minTouchTarget,
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  onPressed: onClear,
                  icon: Icon(Icons.close, color: palette.textMuted),
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.marginPhone,
            vertical: AppSpacing.grid * 2,
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: BorderSide(
              color: focusRingColor(theme.brightness),
              width: focusedFieldBorderWidth,
            ),
          ),
        ),
      ),
    );
  }
}
