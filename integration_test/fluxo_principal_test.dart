import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/core/storage/shared_preferences_first_run_store.dart';

import 'support/fixtures.dart';
import 'support/test_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('fluxo completo: importar, ler, compreensão, pausa e progresso', (
    tester,
  ) async {
    final app = await pumpTestApp(
      tester,
      databaseName: 'meu_ritmo_it_fluxo_completo.db',
      greetingName: fixtureGreetingName,
    );

    await importFixtureText(tester);
    await tapText(tester, '5 min');
    await startReading(tester);
    expect(find.text('5 min restantes'), findsOneWidget);

    await tapFinder(tester, find.bySemanticsLabel('Próximo parágrafo'));
    await waitForText(tester, 'Compreensão');
    expect(find.text('Você acabou de ler:'), findsOneWidget);
    expect(find.text('O que você achou deste trecho?'), findsOneWidget);
    await tapText(tester, 'Pular pergunta');
    await waitForText(tester, 'Trecho 2 de 3');

    app.expireCurrentSession();
    await waitForText(
      tester,
      'Tempo da sessão terminado. '
      'Você pode continuar ou parar por aqui.',
    );
    expect(find.text('0 min restantes'), findsOneWidget);
    await tapText(tester, 'Terminar sessão');

    await waitForText(tester, 'Respire. Você já leu bastante.');
    expect(find.text('Você leu 1 trecho nesta sessão'), findsOneWidget);
    expect(find.text('No texto: 1 de 3 trecho lido · 33%'), findsOneWidget);
    expect(
      find.text('Pausa sugerida de 1 minuto, sem obrigatoriedade.'),
      findsOneWidget,
    );

    await tapText(tester, 'Voltar a ler');
    await waitForText(tester, 'Trecho 2 de 3');
    expect(find.text('5 min restantes'), findsOneWidget);

    app.expireCurrentSession();
    await waitForText(tester, 'Terminar sessão');
    await tapText(tester, 'Terminar sessão');
    await waitForText(tester, 'Respire. Você já leu bastante.');
    expect(find.textContaining('nesta sessão'), findsNothing);
    expect(find.text('No texto: 1 de 3 trecho lido · 33%'), findsOneWidget);

    await tapText(tester, 'Terminar por hoje');
    await waitForHome(tester, greetingName: fixtureGreetingName);

    await tapText(tester, 'Progresso');
    await waitForText(tester, 'Seu progresso');
    await waitForText(tester, 'Esta semana');
    expect(
      find.bySemanticsLabel('Esta semana: 10 minutos lidos'),
      findsOneWidget,
    );
    await reveal(tester, find.text('Leituras em andamento'));
    await reveal(tester, find.text(fixtureTitle));
    expect(find.text(fixtureTitle), findsOneWidget);
    expect(find.text('1 de 3 trecho lido · 33%'), findsOneWidget);
    expect(
      find.bySemanticsLabel('$fixtureTitle. 1 de 3 trecho lido, 33 por cento.'),
      findsOneWidget,
    );

    // Partilha pelo fake registrador (a folha do sistema não abre
    // em emulador/simulador): o texto sai sem nome da saudação e
    // sem título de texto, por construção do relatório simples.
    await tapText(tester, 'Compartilhar relatório simples');
    await pumpUntilCondition(
      tester,
      () => app.reportSharer.sharedTexts.isNotEmpty,
      description: 'partilha do relatório registrada',
    );
    expect(app.reportSharer.sharedTexts, hasLength(1));
    final sharedReport = app.reportSharer.sharedTexts.single;
    expect(sharedReport, contains('Meu Ritmo — relatório simples'));
    expect(sharedReport, isNot(contains(fixtureTitle)));
    expect(sharedReport, isNot(contains(fixtureGreetingName)));
  }, timeout: testTimeout);

  testWidgets('retomada: responder, pausar e voltar no mesmo trecho', (
    tester,
  ) async {
    await pumpTestApp(tester, databaseName: 'meu_ritmo_it_retomada.db');

    await importFixtureText(tester);
    await tapText(tester, '5 min');
    await startReading(tester);

    await tapFinder(tester, find.bySemanticsLabel('Próximo parágrafo'));
    await waitForText(tester, 'Compreensão');
    await tapText(tester, 'Entendi');
    await waitForText(tester, 'Trecho 2 de 3');

    await tapText(tester, 'Pausar sessão');
    await waitForHome(tester);

    await tapFinder(tester, find.text(fixtureTitle).first);
    await waitForText(tester, 'Configurar Leitura');
    await waitForText(tester, fixtureTitle);
    expect(find.text('1 de 3 trecho lido · 33%'), findsOneWidget);

    await startReading(tester, position: 'Trecho 2 de 3');
  }, timeout: testTimeout);

  testWidgets(
    'apagar dados: cancelar no segundo passo mantém, apagar tudo limpa',
    (tester) async {
      await pumpTestApp(
        tester,
        databaseName: 'meu_ritmo_it_apagar_dados.db',
        greetingName: fixtureGreetingName,
      );

      await importFixtureText(tester);
      await tapText(tester, 'Voltar');
      await waitForHome(tester, greetingName: fixtureGreetingName);
      await reveal(tester, find.text(fixtureTitle).first);
      expect(find.text(fixtureTitle), findsWidgets);

      await tapText(tester, 'Progresso');
      await waitForText(tester, 'Seu progresso');
      await tapText(tester, 'Apagar meus dados');
      await waitForText(tester, 'Apagar meus dados?');
      await tapText(tester, 'Continuar');
      await waitForText(
        tester,
        'Tem certeza? Tudo isso sai deste aparelho agora.',
      );
      await tapFinder(tester, find.text('Voltar').last);
      await pumpUntilGone(
        tester,
        find.text('Tem certeza? Tudo isso sai deste aparelho agora.'),
      );
      expect(find.text('Seu progresso'), findsOneWidget);

      await tapFinder(tester, find.text('Voltar').first);
      await waitForHome(tester, greetingName: fixtureGreetingName);
      await reveal(tester, find.text(fixtureTitle).first);
      expect(find.text(fixtureTitle), findsWidgets);

      await tapText(tester, 'Progresso');
      await waitForText(tester, 'Seu progresso');
      await tapText(tester, 'Apagar meus dados');
      await waitForText(tester, 'Apagar meus dados?');
      await tapText(tester, 'Continuar');
      await tapText(tester, 'Apagar tudo');
      await reveal(
        tester,
        find.text('Seus dados foram apagados deste aparelho.'),
      );

      await tapFinder(tester, find.text('Voltar').first);
      await waitForHome(tester);
      expect(find.text(fixtureTitle), findsNothing);
      expect(find.text('Leia no seu ritmo.'), findsNothing);
      expect(
        await const SharedPreferencesFirstRunStore().hasSeenOnboarding(),
        isTrue,
      );
    },
    timeout: testTimeout,
  );

  testWidgets('importação vazia: Continuar desabilitado e nada na biblioteca', (
    tester,
  ) async {
    await pumpTestApp(tester, databaseName: 'meu_ritmo_it_importacao_vazia.db');

    await tapText(tester, '+ Novo texto');
    await waitForText(tester, 'Importar');
    await tapText(tester, 'Colar texto');
    await tapText(tester, 'Continuar');
    await waitForText(tester, 'Confira o texto');

    final fields = find.byType(TextField);
    expect(tester.widget<TextField>(fields.at(1)).controller?.text, isEmpty);
    final continuar = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Continuar'),
    );
    expect(continuar.onPressed, isNull);

    // tapText revela o botão na rolagem antes de tocar: tocar num
    // Continuar fora da vista não provaria que ele está inerte.
    await tapText(tester, 'Continuar');
    expect(find.text('Confira o texto'), findsOneWidget);
    expect(find.text('Configurar Leitura'), findsNothing);

    await tapFinder(tester, find.widgetWithText(OutlinedButton, 'Voltar'));
    await waitForHome(tester);
    expect(find.text(fixtureTitle), findsNothing);
    await reveal(tester, find.textContaining('Nenhum texto por aqui ainda.'));
    expect(find.textContaining('Nenhum texto por aqui ainda.'), findsOneWidget);
  }, timeout: testTimeout);
}
