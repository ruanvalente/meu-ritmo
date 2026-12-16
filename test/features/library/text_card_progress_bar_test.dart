import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/colors.dart';
import 'package:meu_ritmo/src/core/design/library_layout.dart';
import 'package:meu_ritmo/src/core/design/palette.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/library/presentation/widgets/text_card.dart';

import '../../fakes/library_fixtures.dart';

Future<({Size track, Size fill})> _pumpCard(
  WidgetTester tester, {
  required TextCardLayout layout,
  required int completed,
  required int total,
  double width = 400,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SizedBox(
          width: width,
          height: 320,
          child: TextCard(
            text: libraryText(
              origem: TextOrigin.pasted,
              totalTrechos: total,
              trechosConcluidos: completed,
              posicaoBloco: completed,
              minutosRestantes: 8,
            ),
            layout: layout,
            onTap: () {},
          ),
        ),
      ),
    ),
  );

  final palette = AppPalette.forBrightness(Brightness.light);
  // Largo: terracota sobre surface-2. Vertical sobre o preto:
  // marigold sobre surface-2 escuro (PDF v2, páginas 6 e 12).
  final trackColor = layout == TextCardLayout.shelf
      ? AppColorsDark.surface2
      : palette.surface2;
  final fillColor = layout == TextCardLayout.shelf
      ? AppColors.marigold
      : palette.progressFill;
  Size sizeOf(Color color) {
    final finder = find.byWidgetPredicate(
      (widget) => widget is ColoredBox && widget.color == color,
    );
    expect(finder, findsOneWidget);
    return tester.getSize(finder);
  }

  return (track: sizeOf(trackColor), fill: sizeOf(fillColor));
}

void main() {
  group('barra de progresso em trechos do TextCard', () {
    testWidgets('cartão largo: fração exata 18/40 e altura 12', (tester) async {
      final bar = await _pumpCard(
        tester,
        layout: TextCardLayout.wide,
        completed: 18,
        total: 40,
      );
      expect(bar.track.height, LibraryLayout.wideProgressBarHeight);
      expect(bar.fill.width, closeTo(bar.track.width * 18 / 40, 0.1));
    });

    testWidgets('cartão vertical: fração exata 3/6 e altura 8', (tester) async {
      final bar = await _pumpCard(
        tester,
        layout: TextCardLayout.shelf,
        completed: 3,
        total: 6,
        width: LibraryLayout.shelfCardWidth,
      );
      expect(bar.track.height, LibraryLayout.shelfProgressBarHeight);
      expect(bar.fill.width, closeTo(bar.track.width * 0.5, 0.1));
    });

    testWidgets('1 de 200 tem preenchimento mínimo visível de 4 dp', (
      tester,
    ) async {
      final bar = await _pumpCard(
        tester,
        layout: TextCardLayout.shelf,
        completed: 1,
        total: 200,
        width: LibraryLayout.shelfCardWidth,
      );
      expect(bar.fill.width, LibraryLayout.progressBarMinFillWidth);
      expect(bar.fill.width, lessThan(bar.track.width));
    });

    testWidgets('199 de 200 não parece cheia antes do fim', (tester) async {
      final bar = await _pumpCard(
        tester,
        layout: TextCardLayout.shelf,
        completed: 199,
        total: 200,
        width: LibraryLayout.shelfCardWidth,
      );
      expect(bar.fill.width, lessThan(bar.track.width));
      expect(bar.fill.width, closeTo(bar.track.width * 199 / 200, 0.1));
    });

    testWidgets('terminado tem barra cheia', (tester) async {
      final bar = await _pumpCard(
        tester,
        layout: TextCardLayout.shelf,
        completed: 6,
        total: 6,
        width: LibraryLayout.shelfCardWidth,
      );
      expect(bar.fill.width, bar.track.width);
    });
  });
}
