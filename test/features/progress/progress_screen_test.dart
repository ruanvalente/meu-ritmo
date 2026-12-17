import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/colors.dart';
import 'package:meu_ritmo/src/core/greeting/greeting_name_view_model.dart';
import 'package:meu_ritmo/src/core/platform/report_sharer.dart';
import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_record.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_record.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/progress/presentation/progress_screen.dart';
import 'package:meu_ritmo/src/features/progress/viewmodels/progress_view_model.dart';

import '../../fakes/fake_comprehension_repository.dart';
import '../../fakes/fake_greeting_name_store.dart';
import '../../fakes/fake_progress.dart';
import '../../fakes/fake_session_repository.dart';
import '../../fakes/fake_text_repository.dart';
import '../../fakes/library_fixtures.dart';

SessionRecord _session(String id, DateTime local, int seconds) {
  return SessionRecord(
    id: id,
    textId: 'apostila',
    startedAt: local.toUtc(),
    chosenDurationMinutes: 10,
    extensions: 0,
    readSeconds: seconds,
    stopBlock: 0,
    stopWord: 0,
    outcome: SessionOutcome.time,
  );
}

/// Apagar travado até o teste liberar: prova o voltar durante.
class _GatedEraser extends FakeProgressDataEraser {
  final Completer<void> gate = Completer<void>();

  @override
  Future<void> eraseProgressData() async {
    calls++;
    await gate.future;
    onErase?.call();
  }
}

class _Fixture {
  _Fixture({
    bool withData = true,
    String? name = 'Maria',
    FakeProgressDataEraser? eraserOverride,
  }) {
    texts = FakeTextRepository(
      snapshot: librarySnapshot(
        myTexts: withData
            ? [
                libraryText(
                  id: 'apostila',
                  titulo: 'Apostila de história',
                  origem: TextOrigin.pasted,
                  totalTrechos: 40,
                  trechosConcluidos: 19,
                  lastReadAt: DateTime.utc(2026, 12, 17),
                ),
                libraryText(
                  id: 'fim-1',
                  titulo: 'Terminado um',
                  totalTrechos: 4,
                  trechosConcluidos: 4,
                ),
                libraryText(
                  id: 'fim-2',
                  titulo: 'Terminado dois',
                  totalTrechos: 4,
                  trechosConcluidos: 4,
                ),
                libraryText(
                  id: 'fim-3',
                  titulo: 'Terminado três',
                  totalTrechos: 4,
                  trechosConcluidos: 4,
                ),
              ]
            : const [],
      ),
    );
    sessions = FakeSessionRepository();
    answers = FakeComprehensionRepository();
    eraser = eraserOverride ?? FakeProgressDataEraser(onErase: sessions.clear);
    eraser.onErase ??= sessions.clear;
    sharer = FakeReportSharer();
    nameStore = FakeGreetingNameStore(name: name);
    greeting = GreetingNameViewModel(nameStore, initialName: name);
    if (withData) {
      sessions.saveSession(_session('hoje', DateTime(2026, 12, 17, 9), 1800));
      sessions.saveSession(_session('terca', DateTime(2026, 12, 15, 9), 720));
      final at = DateTime.utc(2026, 12, 17, 12);
      for (final (index, answer) in [
        ComprehensionAnswer.understood,
        ComprehensionAnswer.partlyUnderstood,
        ComprehensionAnswer.notUnderstood,
        ComprehensionAnswer.unanswered,
        ComprehensionAnswer.skipped,
      ].indexed) {
        answers.saveAnswer(
          ComprehensionRecord(
            sessionId: 'hoje',
            textId: 'apostila',
            blockOrder: index,
            answer: answer,
            presentedAt: at,
            updatedAt: at,
          ),
          session: _session('hoje', DateTime(2026, 12, 17, 9), 1800),
        );
      }
    }
  }

  late final FakeTextRepository texts;
  late final FakeSessionRepository sessions;
  late final FakeComprehensionRepository answers;
  late final FakeProgressDataEraser eraser;
  late final FakeReportSharer sharer;
  late final FakeGreetingNameStore nameStore;
  late final GreetingNameViewModel greeting;

  ProgressViewModel get viewModel => fakeProgressViewModel(
    textRepository: texts,
    sessionRepository: sessions,
    comprehensionRepository: answers,
    dataEraser: eraser,
    reportSharer: sharer,
    greetingNameViewModel: greeting,
    clock: () => DateTime(2026, 12, 17, 12),
  );
}

Future<void> _pump(
  WidgetTester tester,
  _Fixture fixture, {
  bool dark = false,
  double textScale = 1,
  bool disableAnimations = false,
  double width = 360,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 800);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: MediaQuery(
        data: MediaQueryData(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
        ),
        child: ProgressScreen(viewModel: fixture.viewModel),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, String text) async {
  await tester.scrollUntilVisible(
    find.text(text),
    120,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

double _contrast(Color foreground, Color background) {
  double luminance(Color color) {
    double channel(double value) {
      final c = (value * 255).round() / 255;
      return c <= 0.03928
          ? c / 12.92
          : math.pow((c + 0.055) / 1.055, 2.4) as double;
    }

    return 0.2126 * channel(color.r) +
        0.7152 * channel(color.g) +
        0.0722 * channel(color.b);
  }

  final light = math.max(luminance(foreground), luminance(background));
  final dark = math.min(luminance(foreground), luminance(background));
  return (light + 0.05) / (dark + 0.05);
}

void main() {
  // Fonte real do app: a fonte de teste é muito mais larga que a
  // Atkinson e esconderia quebra/corte de verdade (QA F2/F5).
  setUpAll(() async {
    final loader = FontLoader('Atkinson Hyperlegible')
      ..addFont(
        rootBundle.load('assets/fonts/AtkinsonHyperlegible-Regular.ttf'),
      )
      ..addFont(rootBundle.load('assets/fonts/AtkinsonHyperlegible-Bold.ttf'));
    await loader.load();
    final display = FontLoader('Noto Serif Display')
      ..addFont(rootBundle.load('assets/fonts/NotoSerifDisplay-SemiBold.ttf'));
    await display.load();
  });

  testWidgets('com dados: ordem aprovada, números reais e sem cobrança', (
    tester,
  ) async {
    final fixture = _Fixture();
    await _pump(tester, fixture);

    expect(find.text('Seu progresso'), findsOneWidget);
    expect(find.text('Seu ritmo, sem cobrança.'), findsOneWidget);
    expect(find.text('42 min'), findsOneWidget);
    expect(find.text('Textos terminados'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('19 de 40 trechos lidos · 48%'), findsOneWidget);
    expect(find.textContaining('faltam'), findsNothing);
    expect(find.textContaining('falhou'), findsNothing);

    final order = [
      'Esta semana',
      'Leituras em andamento',
      'Como foi a compreensão',
      'Dias com leitura',
      'Como posso te chamar',
    ];
    final positions = [
      for (final label in order) tester.getTopLeft(find.text(label)).dy,
    ];
    for (var index = 1; index < positions.length; index++) {
      expect(positions[index], greaterThan(positions[index - 1]));
    }

    await _scrollTo(tester, 'Entendi: 1');
    expect(find.text('Mais ou menos: 1'), findsOneWidget);
    expect(find.text('Não entendi: 1'), findsOneWidget);
    expect(find.text('Sem resposta: 1'), findsOneWidget);
    expect(find.text('hoje'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('semântica: cartões, trechos e dias em texto', (tester) async {
    final fixture = _Fixture();
    await _pump(tester, fixture);

    expect(
      find.bySemanticsLabel('Esta semana: 42 minutos lidos'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Textos terminados: 3'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Apostila de história. 19 de 40 trechos lidos, 48 por cento.',
      ),
      findsOneWidget,
    );
    await _scrollTo(tester, 'Dias com leitura');
    expect(
      find.bySemanticsLabel(
        'sexta-feira: não leu; sábado: não leu; domingo: não leu; '
        'segunda-feira: não leu; terça-feira: leu; '
        'quarta-feira: não leu; hoje, quinta-feira: leu',
      ),
      findsOneWidget,
    );
    // Card de andamento não é botão.
    expect(
      find.ancestor(
        of: find.text('Apostila de história'),
        matching: find.byType(ElevatedButton),
      ),
      findsNothing,
    );
    expect(
      find.ancestor(
        of: find.text('Apostila de história'),
        matching: find.byType(TextButton),
      ),
      findsNothing,
    );
  });

  testWidgets('vazio calmo: sem compartilhar, nome e apagar visíveis', (
    tester,
  ) async {
    final fixture = _Fixture(withData: false, name: null);
    await _pump(tester, fixture);

    expect(
      find.text(
        'Você ainda não terminou nenhuma sessão. Quando terminar a '
        'primeira, ela aparece aqui.',
      ),
      findsOneWidget,
    );
    expect(find.text('Compartilhar relatório simples'), findsNothing);
    expect(find.text('Como posso te chamar'), findsOneWidget);
    await _scrollTo(tester, 'Apagar meus dados');
    expect(find.text('Apagar meus dados'), findsOneWidget);
    expect(find.text('Apagar nome'), findsNothing);
  });

  testWidgets('erro de leitura: frase, tentar de novo, nome/apagar livres', (
    tester,
  ) async {
    final fixture = _Fixture(withData: false);
    fixture.texts.failuresRemaining = 1;
    await _pump(tester, fixture);

    expect(
      find.text('Não consegui abrir seu progresso. Tente de novo.'),
      findsOneWidget,
    );
    expect(find.text('Como posso te chamar'), findsOneWidget);
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Você ainda não terminou nenhuma sessão.'),
      findsOneWidget,
    );
  });

  testWidgets('editar e apagar nome com frases exatas', (tester) async {
    final fixture = _Fixture();
    await _pump(tester, fixture);
    await _scrollTo(tester, 'Salvar nome');

    final field = find.byType(TextField);
    await tester.enterText(field, 'Maria Clara');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar nome'));
    await tester.pumpAndSettle();
    expect(find.text('Nome guardado.'), findsOneWidget);
    expect(fixture.greeting.name, 'Maria Clara');

    await tester.tap(find.text('Apagar nome'));
    await tester.pumpAndSettle();
    expect(
      find.text('Apagar o nome guardado? A saudação volta a ser só “Olá.”'),
      findsOneWidget,
    );
    await tester.tap(find.text('Voltar').last);
    await tester.pumpAndSettle();
    expect(fixture.greeting.name, 'Maria Clara');

    await tester.tap(find.text('Apagar nome'));
    await tester.pumpAndSettle();
    // No diálogo, "Apagar nome" é o botão de confirmação.
    await tester.tap(find.text('Apagar nome').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Nome apagado. A saudação volta a ser só “Olá.”'),
      findsOneWidget,
    );
    expect(fixture.greeting.name, isNull);
    expect(fixture.eraser.calls, 0);
  });

  testWidgets('compartilhar por toque; falha mostra a frase', (tester) async {
    final fixture = _Fixture();
    await _pump(tester, fixture);
    // Fim da tela, onde o botão mora: a frase da falha tem de
    // aparecer aqui, sem rolar de volta ao topo (QA F1).
    await _scrollTo(tester, 'Apagar meus dados');

    await tester.tap(find.text('Compartilhar relatório simples'));
    await tester.pumpAndSettle();
    expect(fixture.sharer.sharedTexts, hasLength(1));
    expect(fixture.sharer.sharedTexts.single, contains('42 min'));
    expect(fixture.sharer.sharedTexts.single, isNot(contains('Maria')));
    expect(fixture.sharer.sharedTexts.single, isNot(contains('Apostila')));

    fixture.sharer.outcome = ShareOutcome.failed;
    await tester.tap(find.text('Compartilhar relatório simples'));
    await tester.pumpAndSettle();
    final notice = find.text(
      'Não consegui abrir o compartilhamento. Tente de novo.',
    );
    expect(notice, findsOneWidget);
    final noticeRect = tester.getRect(notice);
    expect(noticeRect.top, greaterThanOrEqualTo(0));
    expect(noticeRect.bottom, lessThanOrEqualTo(800));
  });

  testWidgets('apagar em 2 passos: cancelar não apaga, confirmar apaga', (
    tester,
  ) async {
    final fixture = _Fixture();
    await _pump(tester, fixture);
    await _scrollTo(tester, 'Apagar meus dados');

    await tester.tap(find.text('Apagar meus dados'));
    await tester.pumpAndSettle();
    expect(find.text('Apagar meus dados?'), findsOneWidget);
    expect(find.textContaining('Isso não tem volta.'), findsOneWidget);
    await tester.tap(find.text('Voltar').last);
    await tester.pumpAndSettle();
    expect(fixture.eraser.calls, 0);

    await tester.tap(find.text('Apagar meus dados'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Tem certeza? Tudo isso sai deste aparelho agora.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Voltar').last);
    await tester.pumpAndSettle();
    expect(fixture.eraser.calls, 0);

    await tester.tap(find.text('Apagar meus dados'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar tudo'));
    await tester.pumpAndSettle();

    expect(fixture.eraser.calls, 1);
    expect(fixture.greeting.name, isNull);
    expect(
      find.text('Seus dados foram apagados deste aparelho.'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Você ainda não terminou nenhuma sessão.'),
      findsOneWidget,
    );
  });

  testWidgets('voltar durante o apagar não sai da tela', (tester) async {
    final gated = _GatedEraser();
    final fixture = _Fixture(eraserOverride: gated);
    final viewModel = fixture.viewModel;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => ProgressScreen(viewModel: viewModel),
                ),
              ),
              child: const Text('abrir progresso'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir progresso'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, 'Apagar meus dados');
    await tester.tap(find.text('Apagar meus dados'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar tudo'));
    await tester.pump();
    await tester.pump();

    // Apagando: nem o "Voltar" da tela nem o voltar do sistema saem.
    expect(find.text('Apagando…'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voltar'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Seu progresso'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Seu progresso'), findsOneWidget);
    expect(find.text('abrir progresso'), findsNothing);

    // Terminou: voltar volta a sair normalmente.
    gated.gate.complete();
    await tester.pumpAndSettle();
    expect(
      find.text('Seus dados foram apagados deste aparelho.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('abrir progresso'), findsOneWidget);
    expect(find.text('Seu progresso'), findsNothing);
  });

  testWidgets('200% de fonte, escuro e reduced motion sem corte', (
    tester,
  ) async {
    final fixture = _Fixture();
    await _pump(
      tester,
      fixture,
      dark: true,
      textScale: 2,
      disableAnimations: true,
    );

    expect(find.text('Seu progresso'), findsOneWidget);
    // Fonte grande empilha os cartões mesmo a 360 dp (QA F2).
    expect(
      tester.getTopLeft(find.text('Textos terminados')).dy,
      greaterThan(tester.getTopLeft(find.text('Esta semana')).dy),
    );
    await _scrollTo(tester, 'Apagar meus dados');
    expect(find.text('Apagar meus dados'), findsOneWidget);
    final eraseButton = find.widgetWithText(
      ElevatedButton,
      'Apagar meus dados',
    );
    expect(tester.getSize(eraseButton).height, greaterThanOrEqualTo(56));
    await tester.tap(find.text('Apagar meus dados'));
    await tester.pumpAndSettle();
    expect(find.text('Apagar meus dados?'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);
    await tester.tap(find.text('Voltar').last);
    await tester.pumpAndSettle();
    expect(fixture.eraser.calls, 0);
    expect(tester.takeException(), isNull);
  });

  // QA F2: a 360 e a 320 dp (100%) os cartões de resumo ficam lado
  // a lado, mesma altura, sem cortar rótulo nem número.
  for (final width in [360.0, 320.0]) {
    testWidgets('cartões lado a lado sem corte a ${width.toInt()} dp', (
      tester,
    ) async {
      final fixture = _Fixture();
      await _pump(tester, fixture, width: width);

      final weekCard = tester.getRect(
        find.bySemanticsLabel('Esta semana: 42 minutos lidos'),
      );
      final finishedCard = tester.getRect(
        find.bySemanticsLabel('Textos terminados: 3'),
      );
      expect(finishedCard.left, greaterThan(weekCard.right));
      expect(finishedCard.top, weekCard.top);
      expect(finishedCard.height, weekCard.height);
      expect(weekCard.width, lessThan(width - 40));
      for (final (text, card) in [
        ('Esta semana', weekCard),
        ('42 min', weekCard),
        ('Textos terminados', finishedCard),
        ('3', finishedCard),
      ]) {
        final rect = tester.getRect(find.text(text));
        expect(card.contains(rect.topLeft), isTrue, reason: text);
        expect(
          card.contains(rect.bottomRight - const Offset(0.1, 0.1)),
          isTrue,
          reason: text,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('vazio alinhado ao topo, como com dados (QA F3)', (tester) async {
    await _pump(tester, _Fixture(withData: false, name: null));
    final emptyTop = tester
        .getTopLeft(find.widgetWithText(TextButton, 'Voltar'))
        .dy;
    expect(emptyTop, 24);

    await _pump(tester, _Fixture());
    final dataTop = tester
        .getTopLeft(find.widgetWithText(TextButton, 'Voltar'))
        .dy;
    expect(dataTop, emptyTop);
  });

  testWidgets('nome vazio: placeholder exato uma vez, rótulo acessível '
      'preservado (QA F4)', (tester) async {
    await _pump(tester, _Fixture(withData: false, name: null));
    expect(find.text('Nome ou apelido (opcional)'), findsOneWidget);
    expect(find.bySemanticsLabel('Nome ou apelido (opcional)'), findsOneWidget);
  });

  testWidgets('compartilhar numa linha a 360 dp, ícone junto do texto '
      '(QA F5)', (tester) async {
    await _pump(tester, _Fixture());
    await _scrollTo(tester, 'Compartilhar relatório simples');

    final button = find.widgetWithText(
      ElevatedButton,
      'Compartilhar relatório simples',
    );
    expect(tester.getSize(button).height, 56);
    final iconRect = tester.getRect(find.byIcon(Icons.share_outlined));
    final labelRect = tester.getRect(
      find.text('Compartilhar relatório simples'),
    );
    expect(labelRect.left - iconRect.right, closeTo(8, 0.5));
    expect(iconRect.center.dy, closeTo(labelRect.center.dy, 0.5));
    expect(tester.takeException(), isNull);
  });

  test('contraste ≥ 4,5:1 nos pares da tela, claro e escuro', () {
    final pairs = <String, (Color, Color)>{
      'claro texto/cartão': (AppColors.text, AppColors.surface),
      'claro secundário/cartão': (AppColors.textMuted, AppColors.surface),
      'claro texto/fundo': (AppColors.text, AppColors.bg),
      'claro secundário/fundo': (AppColors.textMuted, AppColors.bg),
      'claro voltar/fundo': (AppColors.accent, AppColors.bg),
      'claro hoje/cartão': (AppColors.accent, AppColors.surface),
      'claro primário': (AppColors.primaryText, AppColors.primary),
      'claro desabilitado': (AppColors.textMuted, AppColors.surface2),
      'escuro texto/cartão': (AppColorsDark.text, AppColorsDark.surface),
      'escuro secundário/cartão': (
        AppColorsDark.textMuted,
        AppColorsDark.surface,
      ),
      'escuro texto/fundo': (AppColorsDark.text, AppColorsDark.bg),
      'escuro secundário/fundo': (AppColorsDark.textMuted, AppColorsDark.bg),
      'escuro voltar/fundo': (AppColorsDark.accent, AppColorsDark.bg),
      'escuro hoje/cartão': (AppColorsDark.accent, AppColorsDark.surface),
      'escuro primário': (AppColorsDark.primaryText, AppColorsDark.primary),
      'escuro desabilitado': (AppColorsDark.textMuted, AppColorsDark.surface2),
    };
    for (final entry in pairs.entries) {
      expect(
        _contrast(entry.value.$1, entry.value.$2),
        greaterThanOrEqualTo(4.5),
        reason: entry.key,
      );
    }
  });
}
