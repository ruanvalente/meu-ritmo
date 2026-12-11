import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/button_styles.dart';
import 'package:meu_ritmo/src/core/design/spacing.dart';
import 'package:meu_ritmo/src/features/library/domain/library_snapshot.dart';
import 'package:meu_ritmo/src/features/library/domain/library_text.dart';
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

    expect(find.text('Continuar de onde parei'), findsNothing);
    expect(find.text('Meus textos'), findsOneWidget);
    expect(
      find.text(
        'Você ainda não tem textos. Que tal começar por um texto pronto?',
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
    expect(find.text('Textos prontos'), findsOneWidget);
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

    final scrollable = find.byType(Scrollable);
    expect(
      tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
      greaterThan(0),
    );
    for (var index = 0; index < 3; index++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }

    final card = find.widgetWithText(TextButton, 'Pronto 0');
    final ring = find.descendant(
      of: card,
      matching: find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is FocusRingPainter,
      ),
    );
    expect(ring, findsOneWidget);

    final viewport = find.ancestor(of: card, matching: find.byType(Viewport));
    expect(tester.widget<Viewport>(viewport).clipBehavior, Clip.hardEdge);
    final viewportBounds = tester.getRect(viewport);
    final ringBounds = tester.getRect(ring);
    expect(ringBounds.left, greaterThanOrEqualTo(viewportBounds.left));
    expect(ringBounds.right, lessThanOrEqualTo(viewportBounds.right));
    expect(tester.getRect(card).left, AppSpacing.marginPhone);
  });

  testWidgets('ordem de foco segue a ordem visual', (tester) async {
    final viewModel = LibraryViewModel(
      FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(2)),
      ),
    );

    await tester.pumpWidget(_buildApp(viewModel, _Callbacks()));
    await tester.pumpAndSettle();

    final progresso = tester.getTopLeft(find.text('Progresso'));
    final apoie = tester.getTopLeft(find.text('Apoie'));
    final ola = tester.getTopLeft(find.text('Olá'));
    final primeiroCartao = tester.getTopLeft(find.text('Pronto 0'));
    final novoTexto = tester.getTopLeft(find.text('+ Novo texto'));

    expect(progresso.dx, lessThan(apoie.dx));
    expect(apoie.dy, lessThan(ola.dy));
    expect(ola.dy, lessThan(primeiroCartao.dy));
    expect(primeiroCartao.dy, lessThan(novoTexto.dy));
  });
}
