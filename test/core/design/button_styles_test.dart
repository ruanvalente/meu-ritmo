import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/button_styles.dart';
import 'package:meu_ritmo/src/core/design/colors.dart';

Finder _focusRingPaint() {
  return find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is FocusRingPainter,
  );
}

void main() {
  group('focusRingRRect', () {
    test('infla o retângulo em gap + stroke/2 e o raio no mesmo valor', () {
      final ring = focusRingRRect(const Rect.fromLTWH(0, 0, 100, 50), 16);
      final inflate = focusRingGap + focusRingStrokeWidth / 2;

      expect(ring.outerRect.left, -inflate);
      expect(ring.outerRect.top, -inflate);
      expect(ring.outerRect.right, 100 + inflate);
      expect(ring.outerRect.bottom, 50 + inflate);
      expect(ring.tlRadiusX, 16 + inflate);
      expect(ring.tlRadiusY, 16 + inflate);
    });

    test('a borda interna visível fica a 2 px do componente', () {
      final ring = focusRingRRect(const Rect.fromLTWH(0, 0, 100, 50), 16);
      final innerVisible = ring.outerRect.deflate(focusRingStrokeWidth / 2);

      expect(focusRingGap, 2);
      expect(focusRingStrokeWidth, 3);
      expect(innerVisible.left, -focusRingGap);
      expect(innerVisible.top, -focusRingGap);
      expect(innerVisible.right, 100 + focusRingGap);
      expect(innerVisible.bottom, 50 + focusRingGap);
    });
  });

  group('focusRingColor', () {
    test('modo claro usa focus-ring', () {
      expect(focusRingColor(Brightness.light), AppColors.focusRing);
    });

    test('modo escuro usa focus-ring-dark (alias do primário)', () {
      expect(focusRingColor(Brightness.dark), AppColorsDark.focusRing);
      expect(AppColorsDark.focusRing, AppColorsDark.primary);
    });
  });

  group('estilos usam o anel inflado', () {
    test('libraryTextButtonStyle define o anel e o alvo mínimo', () {
      final style = libraryTextButtonStyle();
      expect(style.backgroundBuilder, isNotNull);
      expect(style.minimumSize!.resolve(<WidgetState>{}), const Size(48, 48));
    });

    test('libraryCardStyle mantém só a borda de repouso de 1 px', () {
      final style = libraryCardStyle(AppTheme.light);
      expect(style.backgroundBuilder, isNotNull);
      final side = style.side!.resolve(<WidgetState>{})!;
      expect(side.color, AppColors.border);
      expect(side.width, 1);
    });

    test('AppTheme define o anel nos botões de texto e primário', () {
      expect(
        AppTheme.light.textButtonTheme.style?.backgroundBuilder,
        isNotNull,
      );
      expect(AppTheme.dark.textButtonTheme.style?.backgroundBuilder, isNotNull);
      expect(
        AppTheme.light.elevatedButtonTheme.style?.backgroundBuilder,
        isNotNull,
      );
      expect(
        AppTheme.dark.elevatedButtonTheme.style?.backgroundBuilder,
        isNotNull,
      );
    });
  });

  testWidgets('o anel só é pintado no estado focused', (tester) async {
    final focusNode = FocusNode();
    final otherFocusNode = FocusNode();
    addTearDown(focusNode.dispose);
    addTearDown(otherFocusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Column(
            children: [
              TextButton(
                focusNode: focusNode,
                clipBehavior: Clip.none,
                style: libraryCardStyle(AppTheme.light),
                onPressed: () {},
                child: const Text('Cartão'),
              ),
              Focus(focusNode: otherFocusNode, child: const Text('Outro foco')),
            ],
          ),
        ),
      ),
    );

    expect(_focusRingPaint(), findsNothing);

    focusNode.requestFocus();
    await tester.pump();

    expect(focusNode.hasPrimaryFocus, isTrue);
    expect(_focusRingPaint(), findsOneWidget);

    otherFocusNode.requestFocus();
    await tester.pumpAndSettle();

    expect(otherFocusNode.hasPrimaryFocus, isTrue);
    expect(_focusRingPaint(), findsNothing);
  });

  testWidgets('focar não altera o rect: sem salto de layout', (tester) async {
    final cardFocus = FocusNode();
    final buttonFocus = FocusNode();
    addTearDown(cardFocus.dispose);
    addTearDown(buttonFocus.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Column(
            children: [
              TextButton(
                focusNode: cardFocus,
                clipBehavior: Clip.none,
                style: libraryCardStyle(AppTheme.light),
                onPressed: () {},
                child: const Text('Cartão'),
              ),
              ElevatedButton(
                focusNode: buttonFocus,
                clipBehavior: Clip.none,
                style: AppTheme.light.elevatedButtonTheme.style,
                onPressed: () {},
                child: const Text('+ Novo texto'),
              ),
            ],
          ),
        ),
      ),
    );

    final cardRect = tester.getRect(find.widgetWithText(TextButton, 'Cartão'));
    final buttonRect = tester.getRect(
      find.widgetWithText(ElevatedButton, '+ Novo texto'),
    );

    cardFocus.requestFocus();
    await tester.pump();
    expect(tester.getRect(find.widgetWithText(TextButton, 'Cartão')), cardRect);

    buttonFocus.requestFocus();
    await tester.pump();
    expect(
      tester.getRect(find.widgetWithText(ElevatedButton, '+ Novo texto')),
      buttonRect,
    );

    expect(_focusRingPaint(), findsOneWidget);
  });
}
