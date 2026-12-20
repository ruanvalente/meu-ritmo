import 'package:material_ui/material_ui.dart';

import '../../../../core/design/button_styles.dart';
import '../../../../core/design/colors.dart';
import '../../../../core/design/library_layout.dart';
import '../../../../core/design/motion.dart';
import '../../../../core/design/palette.dart';
import '../../../../core/design/radius.dart';
import '../../../../core/design/spacing.dart';
import '../../../../core/design/typography.dart';

/// Destinos do menu hambúrguer do celular web (issue #68, protótipo
/// p. 9): Início é a tela atual; os demais fecham o menu e navegam.
enum LibraryMenuAction { home, progress, support, appearance, newText }

/// Botão "Menu"/"Fechar" do celular web: pílula clara com borda,
/// ícone sempre com rótulo, alvo de 48 (protótipo p. 9, como na
/// landing). Anuncia expandir/recolher para o leitor de tela.
class LibraryMenuButton extends StatelessWidget {
  const LibraryMenuButton({
    required this.expanded,
    required this.onPressed,
    this.focusNode,
    super.key,
  });

  final bool expanded;
  final VoidCallback onPressed;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final label = expanded ? 'Fechar' : 'Menu';
    return Semantics(
      button: true,
      expanded: expanded,
      label: label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: OutlinedButton(
          key: const ValueKey('library-menu-button'),
          focusNode: focusNode,
          clipBehavior: Clip.none,
          style: OutlinedButton.styleFrom(
            backgroundColor: palette.surface,
            foregroundColor: palette.text,
            minimumSize: const Size(0, AppSpacing.minTouchTarget),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.grid * 2,
            ),
            side: BorderSide(color: palette.border, width: restingBorderWidth),
            shape: const StadiumBorder(),
            textStyle: AppTextStyles.button,
            backgroundBuilder: focusRingBackgroundBuilder(
              radius: AppRadius.pill,
            ),
          ),
          onPressed: onPressed,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                expanded ? Icons.close : Icons.menu,
                size: LibraryLayout.menuButtonIconSize,
              ),
              const SizedBox(width: AppSpacing.grid),
              Text(label, softWrap: false, maxLines: 1),
            ],
          ),
        ),
      ),
    );
  }
}

/// Painel do menu sob a barra, cobrindo o conteúdo sem empurrá-lo
/// (protótipo p. 9), como divulgação não modal igual à landing: o
/// botão Fechar continua na árvore de semântica com
/// `aria-expanded=true`, tocar fora fecha sem ativar o que está
/// atrás e a abertura é um fade/deslize curto — zero com movimento
/// reduzido.
class LibraryMenuOverlay extends StatelessWidget {
  const LibraryMenuOverlay({
    required this.anchorRect,
    required this.onAction,
    required this.onDismiss,
    this.showAppearance = false,
    super.key,
  });

  final Rect anchorRect;
  final ValueChanged<LibraryMenuAction> onAction;
  final VoidCallback onDismiss;

  /// "Aparência" (#69) no menu do celular web; fora da web, some.
  final bool showAppearance;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final panelTop = anchorRect.bottom + AppSpacing.grid;
    final availableHeight =
        MediaQuery.sizeOf(context).height - panelTop - AppSpacing.marginPhone;
    final panel = Material(
      key: const ValueKey('library-menu-panel'),
      color: palette.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: palette.border, width: restingBorderWidth),
      ),
      shadowColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: availableHeight > 0 ? availableHeight : 0,
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            boxShadow: const [AppColors.floatingBarShadow],
          ),
          padding: const EdgeInsets.all(AppSpacing.grid),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _MenuItem(
                  icon: Icons.home_outlined,
                  label: 'Início',
                  current: true,
                  onPressed: () => onAction(LibraryMenuAction.home),
                ),
                _MenuItem(
                  icon: Icons.bar_chart,
                  label: 'Progresso',
                  onPressed: () => onAction(LibraryMenuAction.progress),
                ),
                _MenuItem(
                  icon: Icons.volunteer_activism,
                  label: 'Apoie',
                  onPressed: () => onAction(LibraryMenuAction.support),
                ),
                if (showAppearance)
                  _MenuItem(
                    icon: Icons.contrast,
                    label: 'Aparência',
                    onPressed: () => onAction(LibraryMenuAction.appearance),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.grid,
                    vertical: AppSpacing.grid,
                  ),
                  child: Divider(
                    height: restingBorderWidth,
                    color: palette.border,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.grid / 2,
                  ),
                  child: ElevatedButton(
                    clipBehavior: Clip.none,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: palette.primary,
                      foregroundColor: palette.primaryText,
                      minimumSize: const Size.fromHeight(
                        AppSpacing.primaryButtonMinHeight,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.grid * 2,
                        vertical: AppSpacing.grid,
                      ),
                      shape: const StadiumBorder(),
                      textStyle: AppTextStyles.button,
                      backgroundBuilder: focusRingBackgroundBuilder(
                        radius: AppRadius.pill,
                      ),
                    ),
                    onPressed: () => onAction(LibraryMenuAction.newText),
                    child: const Text(
                      '+ Novo texto',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.grid / 2),
              ],
            ),
          ),
        ),
      ),
    );
    final positioned = Positioned(
      left: AppSpacing.marginPhone,
      right: AppSpacing.marginPhone,
      top: panelTop,
      child: Semantics(
        container: true,
        label: 'Menu de navegação',
        child: reducedMotion
            ? panel
            : TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: CalmMotion.transition,
                curve: Curves.easeOut,
                builder: (context, value, child) => Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(
                      0,
                      -LibraryLayout.menuSlideDistance * (1 - value),
                    ),
                    child: child,
                  ),
                ),
                child: panel,
              ),
      ),
    );
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onDismiss,
            child: const ColoredBox(color: Colors.transparent),
          ),
        ),
        positioned,
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.current = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final foreground = current ? palette.accent : palette.text;
    return Semantics(
      button: true,
      selected: current,
      label: current ? '$label, atual' : label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: TextButton(
          clipBehavior: Clip.none,
          style: TextButton.styleFrom(
            backgroundColor: current ? palette.surface2 : Colors.transparent,
            foregroundColor: foreground,
            alignment: Alignment.centerLeft,
            minimumSize: const Size.fromHeight(AppSpacing.minTouchTarget),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.grid * 2,
              vertical: AppSpacing.grid,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(LibraryLayout.menuItemRadius),
            ),
            textStyle: AppTextStyles.button,
            backgroundBuilder: focusRingBackgroundBuilder(
              radius: LibraryLayout.menuItemRadius,
              alignment: Alignment.centerLeft,
            ),
          ),
          onPressed: onPressed,
          child: Row(
            children: [
              Icon(
                icon,
                size: LibraryLayout.menuItemIconSize,
                color: foreground,
              ),
              const SizedBox(width: LibraryLayout.menuItemIconGap),
              Expanded(child: Text(label)),
            ],
          ),
        ),
      ),
    );
  }
}
