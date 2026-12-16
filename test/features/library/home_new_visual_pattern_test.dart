import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/colors.dart';
import 'package:meu_ritmo/src/core/design/mascot.dart';
import 'package:meu_ritmo/src/core/design/typography.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/library/presentation/screens/library_screen.dart';
import 'package:meu_ritmo/src/features/library/presentation/widgets/text_card.dart';
import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';

import '../../fakes/fake_text_repository.dart';
import '../../fakes/library_fixtures.dart';

double _luminance(Color color) {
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

double _contrast(Color foreground, Color background) {
  final light = math.max(_luminance(foreground), _luminance(background));
  final dark = math.min(_luminance(foreground), _luminance(background));
  return (light + 0.05) / (dark + 0.05);
}

LibraryViewModel _richViewModel() {
  return LibraryViewModel(
    FakeTextRepository(
      snapshot: librarySnapshot(
        myTexts: [
          libraryText(
            id: 'meu-1',
            titulo: 'Minha apostila de história',
            origem: TextOrigin.pasted,
            totalTrechos: 24,
            trechosConcluidos: 8,
            posicaoBloco: 8,
            minutosRestantes: 9,
            minutosTotais: 20,
          ),
          libraryText(
            id: 'meu-2',
            titulo: 'Texto da aula',
            origem: TextOrigin.pasted,
            totalTrechos: 9,
            trechosConcluidos: 3,
            posicaoBloco: 3,
            minutosRestantes: 4,
            minutosTotais: 7,
          ),
        ],
        readyTexts: [
          libraryText(id: 'pronto-1', titulo: 'O caminho da água'),
          libraryText(id: 'pronto-2', titulo: 'O pão na cozinha'),
        ],
        continueText: libraryText(
          id: 'continuar',
          titulo: 'A Cigarra e a Formiga',
          totalTrechos: 40,
          trechosConcluidos: 12,
          posicaoBloco: 12,
          minutosRestantes: 11,
          minutosTotais: 20,
        ),
      ),
    ),
  );
}

Widget _app(LibraryViewModel viewModel, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? AppTheme.light,
    home: LibraryScreen(
      viewModel: viewModel,
      onNewText: () {},
      onOpenText: (_) {},
      onOpenProgress: () {},
      onOpenSupport: () {},
      greetingName: ValueNotifier<String?>('Maria'),
      clock: () => DateTime(2026, 12, 16, 9),
    ),
  );
}

void _usePhoneSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('Home no novo padrão visual (issue #29, PDF v2 página 6)', () {
    testWidgets('marca serifada, atalhos no topo e saudação serifada', (
      tester,
    ) async {
      _usePhoneSurface(tester);
      await tester.pumpWidget(_app(_richViewModel()));
      await tester.pumpAndSettle();

      final brand = tester.widget<Text>(find.text('Meu Ritmo'));
      expect(brand.style?.fontFamily, AppTypography.displayFontFamily);

      final greeting = tester.widget<Text>(find.text('Olá, Maria.'));
      expect(greeting.style?.fontFamily, AppTypography.displayFontFamily);
      expect(find.text('Bom dia. O que você quer ler hoje?'), findsOneWidget);

      for (final label in ['Progresso', 'Apoie']) {
        final button = find.widgetWithText(TextButton, label);
        final icon = find.descendant(of: button, matching: find.byType(Icon));
        expect(icon, findsOneWidget);
        expect(
          tester.getTopLeft(icon).dy,
          lessThan(tester.getTopLeft(find.text(label)).dy),
        );
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      }
      expect(
        tester.getTopLeft(find.text('Meu Ritmo')).dx,
        lessThan(tester.getTopLeft(find.text('Progresso')).dx),
      );
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(BottomNavigationBar), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('cards: preto serifado e coruja com faixa preta alternam', (
      tester,
    ) async {
      _usePhoneSurface(tester);
      await tester.pumpWidget(_app(_richViewModel()));
      await tester.pumpAndSettle();

      final blackTitle = tester.widget<Text>(
        find.text('Minha apostila de história'),
      );
      expect(blackTitle.style?.fontFamily, AppTypography.displayFontFamily);
      expect(blackTitle.style?.color, AppColors.primaryText);
      expect(find.text('8 de 24 trechos\nlidos · 33%'), findsOneWidget);

      final bandTitle = tester.widget<Text>(find.text('Texto da aula'));
      expect(bandTitle.style?.fontFamily, AppTypography.fontFamily);
      expect(bandTitle.style?.color, AppColors.primaryText);
      expect(find.text('3 de 9 trechos\nlidos · 33%'), findsOneWidget);

      // Continuar lendo + um card de cada prateleira têm a coruja.
      expect(find.byType(Mascot), findsNWidgets(3));
      expect(find.text('12 de 40 trechos lidos · 30%'), findsOneWidget);
      expect(find.text('+ Novo texto'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('vazio: coruja preta e frase calma, sem cobrança', (
      tester,
    ) async {
      _usePhoneSurface(tester);
      final viewModel = LibraryViewModel(
        FakeTextRepository(
          snapshot: librarySnapshot(readyTexts: readyFixtures(2)),
        ),
      );
      await tester.pumpWidget(_app(viewModel));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Nenhum texto por aqui ainda. Que tal começar por um '
          'texto pronto?',
        ),
        findsOneWidget,
      );
      expect(find.byType(Mascot), findsWidgets);
      expect(find.text('+ Novo texto'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('escuro quente renderiza os mesmos lugares (página 12)', (
      tester,
    ) async {
      _usePhoneSurface(tester);
      await tester.pumpWidget(_app(_richViewModel(), theme: AppTheme.dark));
      await tester.pumpAndSettle();

      expect(find.text('Meu Ritmo'), findsOneWidget);
      expect(find.text('Olá, Maria.'), findsOneWidget);
      expect(find.byType(TextCard), findsWidgets);
      expect(find.byType(Mascot), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });
  });

  group('contraste dos pares novos da Home (≥ 4,5:1)', () {
    final pairs = <String, (Color, Color)>{
      'claro título branco/cartão preto': (
        AppColors.primaryText,
        AppColors.primary,
      ),
      'metadados creme/cartão preto': (
        AppColorsDark.textMuted,
        AppColors.primary,
      ),
      'claro chip texto/superfície': (AppColors.text, AppColors.surface),
      'escuro chip texto/surface-2': (
        AppColorsDark.text,
        AppColorsDark.surface2,
      ),
      'claro marca e saudação/bg': (AppColors.text, AppColors.bg),
      'escuro marca e saudação/bg': (AppColorsDark.text, AppColorsDark.bg),
    };

    for (final entry in pairs.entries) {
      test(entry.key, () {
        expect(
          _contrast(entry.value.$1, entry.value.$2),
          greaterThanOrEqualTo(4.5),
        );
      });
    }
  });
}
