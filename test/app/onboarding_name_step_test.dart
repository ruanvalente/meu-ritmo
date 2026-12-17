import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/onboarding_screen.dart';
import 'package:meu_ritmo/src/app/onboarding_view_model.dart';
import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/spacing.dart';
import 'package:meu_ritmo/src/core/greeting/greeting_name_view_model.dart';
import 'package:meu_ritmo/src/core/storage/greeting_name_store.dart';
import 'package:meu_ritmo/src/core/storage/shared_preferences_greeting_name_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Plataforma falsa que recusa escrita retornando false, como a real.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import '../fakes/fake_first_run_store.dart';
import '../fakes/fake_greeting_name_store.dart';

class _RefusingWritesStore extends InMemorySharedPreferencesStore {
  _RefusingWritesStore() : super.withData({});

  int writeCount = 0;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    writeCount++;
    return false;
  }
}

class _Harness {
  _Harness({bool failNameWrite = false, GreetingNameStore? store})
    : nameStore =
          store ??
          (failNameWrite
              ? FailingGreetingNameStore()
              : FakeGreetingNameStore()) {
    onboarding = OnboardingViewModel(FakeFirstRunStore(), seen: false);
    greetingName = GreetingNameViewModel(nameStore);
  }

  final GreetingNameStore nameStore;
  late final OnboardingViewModel onboarding;
  late final GreetingNameViewModel greetingName;

  Widget app({double textScale = 1}) {
    return MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: OnboardingScreen(
        viewModel: onboarding,
        greetingNameViewModel: greetingName,
      ),
    );
  }
}

Future<void> _toNameStep(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Avançar'));
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel('Avançar'));
  await tester.pumpAndSettle();
  expect(find.text('Como posso te chamar?'), findsOneWidget);
}

void main() {
  group('passo 3 do nome opcional (DESIGN.md §4.1, D-06)', () {
    testWidgets('campo vazio + Começar entra sem nome e sem erro', (
      tester,
    ) async {
      final harness = _Harness();
      await tester.pumpWidget(harness.app());
      await _toNameStep(tester);

      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();

      expect(harness.onboarding.seen, isTrue);
      expect(harness.greetingName.name, isNull);
      expect((harness.nameStore as FakeGreetingNameStore).saveCount, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('só espaços + Começar entra sem nome', (tester) async {
      final harness = _Harness();
      await tester.pumpWidget(harness.app());
      await _toNameStep(tester);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();

      expect(harness.onboarding.seen, isTrue);
      expect(harness.greetingName.name, isNull);
      expect((harness.nameStore as FakeGreetingNameStore).saveCount, 0);
    });

    testWidgets('"Prefiro não dizer" não grava nem com texto digitado', (
      tester,
    ) async {
      final harness = _Harness();
      await tester.pumpWidget(harness.app());
      await _toNameStep(tester);

      await tester.enterText(find.byType(TextField), 'Maria');
      await tester.tap(find.text('Prefiro não dizer'));
      await tester.pumpAndSettle();

      expect(harness.onboarding.seen, isTrue);
      expect(harness.greetingName.name, isNull);
      expect((harness.nameStore as FakeGreetingNameStore).saveCount, 0);
    });

    testWidgets('nome preenchido é guardado normalizado ao Começar', (
      tester,
    ) async {
      final harness = _Harness();
      await tester.pumpWidget(harness.app());
      await _toNameStep(tester);

      await tester.enterText(find.byType(TextField), '  Maria   Clara ');
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();

      expect(harness.onboarding.seen, isTrue);
      expect(harness.greetingName.name, 'Maria Clara');
    });

    testWidgets('falha ao gravar o nome não bloqueia a entrada', (
      tester,
    ) async {
      final harness = _Harness(failNameWrite: true);
      await tester.pumpWidget(harness.app());
      await _toNameStep(tester);

      await tester.enterText(find.byType(TextField), 'Maria');
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();

      expect(harness.onboarding.seen, isTrue);
      expect(harness.greetingName.name, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('setString recusado (false) no store real entra sem nome', (
      tester,
    ) async {
      final platform = _RefusingWritesStore();
      SharedPreferencesStorePlatform.instance = platform;
      SharedPreferences.resetStatic();
      final harness = _Harness(
        store: SharedPreferencesGreetingNameStore(
          excludeFromBackup: () async {},
        ),
      );
      await tester.pumpWidget(harness.app());
      await _toNameStep(tester);

      await tester.enterText(find.byType(TextField), 'Maria');
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();

      // Entra (seen), sem nome em memória e sem exceção: ninguém fica
      // preso no Onboarding com os botões mortos.
      expect(harness.onboarding.seen, isTrue);
      expect(harness.greetingName.name, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '"Prefiro não dizer" com escrita recusada entra sem tentar gravar',
      (tester) async {
        final platform = _RefusingWritesStore();
        SharedPreferencesStorePlatform.instance = platform;
        SharedPreferences.resetStatic();
        final harness = _Harness(
          store: SharedPreferencesGreetingNameStore(
            excludeFromBackup: () async {},
          ),
        );
        await tester.pumpWidget(harness.app());
        await _toNameStep(tester);

        await tester.enterText(find.byType(TextField), 'Maria');
        await tester.tap(find.text('Prefiro não dizer'));
        await tester.pumpAndSettle();

        expect(harness.onboarding.seen, isTrue);
        expect(harness.greetingName.name, isNull);
        expect(platform.writeCount, 0);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('limite de 30 grafemas com frase calma e sem contador', (
      tester,
    ) async {
      final harness = _Harness();
      await tester.pumpWidget(harness.app());
      await _toNameStep(tester);

      await tester.enterText(find.byType(TextField), 'a' * 40);
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text.length, 30);
      expect(
        find.text('Pode usar um nome mais curto, se quiser.'),
        findsOneWidget,
      );
      expect(find.textContaining('/30'), findsNothing);
      expect(field.decoration!.counterText, '');

      await tester.enterText(find.byType(TextField), 'Maria');
      await tester.pumpAndSettle();
      expect(
        find.text('Pode usar um nome mais curto, se quiser.'),
        findsNothing,
      );
    });

    testWidgets('campo sem autocorreção, sugestões, autofill ou avanço', (
      tester,
    ) async {
      final harness = _Harness();
      await tester.pumpWidget(harness.app());
      await _toNameStep(tester);

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isFalse);
      expect(field.textCapitalization, TextCapitalization.none);
      expect(field.autofillHints, isEmpty);
      expect(field.textInputAction, TextInputAction.done);
      expect(field.onSubmitted, isNotNull);
      // 2 para o formatter converter a quebra colada em espaço antes da
      // remoção interna do EditableText; o conteúdo é de uma linha só.
      expect(field.minLines, 1);
      expect(field.maxLines, 2);
    });

    testWidgets('quebra colada vira espaço, nunca junta as palavras', (
      tester,
    ) async {
      final harness = _Harness();
      await tester.pumpWidget(harness.app());
      await _toNameStep(tester);

      await tester.enterText(find.byType(TextField), 'Maria\nClara');
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, 'Maria Clara');
      // Altura desenhada de 56 dp exatos a 100%, sem crescer com a quebra.
      expect(tester.getSize(find.byType(TextField)).height, 56);

      await tester.enterText(find.byType(TextField), 'Maria\t\u0001Clara');
      await tester.pumpAndSettle();
      expect(field.controller!.text, 'Maria Clara');
    });

    testWidgets('alvos: saída ≥ 48, Começar largura total e ≥ 56', (
      tester,
    ) async {
      final harness = _Harness();
      await tester.pumpWidget(harness.app());
      await _toNameStep(tester);

      final skip = tester.getSize(
        find.widgetWithText(TextButton, 'Prefiro não dizer'),
      );
      expect(skip.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));

      final start = tester.getSize(
        find.widgetWithText(ElevatedButton, 'Começar'),
      );
      expect(start.height, greaterThanOrEqualTo(56));
      expect(
        start.width,
        tester.view.physicalSize.width / tester.view.devicePixelRatio -
            AppSpacing.marginPhone * 2,
      );
    });

    // QA-19-NS-02: campo de 320×56 dp exatos a 100% em 360 dp
    // (margem única de 20 dp), como DESIGN.md §4.1 desenha.
    testWidgets('campo mede 320×56 exatos a 100% em 360 dp', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;

      final harness = _Harness();
      await tester.pumpWidget(harness.app());
      await _toNameStep(tester);

      final fieldRect = tester.getRect(find.byType(TextField));
      expect(fieldRect.left, AppSpacing.marginPhone);
      expect(fieldRect.size, const Size(320, 56));
      expect(tester.takeException(), isNull);
    });

    // QA-19-NS-03: o rótulo visível não duplica o nome acessível do
    // campo; placeholder continua só placeholder.
    testWidgets('rótulo anunciado uma vez, no campo identificável', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final harness = _Harness();
      await tester.pumpWidget(harness.app());
      await _toNameStep(tester);

      expect(find.text('Nome ou apelido (opcional)'), findsOneWidget);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.decoration!.hintText, 'Ex.: Maria');
      expect(field.decoration!.labelText, isNull);

      final labeled = find.bySemanticsLabel('Nome ou apelido (opcional)');
      expect(labeled, findsOneWidget);
      expect(
        tester
            .getSemantics(labeled)
            .getSemanticsData()
            .flagsCollection
            .isTextField,
        isTrue,
      );

      await tester.enterText(find.byType(TextField), 'Maria');
      expect(field.controller!.text, 'Maria');
      handle.dispose();
    });

    testWidgets('teclado aberto e fonte a 200% sem cobrir os controles', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);

      final harness = _Harness();
      await tester.pumpWidget(harness.app(textScale: 2));
      await tester.pumpAndSettle();
      await _toNameStep(tester);

      expect(find.text('Prefiro não dizer'), findsOneWidget);
      expect(find.text('Começar'), findsOneWidget);
      // A caixa cresce com a fonte em vez de cortar o texto a 200%.
      expect(tester.getSize(find.byType(TextField)).height, greaterThan(56));
      final startBottom = tester
          .getBottomLeft(find.widgetWithText(ElevatedButton, 'Começar'))
          .dy;
      expect(startBottom, lessThanOrEqualTo(800 - 300));
      expect(tester.takeException(), isNull);
    });
  });
}
