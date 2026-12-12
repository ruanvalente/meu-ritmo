import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'library_layout.dart';
import 'palette.dart';
import 'radius.dart';
import 'spacing.dart';

/// Largura do traço do anel de foco (DESIGN.md §6): 3 px.
const double focusRingStrokeWidth = 3;

/// Folga entre a borda visual do componente e a borda interna do anel: 2 px.
const double focusRingGap = 2;

/// Deslocamento externo total do anel a partir do componente.
const double focusRingOuterInset = focusRingGap + focusRingStrokeWidth;

/// Largura da borda de repouso (cartões, chips e campos): 1 px.
const double restingBorderWidth = 1;

/// Largura da borda de campo focado: 2 px.
const double focusedFieldBorderWidth = 2;

/// Cor do anel de foco: `focus-ring` no claro, `focus-ring-dark` no escuro.
Color focusRingColor(Brightness brightness) {
  return brightness == Brightness.dark
      ? AppColorsDark.focusRing
      : AppColors.focusRing;
}

/// Geometria do anel de foco porque o traço não usa `strokeAlignOutside`.
///
/// O caminho é inflado em `gap + stroke / 2`, desenhado com
/// [focusRingStrokeWidth]. Assim a borda interna visível do anel fica
/// exatamente [focusRingGap] px fora do componente e a externa a
/// [focusRingOuterInset] px. O raio cresce no mesmo valor para o anel
/// acompanhar o contorno do componente.
RRect focusRingRRect(Rect componentRect, double radius) {
  final inflate = focusRingGap + focusRingStrokeWidth / 2;
  return RRect.fromRectAndRadius(
    componentRect.inflate(inflate),
    Radius.circular(radius + inflate),
  );
}

/// Pinta o anel inflado fora dos limites do botão, só em [WidgetState.focused].
///
/// A pintura fora do layout não altera o tamanho do componente, então focar
/// não gera salto de layout. O anel é desenhado sobre uma geometria
/// [focusRingRRect] e pintado por [FocusRingPainter].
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

/// Estilo de botão de texto com alvo de toque mínimo de 48×48 dp e anel de
/// foco inflado. Quem usa este estilo precisa de `clipBehavior: Clip.none`
/// para a pintura externa do anel não ser recortada.
ButtonStyle libraryTextButtonStyle() {
  return TextButton.styleFrom(
    minimumSize: const Size(
      AppSpacing.minTouchTarget,
      AppSpacing.minTouchTarget,
    ),
    backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.button),
  );
}

/// Estilo do cartão de texto clicável da Home/Biblioteca.
///
/// A borda de repouso tem 1 px; o anel de foco é pintado fora dos limites
/// pela geometria inflada de [focusRingBackgroundBuilder]. O padding é interno
/// e não reserva folga para o anel.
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
      selected ? palette.primary : palette.surface2,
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

/// Estilo do cartão de prateleira da Home/Biblioteca (DESIGN.md §4.2).
///
/// Ao lado de [libraryCardStyle] sem mudar a semântica dele, que a
/// Importar também usa.
ButtonStyle libraryShelfCardStyle(ThemeData theme) {
  final palette = AppPalette.forBrightness(theme.brightness);
  return ButtonStyle(
    backgroundColor: WidgetStatePropertyAll<Color>(palette.surface),
    foregroundColor: WidgetStatePropertyAll<Color>(palette.text),
    alignment: Alignment.topLeft,
    minimumSize: const WidgetStatePropertyAll<Size>(
      Size(0, LibraryLayout.cardMinHeight),
    ),
    padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
      EdgeInsets.all(LibraryLayout.cardPadding),
    ),
    shape: WidgetStatePropertyAll<OutlinedBorder>(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
    ),
    side: WidgetStatePropertyAll<BorderSide?>(
      BorderSide(color: palette.border, width: restingBorderWidth),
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

/// "Pular" do Onboarding: contraste de interface, alvo ≥ 48×48 dp.
ButtonStyle onboardingSkipStyle(ThemeData theme) {
  final palette = AppPalette.forBrightness(theme.brightness);
  return TextButton.styleFrom(
    foregroundColor: palette.text,
    minimumSize: const Size(
      AppSpacing.minTouchTarget,
      AppSpacing.minTouchTarget,
    ),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.grid * 2),
    backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.button),
  );
}

/// Avançar (56×56 dp) e "Começar" (pílula larga) do Onboarding.
ButtonStyle onboardingAdvanceStyle(ThemeData theme, {required bool pill}) {
  final palette = AppPalette.forBrightness(theme.brightness);
  final radius = pill ? AppRadius.pill : AppRadius.card;
  return ElevatedButton.styleFrom(
    backgroundColor: palette.primary,
    foregroundColor: palette.primaryText,
    minimumSize: const Size(
      AppSpacing.primaryButtonMinHeight,
      AppSpacing.primaryButtonMinHeight,
    ),
    padding: EdgeInsets.symmetric(
      horizontal: pill ? AppSpacing.betweenSections : 0,
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
    backgroundBuilder: focusRingBackgroundBuilder(radius: radius),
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
