import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/features/reader/presentation/configure_reading_screen.dart';
import 'package:meu_ritmo/src/features/reader/presentation/session_screen.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/configure_reading_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/session_view_model.dart';
import 'package:meu_ritmo/src/features/settings/domain/reading_preferences.dart';

import '../../fakes/fake_reader.dart';
import '../../fakes/fake_text_repository.dart';

Widget _app(Widget home, {double textScale = 1, bool dark = false}) {
  return MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: home,
    ),
  );
}

ConfigureReadingScreen _configure({
  FakeSpeechEngine? speech,
  FakeReadingPreferencesStore? store,
  FakeReadingTextRepository? reader,
  void Function(SessionOpening)? onStart,
}) {
  return ConfigureReadingScreen(
    viewModel: ConfigureReadingViewModel(
      textId: 'texto',
      readerRepository: reader ?? FakeReadingTextRepository(),
      preferencesStore: store ?? FakeReadingPreferencesStore(),
      speechEngine: speech ?? FakeSpeechEngine(),
    ),
    onStart: onStart ?? (_) {},
  );
}

SessionScreen _session({
  FakeSpeechEngine? speech,
  ReadingPreferences preferences = const ReadingPreferences(),
  bool voiceAvailable = true,
  bool autoSpeak = false,
  VoidCallback? onExit,
}) {
  return SessionScreen(
    viewModel: SessionViewModel(
      opening: SessionOpening(
        text: readingTextFixture(),
        preferences: preferences,
        voiceAvailable: voiceAvailable,
        preferencesSaveFailed: false,
      ),
      positionSaver: FakeTextRepository(),
      speechEngine: speech ?? FakeSpeechEngine(),
    ),
    autoSpeak: autoSpeak,
    onExit: onExit ?? () {},
  );
}

void main() {
  group('Configurar Leitura', () {
    testWidgets('grupos na ordem do protótipo e rodapé fixo', (tester) async {
      await tester.pumpWidget(_app(_configure()));
      await tester.pumpAndSettle();

      for (final label in [
        'Configurar Leitura',
        '3 trechos · ~2 min no total',
        'Duração',
        'Fonte',
        'Tamanho',
        'Espaçamento',
        'Ler em voz alta',
        'Velocidade',
        'Mostrar só um parágrafo por vez.',
        'Começar a ler',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Usar meus ajustes de sempre'), findsNothing);
      final durationY = tester.getTopLeft(find.text('Duração')).dy;
      final fontY = tester.getTopLeft(find.text('Fonte')).dy;
      final sizeY = tester.getTopLeft(find.text('Tamanho')).dy;
      expect(durationY, lessThan(fontY));
      expect(fontY, lessThan(sizeY));
    });

    testWidgets('prévia muda com fonte, tamanho e espaçamento', (tester) async {
      await tester.pumpWidget(_app(_configure()));
      await tester.pumpAndSettle();
      Text preview() => tester.widget<Text>(find.text(previewSentence));
      expect(preview().style?.fontFamily, 'Atkinson Hyperlegible');
      expect(preview().style?.fontSize, 18);

      await tester.tap(find.text('Para dislexia'));
      await tester.pumpAndSettle();
      expect(preview().style?.fontFamily, 'OpenDyslexic');

      await tester.tap(find.text('A+'));
      await tester.pumpAndSettle();
      expect(preview().style?.fontSize, 20);

      await tester.scrollUntilVisible(find.text('Largo'), 100);
      await tester.tap(find.text('Largo'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(previewSentence), -100);
      expect(preview().style?.height, 1.9);
    });

    testWidgets('voz indisponível mostra a caixa calma', (tester) async {
      await tester.pumpWidget(
        _app(_configure(speech: FakeSpeechEngine(available: false))),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(
          'A voz do aparelho não está disponível. Você pode ler sem voz.',
        ),
        100,
      );
      expect(
        find.text(
          'A voz do aparelho não está disponível. Você pode ler sem voz.',
        ),
        findsOneWidget,
      );
      expect(find.text('Começar a ler'), findsOneWidget);
    });

    testWidgets('erro ao abrir mostra volta à biblioteca', (tester) async {
      await tester.pumpWidget(
        _app(_configure(reader: FakeReadingTextRepository(fail: true))),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Não foi possível abrir este texto. '
          'Ele continua na sua biblioteca.',
        ),
        findsOneWidget,
      );
      expect(find.text('Voltar para a biblioteca'), findsOneWidget);
      expect(find.textContaining('0 de 0'), findsNothing);
    });

    testWidgets('ajustes de sempre aparecem e aplicam', (tester) async {
      await tester.pumpWidget(
        _app(
          _configure(
            store: FakeReadingPreferencesStore(
              saved: const ReadingPreferences(fontSize: 24),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Usar meus ajustes de sempre'),
        100,
      );
      await tester.tap(find.text('Usar meus ajustes de sempre'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(previewSentence), -100);
      final preview = tester.widget<Text>(find.text(previewSentence));
      expect(preview.style?.fontSize, 24);
    });

    testWidgets('fonte a 200% não corta e Começar continua visível', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_configure(), textScale: 2));
      await tester.pumpAndSettle();
      expect(find.text('Começar a ler'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('0,75×'), 200);
      expect(find.text('1,5×'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('chip selecionado é dito para o leitor de tela', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_app(_configure()));
      await tester.pumpAndSettle();
      final node = tester.getSemantics(find.text('Padrão'));
      expect(node.flagsCollection.isSelected, ui.Tristate.isTrue);
      expect(node.flagsCollection.isButton, isTrue);
      handle.dispose();
    });

    testWidgets('interruptores têm nome para o leitor de tela (F6)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_app(_configure()));
      await tester.pumpAndSettle();
      final voice = tester.getSemantics(find.byType(Switch).first);
      expect(voice.label, contains('Ler em voz alta'));
      expect(voice.flagsCollection.isToggled, isNot(ui.Tristate.none));
      expect(voice.flagsCollection.isToggled, ui.Tristate.isTrue);
      final focus = tester.getSemantics(find.byType(Switch).last);
      expect(focus.label, contains('Mostrar só um parágrafo por vez'));
      expect(focus.flagsCollection.isToggled, ui.Tristate.isFalse);
      handle.dispose();
    });
  });

  group('Sessão', () {
    testWidgets('posição, tempo e controles sem porcentagem', (tester) async {
      await tester.pumpWidget(_app(_session()));
      await tester.pumpAndSettle();
      expect(find.text('Trecho 1 de 3'), findsOneWidget);
      expect(find.text('10 min restantes'), findsOneWidget);
      expect(find.text('10 min'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      expect(find.text('Pausar sessão'), findsOneWidget);
      expect(
        find.text('Primeiro trecho com algumas palavras.'),
        findsOneWidget,
      );
      expect(
        find.text('Segundo trecho também tem palavras aqui.'),
        findsOneWidget,
      );
    });

    testWidgets('botão central fala o trecho atual e pausa', (tester) async {
      final speech = FakeSpeechEngine();
      await tester.pumpWidget(_app(_session(speech: speech)));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Ouvir'));
      await tester.pumpAndSettle();
      expect(
        speech.spoken.single.text,
        'Primeiro trecho com algumas palavras.',
      );
      expect(speech.spoken.single.baseOffset, 0);
      expect(find.bySemanticsLabel('Pausar a voz'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Pausar a voz'));
      await tester.pumpAndSettle();
      expect(speech.stops, 1);
      expect(find.bySemanticsLabel('Ouvir'), findsOneWidget);
    });

    testWidgets('sem voz: botão central calmo e avanço por trecho', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          _session(preferences: const ReadingPreferences(voiceEnabled: false)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Ouvir, voz desligada'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Próximo parágrafo'));
      await tester.pumpAndSettle();
      expect(find.text('Trecho 2 de 3'), findsOneWidget);
    });

    testWidgets('último trecho sem voz oferece Terminar a leitura', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          _session(preferences: const ReadingPreferences(voiceEnabled: false)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Próximo parágrafo'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Próximo parágrafo'));
      await tester.pumpAndSettle();
      expect(find.text('Terminar a leitura'), findsOneWidget);
      await tester.tap(find.text('Terminar a leitura'));
      await tester.pumpAndSettle();
      expect(find.text('Leitura terminada · 3 de 3 trechos'), findsOneWidget);
      expect(find.text('Voltar para a biblioteca'), findsOneWidget);
      expect(find.text('Ler de novo'), findsOneWidget);
    });

    testWidgets('falha da voz mostra caixa sem mover os controles', (
      tester,
    ) async {
      final speech = FakeSpeechEngine();
      await tester.pumpWidget(_app(_session(speech: speech, autoSpeak: true)));
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(find.text('Pausar sessão')).dy;
      speech.emitFailed();
      await tester.pumpAndSettle();
      expect(
        find.text('A voz parou. Você pode continuar lendo sem voz.'),
        findsOneWidget,
      );
      expect(find.text('Tentar a voz de novo'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Pausar sessão')).dy, before);
    });

    testWidgets('modo foco esmaece os vizinhos, nunca esconde', (tester) async {
      await tester.pumpWidget(
        _app(_session(preferences: const ReadingPreferences(focusMode: true))),
      );
      await tester.pumpAndSettle();
      final neighbor = tester.widget<Text>(
        find.text('Segundo trecho também tem palavras aqui.'),
      );
      final current = tester.widget<Text>(
        find.text('Primeiro trecho com algumas palavras.'),
      );
      expect(neighbor.style?.color, isNot(current.style?.color));
    });

    testWidgets('fonte a 200% e modo escuro sem exceção', (tester) async {
      await tester.pumpWidget(_app(_session(), textScale: 2, dark: true));
      await tester.pumpAndSettle();
      expect(find.text('Pausar sessão'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('nenhuma linguagem proibida nas duas telas', (tester) async {
      await tester.pumpWidget(_app(_configure()));
      await tester.pumpAndSettle();
      for (final forbidden in ['capítulo', 'faltam', 'restam', 'tratamento']) {
        expect(find.textContaining(forbidden), findsNothing);
      }
      await tester.pumpWidget(_app(_session()));
      await tester.pumpAndSettle();
      for (final forbidden in ['capítulo', 'faltam', 'restam', 'tratamento']) {
        expect(find.textContaining(forbidden), findsNothing);
      }
    });
  });
}
