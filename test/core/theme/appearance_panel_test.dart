import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/spacing.dart';
import 'package:meu_ritmo/src/core/theme/appearance_panel.dart';
import 'package:meu_ritmo/src/core/theme/appearance_preference.dart';
import 'package:meu_ritmo/src/core/theme/appearance_store.dart';
import 'package:meu_ritmo/src/core/theme/appearance_view_model.dart';

class _FakeAppearanceStore implements AppearanceStore {
  AppearancePreference stored = AppearancePreference.system;

  @override
  Future<AppearancePreference> read() async => stored;

  @override
  Future<void> save(AppearancePreference preference) async {
    stored = preference;
  }
}

AppearanceViewModel _viewModel() =>
    AppearanceViewModel(_FakeAppearanceStore(), syncShell: (_) {});

Widget _app(
  AppearanceViewModel viewModel, {
  Brightness brightness = Brightness.light,
  double textScale = 1,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    // No builder, para a escala valer também na rota do diálogo.
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () => showAppearancePanel(context, viewModel),
            child: const Text('Aparência'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('painel mostra Sistema | Claro | Escuro com ícone e rótulo, '
      'Sistema selecionado como padrão (#69)', (tester) async {
    final viewModel = _viewModel();
    addTearDown(viewModel.dispose);
    await tester.pumpWidget(_app(viewModel));
    await tester.tap(find.text('Aparência'));
    await tester.pumpAndSettle();

    expect(
      find.text('Como você quer ver o Meu Ritmo neste aparelho?'),
      findsOneWidget,
    );
    for (final label in ['Sistema', 'Claro', 'Escuro']) {
      expect(find.text(label), findsOneWidget);
      final target = tester.getSize(find.bySemanticsLabel(label));
      expect(target.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      expect(target.width, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
    }
    expect(find.byIcon(Icons.contrast), findsOneWidget);
    expect(find.byIcon(Icons.light_mode), findsOneWidget);
    expect(find.byIcon(Icons.dark_mode), findsOneWidget);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Sistema'))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Escuro'))
          .flagsCollection
          .isSelected,
      Tristate.isFalse,
    );
    expect(
      find.textContaining('Sistema segue o tema do seu aparelho'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('tocar em Escuro seleciona, explica e Fechar fecha (#69)', (
    tester,
  ) async {
    final viewModel = _viewModel();
    addTearDown(viewModel.dispose);
    await tester.pumpWidget(_app(viewModel));
    await tester.tap(find.text('Aparência'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();

    expect(viewModel.preference, AppearancePreference.dark);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Escuro'))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    expect(
      find.textContaining('Escuro fica fixo neste navegador'),
      findsOneWidget,
    );

    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    expect(find.text('Sistema'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('seletor empilha a 320 px e com fonte a 200%, sem cortar '
      '(#69)', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final viewModel = _viewModel();
    addTearDown(viewModel.dispose);
    await tester.pumpWidget(_app(viewModel, textScale: 2));
    await tester.tap(find.text('Aparência'));
    await tester.pumpAndSettle();

    for (final label in ['Sistema', 'Claro', 'Escuro']) {
      expect(find.text(label), findsOneWidget);
    }
    final sistema = tester.getTopLeft(find.bySemanticsLabel('Sistema'));
    final claro = tester.getTopLeft(find.bySemanticsLabel('Claro'));
    final escuro = tester.getTopLeft(find.bySemanticsLabel('Escuro'));
    expect(claro.dy, greaterThan(sistema.dy));
    expect(escuro.dy, greaterThan(claro.dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('janela baixa a 200%: painel rola e Fechar continua '
      'alcançável, sem transbordar (#69)', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final viewModel = _viewModel();
    addTearDown(viewModel.dispose);
    await tester.pumpWidget(_app(viewModel, textScale: 2));
    await tester.tap(find.text('Aparência'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Fechar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    expect(find.text('Sistema'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('painel no escuro quente sem erro (#69)', (tester) async {
    final viewModel = _viewModel();
    addTearDown(viewModel.dispose);
    await tester.pumpWidget(_app(viewModel, brightness: Brightness.dark));
    await tester.tap(find.text('Aparência'));
    await tester.pumpAndSettle();

    expect(find.text('Sistema'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
