import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/app/app.dart';

void main() {
  testWidgets('O app abre no Onboarding sem erro', (tester) async {
    await tester.pumpWidget(const MeuRitmoApp());

    expect(find.text('Leia no seu ritmo.'), findsOneWidget);
    expect(find.text('Pular'), findsOneWidget);
    expect(find.text('Começar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pular leva à Home/Biblioteca', (tester) async {
    await tester.pumpWidget(const MeuRitmoApp());

    await tester.tap(find.text('Pular'));
    await tester.pumpAndSettle();

    expect(
      find.text('Home/Biblioteca — a implementar (MR-03).'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Começar leva à Home/Biblioteca', (tester) async {
    await tester.pumpWidget(const MeuRitmoApp());

    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Home/Biblioteca — a implementar (MR-03).'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
