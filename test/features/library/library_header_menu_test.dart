import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/colors.dart';
import 'package:meu_ritmo/src/core/design/mascot.dart';
import 'package:meu_ritmo/src/features/library/presentation/widgets/library_header.dart';
import 'package:meu_ritmo/src/features/reader/presentation/session_screen.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/configure_reading_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/session_view_model.dart';
import 'package:meu_ritmo/src/features/settings/domain/reading_preferences.dart';

import '../../fakes/fake_comprehension_repository.dart';
import '../../fakes/fake_reader.dart';
import '../../fakes/fake_session_repository.dart';
import '../../fakes/fake_text_repository.dart';

class _Counts {
  int progress = 0;
  int support = 0;
  int newText = 0;
  int home = 0;
}

Widget _app(
  _Counts counts, {
  bool isWeb = true,
  double textScale = 1,
  bool dark = false,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: child!,
    ),
    home: Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: LibraryHeader(
            onOpenProgress: () => counts.progress++,
            onOpenSupport: () => counts.support++,
            onNewText: () => counts.newText++,
            onGoHome: () => counts.home++,
            isWeb: isWeb,
            clock: () => DateTime(2026, 12, 19, 9),
          ),
        ),
      ),
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  _Counts counts, {
  double width = 390,
  double height = 844,
  bool isWeb = true,
  double textScale = 1,
  bool dark = false,
  bool disableAnimations = false,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    _app(
      counts,
      isWeb: isWeb,
      textScale: textScale,
      dark: dark,
      disableAnimations: disableAnimations,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.text('Menu'));
  await tester.pumpAndSettle();
  expect(find.byKey(const ValueKey('library-menu-panel')), findsOneWidget);
}

String? _focusedLabel(WidgetTester tester) {
  final context = tester.binding.focusManager.primaryFocus?.context;
  if (context == null) return null;
  String? label;
  context.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    if (widget is TextButton ||
        widget is ElevatedButton ||
        widget is OutlinedButton) {
      void visit(Element element) {
        final child = element.widget;
        if (child is Text && child.data != null) label ??= child.data;
        element.visitChildElements(visit);
      }

      ancestor.visitChildElements(visit);
      return false;
    }
    return true;
  });
  return label;
}

void main() {
  group('menu hambúrguer do celular web (issue #68)', () {
    testWidgets('fechado: marca com coruja e pílula Menu de 48, '
        'sem atalhos na barra', (tester) async {
      final counts = _Counts();
      await _pump(tester, counts);

      expect(find.byType(Mascot), findsOneWidget);
      expect(find.text('Meu Ritmo'), findsOneWidget);
      expect(find.text('Menu'), findsOneWidget);
      expect(find.text('Progresso'), findsNothing);
      expect(find.text('Apoie'), findsNothing);
      final button = tester.getRect(
        find.byKey(const ValueKey('library-menu-button')),
      );
      expect(button.height, 48);
      expect(button.right, closeTo(390 - 20, 0.5));
      expect(
        tester.getSemantics(find.bySemanticsLabel('Menu')),
        matchesSemantics(
          label: 'Menu',
          isButton: true,
          hasTapAction: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('aberto: painel cartão com itens, atual destacado e '
        '+ Novo texto; Progresso navega e fecha', (tester) async {
      final counts = _Counts();
      await _pump(tester, counts);
      await _openMenu(tester);

      expect(find.text('Fechar'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Fechar')),
        matchesSemantics(
          label: 'Fechar',
          isButton: true,
          hasTapAction: true,
          hasExpandedState: true,
          isExpanded: true,
        ),
      );
      for (final label in ['Início', 'Progresso', 'Apoie', '+ Novo texto']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(
        tester.getSemantics(find.bySemanticsLabel('Início, atual')),
        matchesSemantics(
          label: 'Início, atual',
          isButton: true,
          hasTapAction: true,
          hasSelectedState: true,
          isSelected: true,
        ),
      );
      final panel = tester.getRect(
        find.byKey(const ValueKey('library-menu-panel')),
      );
      expect(panel.left, closeTo(20, 0.5));
      expect(panel.right, closeTo(390 - 20, 0.5));
      final material = tester.widget<Material>(
        find.byKey(const ValueKey('library-menu-panel')),
      );
      expect(material.color, AppColors.surface);

      await tester.tap(find.text('Progresso'));
      await tester.pumpAndSettle();
      expect(counts.progress, 1);
      expect(find.byKey(const ValueKey('library-menu-panel')), findsNothing);
      expect(find.text('Menu'), findsOneWidget);
    });

    testWidgets('Apoie, + Novo texto, Início e marca chamam seus destinos', (
      tester,
    ) async {
      final counts = _Counts();
      await _pump(tester, counts);

      await _openMenu(tester);
      await tester.tap(find.text('Apoie'));
      await tester.pumpAndSettle();
      expect(counts.support, 1);

      await _openMenu(tester);
      await tester.tap(find.text('+ Novo texto'));
      await tester.pumpAndSettle();
      expect(counts.newText, 1);

      await _openMenu(tester);
      await tester.tap(find.text('Início'));
      await tester.pumpAndSettle();
      expect(counts.home, 1);

      await tester.tap(find.text('Meu Ritmo'));
      await tester.pumpAndSettle();
      expect(counts.home, 2);
    });

    testWidgets('Esc fecha e devolve o foco ao botão Menu', (tester) async {
      final counts = _Counts();
      await _pump(tester, counts);
      await _openMenu(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('library-menu-panel')), findsNothing);
      expect(find.text('Menu'), findsOneWidget);
      expect(_focusedLabel(tester), 'Menu');
      expect(counts.progress + counts.support + counts.newText, 0);
    });

    testWidgets('tocar fora fecha sem navegar', (tester) async {
      final counts = _Counts();
      await _pump(tester, counts);
      await _openMenu(tester);

      await tester.tapAt(const Offset(195, 760));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('library-menu-panel')), findsNothing);
      expect(counts.progress + counts.support + counts.newText, 0);
    });

    testWidgets('ordem de foco: Início, Progresso, Apoie, + Novo texto', (
      tester,
    ) async {
      final counts = _Counts();
      await _pump(tester, counts);

      // Teclado: marca, Menu, Enter abre com foco no Fechar (como na
      // landing) e o Tab desce pelos itens na ordem visual.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(_focusedLabel(tester), 'Meu Ritmo');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(_focusedLabel(tester), 'Menu');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('library-menu-panel')), findsOneWidget);
      expect(_focusedLabel(tester), 'Fechar');
      for (final label in ['Início', 'Progresso', 'Apoie', '+ Novo texto']) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(_focusedLabel(tester), label);
      }
    });

    for (final width in [320.0, 360.0, 390.0, 430.0]) {
      testWidgets('aberto sem overflow em ${width.toInt()} px', (tester) async {
        final counts = _Counts();
        await _pump(tester, counts, width: width);
        await _openMenu(tester);

        expect(tester.takeException(), isNull);
        final panel = tester.getRect(
          find.byKey(const ValueKey('library-menu-panel')),
        );
        expect(panel.left, closeTo(20, 0.5));
        expect(panel.right, closeTo(width - 20, 0.5));
        for (final label in ['Início', 'Progresso', 'Apoie']) {
          final item = tester.getRect(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(TextButton),
            ),
          );
          expect(item.height, greaterThanOrEqualTo(48), reason: label);
        }
      });
    }

    testWidgets('viewport baixa (390x300): painel cabe e rola até '
        '+ Novo texto', (tester) async {
      final counts = _Counts();
      await _pump(tester, counts, height: 300);
      await _openMenu(tester);

      expect(tester.takeException(), isNull);
      final panel = tester.getRect(
        find.byKey(const ValueKey('library-menu-panel')),
      );
      expect(panel.bottom, lessThanOrEqualTo(300));
      await tester.ensureVisible(find.text('+ Novo texto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Novo texto'));
      await tester.pumpAndSettle();
      expect(counts.newText, 1);
    });

    testWidgets('320 px a 200% abre sem overflow', (tester) async {
      final counts = _Counts();
      await _pump(tester, counts, width: 320, textScale: 2);
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('library-menu-panel')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('movimento reduzido: painel aparece sem animação', (
      tester,
    ) async {
      final counts = _Counts();
      await _pump(tester, counts, disableAnimations: true);
      await tester.tap(find.text('Menu'));
      await tester.pump();

      expect(find.byKey(const ValueKey('library-menu-panel')), findsOneWidget);
      expect(find.text('Início'), findsOneWidget);
    });

    testWidgets('599 px tem menu; 600 px volta aos atalhos da barra', (
      tester,
    ) async {
      final counts = _Counts();
      await _pump(tester, counts, width: 599);
      expect(find.text('Menu'), findsOneWidget);

      tester.view.physicalSize = const Size(600, 844);
      await tester.pumpAndSettle();
      expect(find.text('Menu'), findsNothing);
      expect(find.text('Progresso'), findsOneWidget);
      expect(find.text('Apoie'), findsOneWidget);
    });

    testWidgets('redimensionar para tablet com menu aberto fecha o menu', (
      tester,
    ) async {
      final counts = _Counts();
      await _pump(tester, counts);
      await _openMenu(tester);

      tester.view.physicalSize = const Size(768, 1024);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('library-menu-panel')), findsNothing);
      expect(find.text('Menu'), findsNothing);
      expect(find.text('Progresso'), findsOneWidget);
    });

    testWidgets('nativo em 390 px mantém atalhos, sem menu', (tester) async {
      final counts = _Counts();
      await _pump(tester, counts, isWeb: false);

      expect(find.text('Menu'), findsNothing);
      expect(find.text('Progresso'), findsOneWidget);
      expect(find.text('Apoie'), findsOneWidget);
      expect(find.byType(Mascot), findsNothing);
    });

    testWidgets('escuro: painel usa a superfície escura dos tokens', (
      tester,
    ) async {
      final counts = _Counts();
      await _pump(tester, counts, dark: true);
      await _openMenu(tester);

      final material = tester.widget<Material>(
        find.byKey(const ValueKey('library-menu-panel')),
      );
      expect(material.color, AppColorsDark.surface);
    });

    testWidgets('Sessão em 390 px não tem menu, só Sair', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SessionScreen(
            viewModel: SessionViewModel(
              opening: SessionOpening(
                text: readingTextFixture(),
                preferences: const ReadingPreferences(),
                voiceAvailable: true,
                preferencesSaveFailed: false,
              ),
              positionSaver: FakeTextRepository(),
              sessionRepository: FakeSessionRepository(),
              comprehensionRepository: FakeComprehensionRepository(),
              speechEngine: FakeSpeechEngine(),
            ),
            autoSpeak: false,
            onExit: () {},
            onPause: (_) {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Menu'), findsNothing);
      expect(find.text('Sair'), findsOneWidget);
    });
  });
}
