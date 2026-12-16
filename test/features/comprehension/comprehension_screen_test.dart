import 'dart:ui' as ui;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/colors.dart';
import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_presentation.dart';
import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_record.dart';
import 'package:meu_ritmo/src/features/comprehension/presentation/comprehension_screen.dart';

const _summary =
    'A menina guardou o livro na mochila antes de sair de casa. '
    'Ela queria continuar a leitura depois do almoço com calma.';

const _withSummary = ComprehensionPresentation(
  summary: _summary,
  question: comprehensionQuestion,
  blockOrder: 17,
);
const _withoutSummary = ComprehensionPresentation(
  summary: null,
  question: comprehensionQuestion,
  blockOrder: 17,
);
const _withoutQuestion = ComprehensionPresentation(
  summary: _summary,
  question: null,
  blockOrder: 17,
);

class _Counts {
  final List<ComprehensionAnswer> resolved = [];
  int exits = 0;
}

Widget _app(
  _Counts counts, {
  ComprehensionPresentation presentation = _withSummary,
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
        child: Scaffold(
          body: SafeArea(
            child: ComprehensionScreen(
              // Como na Sessão: apresentação nova, State novo.
              key: ObjectKey(presentation),
              presentation: presentation,
              onResolve: counts.resolved.add,
              onExit: () => counts.exits++,
            ),
          ),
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

Rect _buttonRect(WidgetTester tester, String label) {
  return tester.getRect(
    find.ancestor(of: find.text(label), matching: find.byType(ElevatedButton)),
  );
}

void _expectEqualButtons(WidgetTester tester, {required double width}) {
  final rects = [
    for (final label in [
      'Entendi',
      'Mais ou menos',
      'Não entendi',
      'Pular pergunta',
    ])
      _buttonRect(tester, label),
  ];
  for (final rect in rects) {
    expect(rect.width, closeTo(width, 1));
    expect(rect.height, greaterThanOrEqualTo(56));
    expect(rect.height, closeTo(rects.first.height, 1));
  }
  for (var index = 1; index < rects.length; index++) {
    expect(rects[index].top - rects[index - 1].bottom, closeTo(12, 1));
  }
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Atkinson Hyperlegible')
      ..addFont(
        rootBundle.load('assets/fonts/AtkinsonHyperlegible-Regular.ttf'),
      )
      ..addFont(rootBundle.load('assets/fonts/AtkinsonHyperlegible-Bold.ttf'));
    await loader.load();
  });

  group('ComprehensionScreen (MR-08)', () {
    testWidgets('composição exata, na ordem validada, nada além', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(_app(_Counts()));
      await tester.pumpAndSettle();

      for (final text in [
        'Sair',
        'Compreensão',
        'Você acabou de ler:',
        _summary,
        'O que você achou deste trecho?',
        'Entendi',
        'Mais ou menos',
        'Não entendi',
        'Pular pergunta',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      for (final absent in [
        'min restantes',
        'Trecho 18',
        'Apoie',
        '%',
        'Pausar sessão',
        'Certo',
        'Errado',
        'capítulo',
      ]) {
        expect(find.textContaining(absent), findsNothing, reason: absent);
      }

      final sair = tester.getRect(find.text('Sair'));
      final title = tester.getRect(find.text('Compreensão'));
      final label = tester.getRect(find.text('Você acabou de ler:'));
      final summary = tester.getRect(find.text(_summary));
      final question = tester.getRect(
        find.text('O que você achou deste trecho?'),
      );
      expect(sair.left, closeTo(20, 1));
      expect(sair.top, lessThan(title.bottom));
      expect(title.center.dx, closeTo(180, 1));
      expect(label.top, greaterThan(title.bottom));
      expect(summary.top, greaterThan(label.bottom));
      expect(question.top, greaterThan(summary.bottom));
      expect(question.center.dx, closeTo(180, 1));
      _expectEqualButtons(tester, width: 320);
      expect(_buttonRect(tester, 'Pular pergunta').bottom, closeTo(784, 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('hierarquia por token, pergunta é o único destaque', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(_app(_Counts()));
      await tester.pumpAndSettle();

      TextStyle styleOf(String text) =>
          tester.widget<Text>(find.text(text)).style!;
      expect(styleOf('Compreensão').fontSize, 22);
      expect(styleOf('Compreensão').color, AppColors.text);
      expect(styleOf('Você acabou de ler:').fontSize, 17);
      expect(styleOf('Você acabou de ler:').fontWeight, FontWeight.w600);
      expect(styleOf(_summary).fontSize, 17);
      expect(styleOf(_summary).fontWeight, FontWeight.w400);
      expect(styleOf('O que você achou deste trecho?').fontSize, 18);
      expect(
        styleOf('O que você achou deste trecho?').color,
        AppColors.primary,
      );
      expect(styleOf('Sair').color, AppColors.textMuted);
      for (final label in [
        'Entendi',
        'Mais ou menos',
        'Não entendi',
        'Pular pergunta',
      ]) {
        final button = tester.widget<ElevatedButton>(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(ElevatedButton),
          ),
        );
        expect(
          button.style?.backgroundColor?.resolve(<WidgetState>{}),
          AppColors.surface2,
          reason: label,
        );
      }
    });

    testWidgets('sem resumo e sem pergunta: botões não mudam de lugar', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(_app(_Counts()));
      await tester.pumpAndSettle();
      final questionBefore = tester.getRect(
        find.text('O que você achou deste trecho?'),
      );
      final buttonsBefore = _buttonRect(tester, 'Entendi');
      final skipBefore = _buttonRect(tester, 'Pular pergunta');

      await tester.pumpWidget(_app(_Counts(), presentation: _withoutSummary));
      await tester.pumpAndSettle();
      expect(find.text(_summary), findsNothing);
      expect(find.text('Você acabou de ler:'), findsOneWidget);
      expect(
        tester.getRect(find.text('O que você achou deste trecho?')),
        questionBefore,
      );
      expect(_buttonRect(tester, 'Entendi'), buttonsBefore);
      expect(_buttonRect(tester, 'Pular pergunta'), skipBefore);

      await tester.pumpWidget(_app(_Counts(), presentation: _withoutQuestion));
      await tester.pumpAndSettle();
      expect(find.text('O que você achou deste trecho?'), findsNothing);
      expect(find.text(_summary), findsOneWidget);
      expect(_buttonRect(tester, 'Entendi'), buttonsBefore);
      expect(_buttonRect(tester, 'Pular pergunta'), skipBefore);
    });

    testWidgets('responder, pular e sair: primeiro toque vence', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      final counts = _Counts();
      await tester.pumpWidget(_app(counts));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Não entendi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pular pergunta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      expect(counts.resolved, [ComprehensionAnswer.notUnderstood]);
      expect(counts.exits, 0);

      // Pergunta nova na Sessão é apresentação nova (ObjectKey
      // novo); aqui desmonta para nascer State/ViewModel novos —
      // callbacks novos sozinhos não recriam o ViewModel (F3).
      await tester.pumpWidget(const SizedBox());
      final leaving = _Counts();
      await tester.pumpWidget(_app(leaving));
      await tester.pumpAndSettle();
      final sairTarget = tester.getRect(
        find.ancestor(of: find.text('Sair'), matching: find.byType(TextButton)),
      );
      expect(sairTarget.width, greaterThanOrEqualTo(48));
      expect(sairTarget.height, greaterThanOrEqualTo(48));
      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      expect(leaving.exits, 1);
      expect(leaving.resolved, isEmpty);
    });

    testWidgets('rebuild com callbacks novos não recria o ViewModel '
        'nem zera o primeiro toque (F3)', (tester) async {
      _viewport(tester, const Size(360, 800));
      final counts = _Counts();
      await tester.pumpWidget(_app(counts));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
      expect(counts.resolved, [ComprehensionAnswer.understood]);

      // Mesma apresentação (mesmo ObjectKey), callbacks novos:
      // o ViewModel é o mesmo e o primeiro toque continua valendo.
      final rebuilt = _Counts();
      await tester.pumpWidget(_app(rebuilt));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pular pergunta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      expect(counts.resolved, [ComprehensionAnswer.understood]);
      expect(counts.exits, 0);
      expect(rebuilt.resolved, isEmpty);
      expect(rebuilt.exits, 0);
    });

    testWidgets('leitor de tela: ordem, cabeçalho único e foco inicial', (
      tester,
    ) async {
      _viewport(tester, const Size(360, 800));
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_app(_Counts()));
      await tester.pumpAndSettle();

      final labeled = _semanticNodes(tester)
          .where((node) => node.label.isNotEmpty)
          .toList();
      expect(labeled.map((node) => node.label).toList(), [
        'Sair',
        'Compreensão. Você acabou de ler: $_summary '
            'O que você achou deste trecho?',
        'Entendi',
        'Mais ou menos',
        'Não entendi',
        'Pular pergunta',
      ]);
      final header = labeled[1].getSemanticsData();
      expect(header.flagsCollection.isHeader, isTrue);
      expect(header.flagsCollection.isFocused, ui.Tristate.isTrue);
      for (final node in [labeled.first, ...labeled.skip(2)]) {
        expect(node.getSemanticsData().flagsCollection.isButton, isTrue);
      }
      handle.dispose();
    });

    testWidgets('fonte a 200% claro e escuro: decisão sempre visível', (
      tester,
    ) async {
      for (final size in [const Size(360, 800), const Size(320, 640)]) {
        for (final dark in [false, true]) {
          _viewport(tester, size);
          await tester.pumpWidget(_app(_Counts(), dark: dark, textScale: 2));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          _expectEqualButtons(tester, width: size.width - 40);
          expect(
            _buttonRect(tester, 'Pular pergunta').bottom,
            lessThanOrEqualTo(size.height),
          );
          expect(
            tester.getRect(find.text('O que você achou deste trecho?')).bottom,
            lessThan(_buttonRect(tester, 'Entendi').top),
          );
          final sair = tester.getRect(find.text('Sair'));
          final title = tester.getRect(find.text('Compreensão'));
          expect(title.top, greaterThanOrEqualTo(sair.bottom));
        }
      }
    });

    testWidgets('escuro tem a mesma geometria do claro', (tester) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(_app(_Counts()));
      await tester.pumpAndSettle();
      final light = _buttonRect(tester, 'Entendi');
      await tester.pumpWidget(_app(_Counts(), dark: true));
      await tester.pumpAndSettle();
      expect(_buttonRect(tester, 'Entendi'), light);
      final question = tester.widget<Text>(
        find.text('O que você achou deste trecho?'),
      );
      expect(question.style!.color, AppColorsDark.primary);
    });

    testWidgets('paisagem baixa rola numa coluna só, sem grade', (
      tester,
    ) async {
      _viewport(tester, const Size(800, 360));
      await tester.pumpWidget(_app(_Counts()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final first = _buttonRect(tester, 'Entendi');
      final skip = _buttonRect(tester, 'Pular pergunta');
      expect(skip.top, greaterThan(first.bottom));
      expect(skip.width, closeTo(first.width, 1));
      await tester.scrollUntilVisible(find.text('Pular pergunta'), 100);
      await tester.pumpAndSettle();
      expect(find.text('Pular pergunta'), findsOneWidget);
    });

    testWidgets('tablet: coluna de no máximo 640 dp centrada', (tester) async {
      _viewport(tester, const Size(800, 1280));
      await tester.pumpWidget(_app(_Counts()));
      await tester.pumpAndSettle();
      final button = _buttonRect(tester, 'Entendi');
      expect(button.width, closeTo(592, 1));
      expect(button.left, closeTo(104, 1));
    });

    testWidgets('reduced motion: mesma tela, sem animação', (tester) async {
      _viewport(tester, const Size(360, 800));
      await tester.pumpWidget(_app(_Counts(), disableAnimations: true));
      await tester.pump();
      expect(find.text('O que você achou deste trecho?'), findsOneWidget);
      expect(find.text('Pular pergunta'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
