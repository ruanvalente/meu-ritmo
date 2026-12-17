import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/button_styles.dart';
import 'package:meu_ritmo/src/core/design/spacing.dart';
import 'package:meu_ritmo/src/features/library/domain/library_snapshot.dart';
import 'package:meu_ritmo/src/features/library/domain/library_text.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/library/domain/text_repository.dart';
import 'package:meu_ritmo/src/features/library/presentation/screens/library_screen.dart';
import 'package:meu_ritmo/src/features/library/presentation/widgets/library_error_state.dart';
import 'package:meu_ritmo/src/features/library/presentation/widgets/text_card.dart';
import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';

import '../../fakes/fake_text_repository.dart';
import '../../fakes/library_fixtures.dart';

class _Callbacks {
  LibraryText? openedText;
  int newText = 0;
  int progress = 0;
  int support = 0;
}

Widget _buildApp(LibraryViewModel viewModel, _Callbacks callbacks) {
  return MaterialApp(
    theme: AppTheme.light,
    home: LibraryScreen(
      viewModel: viewModel,
      onNewText: () => callbacks.newText++,
      onOpenText: (text) => callbacks.openedText = text,
      onOpenProgress: () => callbacks.progress++,
      onOpenSupport: () => callbacks.support++,
    ),
  );
}

class _PendingRepository implements TextRepository {
  final Completer<LibrarySnapshot> completer = Completer<LibrarySnapshot>();

  @override
  Future<LibrarySnapshot> loadLibrary() => completer.future;

  @override
  Future<void> saveReadingPosition({
    required String textId,
    required int blockPosition,
    required int wordPosition,
    required int completedBlocks,
  }) async {}
}

void _useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('enquanto carrega mostra skeleton estático', (tester) async {
    final repository = _PendingRepository();
    final viewModel = LibraryViewModel(repository);

    await tester.pumpWidget(_buildApp(viewModel, _Callbacks()));

    expect(find.byKey(const Key('library-skeleton')), findsOneWidget);
    expect(find.byKey(const Key('library-skeleton-header')), findsOneWidget);
    for (var index = 0; index < 3; index++) {
      expect(find.byKey(Key('library-skeleton-card-$index')), findsOneWidget);
    }

    repository.completer.complete(librarySnapshot());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('library-skeleton')), findsNothing);
  });

  testWidgets('biblioteca vazia mostra mensagem e textos prontos', (
    tester,
  ) async {
    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(3)),
      ),
    );

    await tester.pumpWidget(_buildApp(viewModel, _Callbacks()));
    await tester.pumpAndSettle();

    expect(find.text('Continuar lendo'), findsOneWidget);
    expect(find.text('Meus textos'), findsNWidgets(2));
    expect(
      find.text(
        'Nenhum texto por aqui ainda. Que tal começar por um texto pronto?',
      ),
      findsOneWidget,
    );
    expect(find.byType(TextCard), findsNWidgets(3));
    expect(find.text('+ Novo texto'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('10 prontos expandem de 3 para 10 na própria tela', (
    tester,
  ) async {
    _useTallSurface(tester);
    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(10)),
      ),
    );

    await tester.pumpWidget(_buildApp(viewModel, _Callbacks()));
    await tester.pumpAndSettle();

    expect(find.byType(TextCard), findsNWidgets(3));
    expect(find.text('Ver os 10 textos'), findsOneWidget);

    await tester.tap(find.text('Ver os 10 textos'));
    await tester.pumpAndSettle();

    expect(find.byType(TextCard), findsNWidgets(10));
    expect(find.text('Ver os 10 textos'), findsNothing);
  });

  testWidgets('"Ver todos" revela os textos importados', (tester) async {
    _useTallSurface(tester);
    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(
          myTexts: myFixtures(5),
          readyTexts: readyFixtures(2),
        ),
      ),
    );

    await tester.pumpWidget(_buildApp(viewModel, _Callbacks()));
    await tester.pumpAndSettle();

    expect(find.text('Meu 4'), findsNothing);
    expect(find.text('Ver todos'), findsOneWidget);

    await tester.tap(find.text('Ver todos'));
    await tester.pumpAndSettle();

    expect(find.text('Meu 4'), findsOneWidget);
    expect(find.text('Ver todos'), findsNothing);
  });

  testWidgets('cartões e ações disparam os callbacks', (tester) async {
    final callbacks = _Callbacks();
    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(
          myTexts: myFixtures(1),
          readyTexts: readyFixtures(1),
        ),
      ),
    );

    await tester.pumpWidget(_buildApp(viewModel, callbacks));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Meu 0'));
    expect(callbacks.openedText?.id, 'meu-0');

    await tester.tap(find.text('+ Novo texto'));
    expect(callbacks.newText, 1);

    await tester.tap(find.text('Progresso'));
    expect(callbacks.progress, 1);

    await tester.tap(find.text('Apoie'));
    expect(callbacks.support, 1);
  });

  testWidgets('erro mostra a cópia exata, sem ícone, e tenta de novo', (
    tester,
  ) async {
    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(1)),
        failuresRemaining: 1,
      ),
    );

    await tester.pumpWidget(_buildApp(viewModel, _Callbacks()));
    await tester.pumpAndSettle();

    expect(
      find.text('Não consegui abrir sua biblioteca. Tente de novo.'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(LibraryErrorState),
        matching: find.byType(Icon),
      ),
      findsNothing,
    );

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(
      find.text('Não consegui abrir sua biblioteca. Tente de novo.'),
      findsNothing,
    );
    expect(find.text('Textos prontos'), findsNWidgets(2));
  });

  testWidgets('botões interativos usam o anel de foco sem recorte', (
    tester,
  ) async {
    _useTallSurface(tester);
    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(5)),
      ),
    );

    await tester.pumpWidget(_buildApp(viewModel, _Callbacks()));
    await tester.pumpAndSettle();

    expect(
      AppTheme.light.elevatedButtonTheme.style?.backgroundBuilder,
      isNotNull,
    );

    final novoTexto = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, '+ Novo texto'),
    );
    expect(novoTexto.clipBehavior, Clip.none);

    final verTodos = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Ver os 5 textos'),
    );
    expect(verTodos.style?.backgroundBuilder, isNotNull);
    expect(verTodos.clipBehavior, Clip.none);

    final progresso = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Progresso'),
    );
    expect(progresso.style?.backgroundBuilder, isNotNull);
    expect(progresso.clipBehavior, Clip.none);
  });

  testWidgets('texto a 200% não transborda', (tester) async {
    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(3)),
      ),
    );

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

    expect(tester.takeException(), isNull);
  });

  testWidgets('viewport rolável preserva as laterais do anel de foco', (
    tester,
  ) async {
    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(10)),
      ),
    );
    addTearDown(viewModel.dispose);

    await tester.pumpWidget(_buildApp(viewModel, _Callbacks()));
    await tester.pumpAndSettle();

    final scrollable = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    expect(
      tester.state<ScrollableState>(scrollable.last).position.maxScrollExtent,
      greaterThan(0),
    );

    final card = find.widgetWithText(TextButton, 'Pronto 0');
    final ring = find.descendant(
      of: card,
      matching: find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is FocusRingPainter,
      ),
    );
    for (var index = 0; index < 20 && ring.evaluate().isEmpty; index++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }
    expect(ring, findsOneWidget);

    final viewport = find
        .ancestor(of: card, matching: find.byType(Viewport))
        .first;
    expect(tester.widget<Viewport>(viewport).clipBehavior, Clip.none);
    final viewportBounds = tester.getRect(viewport);
    final ringBounds = tester.getRect(ring);
    expect(ringBounds.left, greaterThanOrEqualTo(viewportBounds.left));
    expect(ringBounds.right, lessThanOrEqualTo(viewportBounds.right));
    expect(tester.getRect(card).left, AppSpacing.marginPhone);
  });

  testWidgets('ordem de foco segue a ordem visual', (tester) async {
    _useTallSurface(tester);
    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(2)),
      ),
    );

    await tester.pumpWidget(_buildApp(viewModel, _Callbacks()));
    await tester.pumpAndSettle();

    final progresso = tester.getTopLeft(find.text('Progresso'));
    final apoie = tester.getTopLeft(find.text('Apoie'));
    final ola = tester.getTopLeft(find.text('Olá.'));
    final primeiroCartao = tester.getTopLeft(find.text('Pronto 0'));
    final novoTexto = tester.getTopLeft(find.text('+ Novo texto'));

    expect(progresso.dx, lessThan(apoie.dx));
    expect(apoie.dy, lessThan(ola.dy));
    expect(ola.dy, lessThan(primeiroCartao.dy));
    expect(primeiroCartao.dy, lessThan(novoTexto.dy));
  });

  group('Home em formato biblioteca (issue #19)', () {
    LibraryViewModel richViewModel() {
      return LibraryViewModel(
        FakeTextRepository(
          snapshot: librarySnapshot(
            myTexts: [
              libraryText(
                id: 'meu-1',
                titulo: 'O pão na cozinha',
                origem: TextOrigin.pasted,
                totalTrechos: 20,
                trechosConcluidos: 13,
                posicaoBloco: 13,
                minutosRestantes: 6,
                minutosTotais: 20,
              ),
              libraryText(
                id: 'meu-2',
                titulo: 'Meu diário',
                origem: TextOrigin.pasted,
                totalTrechos: 40,
                minutosTotais: 20,
              ),
            ],
            readyTexts: [
              libraryText(id: 'pronto-1', titulo: 'A Cigarra e a Formiga'),
              libraryText(id: 'pronto-2', titulo: 'A Tartaruga'),
            ],
            continueText: libraryText(
              id: 'continuar',
              titulo: 'A Cigarra e a Formiga',
              totalTrechos: 40,
              trechosConcluidos: 18,
              posicaoBloco: 18,
              minutosRestantes: 11,
              minutosTotais: 20,
            ),
          ),
        ),
      );
    }

    testWidgets('saudação, pergunta, busca, chips e sem navegação inferior', (
      tester,
    ) async {
      _useTallSurface(tester);
      await tester.pumpWidget(_buildApp(richViewModel(), _Callbacks()));
      await tester.pumpAndSettle();

      expect(find.text('Olá.'), findsOneWidget);
      expect(find.textContaining('O que você quer ler hoje?'), findsOneWidget);
      expect(find.text('Buscar nos meus textos'), findsOneWidget);
      for (final chip in [
        'Todos',
        'Continuar lendo',
        'Meus textos',
        'Textos prontos',
      ]) {
        expect(find.widgetWithText(TextButton, chip), findsOneWidget);
      }
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(BottomNavigationBar), findsNothing);
      expect(find.text('18 de 40 trechos lidos · 45%'), findsOneWidget);
      expect(find.text('~11 min restantes'), findsOneWidget);
      expect(find.text('13 de 20 trechos\nlidos · 65%'), findsOneWidget);
      expect(find.text('Não começou\n40 trechos'), findsOneWidget);
    });

    testWidgets('prateleiras na ordem Continuar, Meus, Prontos', (
      tester,
    ) async {
      _useTallSurface(tester);
      await tester.pumpWidget(_buildApp(richViewModel(), _Callbacks()));
      await tester.pumpAndSettle();

      final continuar = tester.getTopLeft(find.text('Continuar lendo').last);
      final meus = tester.getTopLeft(find.text('Meus textos').last);
      final prontos = tester.getTopLeft(find.text('Textos prontos').last);
      expect(continuar.dy, lessThan(meus.dy));
      expect(meus.dy, lessThan(prontos.dy));
    });

    testWidgets('busca filtra sem perder foco e limpar restaura', (
      tester,
    ) async {
      _useTallSurface(tester);
      final viewModel = richViewModel();
      await tester.pumpWidget(_buildApp(viewModel, _Callbacks()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'pao');
      await tester.pumpAndSettle();

      expect(find.text('O pão na cozinha'), findsOneWidget);
      expect(find.text('A Tartaruga'), findsNothing);
      expect(viewModel.searchQuery, 'pao');
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.focusNode?.hasFocus, isTrue);
      expect(field.controller?.text, 'pao');

      await tester.tap(find.byTooltip('Limpar busca'));
      await tester.pumpAndSettle();

      expect(find.text('A Tartaruga'), findsOneWidget);
      expect(viewModel.searchQuery, '');
    });

    testWidgets('busca sem resultado mostra caminho de volta', (tester) async {
      _useTallSurface(tester);
      await tester.pumpWidget(_buildApp(richViewModel(), _Callbacks()));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(TextButton, 'Meus textos'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'cigarra');
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Não encontrei esse texto. Tente outro nome ou veja os '
          'textos prontos.',
        ),
        findsOneWidget,
      );
      expect(find.text('Voltar a Todos'), findsOneWidget);

      await tester.tap(find.text('Voltar a Todos'));
      await tester.pumpAndSettle();
      expect(find.text('A Cigarra e a Formiga'), findsWidgets);

      await tester.enterText(find.byType(TextField), 'inexistente');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Limpar busca'));
      await tester.pumpAndSettle();
      expect(find.text('O pão na cozinha'), findsOneWidget);
    });

    testWidgets('chip filtra prateleira e Continuar sem retomada avisa', (
      tester,
    ) async {
      _useTallSurface(tester);
      final viewModel = LibraryViewModel(
        FakeTextRepository(
          snapshot: librarySnapshot(
            myTexts: myFixtures(1),
            readyTexts: readyFixtures(1),
          ),
        ),
      );
      await tester.pumpWidget(_buildApp(viewModel, _Callbacks()));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(TextButton, 'Continuar lendo'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Quando você começar um texto, ele aparece aqui para continuar.',
        ),
        findsOneWidget,
      );
      expect(find.text('Meu 0'), findsNothing);

      await tester.ensureVisible(
        find.widgetWithText(TextButton, 'Textos prontos'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Textos prontos'));
      await tester.pumpAndSettle();
      expect(find.text('Pronto 0'), findsOneWidget);
      expect(find.text('Meu 0'), findsNothing);
    });

    testWidgets('geometria: margem 20, primário 56 centrado, chips ≥ 48', (
      tester,
    ) async {
      _useTallSurface(tester);
      await tester.pumpWidget(_buildApp(richViewModel(), _Callbacks()));
      await tester.pumpAndSettle();

      final novoTexto = find.widgetWithText(ElevatedButton, '+ Novo texto');
      expect(tester.getSize(novoTexto).height, 56);
      expect(tester.getRect(novoTexto).left, AppSpacing.marginPhone);
      final labelCenter = tester.getCenter(find.text('+ Novo texto'));
      final buttonCenter = tester.getCenter(novoTexto);
      expect((labelCenter.dx - buttonCenter.dx).abs(), lessThanOrEqualTo(1));
      expect((labelCenter.dy - buttonCenter.dy).abs(), lessThanOrEqualTo(1));

      expect(
        tester.getRect(find.byType(TextField)).left,
        AppSpacing.marginPhone,
      );
      expect(
        tester.getRect(find.text('Meus textos').last).left,
        AppSpacing.marginPhone,
      );
      final chip = find.widgetWithText(TextButton, 'Todos');
      expect(tester.getSize(chip).height, greaterThanOrEqualTo(48));
      expect(tester.getRect(chip).left, AppSpacing.marginPhone);
    });

    testWidgets('em 360 dp: 2 cartões inteiros e espiada sem texto cortado', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final viewModel = LibraryViewModel(
        FakeTextRepository(snapshot: librarySnapshot(myTexts: myFixtures(3))),
      );
      await tester.pumpWidget(_buildApp(viewModel, _Callbacks()));
      await tester.pumpAndSettle();

      final first = tester.getRect(find.widgetWithText(TextButton, 'Meu 0'));
      final second = tester.getRect(find.widgetWithText(TextButton, 'Meu 1'));
      final third = tester.getRect(find.widgetWithText(TextButton, 'Meu 2'));
      expect(first.left, AppSpacing.marginPhone);
      expect(second.right, lessThanOrEqualTo(360));
      expect(third.left, lessThan(360));
      expect(third.right, greaterThan(360));
      expect(
        tester.getRect(find.text('Meu 2')).left,
        greaterThanOrEqualTo(360),
      );
    });
  });
}
