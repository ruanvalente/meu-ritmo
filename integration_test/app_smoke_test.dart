import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:meu_ritmo/main.dart' as app;

import 'support/fixtures.dart';
import 'support/test_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('smoke: abertura real, onboarding pulado, importar, configurar, '
      'sessão e voltar à Home', (tester) async {
    disableAnimations(tester);
    await resetLocalData(databaseName: 'meu_ritmo.db');

    await app.main();
    await skipSplash(tester, nextScreenText: 'Leia no seu ritmo.');

    await waitForText(tester, 'Leia no seu ritmo.');
    await tapText(tester, 'Pular');
    await waitForHome(tester);

    await importFixtureText(tester);
    expect(find.text(fixtureTitle), findsOneWidget);

    // A voz real do aparelho não é afirmada aqui: em emulador e
    // simulador ela pode não existir, e a leitura visual segue.
    await tapText(tester, 'Começar a ler');
    await waitForText(
      tester,
      'Trecho 1 de 3',
      timeout: const Duration(seconds: 20),
    );

    await tapText(tester, 'Pausar sessão');
    await waitForHome(tester);
    expect(find.text('Trecho 1 de 3'), findsNothing);
  }, timeout: testTimeout);
}
