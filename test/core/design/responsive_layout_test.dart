import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/reader_layout.dart';
import 'package:meu_ritmo/src/core/design/responsive_layout.dart';

void main() {
  group('ResponsiveLayout.forWidth', () {
    test('fronteiras das faixas e colunas', () {
      final cases = <double, (ResponsiveBand, double?, double?, double)>{
        320: (ResponsiveBand.phone, null, null, 64),
        599: (ResponsiveBand.phone, null, null, 64),
        600: (ResponsiveBand.tablet, 640, 560, 64),
        1023: (ResponsiveBand.tablet, 640, 560, 64),
        1024: (ResponsiveBand.desktop, 720, 640, 72),
        1440: (ResponsiveBand.desktop, 720, 640, 72),
        1920: (ResponsiveBand.desktop, 720, 640, 72),
      };
      for (final entry in cases.entries) {
        final layout = ResponsiveLayout.forWidth(entry.key);
        expect(layout.band, entry.value.$1, reason: '${entry.key}');
        expect(layout.columnMaxWidth, entry.value.$2, reason: '${entry.key}');
        expect(layout.readingMaxWidth, entry.value.$3, reason: '${entry.key}');
        expect(layout.topBarHeight, entry.value.$4, reason: '${entry.key}');
      }
    });

    test('contentMaxWidthFor: web por faixa, nativo sempre 640', () {
      expect(ReaderLayout.contentMaxWidthFor(1440, isWeb: true), 640);
      expect(ReaderLayout.contentMaxWidthFor(768, isWeb: true), 560);
      expect(
        ReaderLayout.contentMaxWidthFor(430, isWeb: true),
        double.infinity,
      );
      expect(ReaderLayout.contentMaxWidthFor(1440, isWeb: false), 640);
      expect(ReaderLayout.contentMaxWidthFor(768, isWeb: false), 640);
      expect(ReaderLayout.contentMaxWidthFor(430, isWeb: false), 640);
    });
  });

  group('ResponsiveColumn', () {
    Future<void> pumpShell(
      WidgetTester tester,
      double width, {
      bool isWeb = true,
      double textScale = 1,
    }) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: ResponsiveColumn(isWeb: isWeb, child: child!),
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Container(
                key: const ValueKey('coluna'),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: const Text(
                  'Um texto calmo para ler no seu ritmo, sem pressa e '
                  'sem rolagem para o lado, em qualquer largura.',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('coluna medida nas larguras do AC-02 e fronteiras', (
      tester,
    ) async {
      final expected = <double, double>{
        1440: 720,
        1024: 720,
        1023: 640,
        768: 640,
        600: 600,
        599: 599,
        430: 430,
        390: 390,
        360: 360,
        320: 320,
      };
      for (final entry in expected.entries) {
        await pumpShell(tester, entry.key);
        final rect = tester.getRect(find.byKey(const ValueKey('coluna')));
        expect(rect.width, entry.value, reason: 'largura ${entry.key}');
        expect(rect.left, (entry.key - entry.value) / 2);
        expect(tester.takeException(), isNull, reason: 'largura ${entry.key}');
      }
    });

    testWidgets('fonte a 200% rola na vertical sem overflow', (tester) async {
      for (final width in [1440.0, 768.0, 320.0]) {
        await pumpShell(tester, width, textScale: 2);
        expect(tester.takeException(), isNull, reason: 'largura $width');
        expect(find.textContaining('Um texto calmo'), findsOneWidget);
      }
    });

    testWidgets('shell desligado ocupa a largura toda (nativo)', (
      tester,
    ) async {
      await pumpShell(tester, 1440, isWeb: false);
      final rect = tester.getRect(find.byKey(const ValueKey('coluna')));
      expect(rect.width, 1440);
      expect(rect.left, 0);
    });
  });
}
