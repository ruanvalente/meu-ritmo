import 'dart:io';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/core/design/mascot.dart';
import 'package:meu_ritmo/src/core/design/motion.dart';
import 'package:meu_ritmo/src/core/design/typography.dart';

void main() {
  test('as 7 variantes apontam para SVGs empacotados', () {
    expect(MascotVariant.values, hasLength(7));
    for (final variant in MascotVariant.values) {
      final file = File(variant.assetPath);
      expect(file.existsSync(), isTrue, reason: variant.assetPath);
      expect(file.readAsStringSync(), contains('viewBox="0 0 260 260"'));
    }
  });

  testWidgets('mascote decorativo não entra na semântica', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Mascot(size: 120))),
    );
    await tester.pump();
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.bySemanticsLabel('coruja lendo um livro'), findsNothing);
    handle.dispose();
  });

  testWidgets('mascote como marca anuncia o rótulo', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Mascot(semanticLabel: 'coruja lendo um livro')),
      ),
    );
    await tester.pump();
    expect(find.bySemanticsLabel('coruja lendo um livro'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('breathing envolve o respiro calmo', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Mascot(breathing: true))),
    );
    await tester.pump();
    expect(find.byType(CalmBreathing), findsOneWidget);
  });

  test('fonte display empacotada: Noto Serif Display 600 com OFL', () {
    expect(AppTypography.displayFontFamily, 'Noto Serif Display');
    expect(AppTextStyles.displayTitle.fontWeight, FontWeight.w600);
    expect(
      File('assets/fonts/NotoSerifDisplay-SemiBold.ttf').existsSync(),
      isTrue,
    );
    final ofl = File('assets/licenses/fonts/noto-serif-display/OFL.txt')
        .readAsStringSync();
    expect(ofl, contains('SIL Open Font License, Version 1.1'));
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('family: Noto Serif Display'));
    expect(pubspec, contains('flutter_svg: ^2.6.0'));
  });
}
