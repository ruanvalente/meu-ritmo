import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/library_layout.dart';
import 'package:meu_ritmo/src/core/design/palette.dart';
import 'package:meu_ritmo/src/features/library/domain/library_text.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/library/presentation/screens/library_screen.dart';
import 'package:meu_ritmo/src/features/library/presentation/widgets/library_shelf.dart';
import 'package:meu_ritmo/src/features/library/presentation/widgets/text_card.dart';
import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';

import '../../fakes/fake_text_repository.dart';
import '../../fakes/library_fixtures.dart';

LibraryText _my({
  required String id,
  required String titulo,
  int total = 40,
  int completed = 0,
  bool opened = false,
  int? remaining = 11,
  int totalMinutes = 20,
}) {
  return libraryText(
    id: id,
    titulo: titulo,
    origem: TextOrigin.pasted,
    totalTrechos: total,
    trechosConcluidos: completed,
    posicaoBloco: completed,
    aberto: opened,
    minutosRestantes: remaining,
    minutosTotais: totalMinutes,
  );
}

Widget _shelfApp(List<LibraryText> texts, {double textScale = 1}) {
  return MaterialApp(
    theme: AppTheme.light,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        body: SingleChildScrollView(
          child: LibraryShelf(
            title: 'Meus textos',
            texts: texts,
            asColumn: false,
            onOpenText: (_) {},
          ),
        ),
      ),
    ),
  );
}

Widget _continueApp(LibraryText text, {double textScale = 1}) {
  return MaterialApp(
    theme: AppTheme.light,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextCard(text: text, isContinueReading: true, onTap: () {}),
          ),
        ),
      ),
    ),
  );
}

void _useSize(WidgetTester tester, double width, [double height = 900]) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('Home — progresso absoluto nos cartões verticais', () {
    testWidgets('estados lado a lado, mesma altura e barras na base', (
      tester,
    ) async {
      _useSize(tester, 800);
      final texts = [
        _my(id: 'a', titulo: 'Em andamento', completed: 18),
        _my(id: 'b', titulo: 'Não iniciado'),
        _my(id: 'c', titulo: 'Terminado', total: 6, completed: 6),
        _my(id: 'd', titulo: 'Aberto', opened: true),
      ];
      await tester.pumpWidget(_shelfApp(texts));
      await tester.pumpAndSettle();

      expect(find.text('18 de 40 trechos\nlidos · 45%'), findsOneWidget);
      expect(find.text('Não começou\n40 trechos'), findsOneWidget);
      expect(find.text('Leitura terminada\n6 de 6 trechos'), findsOneWidget);
      expect(find.text('Você parou no\ntrecho 1 de 40'), findsOneWidget);
      expect(find.textContaining(' min'), findsNothing);
      expect(find.textContaining('0%'), findsNothing);
      expect(find.textContaining('faltam'), findsNothing);

      final cards = find.byType(TextCard);
      final heights = [
        for (var i = 0; i < 4; i++) tester.getSize(cards.at(i)).height,
      ];
      expect(heights.toSet(), hasLength(1));
      // A fonte de teste é mais larga que a Atkinson e a frase quebra
      // em mais linhas; a prateleira cresce igual para todos.
      expect(
        heights.first,
        greaterThanOrEqualTo(LibraryLayout.shelfCardHeight(1)),
      );

      final palette = AppPalette.forBrightness(Brightness.light);
      final fills = find.byWidgetPredicate(
        (widget) => widget is ColoredBox && widget.color == palette.primary,
      );
      expect(fills, findsNWidgets(2));
      final bottoms = [
        for (var i = 0; i < 2; i++) tester.getRect(fills.at(i)).bottom,
      ];
      expect(bottoms[0], closeTo(bottoms[1], 0.1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('3 dígitos: prateleira cresce sem truncar a frase', (
      tester,
    ) async {
      _useSize(tester, 800);
      final texts = [
        _my(id: 'a', titulo: 'Curto', completed: 18),
        _my(
          id: 'b',
          titulo: 'Livro longo',
          total: 200,
          completed: 199,
          remaining: 1,
          totalMinutes: 100,
        ),
      ];
      await tester.pumpWidget(_shelfApp(texts));
      await tester.pumpAndSettle();

      expect(find.text('199 de 200 trechos\nlidos · 99%'), findsOneWidget);
      final cards = find.byType(TextCard);
      final first = tester.getSize(cards.at(0)).height;
      final second = tester.getSize(cards.at(1)).height;
      expect(first, second);
      expect(second, greaterThanOrEqualTo(LibraryLayout.shelfCardHeight(1)));
      expect(tester.takeException(), isNull);
    });

    testWidgets('prontos: não iniciado com tamanho, começado com progresso', (
      tester,
    ) async {
      _useSize(tester, 800);
      final texts = [
        libraryText(
          id: 'p1',
          titulo: 'Pronto novo',
          totalTrechos: 6,
          minutosTotais: 5,
        ),
        libraryText(
          id: 'p2',
          titulo: 'Pronto começado',
          totalTrechos: 6,
          trechosConcluidos: 3,
          posicaoBloco: 3,
          minutosRestantes: 3,
          minutosTotais: 5,
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: LibraryShelf(
              title: 'Textos prontos',
              texts: texts,
              asColumn: false,
              onOpenText: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('6 trechos · ~5 min'), findsOneWidget);
      expect(find.text('3 de 6 trechos\nlidos · 50%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Continuar lendo', () {
    testWidgets('360 dp: absoluto, %, tempo e barra nesta ordem', (
      tester,
    ) async {
      _useSize(tester, 360);
      await tester.pumpWidget(
        _continueApp(_my(id: 'a', titulo: 'Apostila', completed: 18)),
      );
      await tester.pumpAndSettle();

      final phrase = tester.getRect(find.text('18 de 40 trechos lidos · 45%'));
      final time = tester.getRect(find.text('~11 min restantes'));
      expect(time.top, greaterThanOrEqualTo(phrase.bottom));
      expect(tester.takeException(), isNull);
    });

    testWidgets('texto longo sem tempo de 60 min ou mais', (tester) async {
      _useSize(tester, 360);
      await tester.pumpWidget(
        _continueApp(
          _my(
            id: 'a',
            titulo: 'Livro longo',
            total: 200,
            completed: 12,
            remaining: 94,
            totalMinutes: 100,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('12 de 200 trechos lidos · 6%'), findsOneWidget);
      expect(find.textContaining(' min'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('aberto sem concluído: posição e tempo total', (tester) async {
      _useSize(tester, 360);
      await tester.pumpWidget(
        _continueApp(_my(id: 'a', titulo: 'Aula', opened: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Você parou no trecho 1 de 40'), findsOneWidget);
      expect(find.text('~20 min no total'), findsOneWidget);
      final palette = AppPalette.forBrightness(Brightness.light);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is ColoredBox && widget.color == palette.primary,
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('320 dp: frase em 2 linhas e tempo fora', (tester) async {
      _useSize(tester, 320);
      await tester.pumpWidget(
        _continueApp(_my(id: 'a', titulo: 'Apostila', completed: 18)),
      );
      await tester.pumpAndSettle();

      expect(find.text('18 de 40 trechos\nlidos · 45%'), findsOneWidget);
      expect(find.textContaining('min restantes'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('abaixo de 320 dp: empilha sem perder a frase', (tester) async {
      _useSize(tester, 300);
      await tester.pumpWidget(
        _continueApp(_my(id: 'a', titulo: 'Apostila', completed: 18)),
      );
      await tester.pumpAndSettle();

      expect(find.text('18 de 40 trechos lidos · 45%'), findsOneWidget);
      expect(find.textContaining('min restantes'), findsNothing);
      final title = tester.getRect(find.text('Apostila'));
      final phrase = tester.getRect(find.text('18 de 40 trechos lidos · 45%'));
      expect(phrase.top, greaterThan(title.bottom));
      expect(tester.takeException(), isNull);
    });

    testWidgets('200%: empilha, frase em 2 linhas, tempo fora', (tester) async {
      _useSize(tester, 360, 1200);
      await tester.pumpWidget(
        _continueApp(
          _my(id: 'a', titulo: 'Apostila', completed: 18),
          textScale: 2,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('18 de 40 trechos\nlidos · 45%'), findsOneWidget);
      expect(find.textContaining('min restantes'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('fonte grande e semântica', () {
    testWidgets('escala 1,5: prateleira vira lista de 1 coluna', (
      tester,
    ) async {
      _useSize(tester, 360, 1600);
      final texts = [
        _my(id: 'a', titulo: 'Primeiro', completed: 18),
        _my(id: 'b', titulo: 'Segundo'),
        _my(id: 'c', titulo: 'Terceiro', total: 6, completed: 6),
      ];
      await tester.pumpWidget(_shelfApp(texts, textScale: 1.5));
      await tester.pumpAndSettle();

      final cards = find.byType(TextCard);
      expect(cards, findsNWidgets(3));
      final tops = [
        for (var i = 0; i < 3; i++) tester.getRect(cards.at(i)).top,
      ];
      expect(tops[1], greaterThan(tops[0]));
      expect(tops[2], greaterThan(tops[1]));
      expect(find.text('18 de 40 trechos\nlidos · 45%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('200% na Home inteira sem transbordar', (tester) async {
      _useSize(tester, 360, 1200);
      final viewModel = LibraryViewModel(
        FakeTextRepository(
          snapshot: librarySnapshot(
            continueText: _my(id: 'c', titulo: 'Apostila', completed: 18),
            myTexts: [
              _my(id: 'a', titulo: 'Meu texto', completed: 3, total: 6),
            ],
            readyTexts: [
              libraryText(
                id: 'p',
                titulo: 'Pronto',
                totalTrechos: 6,
                minutosTotais: 5,
              ),
            ],
          ),
        ),
      );
      addTearDown(viewModel.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: LibraryScreen(
              viewModel: viewModel,
              onNewText: () {},
              onOpenText: (_) {},
              onOpenProgress: () {},
              onOpenSupport: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('18 de 40 trechos\nlidos · 45%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('um nó semântico com a frase completa por cartão', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      _useSize(tester, 360);
      await tester.pumpWidget(
        _continueApp(_my(id: 'a', titulo: 'Apostila', completed: 18)),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(
          'Apostila. 18 de 40 trechos lidos, 45 por cento. '
          'Cerca de 11 minutos restantes.',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
