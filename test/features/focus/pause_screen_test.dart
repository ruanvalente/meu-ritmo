import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/calm_visual.dart';
import 'package:meu_ritmo/src/features/focus/presentation/pause_screen.dart';
import 'package:meu_ritmo/src/features/library/domain/reading_progress.dart';

ReadingProgress _progress({int completed = 18, int total = 40}) {
  return ReadingProgress.from(
    total: total,
    completedWatermark: completed,
    blockPosition: completed,
    opened: true,
  );
}

class _Counts {
  int resume = 0;
  int finish = 0;
}

Widget _app(
  _Counts counts, {
  int completedInSession = 3,
  ReadingProgress? progress,
  bool dark = false,
  double textScale = 1,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: PauseScreen(
          completedInSession: completedInSession,
          progress: progress ?? _progress(),
          onResume: () => counts.resume++,
          onFinish: () => counts.finish++,
        ),
      ),
    ),
  );
}

void _viewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

List<SemanticsNode> _semanticNodes(WidgetTester tester) {
  final nodes = <SemanticsNode>[];
  void visit(SemanticsNode node) {
    nodes.add(node);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(
    tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  return nodes;
}

/// A frase do texto inteira acima da sugestão, sem rolagem
/// (F-MR07-QA1: a 200% em 360×800 a segunda linha ficava cortada
/// sob o rodapé, com maxScrollExtent de 42 dp).
void _expectFitsWithoutScroll(WidgetTester tester) {
  final phrase = tester.getRect(
    find.text('No texto: 18 de 40 trechos lidos · 45%'),
  );
  final suggestion = tester.getRect(
    find.text('Pausa sugerida: 1 min — sem obrigatoriedade.'),
  );
  expect(phrase.bottom, lessThanOrEqualTo(suggestion.top));
  final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
  expect(scrollable.position.maxScrollExtent, 0);
}

void main() {
  // Fonte real do app: a fonte de teste tem métricas muito
  // diferentes e esconderia o corte a 200% (F-MR07-QA1).
  setUpAll(() async {
    final loader = FontLoader('Atkinson Hyperlegible')
      ..addFont(
        rootBundle.load('assets/fonts/AtkinsonHyperlegible-Regular.ttf'),
      )
      ..addFont(rootBundle.load('assets/fonts/AtkinsonHyperlegible-Bold.ttf'));
    await loader.load();
  });

  group('PauseScreen (MR-07)', () {
    testWidgets('composição exata, na ordem validada, nada além', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(_app(_Counts()));
      await tester.pumpAndSettle();

      for (final text in [
        'Respire. Você já leu bastante.',
        'Você leu 3 trechos nesta sessão',
        'No texto: 18 de 40 trechos lidos · 45%',
        'Pausa sugerida: 1 min — sem obrigatoriedade.',
        'Voltar a ler',
        'Terminar por hoje',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      for (final absent in ['min restantes', 'Apoie', 'Sair']) {
        expect(find.textContaining(absent), findsNothing, reason: absent);
      }
      expect(find.byType(CalmVisual), findsOneWidget);
      expect(tester.getSize(find.byType(CalmVisual)), const Size(256, 190));

      double y(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(
        y('Respire. Você já leu bastante.'),
        lessThan(y('Você leu 3 trechos nesta sessão')),
      );
      expect(
        y('Você leu 3 trechos nesta sessão'),
        lessThan(y('No texto: 18 de 40 trechos lidos · 45%')),
      );
      expect(
        y('No texto: 18 de 40 trechos lidos · 45%'),
        lessThan(y('Pausa sugerida: 1 min — sem obrigatoriedade.')),
      );
      expect(y('Voltar a ler'), lessThan(y('Terminar por hoje')));

      final resume = tester.getRect(find.text('Voltar a ler'));
      final button = tester.getRect(
        find.ancestor(
          of: find.text('Voltar a ler'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(button.width, 320);
      expect(button.height, greaterThanOrEqualTo(56));
      expect(button.left, 20);
      expect(resume.center.dx, closeTo(button.center.dx, 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('zero na sessão: frase omitida, sem buraco nem 0', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(_app(_Counts(), completedInSession: 0));
      await tester.pumpAndSettle();
      expect(find.textContaining('nesta sessão'), findsNothing);
      expect(find.textContaining('leu 0'), findsNothing);
      expect(
        find.text('No texto: 18 de 40 trechos lidos · 45%'),
        findsOneWidget,
      );
    });

    testWidgets('nenhuma frase: só respiro, sugestão e botões', (tester) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(
        _app(
          _Counts(),
          completedInSession: 0,
          progress: _progress(completed: 0),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Respire. Você já leu bastante.'), findsOneWidget);
      expect(find.textContaining('trechos'), findsNothing);
      expect(find.text('Voltar a ler'), findsOneWidget);
    });

    testWidgets('três nós semânticos: cabeçalho e os dois botões', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(_Counts()));
      await tester.pumpAndSettle();

      final labeled = _semanticNodes(tester)
          .where((node) => node.label.isNotEmpty)
          .toList();
      expect(labeled.map((node) => node.label), [
        'Respire. Você já leu bastante. '
            'Você leu 3 trechos nesta sessão. '
            'No texto: 18 de 40 trechos lidos, 45 por cento. '
            'Pausa sugerida: 1 minuto, sem obrigatoriedade.',
        'Voltar a ler',
        'Terminar por hoje',
      ]);
      expect(labeled.first.getSemanticsData().flagsCollection.isHeader, isTrue);
      semantics.dispose();
    });

    testWidgets('botões imediatos e toques repetidos idempotentes', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      final counts = _Counts();
      await tester.pumpWidget(_app(counts));
      await tester.tap(find.text('Voltar a ler'));
      await tester.tap(find.text('Terminar por hoje'));
      await tester.tap(find.text('Voltar a ler'));
      expect(counts.resume, 1);
      expect(counts.finish, 0);
    });

    testWidgets('voltar do sistema equivale a Terminar por hoje', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      final counts = _Counts();
      await tester.pumpWidget(_app(counts));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(counts.finish, 1);
      expect(counts.resume, 0);
    });

    testWidgets('fonte a 200%: bolha menor, rodapé visível, sem corte', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(_app(_Counts(), textScale: 2));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(CalmVisual)), const Size(200, 150));
      for (final text in [
        'Pausa sugerida: 1 min — sem obrigatoriedade.',
        'Voltar a ler',
        'Terminar por hoje',
      ]) {
        final rect = tester.getRect(find.text(text));
        expect(rect.bottom, lessThanOrEqualTo(800), reason: text);
        expect(rect.top, greaterThanOrEqualTo(0), reason: text);
      }
      _expectFitsWithoutScroll(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('escuro a 200% sem exceção', (tester) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(_app(_Counts(), dark: true, textScale: 2));
      await tester.pumpAndSettle();
      expect(find.text('Voltar a ler'), findsOneWidget);
      _expectFitsWithoutScroll(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tela estreita 320: bolha encolhe, botão 280', (tester) async {
      _viewport(tester, const Size(320, 640));
      await tester.pumpWidget(_app(_Counts()));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(CalmVisual)), const Size(224, 190));
      final button = tester.getRect(
        find.ancestor(
          of: find.text('Voltar a ler'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(button.width, 280);
      expect(tester.takeException(), isNull);
    });

    testWidgets('paisagem baixa: rodapé fixo visível, conteúdo rola', (
      tester,
    ) async {
      _viewport(tester, const Size(800, 360));
      await tester.pumpWidget(_app(_Counts()));
      await tester.pumpAndSettle();
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      final finish = tester.getRect(find.text('Terminar por hoje'));
      expect(finish.bottom, lessThanOrEqualTo(360));
      expect(tester.takeException(), isNull);
    });

    testWidgets('tablet: coluna de no máximo 640 centrada', (tester) async {
      _viewport(tester, const Size(800, 1280));
      await tester.pumpWidget(_app(_Counts()));
      await tester.pumpAndSettle();
      final button = tester.getRect(
        find.ancestor(
          of: find.text('Voltar a ler'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(button.width, 592);
      expect(button.center.dx, 400);
      expect(tester.getSize(find.byType(CalmVisual)).width, 280);
      expect(tester.takeException(), isNull);
    });
  });
}
