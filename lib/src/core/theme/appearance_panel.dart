import 'package:material_ui/material_ui.dart';

import '../design/appearance_layout.dart';
import '../design/button_styles.dart';
import '../design/colors.dart';
import '../design/palette.dart';
import '../design/radius.dart';
import '../design/spacing.dart';
import '../design/typography.dart';
import 'appearance_preference.dart';
import 'appearance_view_model.dart';

/// Abre o painel "Aparência" (protótipo web p. 10). O mesmo painel
/// serve à barra superior e, quando o menu hambúrguer do celular
/// chegar (#68), ao item dentro dele.
Future<void> showAppearancePanel(
  BuildContext context,
  AppearanceViewModel viewModel,
) {
  return showDialog<void>(
    context: context,
    builder: (context) => AppearancePanel(viewModel: viewModel),
  );
}

class AppearancePanel extends StatelessWidget {
  const AppearancePanel({required this.viewModel, super.key});

  final AppearanceViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Dialog(
      backgroundColor: palette.surface,
      insetPadding: const EdgeInsets.all(AppSpacing.marginPhone),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.panel),
        side: BorderSide(color: palette.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppearanceLayout.panelMaxWidth,
        ),
        // Rolável na vertical: a 200% ou numa janela baixa o
        // conteúdo passa da altura do diálogo; rolar mantém texto
        // e alvos no tamanho cheio, sem cortar o "Fechar".
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.marginTablet),
          child: ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Aparência',
                    style: AppTextStyles.displayBrand.copyWith(
                      color: palette.text,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.grid),
                Text(
                  'Como você quer ver o Meu Ritmo neste aparelho?',
                  style: AppTextStyles.secondary.copyWith(
                    color: palette.textMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.betweenSections),
                AppearanceSelector(
                  selected: viewModel.preference,
                  onSelected: viewModel.select,
                ),
                const SizedBox(height: AppSpacing.betweenCards),
                Text(
                  _explanation(viewModel.preference),
                  style: AppTextStyles.secondary.copyWith(
                    color: palette.textMuted,
                  ),
                ),
                if (viewModel.errorMessage case final message?) ...[
                  const SizedBox(height: AppSpacing.betweenCards),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      message,
                      style: AppTextStyles.secondary.copyWith(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColorsDark.errorText
                            : AppColors.errorText,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.grid),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: palette.text,
                      textStyle: AppTextStyles.button,
                      minimumSize: const Size(
                        AppSpacing.minTouchTarget,
                        AppSpacing.minTouchTarget,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.grid * 2,
                      ),
                      backgroundBuilder: focusRingBackgroundBuilder(
                        radius: AppRadius.button,
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Fechar'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _explanation(AppearancePreference preference) => switch (preference) {
    AppearancePreference.system =>
      'Sistema segue o tema do seu aparelho. '
          'Se ele mudar, o Meu Ritmo muda junto.',
    AppearancePreference.light =>
      'Claro fica fixo neste navegador, sem conta. '
          'Voltar para Sistema devolve a decisão ao aparelho.',
    AppearancePreference.dark =>
      'Escuro fica fixo neste navegador, sem conta. '
          'Voltar para Sistema devolve a decisão ao aparelho.',
  };
}

/// Seletor Sistema | Claro | Escuro: segmentado em pílula quando
/// os três rótulos cabem; em linhas empilhadas a 320 px ou com a
/// fonte grande, sem cortar texto nem encolher o alvo.
class AppearanceSelector extends StatelessWidget {
  const AppearanceSelector({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final AppearancePreference selected;
  final ValueChanged<AppearancePreference> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            constraints.maxWidth < AppearanceLayout.stackedMaxWidth ||
            MediaQuery.textScalerOf(context).scale(1) >
                AppearanceLayout.largeTextScaleThreshold;
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final preference in AppearancePreference.values) ...[
                if (preference != AppearancePreference.values.first)
                  const SizedBox(height: AppSpacing.grid),
                _AppearanceOption(
                  preference: preference,
                  selected: preference == selected,
                  stacked: true,
                  onPressed: () => onSelected(preference),
                ),
              ],
            ],
          );
        }
        return Container(
          height: AppearanceLayout.segmentedHeight,
          padding: const EdgeInsets.all(AppSpacing.grid / 2),
          decoration: BoxDecoration(
            color: palette.surface2,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: palette.border),
          ),
          child: Row(
            children: [
              for (final preference in AppearancePreference.values)
                Expanded(
                  child: _AppearanceOption(
                    preference: preference,
                    selected: preference == selected,
                    stacked: false,
                    onPressed: () => onSelected(preference),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AppearanceOption extends StatelessWidget {
  const _AppearanceOption({
    required this.preference,
    required this.selected,
    required this.stacked,
    required this.onPressed,
  });

  final AppearancePreference preference;
  final bool selected;
  final bool stacked;
  final VoidCallback onPressed;

  IconData get _icon => switch (preference) {
    AppearancePreference.system => Icons.contrast,
    AppearancePreference.light => Icons.light_mode,
    AppearancePreference.dark => Icons.dark_mode,
  };

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final foreground = selected ? palette.primaryText : palette.text;
    return Semantics(
      button: true,
      selected: selected,
      label: preference.label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: TextButton(
          style: TextButton.styleFrom(
            backgroundColor: selected
                ? palette.primary
                : stacked
                ? palette.surface2
                : Colors.transparent,
            foregroundColor: foreground,
            textStyle: AppTextStyles.button,
            minimumSize: Size(
              AppSpacing.minTouchTarget,
              stacked
                  ? AppearanceLayout.stackedOptionHeight
                  : AppearanceLayout.optionHeight,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: stacked
                  ? AppSpacing.betweenSections
                  : AppSpacing.grid,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              side: stacked && !selected
                  ? BorderSide(color: palette.border)
                  : BorderSide.none,
            ),
            backgroundBuilder: focusRingBackgroundBuilder(
              radius: AppRadius.pill,
            ),
          ),
          clipBehavior: Clip.none,
          onPressed: onPressed,
          child: Row(
            mainAxisSize: stacked ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: stacked
                ? MainAxisAlignment.start
                : MainAxisAlignment.center,
            children: [
              Icon(_icon, size: AppearanceLayout.iconSize, color: foreground),
              const SizedBox(width: AppSpacing.grid),
              Flexible(child: Text(preference.label)),
            ],
          ),
        ),
      ),
    );
  }
}
