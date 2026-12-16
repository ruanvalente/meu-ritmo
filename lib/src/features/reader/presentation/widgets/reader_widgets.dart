import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/colors.dart';
import '../../../../core/design/palette.dart';
import '../../../../core/design/reader_layout.dart';
import '../../../../core/design/radius.dart';
import '../../../../core/design/spacing.dart';
import '../../../../core/design/text_scale.dart';
import '../../../../core/design/typography.dart';

double readerMargin(BuildContext context) {
  return MediaQuery.sizeOf(context).width >= 600
      ? AppSpacing.marginTablet
      : AppSpacing.marginPhone;
}

TextStyle interfaceStyle(AppPalette palette, {bool muted = false}) {
  return AppTextStyles.interfaceBody.copyWith(
    color: muted ? palette.textMuted : palette.text,
  );
}

TextStyle secondaryStyle(AppPalette palette, {bool muted = true}) {
  return AppTextStyles.secondary.copyWith(
    color: muted ? palette.textMuted : palette.text,
  );
}

class PrimaryReaderButton extends StatelessWidget {
  const PrimaryReaderButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: palette.primaryText,
          minimumSize: const Size.fromHeight(AppSpacing.primaryButtonMinHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          backgroundBuilder: focusRingBackgroundBuilder(
            radius: AppRadius.button,
          ),
        ),
        child: Text(label, style: AppTextStyles.button, textAlign: .center),
      ),
    );
  }
}

class SecondaryReaderButton extends StatelessWidget {
  const SecondaryReaderButton({
    required this.label,
    required this.onPressed,
    this.minHeight = AppSpacing.primaryButtonMinHeight,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.surface2,
          foregroundColor: palette.text,
          elevation: 0,
          minimumSize: Size.fromHeight(minHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          backgroundBuilder: focusRingBackgroundBuilder(
            radius: AppRadius.button,
          ),
        ),
        child: Text(label, style: AppTextStyles.button, textAlign: .center),
      ),
    );
  }
}

/// Botão com nó semântico próprio: o leitor de tela anuncia rótulo e
/// estado, e o filho visual não duplica o texto.
class SemanticReaderButton extends StatelessWidget {
  const SemanticReaderButton({
    required this.semanticLabel,
    required this.enabled,
    required this.onPressed,
    required this.style,
    required this.child,
    super.key,
  });

  final String semanticLabel;
  final bool enabled;
  final VoidCallback onPressed;
  final ButtonStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      onTap: enabled ? onPressed : null,
      child: ExcludeSemantics(
        child: ElevatedButton(
          onPressed: enabled ? onPressed : null,
          style: style,
          child: child,
        ),
      ),
    );
  }
}

/// Caixa calma dentro do fluxo: nunca modal, nunca alerta vermelho.
class CalmMessageBox extends StatelessWidget {
  const CalmMessageBox({required this.message, this.action, super.key});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        decoration: BoxDecoration(
          color: palette.surface2,
          border: Border.all(color: palette.border),
          borderRadius: BorderRadius.circular(AppRadius.panel),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(message, style: interfaceStyle(palette)),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.grid),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorMessageBox extends StatelessWidget {
  const ErrorMessageBox({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: dark ? AppColorsDark.errorBg : AppColors.errorBg,
        borderRadius: BorderRadius.circular(AppRadius.panel),
      ),
      child: Text(
        message,
        style: AppTextStyles.interfaceBody.copyWith(
          color: dark ? AppColorsDark.errorText : AppColors.errorText,
        ),
      ),
    );
  }
}

/// Barra decorativa para o leitor de tela: a frase ao lado já diz o
/// número; a barra não duplica a informação.
class ReaderProgressBar extends StatelessWidget {
  const ReaderProgressBar({
    required this.fraction,
    required this.height,
    this.minimumFill = 0,
    this.capBeforeFull = false,
    super.key,
  });

  final double fraction;
  final double height;
  final double minimumFill;
  final bool capBeforeFull;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final total = constraints.maxWidth;
          var fill = total * fraction.clamp(0.0, 1.0).toDouble();
          if (fraction > 0 && fill < minimumFill) fill = minimumFill;
          if (capBeforeFull && fraction < 1 && fill > total - AppSpacing.grid) {
            fill = total - AppSpacing.grid;
          }
          return Container(
            height: height,
            decoration: BoxDecoration(
              color: palette.surface2,
              borderRadius: BorderRadius.circular(height / 2),
            ),
            alignment: Alignment.centerLeft,
            child: Container(
              width: fill,
              height: height,
              decoration: BoxDecoration(
                color: palette.primary,
                borderRadius: BorderRadius.circular(height / 2),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ChipOption<T> {
  const ChipOption(this.value, this.label);

  final T value;
  final String label;
}

/// A 200% de fonte os chips empilham em vez de cortar o rótulo.
class ReaderChipGroup<T> extends StatelessWidget {
  const ReaderChipGroup({
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.chipHeight = ReaderLayout.choiceChipHeight,
    this.twoByTwo = false,
    super.key,
  });

  final String label;
  final List<ChipOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final double chipHeight;
  final bool twoByTwo;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final largeText = AppTextScale.isLarge(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            label,
            style: secondaryStyle(palette)
                .copyWith(fontWeight: AppTypography.emphasisWeight),
          ),
        ),
        const SizedBox(height: AppSpacing.grid),
        if (twoByTwo && largeText)
          _grid(context)
        else if (largeText && options.length > 2)
          _stacked(context)
        else
          Row(
            children: [
              for (var index = 0; index < options.length; index++) ...[
                if (index > 0) const SizedBox(width: AppSpacing.grid),
                Expanded(child: _chip(context, options[index])),
              ],
            ],
          ),
      ],
    );
  }

  Widget _grid(BuildContext context) {
    return Column(
      children: [
        for (var row = 0; row < options.length; row += 2) ...[
          if (row > 0) const SizedBox(height: AppSpacing.grid),
          Row(
            children: [
              Expanded(child: _chip(context, options[row])),
              const SizedBox(width: AppSpacing.grid),
              Expanded(
                child: row + 1 < options.length
                    ? _chip(context, options[row + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _stacked(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < options.length; index++) ...[
          if (index > 0) const SizedBox(height: AppSpacing.grid),
          _chip(context, options[index]),
        ],
      ],
    );
  }

  Widget _chip(BuildContext context, ChipOption<T> option) {
    final palette = AppPalette.of(context);
    final isSelected = option.value == selected;
    return Semantics(
      button: true,
      selected: isSelected,
      label: option.label,
      onTap: () => onSelected(option.value),
      child: ExcludeSemantics(
        child: ElevatedButton(
          onPressed: () => onSelected(option.value),
          style: ElevatedButton.styleFrom(
            backgroundColor: isSelected ? palette.primary : palette.surface,
            foregroundColor: isSelected ? palette.primaryText : palette.text,
            elevation: 0,
            minimumSize: Size.fromHeight(chipHeight),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.grid,
              vertical: AppSpacing.grid,
            ),
            shape: const StadiumBorder(),
            side: BorderSide(
              color: isSelected ? palette.primary : palette.border,
            ),
            backgroundBuilder: focusRingBackgroundBuilder(
              radius: AppRadius.pill,
            ),
          ),
          child: Text(
            option.label,
            style: AppTextStyles.button,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class ReaderSwitchRow extends StatelessWidget {
  const ReaderSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Rótulo e interruptor num nó só: o leitor de tela diz o nome,
    // o estado ligado/desligado e se está desativado.
    return MergeSemantics(
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: interfaceStyle(palette)
                  .copyWith(fontWeight: AppTypography.emphasisWeight),
            ),
          ),
          const SizedBox(width: AppSpacing.betweenCards),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: palette.primary,
            activeThumbColor: dark ? AppColorsDark.bg : AppColors.surface,
            inactiveTrackColor: palette.surface2,
            inactiveThumbColor: dark
                ? AppColorsDark.surface
                : AppColors.surface,
            trackOutlineColor: WidgetStatePropertyAll(palette.textMuted),
          ),
        ],
      ),
    );
  }
}
