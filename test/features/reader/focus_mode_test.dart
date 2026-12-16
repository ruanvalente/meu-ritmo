import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/colors.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_timer.dart';
import 'package:meu_ritmo/src/features/library/domain/library_snapshot.dart';
import 'package:meu_ritmo/src/features/library/domain/text_repository.dart';
import 'package:meu_ritmo/src/features/reader/domain/reading_text.dart';
import 'package:meu_ritmo/src/features/reader/domain/reading_text_repository.dart';
import 'package:meu_ritmo/src/features/reader/presentation/configure_reading_screen.dart';
import 'package:meu_ritmo/src/features/reader/presentation/session_screen.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/configure_reading_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/session_view_model.dart';
import 'package:meu_ritmo/src/features/settings/domain/reading_preferences.dart';

import '../../fakes/fake_comprehension_repository.dart';
import '../../fakes/fake_reader.dart';
import '../../fakes/fake_session_repository.dart';
import '../../fakes/fake_text_repository.dart';

const _blocks = [
  'Trecho um abre o texto com calma.',
  'Trecho dois continua a leitura aqui.',
  'Trecho três fica no meio do texto.',
  'Trecho quatro vem depois do meio.',
  'Trecho cinco fecha o texto todo.',
];

const _focusLabel = 'Mostrar só um parágrafo por vez.';

ReadingText _fiveBlocks({
  int blockPosition = 2,
  int wordPosition = 0,
  int completed = 2,
  String title = 'Um texto',
}) {
  return readingTextFixture(
    title: title,
    blocks: _blocks,
    blockPosition: blockPosition,
    wordPosition: wordPosition,
    completed: completed,
  );
}

Widget _app(
  Widget home, {
  bool dark = false,
  double textScale = 1,
  bool disableAnimations = false,
  bool accessibleNavigation = false,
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
          accessibleNavigation: accessibleNavigation,
        ),
        child: home,
      ),
    ),
  );
}

void _phoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

class _Session {
  _Session({
    ReadingPreferences preferences = const ReadingPreferences(
      focusMode: true,
      voiceEnabled: false,
    ),
    ReadingText? text,
    FakeSpeechEngine? speech,
    bool voiceAvailable = true,
    this.autoSpeak = false,
    bool preferencesSaveFailed = false,
    FakeReadingPreferencesStore? preferencesStore,
    SessionTimer? timer,
  }) : speech = speech ?? FakeSpeechEngine() {
    viewModel = SessionViewModel(
      opening: SessionOpening(
        text: text ?? _fiveBlocks(),
        preferences: preferences,
        voiceAvailable: voiceAvailable,
        preferencesSaveFailed: preferencesSaveFailed,
      ),
      positionSaver: saver,
      sessionRepository: sessions,
      comprehensionRepository: answers,
      speechEngine: this.speech,
      preferencesStore: preferencesStore,
      timer: timer,
    );
  }

  final FakeSpeechEngine speech;
  final FakeTextRepository saver = FakeTextRepository();
  final FakeSessionRepository sessions = FakeSessionRepository();
  final FakeComprehensionRepository answers = FakeComprehensionRepository();
  final bool autoSpeak;
  late final SessionViewModel viewModel;

  Widget get screen => SessionScreen(
    key: UniqueKey(),
    viewModel: viewModel,
    autoSpeak: autoSpeak,
    onExit: () {},
    onPause: (_) {},
  );
}

class _Configure {
  _Configure({
    FakeReadingPreferencesStore? store,
    FakeReadingTextRepository? reader,
    FakeSpeechEngine? speech,
  }) : store = store ?? FakeReadingPreferencesStore() {
    viewModel = ConfigureReadingViewModel(
      textId: 'texto',
      readerRepository:
          reader ?? FakeReadingTextRepository(text: _fiveBlocks()),
      preferencesStore: this.store,
      speechEngine: speech ?? FakeSpeechEngine(),
    );
  }

  final FakeReadingPreferencesStore store;
  late final ConfigureReadingViewModel viewModel;
  SessionOpening? opening;

  Widget get screen => ConfigureReadingScreen(
    key: UniqueKey(),
    viewModel: viewModel,
    onStart: (value) => opening = value,
  );
}

TextStyle _styleOf(WidgetTester tester, String text) {
  final widget = tester.widget<Text>(find.text(text));
  return widget.style ?? (widget.textSpan! as TextSpan).style!;
}

Color _colorOf(WidgetTester tester, String text) {
  return _styleOf(tester, text).color!;
}

void _expectWindow(
  WidgetTester tester, {
  required int current,
  required bool focus,
  bool dark = false,
}) {
  final sharp = dark ? AppColorsDark.text : AppColors.text;
  final muted = dark ? AppColorsDark.textMuted : AppColors.textMuted;
  expect(_colorOf(tester, _blocks[current]), sharp, reason: 'atual nítido');
  for (final neighbor in [current - 1, current + 1]) {
    if (neighbor < 0 || neighbor >= _blocks.length) continue;
    expect(
      _colorOf(tester, _blocks[neighbor]),
      focus ? muted : sharp,
      reason: 'vizinho $neighbor',
    );
  }
}

Future<void> _showFocusSwitch(WidgetTester tester) async {
  await tester.scrollUntilVisible(find.text(_focusLabel), 100);
  await tester.pumpAndSettle();
}

Finder get _focusSwitch => find.byType(Switch).last;

class _Announcements {
  final List<String> messages = [];

  void install() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMessageHandler(SystemChannels.accessibility.name, (
      message,
    ) async {
      final decoded = const StandardMessageCodec().decodeMessage(message);
      if (decoded is Map && decoded['type'] == 'announce') {
        messages.add((decoded['data'] as Map)['message'] as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMessageHandler(
        SystemChannels.accessibility.name,
        null,
      ),
    );
  }
}

/// Repositório com estado: a posição salva realimenta a próxima
/// abertura, como o banco local faz no aparelho.
class _StatefulRepository implements ReadingTextRepository, TextRepository {
  _StatefulRepository({
    this.blockPosition = 2,
    this.wordPosition = 2,
    this.completed = 2,
  });

  final List<String> blocks = _blocks;
  int blockPosition;
  int wordPosition;
  int completed;

  @override
  Future<ReadingText> loadReadingText(String textId) async {
    return readingTextFixture(
      id: textId,
      blocks: blocks,
      blockPosition: blockPosition,
      wordPosition: wordPosition,
      completed: completed,
      opened: true,
    );
  }

  @override
  Future<void> saveReadingPosition({
    required String textId,
    required int blockPosition,
    required int wordPosition,
    required int completedBlocks,
  }) async {
    this.blockPosition = blockPosition;
    this.wordPosition = wordPosition;
    if (completedBlocks > completed) completed = completedBlocks;
  }

  @override
  Future<LibrarySnapshot> loadLibrary() {
    throw StateError('biblioteca não é usada neste harness');
  }
}

/// Espelha a navegação de `lib/src/app/app.dart`: biblioteca falsa →
/// Configurar Leitura (`push`) → Sessão (`pushReplacement`) → sair
/// (`pop`) volta à biblioteca.
class _Flow extends StatelessWidget {
  const _Flow({
    required this.repository,
    required this.store,
    required this.speech,
    required this.sessions,
  });

  final _StatefulRepository repository;
  final FakeReadingPreferencesStore store;
  final FakeSpeechEngine speech;
  final List<SessionViewModel> sessions;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => _openConfigure(context),
              child: const Text('Abrir texto'),
            ),
          ),
        ),
      ),
    );
  }

  void _openConfigure(BuildContext context) {
    Navigator.of(context).push<void>(
      _route(
        ConfigureReadingScreen(
          viewModel: ConfigureReadingViewModel(
            textId: 'texto',
            readerRepository: repository,
            preferencesStore: store,
            speechEngine: speech,
          ),
          onStart: (opening) => _openSession(context, opening),
        ),
      ),
    );
  }

  void _openSession(BuildContext context, SessionOpening opening) {
    final viewModel = SessionViewModel(
      opening: opening,
      positionSaver: repository,
      sessionRepository: FakeSessionRepository(),
      comprehensionRepository: FakeComprehensionRepository(),
      speechEngine: speech,
      preferencesStore: store,
    );
    sessions.add(viewModel);
    Navigator.of(context).pushReplacement<void, void>(
      _route(
        SessionScreen(
          viewModel: viewModel,
          autoSpeak: opening.autoSpeak,
          onExit: () => Navigator.of(context).pop(),
          onPause: (_) {},
        ),
      ),
    );
  }

  PageRouteBuilder<void> _route(Widget page) => PageRouteBuilder<void>(
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (_, _, _) => page,
  );
}

Future<void> _openConfigureFromFlow(WidgetTester tester) async {
  await tester.tap(find.text('Abrir texto'));
  await tester.pumpAndSettle();
  expect(find.text('Configurar Leitura'), findsOneWidget);
}

Future<void> _startFromConfigure(WidgetTester tester) async {
  await tester.tap(find.text('Começar a ler'));
  await tester.pumpAndSettle();
}

Future<void> _exitSession(WidgetTester tester) async {
  await tester.tap(find.text('Pausar sessão'));
  await tester.pumpAndSettle();
  expect(find.text('Abrir texto'), findsOneWidget);
}

void main() {
  group('janela de foco na Sessão', () {
    testWidgets('meio ligado: token exato e mesma tipografia (claro)', (
      tester,
    ) async {
      _phoneViewport(tester);
      await tester.pumpWidget(_app(_Session().screen));
      await tester.pumpAndSettle();

      _expectWindow(tester, current: 2, focus: true);
      final styles = [
        for (final block in _blocks.sublist(1, 4)) _styleOf(tester, block),
      ];
      for (final style in styles) {
        expect(style.fontFamily, styles[1].fontFamily);
        expect(style.fontSize, styles[1].fontSize);
        expect(style.height, styles[1].height);
        expect(style.letterSpacing, styles[1].letterSpacing);
        expect(style.fontWeight, FontWeight.w400);
        expect(style.backgroundColor, isNull);
      }
      for (final block in _blocks.sublist(1, 4)) {
        final text = tester.widget<Text>(find.text(block));
        expect(text.maxLines, isNull);
        expect(text.overflow, isNot(TextOverflow.ellipsis));
      }
    });

    testWidgets('meio ligado no escuro e no pior caso tipográfico', (
      tester,
    ) async {
      _phoneViewport(tester);
      await tester.pumpWidget(_app(_Session().screen, dark: true));
      await tester.pumpAndSettle();
      _expectWindow(tester, current: 2, focus: true, dark: true);

      for (final dark in [false, true]) {
        final session = _Session(
          preferences: const ReadingPreferences(
            focusMode: true,
            voiceEnabled: false,
            font: ReadingFont.dyslexia,
            fontSize: 16,
            spacing: ReadingSpacing.wide,
          ),
        );
        await tester.pumpWidget(_app(session.screen, dark: dark));
        await tester.pumpAndSettle();
        _expectWindow(tester, current: 2, focus: true, dark: dark);
        expect(_styleOf(tester, _blocks[2]).fontFamily, 'OpenDyslexic');
        expect(_styleOf(tester, _blocks[2]).fontSize, 16);
        expect(_styleOf(tester, _blocks[2]).height, 1.9);
      }
    });

    testWidgets('desligado: tudo nítido e geometria igual à do ligado', (
      tester,
    ) async {
      _phoneViewport(tester);
      Map<String, Rect> rects() => {
        for (final block in _blocks.sublist(1, 4))
          block: tester.getRect(find.text(block)),
        'pausar': tester.getRect(find.text('Pausar sessão')),
        'anterior': tester.getRect(find.bySemanticsLabel('Parágrafo anterior')),
        'próximo': tester.getRect(find.bySemanticsLabel('Próximo parágrafo')),
      };

      for (final dark in [false, true]) {
        await tester.pumpWidget(_app(_Session().screen, dark: dark));
        await tester.pumpAndSettle();
        final focusedRects = rects();

        final unfocused = _Session(
          preferences: const ReadingPreferences(voiceEnabled: false),
        );
        await tester.pumpWidget(_app(unfocused.screen, dark: dark));
        await tester.pumpAndSettle();
        _expectWindow(tester, current: 2, focus: false, dark: dark);
        for (final entry in rects().entries) {
          final focused = focusedRects[entry.key]!;
          expect((entry.value.left - focused.left).abs(), lessThanOrEqualTo(1));
          expect((entry.value.top - focused.top).abs(), lessThanOrEqualTo(1));
          expect(
            (entry.value.width - focused.width).abs(),
            lessThanOrEqualTo(1),
          );
          expect(
            (entry.value.height - focused.height).abs(),
            lessThanOrEqualTo(1),
          );
        }
      }
    });

    testWidgets('extremos e trecho único sem elemento substituto', (
      tester,
    ) async {
      _phoneViewport(tester);
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        _app(
          _Session(text: _fiveBlocks(blockPosition: 0, completed: 0)).screen,
        ),
      );
      await tester.pumpAndSettle();
      _expectWindow(tester, current: 0, focus: true);
      expect(find.text(_blocks[2]), findsNothing);
      final previous = tester.getSemantics(
        find.bySemanticsLabel('Parágrafo anterior'),
      );
      expect(previous.flagsCollection.isEnabled, ui.Tristate.isFalse);

      await tester.pumpWidget(
        _app(
          _Session(text: _fiveBlocks(blockPosition: 4, completed: 4)).screen,
        ),
      );
      await tester.pumpAndSettle();
      _expectWindow(tester, current: 4, focus: true);
      expect(find.text(_blocks[2]), findsNothing);
      expect(find.text('Terminar a leitura'), findsOneWidget);
      final next = tester.getSemantics(
        find.bySemanticsLabel('Próximo parágrafo'),
      );
      expect(next.flagsCollection.isEnabled, ui.Tristate.isFalse);

      final single = _Session(
        text: readingTextFixture(
          blocks: const ['Único trecho do texto.'],
          completed: 0,
        ),
      );
      await tester.pumpWidget(_app(single.screen));
      await tester.pumpAndSettle();
      expect(find.text('Trecho 1 de 1'), findsOneWidget);
      expect(_colorOf(tester, 'Único trecho do texto.'), AppColors.text);
      await tester.tap(find.text('Terminar a leitura'));
      await tester.pumpAndSettle();
      // MR-08: a Compreensão do último trecho vem antes do fim.
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
      expect(find.text('Leitura terminada · 1 de 1 trecho'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('vizinho longo: atual revelado e anterior alcançável', (
      tester,
    ) async {
      _phoneViewport(tester);
      final longBlock = List.filled(120, 'palavra').join(' ');
      expect(longBlock.split(' '), hasLength(120));
      final session = _Session(
        text: readingTextFixture(
          blocks: [longBlock, _blocks[1], _blocks[2]],
          blockPosition: 1,
          completed: 1,
        ),
      );
      await tester.pumpWidget(_app(session.screen));
      await tester.pumpAndSettle();

      final viewport = tester.getRect(find.byType(SingleChildScrollView));
      final current = tester.getRect(find.text(_blocks[1]));
      expect(current.top, greaterThanOrEqualTo(viewport.top - 1));
      expect(current.top, lessThan(viewport.bottom));
      expect(_colorOf(tester, longBlock), AppColors.textMuted);
      expect(tester.widget<Text>(find.text(longBlock)).maxLines, isNull);
      final pauseBefore = tester.getRect(find.text('Pausar sessão'));

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 2000),
      );
      await tester.pumpAndSettle();
      final scrollable = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(scrollable.position.pixels, 0);
      expect(find.text(longBlock), findsOneWidget);
      expect(tester.getRect(find.text('Pausar sessão')), pauseBefore);
    });

    testWidgets('ordem semântica anterior, atual, próximo, sem nó do foco', (
      tester,
    ) async {
      _phoneViewport(tester);
      final handle = tester.ensureSemantics();
      const title = 'Um título bem comprido que não cabe inteiro no topo';
      await tester.pumpWidget(
        _app(_Session(text: _fiveBlocks(title: title)).screen),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel(title), findsOneWidget);
      expect(find.bySemanticsLabel('10 minutos restantes'), findsOneWidget);
      for (final block in _blocks.sublist(1, 4)) {
        expect(find.bySemanticsLabel(block), findsOneWidget, reason: block);
      }
      final previousTop = tester.getTopLeft(find.text(_blocks[1])).dy;
      final currentTop = tester.getTopLeft(find.text(_blocks[2])).dy;
      final nextTop = tester.getTopLeft(find.text(_blocks[3])).dy;
      expect(previousTop, lessThan(currentTop));
      expect(currentTop, lessThan(nextTop));
      expect(
        find.bySemanticsLabel(RegExp('esmaecido|modo foco')),
        findsNothing,
      );
      handle.dispose();
    });

    testWidgets('avanço manual move a janela e anuncia a posição uma vez', (
      tester,
    ) async {
      _phoneViewport(tester);
      final announcements = _Announcements()..install();
      final session = _Session();
      await tester.pumpWidget(_app(session.screen));
      await tester.pumpAndSettle();
      expect(announcements.messages, isEmpty);

      await tester.tap(find.bySemanticsLabel('Próximo parágrafo'));
      await tester.pumpAndSettle();
      // MR-08: abrir a pergunta não anuncia posição; a volta
      // silenciosa anuncia uma vez.
      expect(announcements.messages, isEmpty);
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
      expect(session.viewModel.blockIndex, 3);
      expect(session.viewModel.completedBlocks, 3);
      _expectWindow(tester, current: 3, focus: true);
      expect(announcements.messages, ['Trecho 4 de 5.']);

      await tester.tap(find.bySemanticsLabel('Parágrafo anterior'));
      await tester.pumpAndSettle();
      expect(session.viewModel.blockIndex, 2);
      expect(session.viewModel.completedBlocks, 3);
      _expectWindow(tester, current: 2, focus: true);
      expect(announcements.messages, ['Trecho 4 de 5.', 'Trecho 3 de 5']);
    });
  });

  group('voz, destaque e estados com foco ligado', () {
    testWidgets(
      'destaque só no atual, pausa congela e voz avança sem anunciar',
      (tester) async {
        _phoneViewport(tester);
        final announcements = _Announcements()..install();
        final session = _Session(
          preferences: const ReadingPreferences(focusMode: true),
          autoSpeak: true,
        );
        await tester.pumpWidget(_app(session.screen));
        await tester.pumpAndSettle();
        expect(session.viewModel.mode, SessionMode.speaking);

        final token = session.viewModel.currentTokens[1];
        session.speech.emitBoundary(token.start, token.end);
        await tester.pumpAndSettle();
        final rich = tester.widget<Text>(find.text(_blocks[2]));
        final spans = (rich.textSpan! as TextSpan).children!.cast<TextSpan>();
        final highlighted = spans
            .where((span) => span.style?.backgroundColor != null)
            .toList();
        expect(highlighted, hasLength(1));
        expect(highlighted.single.style!.backgroundColor, AppColors.highlight);
        expect(
          _blocks[2].substring(token.start, token.end),
          highlighted.single.text,
        );
        expect(_colorOf(tester, _blocks[1]), AppColors.textMuted);
        expect(_styleOf(tester, _blocks[1]).backgroundColor, isNull);
        expect(_colorOf(tester, _blocks[3]), AppColors.textMuted);
        expect(announcements.messages, isEmpty);

        await tester.tap(find.bySemanticsLabel('Pausar a voz'));
        await tester.pumpAndSettle();
        expect(session.viewModel.mode, SessionMode.paused);
        expect(session.viewModel.highlightedToken, 1);
        _expectWindow(tester, current: 2, focus: true);

        await tester.tap(find.bySemanticsLabel('Ouvir'));
        await tester.pumpAndSettle();
        expect(session.viewModel.mode, SessionMode.speaking);
        session.speech.emitCompleted();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Entendi'));
        await tester.pumpAndSettle();
        expect(session.viewModel.blockIndex, 3);
        expect(session.viewModel.completedBlocks, 3);
        _expectWindow(tester, current: 3, focus: true);
        expect(session.speech.spoken.last.text, _blocks[3]);
        expect(announcements.messages, isEmpty);
      },
    );

    testWidgets('sem fronteira de palavra: avança sem destaque fingido', (
      tester,
    ) async {
      _phoneViewport(tester);
      final session = _Session(
        preferences: const ReadingPreferences(focusMode: true),
        autoSpeak: true,
      );
      await tester.pumpWidget(_app(session.screen));
      await tester.pumpAndSettle();

      session.speech.emitCompleted();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pular pergunta'));
      await tester.pumpAndSettle();
      expect(session.viewModel.blockIndex, 3);
      expect(session.viewModel.highlightedToken, isNull);
      expect(tester.widget<Text>(find.text(_blocks[3])).textSpan, isNull);
      _expectWindow(tester, current: 3, focus: true);
      expect(find.textContaining('A voz parou'), findsNothing);
    });

    testWidgets('sem voz e voz indisponível: leitura visual completa', (
      tester,
    ) async {
      _phoneViewport(tester);
      final withoutVoice = _Session();
      await tester.pumpWidget(_app(withoutVoice.screen));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Ouvir, voz desligada'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Próximo parágrafo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
      _expectWindow(tester, current: 3, focus: true);

      final unavailable = _Session(
        preferences: const ReadingPreferences(focusMode: true),
        voiceAvailable: false,
      );
      await tester.pumpWidget(_app(unavailable.screen));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Ouvir, voz não disponível'),
        findsOneWidget,
      );
      _expectWindow(tester, current: 2, focus: true);
    });

    testWidgets('falha da voz: caixa calma sem mover controles nem janela', (
      tester,
    ) async {
      _phoneViewport(tester);
      final session = _Session(
        preferences: const ReadingPreferences(focusMode: true),
        autoSpeak: true,
      );
      await tester.pumpWidget(_app(session.screen));
      await tester.pumpAndSettle();
      final pauseBefore = tester.getRect(find.text('Pausar sessão'));
      final nextBefore = tester.getRect(
        find.bySemanticsLabel('Próximo parágrafo'),
      );

      session.speech.emitFailed();
      await tester.pumpAndSettle();
      expect(
        find.text('A voz parou. Você pode continuar lendo sem voz.'),
        findsOneWidget,
      );
      expect(find.text('Tentar a voz de novo'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Ouvir, voz não disponível'),
        findsOneWidget,
      );
      _expectWindow(tester, current: 2, focus: true);
      expect(tester.getRect(find.text('Pausar sessão')), pauseBefore);
      expect(
        tester.getRect(find.bySemanticsLabel('Próximo parágrafo')),
        nextBefore,
      );

      await tester.tap(find.bySemanticsLabel('Próximo parágrafo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Não entendi'));
      await tester.pumpAndSettle();
      _expectWindow(tester, current: 3, focus: true);
      expect(session.viewModel.mode, SessionMode.voiceFailed);
    });

    testWidgets('duração, barra e fim do tempo mantêm foco e posição', (
      tester,
    ) async {
      _phoneViewport(tester);
      var elapsed = Duration.zero;
      final session = _Session(
        preferences: const ReadingPreferences(
          focusMode: true,
          voiceEnabled: false,
          durationMinutes: 5,
        ),
        timer: SessionTimer(
          duration: const Duration(minutes: 5),
          clock: () => elapsed,
        ),
      );
      await tester.pumpWidget(_app(session.screen));
      await tester.pumpAndSettle();
      expect(find.text('5 min restantes'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      _expectWindow(tester, current: 2, focus: true);

      elapsed = const Duration(minutes: 5);
      session.viewModel.timer.checkNow();
      await tester.pumpAndSettle();
      expect(find.text('0 min restantes'), findsOneWidget);
      expect(
        find.text(
          'Tempo da sessão terminado. Você pode continuar ou parar por aqui.',
        ),
        findsOneWidget,
      );
      _expectWindow(tester, current: 2, focus: true);

      await tester.tap(find.text('Continuar mais 5 min'));
      await tester.pumpAndSettle();
      expect(find.text('5 min restantes'), findsOneWidget);
      expect(session.viewModel.blockIndex, 2);
      expect(session.viewModel.preferences.focusMode, isTrue);
      _expectWindow(tester, current: 2, focus: true);
    });

    testWidgets('fim do texto com foco ligado e Ler de novo mantém o foco', (
      tester,
    ) async {
      _phoneViewport(tester);
      final session = _Session(
        text: _fiveBlocks(blockPosition: 4, completed: 4),
      );
      await tester.pumpWidget(_app(session.screen));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terminar a leitura'));
      await tester.pumpAndSettle();
      // MR-08: Compreensão do último trecho antes do fim, sem Pausa.
      expect(find.text('Compreensão'), findsOneWidget);
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();

      expect(find.text('Leitura terminada · 5 de 5 trechos'), findsOneWidget);
      _expectWindow(tester, current: 4, focus: true);
      expect(find.text('Voltar para a biblioteca'), findsOneWidget);
      expect(find.text('Ler de novo'), findsOneWidget);
      for (final absent in ['Compreensão', 'Pausa', 'Progresso', 'Apoie']) {
        expect(find.textContaining(absent), findsNothing, reason: absent);
      }

      await tester.tap(find.text('Ler de novo'));
      await tester.pumpAndSettle();
      expect(session.viewModel.blockIndex, 0);
      expect(session.viewModel.completedBlocks, 5);
      _expectWindow(tester, current: 0, focus: true);
    });
  });

  group('acessibilidade e baixa estimulação', () {
    testWidgets(
      'fonte a 200% na Sessão, claro e escuro, controles alcançáveis',
      (tester) async {
        _phoneViewport(tester);
        for (final dark in [false, true]) {
          await tester.pumpWidget(
            _app(_Session().screen, dark: dark, textScale: 2),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          _expectWindow(tester, current: 2, focus: true, dark: dark);
          final viewport = tester.getRect(find.byType(SingleChildScrollView).last);
          final current = tester.getRect(find.text(_blocks[2]));
          expect(current.top, greaterThanOrEqualTo(viewport.top - 1));
          expect(current.top, lessThan(viewport.bottom));
          expect(
            tester.getRect(find.text('Pausar sessão')).bottom,
            lessThanOrEqualTo(844),
          );
          expect(
            tester.getRect(find.bySemanticsLabel('Próximo parágrafo')).bottom,
            lessThanOrEqualTo(844),
          );
        }

        final worst = _Session(
          preferences: const ReadingPreferences(
            focusMode: true,
            voiceEnabled: false,
            fontSize: 24,
            spacing: ReadingSpacing.wide,
          ),
          text: readingTextFixture(
            blocks: [
              List.filled(120, 'palavra').join(' '),
              _blocks[1],
              _blocks[2],
            ],
            blockPosition: 1,
            completed: 1,
          ),
        );
        await tester.pumpWidget(_app(worst.screen, dark: true, textScale: 2));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(find.text('Pausar sessão')).bottom,
          lessThanOrEqualTo(844),
        );
      },
    );

    testWidgets('reduced motion revela sem deslize; esmaecimento é imediato', (
      tester,
    ) async {
      _phoneViewport(tester);
      final longBlock = List.filled(120, 'palavra').join(' ');
      for (final flags in [
        (disableAnimations: true, accessibleNavigation: false),
        (disableAnimations: false, accessibleNavigation: true),
      ]) {
        final session = _Session(
          text: readingTextFixture(
            blocks: [longBlock, _blocks[1], _blocks[2]],
            blockPosition: 0,
            completed: 0,
          ),
        );
        await tester.pumpWidget(
          _app(
            session.screen,
            disableAnimations: flags.disableAnimations,
            accessibleNavigation: flags.accessibleNavigation,
          ),
        );
        await tester.pump();
        expect(_colorOf(tester, _blocks[1]), AppColors.textMuted);
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Próximo parágrafo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Entendi'));
        await tester.pump();
        await tester.pump();
        final viewport = tester.getRect(find.byType(SingleChildScrollView));
        final current = tester.getRect(find.text(_blocks[1]));
        expect(current.top, greaterThanOrEqualTo(viewport.top - 1));
        expect(current.top, lessThan(viewport.bottom));
        await tester.pumpAndSettle();
      }
    });
  });

  group('interruptor em Configurar Leitura', () {
    testWidgets('nasce desligado, na posição validada, com alvo de 48 dp', (
      tester,
    ) async {
      _phoneViewport(tester);
      final handle = tester.ensureSemantics();
      final configure = _Configure(
        store: FakeReadingPreferencesStore(
          saved: const ReadingPreferences(focusMode: true),
        ),
      );
      await tester.pumpWidget(_app(configure.screen));
      await tester.pumpAndSettle();
      await _showFocusSwitch(tester);

      expect(find.text(_focusLabel), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Velocidade')).dy,
        lessThan(tester.getTopLeft(find.text(_focusLabel)).dy),
      );
      expect(
        tester.getTopLeft(find.text(_focusLabel)).dy,
        lessThan(
          tester.getTopLeft(find.text('Usar meus ajustes de sempre')).dy,
        ),
      );
      final switchRect = tester.getRect(_focusSwitch);
      expect(switchRect.width, greaterThanOrEqualTo(48));
      expect(switchRect.height, greaterThanOrEqualTo(48));
      final node = tester.getSemantics(_focusSwitch);
      expect(node.label, contains('Mostrar só um parágrafo por vez'));
      expect(node.flagsCollection.isToggled, ui.Tristate.isFalse);
      expect(node.rect.height, greaterThanOrEqualTo(48));

      await tester.tap(_focusSwitch);
      await tester.pumpAndSettle();
      expect(configure.viewModel.preferences.focusMode, isTrue);
      expect(
        tester.getSemantics(_focusSwitch).flagsCollection.isToggled,
        ui.Tristate.isTrue,
      );
      handle.dispose();
    });

    testWidgets('primeira abertura sem preferência começa com tudo nítido', (
      tester,
    ) async {
      _phoneViewport(tester);
      final configure = _Configure();
      await tester.pumpWidget(_app(configure.screen));
      await tester.pumpAndSettle();
      await _startFromConfigure(tester);
      expect(configure.opening!.preferences.focusMode, isFalse);
      expect(configure.store.saved!.focusMode, isFalse);

      final session = _Session(preferences: configure.opening!.preferences);
      await tester.pumpWidget(_app(session.screen));
      await tester.pumpAndSettle();
      _expectWindow(tester, current: 2, focus: false);
    });

    testWidgets('fonte a 200%: rótulo inteiro, interruptor alcançável', (
      tester,
    ) async {
      _phoneViewport(tester);
      final configure = _Configure();
      await tester.pumpWidget(_app(configure.screen, textScale: 2));
      await tester.pumpAndSettle();
      await _showFocusSwitch(tester);

      expect(tester.takeException(), isNull);
      expect(find.text(_focusLabel), findsOneWidget);
      final switchRect = tester.getRect(_focusSwitch);
      expect(switchRect.width, greaterThanOrEqualTo(48));
      expect(switchRect.height, greaterThanOrEqualTo(48));
      expect(
        tester.getRect(find.text('Começar a ler')).bottom,
        lessThanOrEqualTo(844),
      );
      await tester.tap(_focusSwitch);
      await tester.pumpAndSettle();
      expect(configure.viewModel.preferences.focusMode, isTrue);
    });

    testWidgets('ajustes de sempre ligam o foco em outro texto', (
      tester,
    ) async {
      _phoneViewport(tester);
      final configure = _Configure(
        store: FakeReadingPreferencesStore(
          saved: const ReadingPreferences(
            focusMode: true,
            voiceEnabled: false,
            durationMinutes: 15,
          ),
        ),
        reader: FakeReadingTextRepository(
          text: readingTextFixture(id: 'outro', title: 'Outro texto'),
        ),
      );
      await tester.pumpWidget(_app(configure.screen));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Usar meus ajustes de sempre'),
        100,
      );
      await tester.tap(find.text('Usar meus ajustes de sempre'));
      await tester.pumpAndSettle();
      expect(configure.viewModel.preferences.focusMode, isTrue);
      await _startFromConfigure(tester);
      expect(configure.opening!.preferences.focusMode, isTrue);
      expect(configure.opening!.preferences.durationMinutes, 15);

      final session = _Session(
        preferences: configure.opening!.preferences,
        text: configure.opening!.text,
      );
      await tester.pumpWidget(_app(session.screen));
      await tester.pumpAndSettle();
      expect(find.text('15 min restantes'), findsOneWidget);
      expect(
        _colorOf(tester, 'Segundo trecho também tem palavras aqui.'),
        AppColors.textMuted,
      );
    });

    testWidgets('falha ao salvar não bloqueia e o foco vale na sessão', (
      tester,
    ) async {
      _phoneViewport(tester);
      final configure = _Configure(
        store: FakeReadingPreferencesStore(failSave: true),
      );
      await tester.pumpWidget(_app(configure.screen));
      await tester.pumpAndSettle();
      await _showFocusSwitch(tester);
      await tester.tap(_focusSwitch);
      await tester.pumpAndSettle();
      await _startFromConfigure(tester);
      expect(configure.opening!.preferences.focusMode, isTrue);
      expect(configure.opening!.preferencesSaveFailed, isTrue);

      final session = _Session(
        preferences: configure.opening!.preferences.copyWith(
          voiceEnabled: false,
        ),
        preferencesSaveFailed: true,
        preferencesStore: configure.store,
      );
      await tester.pumpWidget(_app(session.screen));
      await tester.pumpAndSettle();
      _expectWindow(tester, current: 2, focus: true);
      await session.viewModel.exit();
      expect(configure.store.saved, isNull);
      configure.store.failSave = false;
      await session.viewModel.exit();
      expect(configure.store.saved!.focusMode, isTrue);
    });
  });

  group('alternar entre aberturas', () {
    testWidgets('ligar o foco retoma trecho, palavra e concluídos', (
      tester,
    ) async {
      _phoneViewport(tester);
      final repository = _StatefulRepository();
      final store = FakeReadingPreferencesStore();
      final speech = FakeSpeechEngine();
      final sessions = <SessionViewModel>[];
      await tester.pumpWidget(
        _Flow(
          repository: repository,
          store: store,
          speech: speech,
          sessions: sessions,
        ),
      );
      await _openConfigureFromFlow(tester);
      await _startFromConfigure(tester);
      expect(sessions.last.blockIndex, 2);
      expect(sessions.last.tokenIndex, 2);
      expect(sessions.last.completedBlocks, 2);
      _expectWindow(tester, current: 2, focus: false);

      final token = sessions.last.currentTokens[3];
      speech.emitBoundary(token.start, token.end);
      await tester.pumpAndSettle();
      expect(sessions.last.tokenIndex, 3);
      await _exitSession(tester);
      expect(repository.blockPosition, 2);
      expect(repository.wordPosition, 3);
      expect(repository.completed, 2);

      await _openConfigureFromFlow(tester);
      await _showFocusSwitch(tester);
      await tester.tap(_focusSwitch);
      await tester.pumpAndSettle();
      await _startFromConfigure(tester);
      expect(sessions.last.blockIndex, 2);
      expect(sessions.last.tokenIndex, 3);
      expect(sessions.last.completedBlocks, 2);
      expect(sessions.last.preferences.focusMode, isTrue);
      expect(store.saved!.focusMode, isTrue);
      _expectWindow(tester, current: 2, focus: true);
    });

    testWidgets('desligar o foco após fechar e reabrir preserva o ponto', (
      tester,
    ) async {
      _phoneViewport(tester);
      final repository = _StatefulRepository();
      final store = FakeReadingPreferencesStore(
        saved: const ReadingPreferences(focusMode: true),
      );
      final speech = FakeSpeechEngine();
      final sessions = <SessionViewModel>[];
      Widget flow() => _Flow(
        repository: repository,
        store: store,
        speech: speech,
        sessions: sessions,
      );
      await tester.pumpWidget(flow());
      await _openConfigureFromFlow(tester);
      await tester.scrollUntilVisible(
        find.text('Usar meus ajustes de sempre'),
        100,
      );
      await tester.tap(find.text('Usar meus ajustes de sempre'));
      await tester.pumpAndSettle();
      await _startFromConfigure(tester);
      _expectWindow(tester, current: 2, focus: true);
      await _exitSession(tester);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(flow());
      await _openConfigureFromFlow(tester);
      await tester.scrollUntilVisible(
        find.text('Usar meus ajustes de sempre'),
        100,
      );
      await tester.tap(find.text('Usar meus ajustes de sempre'));
      await tester.pumpAndSettle();
      await _showFocusSwitch(tester);
      await tester.tap(_focusSwitch);
      await tester.pumpAndSettle();
      await _startFromConfigure(tester);
      expect(sessions.last.blockIndex, 2);
      expect(sessions.last.tokenIndex, 2);
      expect(sessions.last.completedBlocks, 2);
      expect(sessions.last.preferences.focusMode, isFalse);
      expect(store.saved!.focusMode, isFalse);
      _expectWindow(tester, current: 2, focus: false);
    });

    testWidgets('alternar sem começar não grava nem move a posição', (
      tester,
    ) async {
      _phoneViewport(tester);
      const saved = ReadingPreferences(focusMode: true, durationMinutes: 15);
      final repository = _StatefulRepository();
      final store = FakeReadingPreferencesStore(saved: saved);
      final sessions = <SessionViewModel>[];
      await tester.pumpWidget(
        _Flow(
          repository: repository,
          store: store,
          speech: FakeSpeechEngine(),
          sessions: sessions,
        ),
      );
      await _openConfigureFromFlow(tester);
      await tester.scrollUntilVisible(
        find.text('Usar meus ajustes de sempre'),
        100,
      );
      await tester.tap(find.text('Usar meus ajustes de sempre'));
      await tester.pumpAndSettle();
      await _showFocusSwitch(tester);
      await tester.tap(_focusSwitch);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('← Voltar'), -200);
      await tester.tap(find.text('← Voltar'));
      await tester.pumpAndSettle();

      expect(find.text('Abrir texto'), findsOneWidget);
      expect(store.saves, 0);
      expect(store.saved, saved);
      expect(repository.blockPosition, 2);
      expect(repository.wordPosition, 2);
      expect(repository.completed, 2);
      expect(sessions, isEmpty);

      await _openConfigureFromFlow(tester);
      await _showFocusSwitch(tester);
      expect(
        tester.widget<Switch>(_focusSwitch).value,
        isFalse,
        reason: 'reabre nos padrões, com o link de ajustes disponível',
      );
      expect(find.text('Usar meus ajustes de sempre'), findsOneWidget);
    });

    testWidgets('alternar não apaga leitura terminada', (tester) async {
      _phoneViewport(tester);
      final repository = _StatefulRepository(
        blockPosition: 4,
        wordPosition: 0,
        completed: 5,
      );
      final store = FakeReadingPreferencesStore();
      final sessions = <SessionViewModel>[];
      await tester.pumpWidget(
        _Flow(
          repository: repository,
          store: store,
          speech: FakeSpeechEngine(),
          sessions: sessions,
        ),
      );
      await _openConfigureFromFlow(tester);
      await _showFocusSwitch(tester);
      await tester.tap(_focusSwitch);
      await tester.pumpAndSettle();
      await _startFromConfigure(tester);
      expect(sessions.last.blockIndex, 0);
      expect(sessions.last.completedBlocks, 5);
      _expectWindow(tester, current: 0, focus: true);
      await _exitSession(tester);
      expect(repository.completed, 5);
    });
  });
}
