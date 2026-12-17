import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/features/support/presentation/support_screen.dart';

Widget _app({
  VoidCallback? onSupportWithPix,
  VoidCallback? onSupportOnApoiaSe,
  Brightness brightness = Brightness.light,
  double textScale = 1,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: SupportScreen(
        onSupportWithPix: onSupportWithPix,
        onSupportOnApoiaSe: onSupportOnApoiaSe,
      ),
    ),
  );
}

ElevatedButton _button(WidgetTester tester, String label) =>
    tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, label));

void main() {
  testWidgets('sem destino definido: estado honesto, botões inativos', (
    tester,
  ) async {
    await tester.pumpWidget(_app());

    expect(find.text('Apoie o projeto'), findsOneWidget);
    expect(find.textContaining('O Meu Ritmo é grátis.'), findsOneWidget);
    expect(
      find.text('Apoiar é opcional. Nada muda no app se você não apoiar.'),
      findsOneWidget,
    );
    expect(
      find.text('As formas de apoiar ainda estão sendo preparadas.'),
      findsOneWidget,
    );
    expect(_button(tester, 'Apoiar com Pix').onPressed, isNull);
    expect(_button(tester, 'Apoiar no Apoia.se').onPressed, isNull);
  });

  testWidgets('com destinos injetados, tocar chama cada callback', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var pix = 0;
    var apoiaSe = 0;
    await tester.pumpWidget(
      _app(onSupportWithPix: () => pix++, onSupportOnApoiaSe: () => apoiaSe++),
    );

    expect(
      find.text('As formas de apoiar ainda estão sendo preparadas.'),
      findsNothing,
    );
    await tester.tap(find.text('Apoiar com Pix'));
    await tester.tap(find.text('Apoiar no Apoia.se'));
    expect(pix, 1);
    expect(apoiaSe, 1);
  });

  testWidgets('um destino só: o outro fica inativo com aviso honesto', (
    tester,
  ) async {
    await tester.pumpWidget(_app(onSupportWithPix: () {}));

    expect(_button(tester, 'Apoiar com Pix').onPressed, isNotNull);
    expect(_button(tester, 'Apoiar no Apoia.se').onPressed, isNull);
    expect(
      find.text('Uma das formas de apoiar ainda está sendo preparada.'),
      findsOneWidget,
    );
  });

  testWidgets('botões com 56 dp e sem selo, loja ou cobrança', (tester) async {
    await tester.pumpWidget(_app());

    for (final label in ['Apoiar com Pix', 'Apoiar no Apoia.se']) {
      final size = tester.getSize(find.widgetWithText(ElevatedButton, label));
      expect(size.height, greaterThanOrEqualTo(56));
    }
    for (final absent in [
      'App Store',
      'Google Play',
      'Assine',
      'Premium',
      'selo',
      'troféu',
    ]) {
      expect(find.textContaining(absent), findsNothing);
    }
  });

  testWidgets('fonte a 200% e modo escuro sem erro de layout', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(brightness: Brightness.dark, textScale: 2));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Apoie o projeto'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Apoiar no Apoia.se'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Apoiar no Apoia.se'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
