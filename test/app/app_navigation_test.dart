import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/app/app.dart';
import 'package:meu_ritmo/src/app/onboarding_view_model.dart';
import 'package:meu_ritmo/src/core/greeting/greeting_name_view_model.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_timer.dart';
import 'package:meu_ritmo/src/features/import/viewmodels/import_view_model.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/configure_reading_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/session_view_model.dart';

import '../fakes/fake_comprehension_repository.dart';
import '../fakes/fake_first_run_store.dart';
import '../fakes/fake_greeting_name_store.dart';
import '../fakes/fake_import.dart';
import '../fakes/fake_progress.dart';
import '../fakes/fake_reader.dart';
import '../fakes/fake_session_repository.dart';
import '../fakes/fake_text_repository.dart';
import '../fakes/library_fixtures.dart';

MeuRitmoApp _buildApp({
  List<SessionTimer>? sessionTimers,
  Duration Function()? sessionClock,
  FakeSessionRepository? sessions,
  FakeTextRepository? textRepository,
  FakeProgressDataEraser? dataEraser,
  GreetingNameViewModel? greetingName,
}) {
  final repository =
      textRepository ??
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(2)),
      );
  final greetingNameViewModel =
      greetingName ?? GreetingNameViewModel(FakeGreetingNameStore());
  final speech = FakeSpeechEngine();
  return MeuRitmoApp(
    onboardingViewModel: OnboardingViewModel(FakeFirstRunStore(), seen: true),
    greetingNameViewModel: greetingNameViewModel,
    libraryViewModel: LibraryViewModel(repository),
    createImportViewModel: () =>
        ImportViewModel(FakeImportRepository(), FakeImportFiles()),
    createConfigureViewModel: (textId) => ConfigureReadingViewModel(
      textId: textId,
      readerRepository: FakeReadingTextRepository(),
      preferencesStore: FakeReadingPreferencesStore(),
      speechEngine: speech,
    ),
    createSessionViewModel: (opening) {
      final timer = SessionTimer(
        duration: Duration(minutes: opening.preferences.durationMinutes),
        clock: sessionClock,
        tickInterval: const Duration(days: 1),
      );
      sessionTimers?.add(timer);
      return SessionViewModel(
        opening: opening,
        positionSaver: repository,
        sessionRepository: sessions ?? FakeSessionRepository(),
        comprehensionRepository: FakeComprehensionRepository(),
        speechEngine: speech,
        timer: timer,
      );
    },
    createProgressViewModel: () => fakeProgressViewModel(
      textRepository: repository,
      sessionRepository: sessions ?? FakeSessionRepository(),
      dataEraser: dataEraser,
      greetingNameViewModel: greetingNameViewModel,
    ),
  );
}

void main() {
  testWidgets('tocar um texto abre Configurar Leitura (MR-05)', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Pronto 0'),
      100,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pronto 0'));
    await tester.pumpAndSettle();

    expect(find.text('Configurar Leitura'), findsOneWidget);
    expect(find.text('Começar a ler'), findsOneWidget);
    expect(find.text('3 trechos · ~2 min no total'), findsOneWidget);
  });

  testWidgets('Começar a ler abre a Sessão e Pausar sessão volta à Home', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Pronto 0'),
      100,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pronto 0'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Começar a ler'));
    await tester.pumpAndSettle();
    expect(find.text('Trecho 1 de 3'), findsOneWidget);
    expect(find.text('Pausar sessão'), findsOneWidget);

    await tester.tap(find.text('Pausar sessão'));
    await tester.pumpAndSettle();
    expect(find.text('Olá.'), findsOneWidget);
    expect(find.text('Trecho 1 de 3'), findsNothing);
  });

  testWidgets('"+ Novo texto" abre Importar (MR-04)', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Novo texto'));
    await tester.pumpAndSettle();

    expect(find.text('Importar'), findsOneWidget);
    expect(find.text('Colar texto'), findsOneWidget);
    expect(find.text('Abrir PDF'), findsOneWidget);
    expect(find.text('Foto da página'), findsOneWidget);
    expect(find.text('Texto pronto'), findsOneWidget);
  });

  testWidgets('"Progresso" abre Progresso/Relatório (MR-09)', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Progresso'));
    await tester.pumpAndSettle();

    // MR-09: a tela real abre no estado vazio calmo, com nome e
    // apagar visíveis e sem compartilhar (nada a partilhar).
    expect(find.text('Seu progresso'), findsOneWidget);
    expect(find.text('Seu ritmo, sem cobrança.'), findsOneWidget);
    expect(
      find.text(
        'Você ainda não terminou nenhuma sessão. Quando terminar a '
        'primeira, ela aparece aqui.',
      ),
      findsOneWidget,
    );
    expect(find.text('Como posso te chamar'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Apagar meus dados'),
      100,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .last,
    );
    expect(find.text('Apagar meus dados'), findsOneWidget);
    expect(find.text('Compartilhar relatório simples'), findsNothing);
  });

  testWidgets('apagar falha depois do banco e voltar: Home recarrega sem o '
      'texto já apagado (MR-09)', (tester) async {
    // Banco apaga (snapshot perde o texto importado), mas apagar o
    // nome falha depois: eraseAll devolve false e a frase honesta
    // aparece. Voltar mesmo assim tem de recarregar a Home —
    // senão ela mostra texto que já saiu do aparelho.
    final repository = FakeTextRepository(
      snapshot: librarySnapshot(
        myTexts: [
          libraryText(
            id: 'apostila',
            titulo: 'Apostila de história',
            origem: TextOrigin.pasted,
            totalTrechos: 40,
            trechosConcluidos: 19,
          ),
        ],
        readyTexts: readyFixtures(2),
      ),
    );
    final eraser = FakeProgressDataEraser(
      onErase: () =>
          repository.snapshot = librarySnapshot(readyTexts: readyFixtures(2)),
    );
    final greeting = GreetingNameViewModel(
      FakeGreetingNameStore(name: 'Maria', clearSucceeds: false),
      initialName: 'Maria',
    );
    await tester.pumpWidget(
      _buildApp(
        textRepository: repository,
        dataEraser: eraser,
        greetingName: greeting,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Apostila de história'), findsOneWidget);

    await tester.tap(find.text('Progresso'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Apagar meus dados'),
      100,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar meus dados'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar tudo'));
    await tester.pumpAndSettle();

    expect(eraser.calls, 1);
    expect(
      find.text('Não consegui apagar tudo. Tente de novo.'),
      findsOneWidget,
    );

    // Volta ao topo e sai pelo "Voltar" da tela.
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text('Olá, Maria.'), findsOneWidget);
    expect(find.text('Apostila de história'), findsNothing);
  });

  testWidgets('"Apoie" abre Apoie (MR-10)', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Apoie'));
    await tester.pumpAndSettle();

    expect(find.text('Apoie o projeto'), findsOneWidget);
    expect(
      find.text('Apoiar é opcional. Nada muda no app se você não apoiar.'),
      findsOneWidget,
    );
    expect(
      find.text('As formas de apoiar ainda estão sendo preparadas.'),
      findsOneWidget,
    );
  });

  testWidgets('a rota de Configurar Leitura abre e volta sem animar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData.fromView(tester.view)
            .copyWith(disableAnimations: true),
        child: _buildApp(),
      ),
    );
    await tester.pumpAndSettle();
    // Reduced motion: a Splash fica estática e o pumpAndSettle não
    // espera a espera breve; tocar salta, como no app.
    await tester.tap(find.text('Meu Ritmo'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Pronto 0'),
      100,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pronto 0'));
    await tester.pump();
    await tester.pumpAndSettle();
    final placeholder = find.text('Configurar Leitura');
    expect(placeholder, findsOneWidget);
    final route = ModalRoute.of(tester.element(placeholder))!;
    expect(route.transitionDuration, Duration.zero);
    expect(route.reverseTransitionDuration, Duration.zero);

    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text('Olá.'), findsOneWidget);
    expect(placeholder, findsNothing);
  });
  testWidgets('fim do tempo → Pausa → Voltar a ler → Pausa → Home, '
      'sem empilhar telas (MR-07)', (tester) async {
    var now = Duration.zero;
    final timers = <SessionTimer>[];
    final sessions = FakeSessionRepository();
    await tester.pumpWidget(
      _buildApp(
        sessionTimers: timers,
        sessionClock: () => now,
        sessions: sessions,
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Pronto 0'),
      100,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pronto 0'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Começar a ler'));
    await tester.pumpAndSettle();
    expect(find.text('Trecho 1 de 3'), findsOneWidget);
    expect(find.text('10 min restantes'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Próximo parágrafo'));
    await tester.pumpAndSettle();
    // MR-08: concluir o trecho abre a Compreensão antes de seguir.
    expect(find.text('Compreensão'), findsOneWidget);
    await tester.tap(find.text('Entendi'));
    await tester.pumpAndSettle();
    expect(find.text('Trecho 2 de 3'), findsOneWidget);

    now += const Duration(minutes: 10);
    timers.last.checkNow();
    await tester.pumpAndSettle();
    expect(find.text('0 min restantes'), findsOneWidget);
    expect(find.text('Continuar mais 5 min'), findsOneWidget);

    await tester.tap(find.text('Terminar sessão'));
    // Sem pumpAndSettle: o respiro calmo da coruja nunca assenta.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Respire. Você já leu bastante.'), findsOneWidget);
    expect(find.text('Você leu 1 trecho nesta sessão'), findsOneWidget);
    expect(find.text('No texto: 1 de 3 trecho lido · 33%'), findsOneWidget);
    expect(find.text('Trecho 2 de 3'), findsNothing);
    expect(sessions.records.single.outcome?.name, 'time');
    expect(sessions.records.single.readSeconds, 600);

    await tester.tap(find.text('Voltar a ler'));
    await tester.pumpAndSettle();
    expect(find.text('Trecho 2 de 3'), findsOneWidget);
    expect(find.text('10 min restantes'), findsOneWidget);
    expect(find.text('Respire. Você já leu bastante.'), findsNothing);
    expect(sessions.records, hasLength(2));

    now += const Duration(minutes: 10);
    timers.last.checkNow();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terminar sessão'));
    // Sem pumpAndSettle: o respiro calmo da coruja nunca assenta.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Respire. Você já leu bastante.'), findsOneWidget);
    expect(find.textContaining('nesta sessão'), findsNothing);

    await tester.tap(find.text('Terminar por hoje'));
    await tester.pumpAndSettle();
    expect(find.text('Olá.'), findsOneWidget);
    expect(find.text('Respire. Você já leu bastante.'), findsNothing);
    expect(find.text('Trecho 2 de 3'), findsNothing);
    expect(sessions.records, hasLength(2));
    expect(
      sessions.records.every((record) => record.outcome?.name == 'time'),
      isTrue,
    );
  });

  testWidgets('Pausar sessão no meio volta direto à Home, sem Pausa '
      '(MR-07)', (tester) async {
    final sessions = FakeSessionRepository();
    await tester.pumpWidget(_buildApp(sessions: sessions));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Pronto 0'),
      100,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pronto 0'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Começar a ler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pausar sessão'));
    await tester.pumpAndSettle();
    expect(find.text('Olá.'), findsOneWidget);
    expect(find.text('Respire. Você já leu bastante.'), findsNothing);
    expect(sessions.records.single.outcome?.name, 'interrupted');
  });
}
