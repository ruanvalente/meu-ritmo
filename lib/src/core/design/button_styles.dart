import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'library_layout.dart';
import 'palette.dart';
import 'radius.dart';
import 'spacing.dart';
import 'typography.dart';

const double focusRingStrokeWidth = 3;
const double focusRingGap = 2;
const double focusRingOuterInset = focusRingGap + focusRingStrokeWidth;
const double restingBorderWidth = 1;
const double focusedFieldBorderWidth = 2;

Color focusRingColor(Brightness brightness) {
  return brightness == Brightness.dark
      ? AppColorsDark.focusRing
      : AppColors.focusRing;
}

/// Geometria do anel de foco inflado fora do componente (DESIGN.md §6).
RRect focusRingRRect(Rect componentRect, double radius) {
  final inflate = focusRingGap + focusRingStrokeWidth / 2;
  return RRect.fromRectAndRadius(
    componentRect.inflate(inflate),
    Radius.circular(radius + inflate),
  );
}

ButtonLayerBuilder focusRingBackgroundBuilder({
  required double radius,
  Alignment alignment = Alignment.center,
}) {
  return (context, states, child) {
    return _FocusRingBackground(
      showRing: states.contains(WidgetState.focused),
      radius: radius,
      alignment: alignment,
      color: focusRingColor(Theme.of(context).brightness),
      child: child,
    );
  };
}

ButtonStyle libraryTextButtonStyle() {
  return TextButton.styleFrom(
    minimumSize: const Size(
      AppSpacing.minTouchTarget,
      AppSpacing.minTouchTarget,
    ),
    backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.button),
  );
}

ButtonStyle libraryCardStyle(ThemeData theme) {
  final isDark = theme.brightness == Brightness.dark;
  final background = isDark ? AppColorsDark.surface : AppColors.surface;
  final foreground = isDark ? AppColorsDark.text : AppColors.text;
  final restingBorderColor = isDark ? AppColorsDark.surface : AppColors.border;
  final restingBorder = BorderSide(
    color: restingBorderColor,
    width: restingBorderWidth,
  );

  return ButtonStyle(
    backgroundColor: WidgetStatePropertyAll<Color>(background),
    foregroundColor: WidgetStatePropertyAll<Color>(foreground),
    alignment: Alignment.centerLeft,
    minimumSize: const WidgetStatePropertyAll<Size>(
      Size(0, LibraryLayout.cardMinHeight),
    ),
    padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
      EdgeInsets.symmetric(
        horizontal: AppSpacing.grid * 2,
        vertical: AppSpacing.betweenCards,
      ),
    ),
    shape: WidgetStatePropertyAll<OutlinedBorder>(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
    ),
    side: WidgetStatePropertyAll<BorderSide?>(restingBorder),
    backgroundBuilder: focusRingBackgroundBuilder(
      radius: AppRadius.card,
      alignment: Alignment.centerLeft,
    ),
  );
}

/// Estilo do chip de filtro da Home/Biblioteca (DESIGN.md §4.2).
ButtonStyle libraryChipStyle(ThemeData theme, {required bool selected}) {
  final palette = AppPalette.forBrightness(theme.brightness);
  return ButtonStyle(
    backgroundColor: WidgetStatePropertyAll<Color>(
      selected ? palette.primary : palette.chipBackground,
    ),
    foregroundColor: WidgetStatePropertyAll<Color>(
      selected ? palette.primaryText : palette.text,
    ),
    alignment: Alignment.center,
    minimumSize: const WidgetStatePropertyAll<Size>(
      Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
    ),
    padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
      EdgeInsets.symmetric(
        horizontal: AppSpacing.grid * 2,
        vertical: AppSpacing.grid,
      ),
    ),
    shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
    side: WidgetStatePropertyAll<BorderSide?>(
      BorderSide(
        color: selected ? palette.primary : palette.border,
        width: restingBorderWidth,
      ),
    ),
    backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.pill),
  );
}

/// Estilo do cartão da Home/Biblioteca (DESIGN.md §4.2, G-RD-07).
///
/// Ao lado de [libraryCardStyle] sem mudar a semântica dele, que a
/// Importar também usa. [background] e [padding] variam por desenho do
/// cartão (largo, preto serifado, painel da coruja com faixa preta);
/// o conteúdo desenha o próprio respiro quando o padding é zero.
ButtonStyle libraryShelfCardStyle(
  ThemeData theme, {
  Color? background,
  EdgeInsetsGeometry? padding,
}) {
  final palette = AppPalette.forBrightness(theme.brightness);
  final dark = theme.brightness == Brightness.dark;
  final cardBackground = background ?? palette.surface;
  final borderColor = cardBackground == AppColors.primary && dark
      ? palette.border
      : cardBackground == palette.surface
      ? palette.border
      : cardBackground;
  return ButtonStyle(
    backgroundColor: WidgetStatePropertyAll<Color>(cardBackground),
    foregroundColor: WidgetStatePropertyAll<Color>(palette.text),
    alignment: Alignment.topLeft,
    minimumSize: const WidgetStatePropertyAll<Size>(
      Size(0, LibraryLayout.cardMinHeight),
    ),
    padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(
      padding ?? const EdgeInsets.all(LibraryLayout.cardPadding),
    ),
    shape: WidgetStatePropertyAll<OutlinedBorder>(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
    ),
    side: WidgetStatePropertyAll<BorderSide?>(
      BorderSide(color: borderColor, width: restingBorderWidth),
    ),
    backgroundBuilder: focusRingBackgroundBuilder(
      radius: AppRadius.card,
      alignment: Alignment.topLeft,
    ),
  );
}

/// "Ver todos" / "Ver os N textos": alvo ≥ 48 dp encostado na margem.
ButtonStyle libraryExpandButtonStyle() {
  return TextButton.styleFrom(
    minimumSize: const Size(
      AppSpacing.minTouchTarget,
      AppSpacing.minTouchTarget,
    ),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.grid),
    backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.button),
  );
}

/// "Pular" / "Prefiro não dizer" do Onboarding (redesign v2,
/// págs. 4–5): rótulo em negrito, alvo ≥ 48×48 dp. A saída do passo
/// do nome vem em `text`; "Pular" em `textMuted` (≥ 4,5:1 sobre `bg`
/// nos dois modos).
ButtonStyle onboardingSkipStyle(ThemeData theme, {bool emphasized = false}) {
  final palette = AppPalette.forBrightness(theme.brightness);
  return TextButton.styleFrom(
    foregroundColor: emphasized ? palette.text : palette.textMuted,
    textStyle: AppTextStyles.button,
    minimumSize: const Size(
      AppSpacing.minTouchTarget,
      AppSpacing.minTouchTarget,
    ),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.grid),
    backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.button),
  );
}

/// "Avançar" e "Começar" do Onboarding: pílula primária de 56 dp
/// com rótulo (redesign v2, págs. 4–5; G-RD-04).
ButtonStyle onboardingAdvanceStyle(ThemeData theme) {
  final palette = AppPalette.forBrightness(theme.brightness);
  return ElevatedButton.styleFrom(
    backgroundColor: palette.primary,
    foregroundColor: palette.primaryText,
    minimumSize: const Size(
      AppSpacing.primaryButtonMinHeight,
      AppSpacing.primaryButtonMinHeight,
    ),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.betweenSections),
    shape: const StadiumBorder(),
    backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.pill),
  );
}

class _FocusRingBackground extends StatelessWidget {
  const _FocusRingBackground({
    required this.showRing,
    required this.radius,
    required this.alignment,
    required this.color,
    required this.child,
  });

  final bool showRing;
  final double radius;
  final Alignment alignment;
  final Color color;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: alignment,
      children: [
        ?child,
        if (showRing)
          Positioned(
            left: -focusRingOuterInset,
            top: -focusRingOuterInset,
            right: -focusRingOuterInset,
            bottom: -focusRingOuterInset,
            child: IgnorePointer(
              child: CustomPaint(
                painter: FocusRingPainter(color: color, radius: radius),
              ),
            ),
          ),
      ],
    );
  }
}

/// Desenha o anel de [focusRingRRect] com [focusRingStrokeWidth].
///
/// O `CustomPaint` é posicionado [focusRingOuterInset] px para fora do
/// componente; o retângulo do componente é reconstruído a partir do tamanho
/// inflado antes de calcular a borda interna a [focusRingGap] px.
class FocusRingPainter extends CustomPainter {
  const FocusRingPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final componentRect = Rect.fromLTWH(
      focusRingOuterInset,
      focusRingOuterInset,
      size.width - focusRingOuterInset * 2,
      size.height - focusRingOuterInset * 2,
    );
    final ring = focusRingRRect(componentRect, radius);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = focusRingStrokeWidth;
    canvas.drawRRect(ring, paint);
  }

  @override
  bool shouldRepaint(FocusRingPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}

/// Pílula secundária clara com borda (G-RD-04), 56 dp.
ButtonStyle secondaryPillStyle(ThemeData theme) {
  final palette = AppPalette.forBrightness(theme.brightness);
  return OutlinedButton.styleFrom(
    backgroundColor: theme.brightness == Brightness.dark
        ? palette.surface2
        : palette.surface,
    foregroundColor: palette.text,
    minimumSize: const Size.fromHeight(AppSpacing.primaryButtonMinHeight),
    side: BorderSide(color: palette.border, width: restingBorderWidth),
    shape: const StadiumBorder(),
    backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.pill),
  );
}

/// Barra branca flutuante (G-RD-09): só Splash e Pausa.
BoxDecoration floatingBarDecoration(ThemeData theme) {
  final dark = theme.brightness == Brightness.dark;
  return BoxDecoration(
    color: dark ? AppColorsDark.floatingBar : AppColors.floatingBar,
    borderRadius: BorderRadius.circular(AppRadius.pill),
    boxShadow: const [AppColors.floatingBarShadow],
  );
}
