import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/library_layout.dart';
import 'package:meu_ritmo/src/core/design/spacing.dart';
import 'package:meu_ritmo/src/features/library/presentation/widgets/library_header.dart';

import '../../fakes/app_fonts.dart';

class _Counts {
  int progress = 0;
  int support = 0;
  int appearance = 0;
}

Widget _app(
  _Counts counts, {
  required double textScale,
  bool withAppearance = false,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.marginPhone,
            AppSpacing.marginPhone,
            AppSpacing.marginPhone,
            0,
          ),
          child: LibraryHeader(
            onOpenProgress: () => counts.progress++,
            onOpenSupport: () => counts.support++,
            onOpenAppearance: withAppearance ? () => counts.appearance++ : null,
            isWeb: withAppearance,
            clock: () => DateTime(2026, 12, 18, 9),
          ),
        ),
      ),
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  _Counts counts, {
  required double width,
  required double textScale,
  bool withAppearance = false,
}) async {
  tester.view.physicalSize = Size(width, 1200);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(
    _app(counts, textScale: textScale, withAppearance: withAppearance),
  );
  await tester.pumpAndSettle();
}

int _mode(WidgetTester tester, double textScale) {
  final brand = tester.getRect(
    find.byKey(const ValueKey('library-header-brand')),
  );
  final actions = tester.getRect(
    find.byKey(const ValueKey('library-header-actions')),
  );
  if (actions.top >= brand.bottom) return 3;
  final brandText = tester.getRect(find.text('Meu Ritmo'));
  return brandText.height <= 28 * textScale + 1 ? 1 : 2;
}

void main() {
  setUpAll(loadAppFonts);

  group('geometria do topo da Home (DESIGN.md §4.2, issue #55)', () {
    final expectedModes = <(double, double), int>{
      (320, 1.0): 2,
      (320, 1.3): 3,
      (320, 1.5): 3,
      (320, 2.0): 3,
      (360, 1.0): 1,
      (360, 1.3): 2,
      (360, 1.5): 3,
      (360, 2.0): 3,
    };

    for (final entry in expectedModes.entries) {
      final (width, textScale) = entry.key;
      testWidgets(
        '${width.toInt()} dp a ${(textScale * 100).toInt()}% é o modo '
        '${entry.value}, sem empilhar nem cortar',
        (tester) async {
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await _pump(tester, _Counts(), width: width, textScale: textScale);

          expect(tester.takeException(), isNull);
          expect(_mode(tester, textScale), entry.value);

          final brand = tester.getRect(
            find.byKey(const ValueKey('library-header-brand')),
          );
          final actions = tester.getRect(
            find.byKey(const ValueKey('library-header-actions')),
          );
          expect(brand.left, AppSpacing.marginPhone);
          expect(actions.right, closeTo(width - AppSpacing.marginPhone, 0.5));

          final progress = tester.getRect(
            find.widgetWithText(TextButton, 'Progresso'),
          );
          final support = tester.getRect(
            find.widgetWithText(TextButton, 'Apoie'),
          );
          expect(support.top, closeTo(progress.top, 0.5));
          expect(
            support.left - progress.right,
            closeTo(AppSpacing.minGapBetweenTargets, 0.5),
          );
          for (final target in [progress, support]) {
            expect(target.width, greaterThanOrEqualTo(48));
            expect(target.height, greaterThanOrEqualTo(48));
          }

          for (final label in ['Progresso', 'Apoie']) {
            final text = tester.widget<Text>(find.text(label));
            expect(text.softWrap, isFalse, reason: label);
            expect(text.maxLines, 1, reason: label);
            final labelRect = tester.getRect(find.text(label));
            final buttonRect = tester.getRect(
              find.widgetWithText(TextButton, label),
            );
            expect(
              labelRect.width,
              lessThanOrEqualTo(
                buttonRect.width -
                    LibraryLayout.headerActionHorizontalPadding * 2 +
                    0.5,
              ),
              reason: label,
            );
            expect(labelRect.left, greaterThanOrEqualTo(buttonRect.left));
            expect(labelRect.right, lessThanOrEqualTo(buttonRect.right));
          }

          if (entry.value == 3) {
            expect(
              actions.top - brand.bottom,
              closeTo(AppSpacing.minGapBetweenTargets, 0.5),
            );
          } else {
            final brandText = tester.getRect(find.text('Meu Ritmo'));
            expect(
              brandText.right,
              lessThanOrEqualTo(
                actions.left - AppSpacing.minGapBetweenTargets + 0.5,
              ),
            );
          }

          final semantics = tester.ensureSemantics();
          expect(find.bySemanticsLabel('Progresso'), findsOneWidget);
          expect(find.bySemanticsLabel('Apoie'), findsOneWidget);
          semantics.dispose();
        },
      );
    }

    testWidgets('âncora: 360 dp a 100% marca inteira e grupo à direita', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pump(tester, _Counts(), width: 360, textScale: 1);

      expect(_mode(tester, 1), 1);
      final brandText = tester.getRect(find.text('Meu Ritmo'));
      final actions = tester.getRect(
        find.byKey(const ValueKey('library-header-actions')),
      );
      expect(brandText.height, closeTo(28, 1));
      expect(actions.center.dy, closeTo(brandText.center.dy, 12));
    });

    testWidgets('padding horizontal do atalho é o token fixo a 390 dp', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pump(tester, _Counts(), width: 390, textScale: 1);

      for (final label in ['Progresso', 'Apoie']) {
        final button = tester.getRect(find.widgetWithText(TextButton, label));
        final text = tester.getRect(find.text(label));
        expect(
          (button.width - text.width) / 2,
          closeTo(LibraryLayout.headerActionHorizontalPadding, 0.5),
          reason: label,
        );
      }
    });

    for (final width in [320.0, 360.0]) {
      testWidgets('âncora: ${width.toInt()} dp a 200% grupo abaixo e tocável', (
        tester,
      ) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final counts = _Counts();
        await _pump(tester, counts, width: width, textScale: 2);

        expect(_mode(tester, 2), 3);
        await tester.tap(find.widgetWithText(TextButton, 'Progresso'));
        await tester.pump();
        await tester.tap(find.widgetWithText(TextButton, 'Apoie'));
        await tester.pump();
        expect(counts.progress, 1);
        expect(counts.support, 1);
      });
    }

    testWidgets('celular web a 320 dp e 200%: atalhos e Aparência '
        'vivem no menu hambúrguer e continuam tocáveis (#68/#69)', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final counts = _Counts();
      await _pump(
        tester,
        counts,
        width: 320,
        textScale: 2,
        withAppearance: true,
      );

      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final label in ['Progresso', 'Apoie', 'Aparência']) {
        final rect = tester.getRect(find.widgetWithText(TextButton, label));
        expect(rect.left, greaterThanOrEqualTo(AppSpacing.marginPhone));
        expect(
          rect.right,
          lessThanOrEqualTo(320 - AppSpacing.marginPhone + 0.5),
        );
        expect(rect.width, greaterThanOrEqualTo(48));
        expect(rect.height, greaterThanOrEqualTo(48));
      }
      await tester.ensureVisible(find.widgetWithText(TextButton, 'Aparência'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Aparência'));
      await tester.pump();
      expect(counts.appearance, 1);
    });
  });
}
