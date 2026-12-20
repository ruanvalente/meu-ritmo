import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/mascot.dart';
import 'package:meu_ritmo/src/features/reader/presentation/configure_reading_screen.dart';
import 'package:meu_ritmo/src/features/reader/presentation/session_screen.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/configure_reading_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/session_view_model.dart';
import 'package:meu_ritmo/src/features/settings/domain/reading_preferences.dart';

import '../../fakes/fake_comprehension_repository.dart';
import '../../fakes/fake_reader.dart';
import '../../fakes/fake_session_repository.dart';
import '../../fakes/fake_text_repository.dart';

Widget _app(Widget home, {Size size = const Size(1440, 900)}) {
  return MaterialApp(
    theme: AppTheme.light,
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: home,
    ),
  );
}

SessionScreen _session({
  FakeSpeechEngine? speech,
  bool isWeb = true,
  bool autoSpeak = false,
  VoidCallback? onExit,
}) {
  return SessionScreen(
    viewModel: SessionViewModel(
      opening: SessionOpening(
        text: readingTextFixture(title: 'A Cigarra e a Formiga'),
        preferences: const ReadingPreferences(),
        voiceAvailable: true,
        preferencesSaveFailed: false,
      ),
      positionSaver: FakeTextRepository(),
      sessionRepository: FakeSessionRepository(),
      comprehensionRepository: FakeComprehensionRepository(),
      speechEngine: speech ?? FakeSpeechEngine(),
    ),
    autoSpeak: autoSpeak,
    onExit: onExit ?? () {},
    onPause: (_) {},
    isWeb: isWeb,
  );
}

void main() {
  group('Sessão web (#67)', () {
    testWidgets('barra só marca e Sair da sessão, sem mascote', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(_session()));
      await tester.pumpAndSettle();

      expect(find.text('Meu Ritmo'), findsOneWidget);
      expect(find.text('Sair da sessão'), findsOneWidget);
      expect(find.text('A Cigarra e a Formiga'), findsOneWidget);
      expect(find.text('Trecho 1 de 3'), findsOneWidget);
      expect(find.text('Trecho anterior'), findsOneWidget);
      expect(find.text('Próximo trecho'), findsOneWidget);
      expect(find.text('Pausar sessão'), findsOneWidget);
      expect(
        find.text('Teclado: Espaço pausa a voz · setas trocam de trecho'),
        findsOneWidget,
      );
      expect(find.byType(Mascot), findsNothing);
      expect(find.byIcon(Icons.menu), findsNothing);
    });

    testWidgets('fora da web mantém barra e rótulos de hoje', (tester) async {
      await tester.pumpWidget(_app(_session(isWeb: false)));
      await tester.pumpAndSettle();

      expect(find.text('Sair'), findsOneWidget);
      expect(find.text('Anterior'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);
      expect(find.textContaining('Teclado:'), findsNothing);
    });

    testWidgets('setas trocam de trecho', (tester) async {
      await tester.pumpWidget(_app(_session()));
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      // Concluir o trecho abre a Compreensão, como pelo botão;
      // pular a pergunta pousa no trecho seguinte.
      await tester.tap(find.text('Pular pergunta'));
      await tester.pumpAndSettle();
      expect(find.text('Trecho 2 de 3'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('Trecho 1 de 3'), findsOneWidget);
    });

    testWidgets('Espaço alterna a voz com foco na Sessão', (tester) async {
      final speech = FakeSpeechEngine();
      await tester.pumpWidget(_app(_session(speech: speech)));
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(speech.spoken, hasLength(1));
      expect(find.text('Pausar a voz'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(speech.stops, greaterThan(0));
      expect(find.text('Ouvir'), findsOneWidget);
    });

    testWidgets('Espaço com botão focado ativa o botão, não a voz', (
      tester,
    ) async {
      final speech = FakeSpeechEngine();
      var exited = false;
      await tester.pumpWidget(
        _app(_session(speech: speech, onExit: () => exited = true)),
      );
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();

      expect(exited, isTrue);
      expect(speech.spoken, isEmpty);
    });
  });

  group('Configurar Leitura web (#67)', () {
    testWidgets('sem voz local, aviso fala do navegador', (tester) async {
      await tester.pumpWidget(
        _app(
          ConfigureReadingScreen(
            viewModel: ConfigureReadingViewModel(
              textId: 'texto',
              readerRepository: FakeReadingTextRepository(),
              preferencesStore: FakeReadingPreferencesStore(),
              speechEngine: FakeSpeechEngine(available: false),
            ),
            onStart: (_) {},
            isWeb: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(
          'Neste navegador, não encontramos uma voz local em português. '
          'Você pode ler sem voz.',
        ),
        100,
      );
      expect(
        find.text(
          'Neste navegador, não encontramos uma voz local em português. '
          'Você pode ler sem voz.',
        ),
        findsOneWidget,
      );
    });
  });
}
