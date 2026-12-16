import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/colors.dart';
import 'package:meu_ritmo/src/core/design/mascot.dart';
import 'package:meu_ritmo/src/core/design/motion.dart';
import 'package:meu_ritmo/src/core/design/typography.dart';
import 'package:meu_ritmo/src/features/focus/presentation/pause_screen.dart';
import 'package:meu_ritmo/src/features/library/domain/reading_progress.dart';
import 'package:meu_ritmo/src/features/reader/presentation/widgets/reader_widgets.dart';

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
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
        ),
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

const _suggestion = 'Pausa sugerida de 1 minuto, sem obrigatoriedade.';

/// Frases e botões vivem na barra flutuante fixa: sempre inteiros
/// na tela, mesmo a 200% de fonte (o conteúdo acima pode rolar).
void _expectBarVisible(WidgetTester tester, double height) {
  for (final text in [
    'Você leu 3 trechos nesta sessão',
    'No texto: 18 de 40 trechos lidos · 45%',
    'Voltar a ler',
    'Terminar por hoje',
  ]) {
    final rect = tester.getRect(find.text(text));
    expect(rect.top, greaterThanOrEqualTo(0), reason: text);
    expect(rect.bottom, lessThanOrEqualTo(height), reason: text);
  }
}

double _mascotScale(WidgetTester tester) {
  final transform = tester.widget<Transform>(
    find.descendant(of: find.byType(Mascot), matching: find.byType(Transform)),
  );
  return transform.transform.storage[0];
}

void main() {
  // Fonte real do app: a fonte de teste tem métricas muito
  // diferentes e esconderia o corte a 200%.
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

  group('PauseScreen (novo padrão visual, página 10)', () {
    testWidgets('composição da página 10, na ordem, nada além', (tester) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(_app(_Counts(), disableAnimations: true));
      await tester.pump();

      for (final text in [
        'Respire. Você já leu bastante.',
        _suggestion,
        'Você leu 3 trechos nesta sessão',
        'No texto: 18 de 40 trechos lidos · 45%',
        'Voltar a ler',
        'Terminar por hoje',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      for (final absent in ['min restantes', 'Apoie', 'Sair', 'faltam']) {
        expect(find.textContaining(absent), findsNothing, reason: absent);
      }

      final mascot = tester.widget<Mascot>(find.byType(Mascot));
      expect(mascot.variant, MascotVariant.pausa);
      expect(mascot.breathing, isTrue);
      expect(tester.getSize(find.byType(Mascot)), const Size(168, 168));
      expect(find.byType(ReaderProgressBar), findsOneWidget);

      final title = tester.widget<Text>(
        find.text('Respire. Você já leu bastante.'),
      );
      expect(title.style?.fontFamily, AppTypography.displayFontFamily);
      expect(title.style?.fontSize, 28);

      double y(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(y('Respire. Você já leu bastante.'), lessThan(y(_suggestion)));
      expect(
        y(_suggestion),
        lessThan(tester.getTopLeft(find.byType(Mascot)).dy),
      );
      expect(
        tester.getBottomLeft(find.byType(Mascot)).dy,
        lessThan(y('Você leu 3 trechos nesta sessão')),
      );
      expect(
        y('Você leu 3 trechos nesta sessão'),
        lessThan(y('No texto: 18 de 40 trechos lidos · 45%')),
      );
      expect(y('Voltar a ler'), lessThan(y('Terminar por hoje')));

      // Barra branca flutuante: frases e botões dentro dela.
      final bar = tester.widget<Container>(
        find.ancestor(
          of: find.text('Você leu 3 trechos nesta sessão'),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.decoration is BoxDecoration &&
                (widget.decoration! as BoxDecoration).color ==
                    AppColors.floatingBar,
          ),
        ),
      );
      expect(bar.decoration, isNotNull);

      final button = tester.getRect(
        find.ancestor(
          of: find.text('Voltar a ler'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(button.width, 280);
      expect(button.height, greaterThanOrEqualTo(56));
      expect(button.left, 40);
      final finish = tester.getRect(
        find.ancestor(
          of: find.text('Terminar por hoje'),
          matching: find.byType(OutlinedButton),
        ),
      );
      expect(finish.width, 280);
      expect(finish.height, greaterThanOrEqualTo(56));
      expect(tester.takeException(), isNull);
    });

    testWidgets('zero na sessão: frase omitida, sem buraco nem 0', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(
        _app(_Counts(), completedInSession: 0, disableAnimations: true),
      );
      await tester.pump();
      expect(find.textContaining('nesta sessão'), findsNothing);
      expect(find.textContaining('leu 0'), findsNothing);
      expect(
        find.text('No texto: 18 de 40 trechos lidos · 45%'),
        findsOneWidget,
      );
      expect(find.byType(ReaderProgressBar), findsOneWidget);
    });

    testWidgets('nenhuma frase: só respiro, sugestão, coruja e botões', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(
        _app(
          _Counts(),
          completedInSession: 0,
          progress: _progress(completed: 0),
          disableAnimations: true,
        ),
      );
      await tester.pump();
      expect(find.text('Respire. Você já leu bastante.'), findsOneWidget);
      expect(find.textContaining('trechos'), findsNothing);
      expect(find.byType(ReaderProgressBar), findsNothing);
      expect(find.text('Voltar a ler'), findsOneWidget);
      expect(find.text('Terminar por hoje'), findsOneWidget);
    });

    testWidgets('três nós semânticos: cabeçalho e os dois botões', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(_Counts(), disableAnimations: true));
      await tester.pump();

      final labeled = _semanticNodes(tester)
          .where((node) => node.label.isNotEmpty)
          .toList();
      expect(labeled.map((node) => node.label), [
        'Respire. Você já leu bastante. '
            'Você leu 3 trechos nesta sessão. '
            'No texto: 18 de 40 trechos lidos, 45 por cento. '
            'Pausa sugerida de 1 minuto, sem obrigatoriedade.',
        'Voltar a ler',
        'Terminar por hoje',
      ]);
      expect(labeled.first.getSemanticsData().flagsCollection.isHeader, isTrue);
      semantics.dispose();
    });

    testWidgets('respiro calmo sem reduced motion; parado com ele', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(_app(_Counts()));
      await tester.pump();
      expect(_mascotScale(tester), 1);
      await tester.pump(const Duration(milliseconds: 1500));
      expect(_mascotScale(tester), greaterThan(1));
      expect(_mascotScale(tester), lessThanOrEqualTo(1.02));

      await tester.pumpWidget(_app(_Counts(), disableAnimations: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      expect(_mascotScale(tester), 1);
      expect(find.byType(CalmBreathing), findsOneWidget);
    });

    testWidgets('botões imediatos e toques repetidos idempotentes', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      final counts = _Counts();
      await tester.pumpWidget(_app(counts, disableAnimations: true));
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
      await tester.pumpWidget(_app(counts, disableAnimations: true));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(counts.finish, 1);
      expect(counts.resume, 0);
    });

    testWidgets('fonte a 200%: coruja menor, barra inteira visível', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(
        _app(_Counts(), textScale: 2, disableAnimations: true),
      );
      await tester.pump();
      expect(tester.getSize(find.byType(Mascot)), const Size(128, 128));
      _expectBarVisible(tester, 800);
      expect(tester.takeException(), isNull);
    });

    testWidgets('escuro a 200% sem exceção, barra visível', (tester) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(
        _app(_Counts(), dark: true, textScale: 2, disableAnimations: true),
      );
      await tester.pump();
      _expectBarVisible(tester, 800);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tela estreita 320: coruja cabe, botão 240', (tester) async {
      _viewport(tester, const Size(320, 640));
      await tester.pumpWidget(_app(_Counts(), disableAnimations: true));
      await tester.pump();
      expect(tester.getSize(find.byType(Mascot)), const Size(168, 168));
      final button = tester.getRect(
        find.ancestor(
          of: find.text('Voltar a ler'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(button.width, 240);
      expect(tester.takeException(), isNull);
    });

    testWidgets('paisagem baixa: barra fixa visível, conteúdo rola', (
      tester,
    ) async {
      _viewport(tester, const Size(800, 360));
      await tester.pumpWidget(_app(_Counts(), disableAnimations: true));
      await tester.pump();
      // Conteúdo rolável + barra compacta com rolagem de segurança.
      expect(find.byType(SingleChildScrollView), findsNWidgets(2));
      final finish = tester.getRect(find.text('Terminar por hoje'));
      expect(finish.bottom, lessThanOrEqualTo(360));
      expect(tester.takeException(), isNull);
    });

    testWidgets('paisagem curta 800x360 a 200%: barra inteira visível', (
      tester,
    ) async {
      _viewport(tester, const Size(800, 360));
      final counts = _Counts();
      await tester.pumpWidget(
        _app(
          counts,
          progress: _progress(completed: 820, total: 850),
          textScale: 2,
          disableAnimations: true,
        ),
      );
      await tester.pump();
      for (final text in [
        'Você leu 3 trechos nesta sessão',
        'No texto: 820 de 850 trechos lidos · 96%',
        'Voltar a ler',
        'Terminar por hoje',
      ]) {
        final rect = tester.getRect(find.text(text));
        expect(rect.top, greaterThanOrEqualTo(0), reason: text);
        expect(rect.bottom, lessThanOrEqualTo(360), reason: text);
      }
      for (final type in [ElevatedButton, OutlinedButton]) {
        final button = tester.getRect(find.byType(type));
        expect(button.top, greaterThanOrEqualTo(0), reason: '$type');
        expect(button.bottom, lessThanOrEqualTo(360), reason: '$type');
        expect(button.height, greaterThanOrEqualTo(56), reason: '$type');
      }
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Terminar por hoje'));
      expect(counts.finish, 1);
    });

    testWidgets('tablet: coluna de no máximo 640 centrada', (tester) async {
      _viewport(tester, const Size(800, 1280));
      await tester.pumpWidget(_app(_Counts(), disableAnimations: true));
      await tester.pump();
      final button = tester.getRect(
        find.ancestor(
          of: find.text('Voltar a ler'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(button.width, 552);
      expect(button.center.dx, 400);
      expect(tester.getSize(find.byType(Mascot)).width, 168);
      expect(tester.takeException(), isNull);
    });
  });
}
