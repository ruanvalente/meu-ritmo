import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/palette.dart';
import 'package:meu_ritmo/src/core/design/radius.dart';
import 'package:meu_ritmo/src/features/library/presentation/widgets/text_card.dart';

import '../../fakes/library_fixtures.dart';

Future<({Size track, Size fill})> _pumpCard(
  WidgetTester tester, {
  required TextCardLayout layout,
  required int percentual,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SizedBox(
          width: 400,
          height: 320,
          child: TextCard(
            text: libraryText(percentual: percentual, minutosRestantes: 8),
            showProgress: true,
            layout: layout,
            onTap: () {},
          ),
        ),
      ),
    ),
  );

  final palette = AppPalette.forBrightness(Brightness.light);
  Size sizeOf(Color color) {
    final finder = find.byWidgetPredicate(
      (widget) => widget is ColoredBox && widget.color == color,
    );
    expect(finder, findsOneWidget);
    return tester.getSize(finder);
  }

  return (track: sizeOf(palette.surface2), fill: sizeOf(palette.primary));
}

void main() {
  group('barra de progresso do TextCard (QA-19-01)', () {
    testWidgets('cartão largo: preenchimento proporcional e com altura', (
      tester,
    ) async {
      final bar = await _pumpCard(
        tester,
        layout: TextCardLayout.wide,
        percentual: 45,
      );

      expect(bar.track.height, AppRadius.timeBarHeight);
      expect(bar.fill.height, AppRadius.timeBarHeight);
      expect(bar.fill.width, closeTo(bar.track.width * 0.45, 0.1));
    });

    testWidgets('cartão de prateleira: preenchimento proporcional e com '
        'altura', (tester) async {
      final bar = await _pumpCard(
        tester,
        layout: TextCardLayout.shelf,
        percentual: 65,
      );

      expect(bar.track.height, AppRadius.timeBarHeight);
      expect(bar.fill.height, AppRadius.timeBarHeight);
      expect(bar.fill.width, closeTo(bar.track.width * 0.65, 0.1));
    });
  });
}
