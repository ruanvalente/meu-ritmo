import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_record.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_timer.dart';
import 'package:meu_ritmo/src/features/reader/domain/reading_text.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/configure_reading_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/session_view_model.dart';
import 'package:meu_ritmo/src/features/settings/domain/reading_preferences.dart';

import '../../fakes/fake_comprehension_repository.dart';
import '../../fakes/fake_reader.dart';
import '../../fakes/fake_session_repository.dart';
import '../../fakes/fake_text_repository.dart';

class _Harness {
  _Harness({
    ReadingText? text,
    ReadingPreferences preferences = const ReadingPreferences(),
    bool voiceAvailable = true,
    SessionTimer? timer,
    FakeTextRepository? saver,
    FakeSessionRepository? sessions,
    FakeComprehensionRepository? answers,
    Duration? exitTimeout,
  }) : speech = FakeSpeechEngine(available: voiceAvailable),
       saver = saver ?? FakeTextRepository(),
       sessions = sessions ?? FakeSessionRepository(),
       answers = answers ?? FakeComprehensionRepository() {
    viewModel = SessionViewModel(
      opening: SessionOpening(
        text: text ?? readingTextFixture(),
        preferences: preferences,
        voiceAvailable: voiceAvailable,
        preferencesSaveFailed: false,
      ),
      positionSaver: this.saver,
      sessionRepository: this.sessions,
      comprehensionRepository: this.answers,
      speechEngine: speech,
      sessionIdFactory: () => 'sessao-${++_sessionCounter}',
      now: () => DateTime.utc(2026, 12, 14, 10),
      timer: timer,
      exitTimeout: exitTimeout ?? const Duration(seconds: 2),
    );
  }

  final FakeSpeechEngine speech;
  final FakeTextRepository saver;
  final FakeSessionRepository sessions;
  final FakeComprehensionRepository answers;
  int _sessionCounter = 0;
  late final SessionViewModel viewModel;

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  /// MR-08: concluir trecho abre a Compreensão; os testes de
  /// conclusão anteriores resolvem a pergunta para seguir o fluxo
  /// que já provavam.
  void resolveComprehension() {
    viewModel.resolveComprehension(ComprehensionAnswer.understood);
  }
}

class _HangingSaver extends FakeTextRepository {
  @override
  Future<void> saveReadingPosition({
    required String textId,
    required int blockPosition,
    required int wordPosition,
    required int completedBlocks,
  }) {
    return Completer<void>().future;
  }
}

void main() {
  group('SessionViewModel com voz e fronteira', () {
    test('começa falando e destaca palavra a palavra', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: true);
      expect(harness.viewModel.mode, SessionMode.speaking);
      expect(harness.speech.spoken.single.rate, 1.0);

      final tokens = harness.viewModel.currentTokens;
      harness.speech.emitBoundary(tokens[1].start, tokens[1].end);
      await harness.settle();
      expect(harness.viewModel.tokenIndex, 1);
      expect(harness.viewModel.highlightedToken, 1);
      harness.viewModel.dispose();
    });

    test('terminar o trecho avança e conclui na marca d\'água', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: true);
      final token = harness.viewModel.currentTokens.first;
      harness.speech.emitBoundary(token.start, token.end);
      harness.speech.emitCompleted();
      await harness.settle();
      expect(harness.viewModel.blockIndex, 1);
      expect(harness.viewModel.completedBlocks, 1);
      expect(harness.viewModel.mode, SessionMode.comprehension);
      harness.resolveComprehension();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.speaking);
      expect(harness.saver.saves.last.completed, 1);
      harness.viewModel.dispose();
    });

    test('sem fronteira: lê por trecho, sem destaque, sem erro', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: true);
      harness.speech.emitCompleted();
      await harness.settle();
      expect(harness.viewModel.blockIndex, 1);
      expect(harness.viewModel.highlightedToken, isNull);
      harness.resolveComprehension();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.speaking);
      harness.speech.emitCompleted();
      await harness.settle();
      expect(harness.viewModel.blockIndex, 2);
      harness.viewModel.dispose();
    });

    test('offset inválido repetido degrada o trecho, voz continua', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: true);
      final token = harness.viewModel.currentTokens[2];
      harness.speech.emitBoundary(token.start, token.end);
      await harness.settle();
      expect(harness.viewModel.highlightedToken, 2);
      harness.speech.emitBoundary(0, 1);
      harness.speech.emitBoundary(0, 1);
      await harness.settle();
      expect(harness.viewModel.highlightedToken, isNull);
      expect(harness.viewModel.mode, SessionMode.speaking);
      harness.viewModel.dispose();
    });

    test('pausar congela a palavra e ouvir retoma dela', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: true);
      final tokens = harness.viewModel.currentTokens;
      harness.speech.emitBoundary(tokens[2].start, tokens[2].end);
      await harness.settle();
      await harness.viewModel.toggleVoice();
      expect(harness.viewModel.mode, SessionMode.paused);
      expect(harness.viewModel.tokenIndex, 2);
      await harness.viewModel.toggleVoice();
      expect(harness.viewModel.mode, SessionMode.speaking);
      expect(harness.speech.spoken.last.baseOffset, tokens[2].start);
      harness.viewModel.dispose();
    });

    test('evento de geração velha é ignorado', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: true);
      final oldGeneration = harness.speech.generation;
      await harness.viewModel.nextBlockAction();
      expect(harness.viewModel.blockIndex, 1);
      harness.speech.emitCompleted(generation: oldGeneration);
      await harness.settle();
      expect(harness.viewModel.blockIndex, 1);
      harness.viewModel.dispose();
    });

    test('falha no meio: caixa calma e tentar de novo retoma', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: true);
      harness.speech.emitFailed();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.voiceFailed);
      expect(harness.viewModel.highlightedToken, isNull);
      await harness.viewModel.retryVoice();
      expect(harness.viewModel.mode, SessionMode.speaking);
      harness.viewModel.dispose();
    });

    test('bloquear o aparelho durante a sondagem não inicia voz', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: true);
      harness.speech.emitFailed();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.voiceFailed);
      final spokenBefore = harness.speech.spoken.length;

      final gate = Completer<bool>();
      harness.speech.probeGate = gate;
      final retrying = harness.viewModel.retryVoice();
      await harness.settle();
      await harness.viewModel.onAppBackgrounded();

      gate.complete(true);
      await retrying;
      await harness.settle();

      expect(harness.viewModel.mode, SessionMode.voiceFailed);
      expect(harness.speech.spoken.length, spokenBefore);
      harness.viewModel.dispose();
    });

    test('motor recusa começar: falha calma, sem travar', () async {
      final harness = _Harness();
      harness.speech.startResult = false;
      await harness.viewModel.start(autoSpeak: true);
      expect(harness.viewModel.mode, SessionMode.voiceFailed);
      harness.viewModel.dispose();
    });

    test('pausa durante o setup: fala tardia é parada (F1)', () async {
      final harness = _Harness();
      final gate = Completer<bool>();
      harness.speech.speakGate = gate;
      final starting = harness.viewModel.start(autoSpeak: true);
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.speaking);
      await harness.viewModel.toggleVoice();
      expect(harness.viewModel.mode, SessionMode.paused);
      final stopsAtPause = harness.speech.stops;
      gate.complete(true);
      await starting;
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.paused);
      expect(harness.speech.stops, greaterThan(stopsAtPause));
      harness.viewModel.dispose();
    });

    test('fronteira de palavra não notifica a tela toda (F4)', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: true);
      var notifications = 0;
      harness.viewModel.addListener(() => notifications++);
      final token = harness.viewModel.currentTokens[1];
      harness.speech.emitBoundary(token.start, token.end);
      await harness.settle();
      expect(harness.viewModel.highlightedToken, 1);
      expect(notifications, 0);
      harness.viewModel.dispose();
    });

    test('trecho só de pontuação não trava a voz (F5)', () async {
      final harness = _Harness(
        text: readingTextFixture(blocks: ['... — !!!', 'Texto de verdade.']),
      );
      await harness.viewModel.start(autoSpeak: true);
      await harness.settle();
      expect(harness.viewModel.blockIndex, 1);
      expect(harness.viewModel.completedBlocks, 1);
      expect(harness.viewModel.mode, SessionMode.speaking);
      expect(harness.speech.spoken.single.text, 'Texto de verdade.');
      harness.viewModel.dispose();
    });

    test('último trecho só de pontuação conclui o texto (F5)', () async {
      final harness = _Harness(
        text: readingTextFixture(blocks: ['Texto de verdade.', '...']),
      );
      await harness.viewModel.start(autoSpeak: true);
      harness.speech.emitCompleted();
      await harness.settle();
      harness.resolveComprehension();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.finished);
      expect(harness.viewModel.completedBlocks, 2);
      harness.viewModel.dispose();
    });

    test('sair não fica preso em salvamento travado (F8)', () async {
      final harness = _Harness(
        saver: _HangingSaver(),
        exitTimeout: const Duration(milliseconds: 50),
      );
      await harness.viewModel.start(autoSpeak: false);
      await harness.viewModel.exit().timeout(const Duration(seconds: 5));
      harness.viewModel.dispose();
    });

    test('dispose para o motor (F8)', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: true);
      harness.viewModel.dispose();
      expect(harness.speech.stops, 1);
    });

    test('fim do texto pela voz e reler não apaga o terminado', () async {
      final harness = _Harness(
        text: readingTextFixture(blocks: ['Um.', 'Dois.']),
      );
      await harness.viewModel.start(autoSpeak: true);
      harness.speech.emitCompleted();
      await harness.settle();
      harness.resolveComprehension();
      await harness.settle();
      harness.speech.emitCompleted();
      await harness.settle();
      harness.resolveComprehension();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.finished);
      expect(harness.viewModel.completedBlocks, 2);
      harness.viewModel.readAgain();
      await harness.settle();
      expect(harness.viewModel.blockIndex, 0);
      expect(harness.viewModel.completedBlocks, 2);
      harness.viewModel.dispose();
    });
  });

  group('SessionViewModel sem voz', () {
    test('leitura visual completa por trecho', () async {
      final harness = _Harness(
        preferences: const ReadingPreferences(voiceEnabled: false),
      );
      await harness.viewModel.start(autoSpeak: false);
      expect(harness.viewModel.mode, SessionMode.visual);
      expect(harness.speech.spoken, isEmpty);
      await harness.viewModel.nextBlockAction();
      expect(harness.viewModel.blockIndex, 1);
      expect(harness.viewModel.completedBlocks, 1);
      harness.resolveComprehension();
      await harness.viewModel.previousBlockAction();
      expect(harness.viewModel.blockIndex, 0);
      expect(harness.viewModel.completedBlocks, 1);
      harness.viewModel.dispose();
    });

    test('extremos inertes e terminar no último trecho', () async {
      final harness = _Harness(
        text: readingTextFixture(blocks: ['Só um trecho.']),
        preferences: const ReadingPreferences(voiceEnabled: false),
      );
      await harness.viewModel.start(autoSpeak: false);
      expect(harness.viewModel.isFirstBlock, isTrue);
      expect(harness.viewModel.isLastBlock, isTrue);
      expect(harness.viewModel.showFinishButton, isTrue);
      await harness.viewModel.nextBlockAction();
      expect(harness.viewModel.blockIndex, 0);
      harness.viewModel.finishReading();
      expect(harness.viewModel.mode, SessionMode.comprehension);
      harness.resolveComprehension();
      expect(harness.viewModel.mode, SessionMode.finished);
      expect(harness.viewModel.completedBlocks, 1);
      harness.viewModel.dispose();
    });

    test('voz indisponível abre em leitura visual', () async {
      final harness = _Harness(voiceAvailable: false);
      await harness.viewModel.start(autoSpeak: true);
      expect(harness.viewModel.mode, SessionMode.visual);
      expect(harness.speech.spoken, isEmpty);
      harness.viewModel.dispose();
    });
  });

  group('SessionViewModel posição e tempo', () {
    test('retoma no trecho e na palavra salvos', () async {
      final harness = _Harness(
        text: readingTextFixture(
          blockPosition: 1,
          wordPosition: 2,
          completed: 1,
        ),
        preferences: const ReadingPreferences(voiceEnabled: false),
      );
      await harness.viewModel.start(autoSpeak: false);
      expect(harness.viewModel.blockIndex, 1);
      expect(harness.viewModel.tokenIndex, 2);
      harness.viewModel.dispose();
    });

    test('texto terminado abre para reler do trecho 1', () async {
      final harness = _Harness(
        text: readingTextFixture(completed: 3, blockPosition: 2),
        preferences: const ReadingPreferences(voiceEnabled: false),
      );
      await harness.viewModel.start(autoSpeak: false);
      expect(harness.viewModel.blockIndex, 0);
      expect(harness.viewModel.completedBlocks, 3);
      harness.viewModel.dispose();
    });

    test('sair salva trecho, palavra e marca d\'água', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: true);
      final tokens = harness.viewModel.currentTokens;
      harness.speech.emitBoundary(tokens[1].start, tokens[1].end);
      await harness.settle();
      await harness.viewModel.exit();
      expect(harness.saver.saves.last.block, 0);
      expect(harness.saver.saves.last.word, 1);
      harness.viewModel.dispose();
    });

    test('falha ao salvar tenta de novo na saída', () async {
      final harness = _Harness(
        preferences: const ReadingPreferences(voiceEnabled: false),
      );
      harness.saver.saveFailuresRemaining = 1;
      await harness.viewModel.start(autoSpeak: false);
      await harness.settle();
      expect(harness.viewModel.lastSaveFailed, isTrue);
      await harness.viewModel.exit();
      expect(harness.saver.saves, isNotEmpty);
      harness.viewModel.dispose();
    });

    test('segundo plano para a voz e não retoma sozinho', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: true);
      await harness.viewModel.onAppBackgrounded();
      expect(harness.viewModel.mode, SessionMode.paused);
      harness.viewModel.onAppResumed();
      expect(harness.viewModel.mode, SessionMode.paused);
      expect(harness.speech.spoken.length, 1);
      harness.viewModel.dispose();
    });

    test('fim do tempo para a voz e continuar concede 5 min', () async {
      var now = Duration.zero;
      final timer = SessionTimer(
        duration: const Duration(minutes: 5),
        clock: () => now,
        tickInterval: const Duration(days: 1),
      );
      final harness = _Harness(timer: timer);
      await harness.viewModel.start(autoSpeak: true);
      now += const Duration(minutes: 6);
      timer.checkNow();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.timeUp);
      expect(timer.minutesRemaining, 0);
      await harness.viewModel.continueFiveMore();
      expect(harness.viewModel.mode, SessionMode.speaking);
      expect(timer.minutesRemaining, 5);
      harness.viewModel.dispose();
    });

    Future<({SessionTimer timer, void Function() expire})>
    expiringTimer() async {
      var now = Duration.zero;
      final timer = SessionTimer(
        duration: const Duration(minutes: 5),
        clock: () => now,
        tickInterval: const Duration(days: 1),
      );
      return (
        timer: timer,
        expire: () {
          now += const Duration(minutes: 6);
          timer.checkNow();
        },
      );
    }

    test('continuar mais 5 min com voz pausada não retoma (F3)', () async {
      final setup = await expiringTimer();
      final harness = _Harness(timer: setup.timer);
      await harness.viewModel.start(autoSpeak: true);
      await harness.viewModel.toggleVoice();
      expect(harness.viewModel.mode, SessionMode.paused);
      final spokenBefore = harness.speech.spoken.length;
      setup.expire();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.timeUp);
      await harness.viewModel.continueFiveMore();
      expect(harness.viewModel.mode, SessionMode.paused);
      expect(harness.speech.spoken.length, spokenBefore);
      harness.viewModel.dispose();
    });

    test('continuar mais 5 min em falha mantém a falha (F3)', () async {
      final setup = await expiringTimer();
      final harness = _Harness(timer: setup.timer);
      await harness.viewModel.start(autoSpeak: true);
      harness.speech.emitFailed();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.voiceFailed);
      final spokenBefore = harness.speech.spoken.length;
      setup.expire();
      await harness.settle();
      await harness.viewModel.continueFiveMore();
      expect(harness.viewModel.mode, SessionMode.voiceFailed);
      expect(harness.speech.spoken.length, spokenBefore);
      harness.viewModel.dispose();
    });

    test('continuar mais 5 min sem voz segue visual (F3)', () async {
      final setup = await expiringTimer();
      final harness = _Harness(
        timer: setup.timer,
        preferences: const ReadingPreferences(voiceEnabled: false),
      );
      await harness.viewModel.start(autoSpeak: false);
      setup.expire();
      await harness.settle();
      await harness.viewModel.continueFiveMore();
      expect(harness.viewModel.mode, SessionMode.visual);
      expect(harness.speech.spoken, isEmpty);
      harness.viewModel.dispose();
    });

    test(
      'tempo esgotado durante a sondagem mantém a escolha de continuar',
      () async {
        final setup = await expiringTimer();
        final harness = _Harness(timer: setup.timer);
        await harness.viewModel.start(autoSpeak: true);
        harness.speech.emitFailed();
        await harness.settle();
        expect(harness.viewModel.mode, SessionMode.voiceFailed);
        final spokenBefore = harness.speech.spoken.length;

        final gate = Completer<bool>();
        harness.speech.probeGate = gate;
        final retrying = harness.viewModel.retryVoice();
        await harness.settle();

        setup.expire();
        await harness.settle();
        expect(harness.viewModel.mode, SessionMode.timeUp);

        gate.complete(true);
        await retrying;
        await harness.settle();

        expect(harness.viewModel.mode, SessionMode.timeUp);
        expect(setup.timer.minutesRemaining, 0);
        expect(harness.speech.spoken.length, spokenBefore);
        harness.viewModel.dispose();
      },
    );

    test(
      'relógio avança durante a parada: pergunta abre, voz retoma ao responder',
      () async {
        final setup = await expiringTimer();
        final harness = _Harness(timer: setup.timer);
        await harness.viewModel.start(autoSpeak: true);
        expect(harness.viewModel.mode, SessionMode.speaking);
        final spokenBefore = harness.speech.spoken.length;

        final gate = Completer<void>();
        harness.speech.stopGate = gate;
        final moving = harness.viewModel.nextBlockAction();
        await harness.settle();
        expect(harness.viewModel.blockIndex, 0);

        // MR-08: o toque já concluiu o trecho e congelou o timer,
        // então o avanço do relógio durante a parada não consome a
        // duração; a Compreensão abre com o tempo de antes.
        setup.expire();
        await harness.settle();
        expect(harness.viewModel.mode, SessionMode.speaking);

        gate.complete();
        await moving;
        await harness.settle();

        expect(harness.viewModel.mode, SessionMode.comprehension);
        expect(harness.viewModel.blockIndex, 1);
        harness.resolveComprehension();
        await harness.settle();
        expect(harness.viewModel.mode, SessionMode.speaking);
        expect(harness.speech.spoken.length, spokenBefore + 1);
        harness.viewModel.dispose();
      },
    );

    test(
      'segundo plano durante a parada não troca o trecho nem retoma a voz',
      () async {
        final harness = _Harness();
        await harness.viewModel.start(autoSpeak: true);
        final spokenBefore = harness.speech.spoken.length;

        final gate = Completer<void>();
        harness.speech.stopGate = gate;
        final moving = harness.viewModel.nextBlockAction();
        await harness.settle();

        await harness.viewModel.onAppBackgrounded();
        expect(harness.viewModel.mode, SessionMode.paused);

        gate.complete();
        await moving;
        await harness.settle();

        expect(harness.viewModel.mode, SessionMode.paused);
        expect(harness.viewModel.blockIndex, 0);
        expect(harness.speech.spoken.length, spokenBefore);
        harness.viewModel.dispose();
      },
    );

    test(
      'voltar durante a parada retoma o timer e não conta a espera',
      () async {
        var now = Duration.zero;
        final timer = SessionTimer(
          duration: const Duration(minutes: 10),
          clock: () => now,
          tickInterval: const Duration(days: 1),
        );
        final harness = _Harness(timer: timer);
        await harness.viewModel.start(autoSpeak: true);
        final remainingBefore = timer.remaining;

        final gate = Completer<void>();
        harness.speech.stopGate = gate;
        final backgrounding = harness.viewModel.onAppBackgrounded();
        await harness.settle();
        expect(timer.running, isFalse);

        now += const Duration(minutes: 3);
        harness.viewModel.onAppResumed();
        expect(timer.running, isTrue);
        now += const Duration(minutes: 2);

        gate.complete();
        await backgrounding;
        await harness.settle();

        expect(timer.running, isTrue);
        expect(timer.remaining, remainingBefore - const Duration(minutes: 2));
        expect(harness.viewModel.mode, SessionMode.paused);
        harness.viewModel.dispose();
      },
    );

    test('tempo esgotado durante a pausa não volta para pausado', () async {
      final setup = await expiringTimer();
      final harness = _Harness(timer: setup.timer);
      await harness.viewModel.start(autoSpeak: true);

      final gate = Completer<void>();
      harness.speech.stopGate = gate;
      final pausing = harness.viewModel.toggleVoice();
      await harness.settle();

      setup.expire();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.timeUp);

      gate.complete();
      await pausing;
      await harness.settle();

      expect(harness.viewModel.mode, SessionMode.timeUp);
      harness.viewModel.dispose();
    });

    test('texto longo abre e avança sem desenhar tudo', () async {
      final harness = _Harness(
        text: readingTextFixture(
          blocks: List.filled(2000, 'Trecho com palavras para ler.'),
          blockPosition: 1999,
          completed: 1999,
        ),
        preferences: const ReadingPreferences(voiceEnabled: false),
      );
      await harness.viewModel.start(autoSpeak: false);
      expect(harness.viewModel.blockIndex, 1999);
      expect(harness.viewModel.nextBlock, isNull);
      await harness.viewModel.previousBlockAction();
      expect(harness.viewModel.blockIndex, 1998);
      expect(harness.viewModel.completedBlocks, 1999);
      harness.viewModel.dispose();
    });
  });
  group('MR-07 registro, trechos da sessão e Pausa', () {
    ({_Harness harness, void Function(Duration) advance, SessionTimer timer})
    timed({
      int durationMinutes = 10,
      ReadingText? text,
      ReadingPreferences? preferences,
      bool voiceAvailable = true,
    }) {
      var now = Duration.zero;
      final timer = SessionTimer(
        duration: Duration(minutes: durationMinutes),
        clock: () => now,
        tickInterval: const Duration(days: 1),
      );
      final harness = _Harness(
        text: text,
        preferences:
            preferences ?? ReadingPreferences(durationMinutes: durationMinutes),
        voiceAvailable: voiceAvailable,
        timer: timer,
      );
      return (
        harness: harness,
        timer: timer,
        advance: (duration) {
          now += duration;
          timer.checkNow();
        },
      );
    }

    test('registro nasce aberto e sair grava interrompida com segundos '
        'reais, sem arredondar para cima', () async {
      final setup = timed();
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: false);
      await harness.settle();
      expect(harness.sessions.records.single.outcome, isNull);
      expect(harness.sessions.records.single.readSeconds, 0);

      setup.advance(const Duration(minutes: 4, seconds: 50));
      await harness.viewModel.exit();
      final record = harness.sessions.records.single;
      expect(record.outcome?.name, 'interrupted');
      expect(record.readSeconds, 290);
      expect(record.chosenDurationMinutes, 10);
      expect(record.extensions, 0);
      expect(record.textId, 'texto');
      expect(record.startedAt, DateTime.utc(2026, 12, 14, 10));
      harness.viewModel.dispose();
    });

    test('sessão de 20 s registra 20 segundos', () async {
      final setup = timed();
      await setup.harness.viewModel.start(autoSpeak: false);
      setup.advance(const Duration(seconds: 20));
      await setup.harness.viewModel.exit();
      expect(setup.harness.sessions.records.single.readSeconds, 20);
      setup.harness.viewModel.dispose();
    });

    test('segundo plano não conta nos segundos lidos', () async {
      final setup = timed();
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: false);
      setup.advance(const Duration(minutes: 3));
      await harness.viewModel.onAppBackgrounded();
      setup.advance(const Duration(hours: 2));
      harness.viewModel.onAppResumed();
      setup.advance(const Duration(minutes: 1));
      await harness.viewModel.exit();
      expect(harness.sessions.records.single.readSeconds, 240);
      harness.viewModel.dispose();
    });

    test('checkpoint a cada minuto, sem esperar sair', () async {
      final setup = timed(
        preferences: const ReadingPreferences(voiceEnabled: false),
      );
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: false);
      await harness.settle();
      final savesAtStart = harness.sessions.saves.length;
      setup.advance(const Duration(seconds: 61));
      await harness.settle();
      expect(harness.sessions.saves.length, greaterThan(savesAtStart));
      expect(harness.sessions.lastRecord!.readSeconds, 61);
      setup.advance(const Duration(seconds: 59));
      await harness.settle();
      expect(harness.sessions.lastRecord!.readSeconds, 120);
      harness.viewModel.dispose();
    });

    test('checkpoint não depende da mudança do minuto exibido após '
        'segundo plano e retomada em tempo fracionário', () async {
      final setup = timed(
        durationMinutes: 5,
        preferences: const ReadingPreferences(
          durationMinutes: 5,
          voiceEnabled: false,
        ),
      );
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: false);
      setup.advance(const Duration(seconds: 59, milliseconds: 500));
      await harness.viewModel.onAppBackgrounded();
      await harness.settle();
      expect(harness.sessions.lastRecord!.readSeconds, 59);

      harness.viewModel.onAppResumed();
      for (var tick = 0; tick < 11; tick++) {
        setup.advance(const Duration(seconds: 5));
        await harness.settle();
      }

      expect(harness.viewModel.sessionReadSeconds, 114);
      expect(harness.sessions.lastRecord!.readSeconds, 114);
      expect(
        harness.viewModel.sessionReadSeconds -
            harness.sessions.lastRecord!.readSeconds,
        lessThan(60),
      );
      harness.viewModel.dispose();
    });

    test(
      'fim do tempo grava desfecho tempo no evento, antes do toque',
      () async {
        final setup = timed(durationMinutes: 5);
        final harness = setup.harness;
        await harness.viewModel.start(autoSpeak: true);
        setup.advance(const Duration(minutes: 5));
        await harness.settle();
        expect(harness.viewModel.mode, SessionMode.timeUp);
        final record = harness.sessions.records.single;
        expect(record.outcome?.name, 'time');
        expect(record.readSeconds, 300);
        harness.viewModel.dispose();
      },
    );

    test('sair na caixa de fim do tempo mantém desfecho tempo', () async {
      final setup = timed(durationMinutes: 5);
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: false);
      setup.advance(const Duration(minutes: 6));
      await harness.settle();
      await harness.viewModel.exit();
      expect(harness.sessions.records.single.outcome?.name, 'time');
      expect(harness.sessions.records.single.readSeconds, 300);
      harness.viewModel.dispose();
    });

    test('sair após a duração, antes do tick, grava desfecho tempo '
        '(F-MR07-QA2)', () async {
      var now = Duration.zero;
      final timer = SessionTimer(
        duration: const Duration(minutes: 10),
        clock: () => now,
        tickInterval: const Duration(days: 1),
      );
      final harness = _Harness(timer: timer);
      await harness.viewModel.start(autoSpeak: false);
      now += const Duration(minutes: 10, seconds: 3);
      expect(harness.viewModel.mode, isNot(SessionMode.timeUp));
      await harness.viewModel.exit();
      final record = harness.sessions.records.single;
      expect(record.outcome?.name, 'time');
      expect(record.readSeconds, 600);
      harness.viewModel.dispose();
    });

    test('continuar mais 5 min soma no mesmo registro, extensões '
        'contadas, duração escolhida preservada', () async {
      final setup = timed(durationMinutes: 10);
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: false);
      await harness.viewModel.nextBlockAction();
      harness.resolveComprehension();
      setup.advance(const Duration(minutes: 10));
      await harness.settle();
      await harness.viewModel.continueFiveMore();
      expect(harness.viewModel.completedInSession, 1);
      setup.advance(const Duration(minutes: 5));
      await harness.settle();
      await harness.viewModel.continueFiveMore();
      setup.advance(const Duration(minutes: 2));
      await harness.viewModel.exit();

      final record = harness.sessions.records.single;
      expect(record.extensions, 2);
      expect(record.chosenDurationMinutes, 10);
      expect(record.readSeconds, 17 * 60);
      expect(record.outcome?.name, 'interrupted');
      harness.viewModel.dispose();
    });

    test('fim do texto grava desfecho texto e ler de novo abre '
        'registro novo com contadores zerados', () async {
      final setup = timed(
        text: readingTextFixture(blocks: ['Um.', 'Dois.']),
        preferences: const ReadingPreferences(voiceEnabled: false),
      );
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: false);
      await harness.viewModel.nextBlockAction();
      harness.resolveComprehension();
      setup.advance(const Duration(minutes: 2));
      harness.viewModel.finishReading();
      await harness.settle();
      harness.resolveComprehension();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.finished);
      expect(harness.viewModel.completedInSession, 2);
      var records = harness.sessions.records;
      expect(records.single.outcome?.name, 'text');
      expect(records.single.readSeconds, 120);

      harness.viewModel.readAgain();
      await harness.settle();
      expect(harness.viewModel.completedInSession, 0);
      expect(harness.viewModel.sessionReadSeconds, 0);
      setup.advance(const Duration(seconds: 30));
      await harness.viewModel.exit();
      records = harness.sessions.records;
      expect(records, hasLength(2));
      expect(records.map((record) => record.id).toSet(), hasLength(2));
      final second = records.firstWhere(
        (record) => record.outcome?.name == 'interrupted',
      );
      expect(second.readSeconds, 30);
      harness.viewModel.dispose();
    });

    test('ler de novo com gravação em curso não descarta o fechamento '
        'da sessão anterior (F-MR07-R1)', () async {
      final setup = timed(
        text: readingTextFixture(blocks: ['Um.', 'Dois.']),
        preferences: const ReadingPreferences(voiceEnabled: false),
      );
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: false);
      setup.advance(const Duration(minutes: 2));
      await harness.settle();

      final gate = Completer<void>();
      harness.sessions.saveGate = gate;
      await harness.viewModel.nextBlockAction();
      harness.resolveComprehension();
      harness.viewModel.finishReading();
      harness.resolveComprehension();
      expect(harness.viewModel.mode, SessionMode.finished);
      harness.viewModel.readAgain();
      gate.complete();
      await harness.settle();
      await harness.settle();

      final records = harness.sessions.records;
      expect(records, hasLength(2));
      final first = records.firstWhere((record) => record.id == 'sessao-1');
      expect(first.outcome?.name, 'text');
      expect(first.readSeconds, 120);
      final second = records.firstWhere((record) => record.id == 'sessao-2');
      expect(second.outcome, isNull);
      harness.viewModel.dispose();
    });

    test('falha ao gravar o desfecho texto é tentada de novo mesmo '
        'depois de ler de novo (F-MR07-R1)', () async {
      final setup = timed(
        text: readingTextFixture(blocks: ['Um.', 'Dois.']),
        preferences: const ReadingPreferences(voiceEnabled: false),
      );
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: false);
      await harness.viewModel.nextBlockAction();
      harness.resolveComprehension();
      setup.advance(const Duration(minutes: 2));
      await harness.settle();

      harness.viewModel.finishReading();
      await harness.settle();
      harness.sessions.failuresRemaining = 1;
      harness.resolveComprehension();
      await harness.settle();
      harness.viewModel.readAgain();
      await harness.settle();
      await harness.viewModel.exit();

      final records = harness.sessions.records;
      expect(records, hasLength(2));
      final first = records.firstWhere((record) => record.id == 'sessao-1');
      expect(first.outcome?.name, 'text');
      expect(first.readSeconds, 120);
      final second = records.firstWhere((record) => record.id == 'sessao-2');
      expect(second.outcome?.name, 'interrupted');
      harness.viewModel.dispose();
    });

    test(
      'trechos distintos: vai-e-volta não infla, parcial não conta',
      () async {
        final setup = timed(
          preferences: const ReadingPreferences(voiceEnabled: false),
        );
        final harness = setup.harness;
        await harness.viewModel.start(autoSpeak: false);
        await harness.viewModel.nextBlockAction();
        harness.resolveComprehension();
        await harness.viewModel.previousBlockAction();
        await harness.viewModel.nextBlockAction();
        expect(harness.viewModel.completedInSession, 1);
        setup.advance(const Duration(minutes: 10));
        await harness.settle();
        final opening = await harness.viewModel.finishByTime();
        expect(opening!.completedInSession, 1);
        expect(opening.progress.completed, 1);
        harness.viewModel.dispose();
      },
    );

    test('trecho só de pontuação pulado pela voz não conta; avanço '
        'manual a partir dele conta', () async {
      final automatic = _Harness(
        text: readingTextFixture(blocks: ['... — !!!', 'Texto real aqui.']),
      );
      await automatic.viewModel.start(autoSpeak: true);
      await automatic.settle();
      expect(automatic.viewModel.blockIndex, 1);
      expect(automatic.viewModel.completedInSession, 0);
      automatic.viewModel.dispose();

      final manual = _Harness(
        text: readingTextFixture(blocks: ['... — !!!', 'Texto real aqui.']),
        preferences: const ReadingPreferences(voiceEnabled: false),
      );
      await manual.viewModel.start(autoSpeak: false);
      await manual.viewModel.nextBlockAction();
      expect(manual.viewModel.completedInSession, 1);
      manual.viewModel.dispose();
    });

    test('finishByTime só no fim do tempo e é idempotente', () async {
      final setup = timed(durationMinutes: 5);
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: false);
      expect(await harness.viewModel.finishByTime(), isNull);
      setup.advance(const Duration(minutes: 5));
      await harness.settle();
      final opening = await harness.viewModel.finishByTime();
      expect(opening, isNotNull);
      expect(await harness.viewModel.finishByTime(), isNull);
      await harness.viewModel.exit();
      expect(harness.sessions.records.single.outcome?.name, 'time');
      harness.viewModel.dispose();
    });

    test(
      'voltar a ler: sessão nova, mesma posição e duração escolhida',
      () async {
        for (final duration in [5, 10, 15]) {
          final setup = timed(
            durationMinutes: duration,
            preferences: ReadingPreferences(
              durationMinutes: duration,
              voiceEnabled: false,
            ),
          );
          final harness = setup.harness;
          await harness.viewModel.start(autoSpeak: false);
          await harness.viewModel.nextBlockAction();
          harness.resolveComprehension();
          setup.advance(Duration(minutes: duration));
          await harness.settle();
          final opening = await harness.viewModel.finishByTime();
          expect(opening, isNotNull);
          expect(opening!.nextSession.preferences.durationMinutes, duration);
          expect(opening.nextSession.text.blockPosition, 1);
          expect(opening.nextSession.autoSpeak, isFalse);

          final next = SessionViewModel(
            opening: opening.nextSession,
            positionSaver: harness.saver,
            sessionRepository: harness.sessions,
            comprehensionRepository: harness.answers,
            speechEngine: harness.speech,
            sessionIdFactory: () => 'sessao-nova-$duration',
            now: () => DateTime.utc(2026, 12, 14, 11),
          );
          await next.start(autoSpeak: opening.nextSession.autoSpeak);
          expect(next.blockIndex, 1);
          expect(next.timer.minutesRemaining, duration);
          expect(next.completedInSession, 0);
          expect(next.sessionReadSeconds, 0);
          await harness.settle();
          expect(harness.sessions.records, hasLength(2));
          next.dispose();
          harness.viewModel.dispose();
        }
      },
    );

    test(
      'voltar a ler com voz tocando retoma; em falha abre em falha',
      () async {
        final speaking = timed(durationMinutes: 5);
        await speaking.harness.viewModel.start(autoSpeak: true);
        speaking.advance(const Duration(minutes: 5));
        await speaking.harness.settle();
        final speakingOpening = await speaking.harness.viewModel.finishByTime();
        expect(speakingOpening!.nextSession.autoSpeak, isTrue);
        expect(speakingOpening.nextSession.initialVoiceFailed, isFalse);
        speaking.harness.viewModel.dispose();

        final failed = timed(durationMinutes: 5);
        await failed.harness.viewModel.start(autoSpeak: true);
        failed.harness.speech.emitFailed();
        await failed.harness.settle();
        expect(failed.harness.viewModel.mode, SessionMode.voiceFailed);
        failed.advance(const Duration(minutes: 5));
        await failed.harness.settle();
        final failedOpening = await failed.harness.viewModel.finishByTime();
        expect(failedOpening!.nextSession.autoSpeak, isFalse);
        expect(failedOpening.nextSession.initialVoiceFailed, isTrue);

        final next = SessionViewModel(
          opening: failedOpening.nextSession,
          positionSaver: failed.harness.saver,
          sessionRepository: failed.harness.sessions,
          comprehensionRepository: failed.harness.answers,
          speechEngine: failed.harness.speech,
        );
        await next.start(autoSpeak: failedOpening.nextSession.autoSpeak);
        expect(next.mode, SessionMode.voiceFailed);
        next.dispose();
        failed.harness.viewModel.dispose();
      },
    );

    test(
      'releitura: voltar a ler preserva a posição do texto terminado',
      () async {
        final setup = timed(
          durationMinutes: 5,
          text: readingTextFixture(completed: 3, blockPosition: 2),
          preferences: const ReadingPreferences(
            durationMinutes: 5,
            voiceEnabled: false,
          ),
        );
        final harness = setup.harness;
        await harness.viewModel.start(autoSpeak: false);
        expect(harness.viewModel.blockIndex, 0);
        await harness.viewModel.nextBlockAction();
        harness.resolveComprehension();
        setup.advance(const Duration(minutes: 5));
        await harness.settle();
        final opening = await harness.viewModel.finishByTime();
        expect(opening!.progress.isFinished, isTrue);
        expect(opening.completedInSession, 1);

        final next = SessionViewModel(
          opening: opening.nextSession,
          positionSaver: harness.saver,
          sessionRepository: harness.sessions,
          comprehensionRepository: harness.answers,
          speechEngine: harness.speech,
        );
        await next.start(autoSpeak: false);
        expect(next.blockIndex, 1);
        expect(next.completedBlocks, 3);
        next.dispose();
        harness.viewModel.dispose();
      },
    );

    test(
      'falha ao registrar não bloqueia ler nem sair, e tenta de novo',
      () async {
        final sessions = FakeSessionRepository(failuresRemaining: 100);
        final harness = _Harness(sessions: sessions);
        await harness.viewModel.start(autoSpeak: false);
        await harness.settle();
        await harness.viewModel.nextBlockAction();
        await harness.viewModel.exit().timeout(const Duration(seconds: 5));
        expect(sessions.records, isEmpty);

        sessions.failuresRemaining = 0;
        harness.viewModel.dispose();
        await harness.settle();
        expect(sessions.records.single.outcome?.name, 'interrupted');
      },
    );

    test('dispose sem sair fecha como interrompida, sem duplicar', () async {
      final setup = timed();
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: false);
      setup.advance(const Duration(minutes: 1));
      harness.viewModel.dispose();
      await harness.settle();
      final record = harness.sessions.records.single;
      expect(record.outcome?.name, 'interrupted');
      expect(record.readSeconds, 60);
    });
  });

  group('MR-08 Compreensão leve na sessão', () {
    ({_Harness harness, void Function(Duration) advance, SessionTimer timer})
    timed({
      int durationMinutes = 10,
      ReadingText? text,
      ReadingPreferences? preferences,
      FakeComprehensionRepository? answers,
    }) {
      var now = Duration.zero;
      final timer = SessionTimer(
        duration: Duration(minutes: durationMinutes),
        clock: () => now,
        tickInterval: const Duration(days: 1),
      );
      final harness = _Harness(
        text: text,
        preferences:
            preferences ??
            ReadingPreferences(
              durationMinutes: durationMinutes,
              voiceEnabled: false,
            ),
        timer: timer,
        answers: answers,
      );
      return (
        harness: harness,
        timer: timer,
        advance: (duration) {
          now += duration;
        },
      );
    }

    test('abre ao concluir falando, com foco ligado e desligado', () async {
      for (final focusMode in [false, true]) {
        final harness = _Harness(
          preferences: ReadingPreferences(focusMode: focusMode),
        );
        await harness.viewModel.start(autoSpeak: true);
        harness.speech.emitCompleted();
        await harness.settle();

        expect(harness.viewModel.mode, SessionMode.comprehension);
        expect(harness.viewModel.blockIndex, 1);
        expect(harness.viewModel.pendingPresentation?.blockOrder, 0);
        expect(harness.speech.spoken, hasLength(1));
        expect(
          harness.speech.spoken.single.text,
          isNot(contains('O que você achou')),
        );
        expect(
          harness.answers.records.single.answer,
          ComprehensionAnswer.unanswered,
        );

        expect(
          harness.viewModel.resolveComprehension(
            ComprehensionAnswer.understood,
          ),
          ComprehensionResolution.nextBlockSpeaking,
        );
        await harness.settle();
        expect(harness.viewModel.mode, SessionMode.speaking);
        expect(harness.speech.spoken, hasLength(2));
        expect(
          harness.answers.records.single.answer,
          ComprehensionAnswer.understood,
        );
        harness.viewModel.dispose();
      }
    });

    test('volta pausada, visual e em falha exatamente como estava', () async {
      final paused = _Harness();
      await paused.viewModel.start(autoSpeak: false);
      await paused.viewModel.nextBlockAction();
      expect(paused.viewModel.mode, SessionMode.comprehension);
      expect(
        paused.viewModel.resolveComprehension(ComprehensionAnswer.skipped),
        ComprehensionResolution.nextBlockSilent,
      );
      expect(paused.viewModel.mode, SessionMode.paused);
      expect(paused.speech.spoken, isEmpty);
      paused.viewModel.dispose();

      final visual = _Harness(
        preferences: const ReadingPreferences(voiceEnabled: false),
      );
      await visual.viewModel.start(autoSpeak: false);
      await visual.viewModel.nextBlockAction();
      expect(visual.viewModel.mode, SessionMode.comprehension);
      visual.viewModel.resolveComprehension(ComprehensionAnswer.notUnderstood);
      expect(visual.viewModel.mode, SessionMode.visual);
      expect(visual.speech.spoken, isEmpty);
      visual.viewModel.dispose();

      final failed = _Harness();
      await failed.viewModel.start(autoSpeak: true);
      failed.speech.emitFailed();
      await failed.settle();
      await failed.viewModel.nextBlockAction();
      expect(failed.viewModel.mode, SessionMode.comprehension);
      failed.viewModel.resolveComprehension(
        ComprehensionAnswer.partlyUnderstood,
      );
      await failed.settle();
      expect(failed.viewModel.mode, SessionMode.voiceFailed);
      expect(failed.speech.spoken, hasLength(1));
      failed.viewModel.dispose();
    });

    test('anterior e Play/Pausa nunca abrem a Compreensão', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: false);
      await harness.viewModel.nextBlockAction();
      harness.resolveComprehension();
      await harness.settle();

      await harness.viewModel.previousBlockAction();
      expect(harness.viewModel.blockIndex, 0);
      expect(harness.viewModel.mode, SessionMode.paused);
      expect(harness.viewModel.pendingPresentation, isNull);

      await harness.viewModel.toggleVoice();
      expect(harness.viewModel.mode, SessionMode.speaking);
      expect(harness.viewModel.pendingPresentation, isNull);
      await harness.viewModel.toggleVoice();
      expect(harness.viewModel.mode, SessionMode.paused);

      await harness.viewModel.nextBlockAction();
      expect(harness.viewModel.blockIndex, 1);
      expect(harness.viewModel.mode, SessionMode.paused);
      expect(harness.answers.records, hasLength(1));
      harness.viewModel.dispose();
    });

    test(
      'uma apresentação por trecho por sessão; ler de novo reapresenta',
      () async {
        final harness = _Harness(
          preferences: const ReadingPreferences(voiceEnabled: false),
        );
        await harness.viewModel.start(autoSpeak: false);

        await harness.viewModel.nextBlockAction();
        harness.viewModel.resolveComprehension(ComprehensionAnswer.skipped);
        await harness.viewModel.previousBlockAction();
        await harness.viewModel.nextBlockAction();
        expect(harness.viewModel.mode, SessionMode.visual);
        expect(harness.answers.records, hasLength(1));

        await harness.viewModel.nextBlockAction();
        expect(harness.viewModel.pendingPresentation?.blockOrder, 1);
        harness.resolveComprehension();
        await harness.viewModel.previousBlockAction();
        await harness.viewModel.nextBlockAction();
        expect(harness.viewModel.mode, SessionMode.visual);
        expect(harness.answers.records, hasLength(2));

        harness.viewModel.finishReading();
        expect(harness.viewModel.pendingPresentation?.blockOrder, 2);
        expect(
          harness.viewModel.resolveComprehension(
            ComprehensionAnswer.understood,
          ),
          ComprehensionResolution.finished,
        );
        await harness.settle();
        expect(harness.answers.records, hasLength(3));

        harness.viewModel.readAgain();
        await harness.settle();
        expect(harness.viewModel.blockIndex, 0);
        await harness.viewModel.nextBlockAction();
        expect(harness.viewModel.mode, SessionMode.comprehension);
        await harness.settle();
        expect(harness.answers.records, hasLength(4));
        expect(
          harness.answers.records.map((record) => record.sessionId).toSet(),
          hasLength(2),
        );
        harness.viewModel.dispose();
      },
    );

    test('toques duplos em próximo e na resposta são idempotentes', () async {
      final harness = _Harness();
      await harness.viewModel.start(autoSpeak: true);

      await Future.wait([
        harness.viewModel.nextBlockAction(),
        harness.viewModel.nextBlockAction(),
      ]);
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.comprehension);
      expect(harness.viewModel.blockIndex, 1);
      expect(harness.answers.records, hasLength(1));
      expect(harness.speech.spoken, hasLength(1));

      expect(
        harness.viewModel.resolveComprehension(ComprehensionAnswer.understood),
        ComprehensionResolution.nextBlockSpeaking,
      );
      expect(
        harness.viewModel.resolveComprehension(ComprehensionAnswer.skipped),
        ComprehensionResolution.ignored,
      );
      await harness.settle();
      expect(harness.viewModel.blockIndex, 1);
      expect(harness.speech.spoken, hasLength(2));
      expect(
        harness.answers.records.single.answer,
        ComprehensionAnswer.understood,
      );
      harness.viewModel.dispose();
    });

    test('pular e Não entendi não mudam posição, marca nem contagem', () async {
      for (final answer in [
        ComprehensionAnswer.skipped,
        ComprehensionAnswer.notUnderstood,
      ]) {
        final harness = _Harness(
          preferences: const ReadingPreferences(voiceEnabled: false),
        );
        await harness.viewModel.start(autoSpeak: false);
        await harness.viewModel.nextBlockAction();
        harness.viewModel.resolveComprehension(answer);
        await harness.settle();
        expect(harness.viewModel.blockIndex, 1);
        expect(harness.viewModel.completedBlocks, 1);
        expect(harness.viewModel.completedInSession, 1);
        expect(harness.answers.records.single.answer, answer);
        harness.viewModel.dispose();
      }
    });

    test('timer fica congelado durante a decisão', () async {
      final setup = timed();
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: false);
      setup.advance(const Duration(minutes: 7));
      setup.timer.checkNow();
      await harness.viewModel.nextBlockAction();

      expect(harness.viewModel.mode, SessionMode.comprehension);
      expect(setup.timer.remaining, const Duration(minutes: 3));
      expect(setup.timer.minutesRemaining, 3);
      expect(harness.viewModel.sessionReadSeconds, 420);

      setup.advance(const Duration(hours: 2));
      setup.timer.checkNow();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.comprehension);
      expect(setup.timer.remaining, const Duration(minutes: 3));
      expect(harness.viewModel.sessionReadSeconds, 420);

      harness.resolveComprehension();
      expect(setup.timer.remaining, const Duration(minutes: 3));
      setup.advance(const Duration(minutes: 1));
      setup.timer.checkNow();
      expect(setup.timer.remaining, const Duration(minutes: 2));
      expect(harness.viewModel.sessionReadSeconds, 480);
      harness.viewModel.dispose();
    });

    test('concluir com o tempo já esgotado mostra o fim do tempo ao '
        'responder, sem falar nem ir direto à Pausa', () async {
      final setup = timed(
        durationMinutes: 5,
        preferences: const ReadingPreferences(durationMinutes: 5),
      );
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: true);
      setup.advance(const Duration(minutes: 5));

      await harness.viewModel.nextBlockAction();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.comprehension);
      expect(setup.timer.remaining, Duration.zero);
      expect(harness.speech.spoken, hasLength(1));

      expect(
        harness.viewModel.resolveComprehension(ComprehensionAnswer.understood),
        ComprehensionResolution.timeUp,
      );
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.timeUp);
      expect(harness.speech.spoken, hasLength(1));

      await harness.viewModel.continueFiveMore();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.speaking);
      expect(setup.timer.minutesRemaining, 5);
      expect(harness.speech.spoken, hasLength(2));

      harness.speech.emitCompleted();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.comprehension);
      expect(harness.viewModel.pendingPresentation?.blockOrder, 1);
      harness.viewModel.dispose();
    });

    test('tempo acabar antes mostra a caixa sem pergunta; concluir '
        'depois de continuar apresenta', () async {
      final setup = timed(
        durationMinutes: 5,
        preferences: const ReadingPreferences(durationMinutes: 5),
      );
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: true);
      setup.advance(const Duration(minutes: 6));
      setup.timer.checkNow();
      await harness.settle();

      expect(harness.viewModel.mode, SessionMode.timeUp);
      expect(harness.viewModel.pendingPresentation, isNull);
      expect(harness.answers.records, isEmpty);

      await harness.viewModel.continueFiveMore();
      harness.speech.emitCompleted();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.comprehension);
      expect(harness.answers.records, hasLength(1));
      harness.viewModel.dispose();
    });

    test(
      'fim do tempo e Pausa intactos; voltar a ler não reabre pergunta',
      () async {
        final setup = timed(durationMinutes: 5);
        final harness = setup.harness;
        await harness.viewModel.start(autoSpeak: false);
        await harness.viewModel.nextBlockAction();
        harness.viewModel.resolveComprehension(ComprehensionAnswer.skipped);
        setup.advance(const Duration(minutes: 5));
        setup.timer.checkNow();
        await harness.settle();
        expect(harness.viewModel.mode, SessionMode.timeUp);

        final opening = await harness.viewModel.finishByTime();
        expect(opening, isNotNull);
        expect(opening!.completedInSession, 1);
        expect(opening.progress.completed, 1);

        final next = SessionViewModel(
          opening: opening.nextSession,
          positionSaver: harness.saver,
          sessionRepository: harness.sessions,
          comprehensionRepository: harness.answers,
          speechEngine: harness.speech,
        );
        await next.start(autoSpeak: false);
        expect(next.blockIndex, 1);
        expect(next.mode, SessionMode.visual);
        expect(next.pendingPresentation, isNull);
        expect(harness.answers.records, hasLength(1));
        next.dispose();
        harness.viewModel.dispose();
      },
    );

    test(
      'último trecho por voz e por Terminar pergunta antes do fim',
      () async {
        final byVoice = _Harness(
          text: readingTextFixture(blockPosition: 2, completed: 2),
        );
        await byVoice.viewModel.start(autoSpeak: true);
        byVoice.speech.emitCompleted();
        await byVoice.settle();
        expect(byVoice.viewModel.mode, SessionMode.comprehension);
        expect(byVoice.viewModel.pendingPresentation?.blockOrder, 2);
        expect(
          byVoice.viewModel.resolveComprehension(
            ComprehensionAnswer.understood,
          ),
          ComprehensionResolution.finished,
        );
        await byVoice.settle();
        expect(byVoice.viewModel.mode, SessionMode.finished);
        expect(byVoice.sessions.records.single.outcome?.name, 'text');
        byVoice.viewModel.dispose();

        final byButton = _Harness(
          text: readingTextFixture(blockPosition: 2, completed: 2),
          preferences: const ReadingPreferences(voiceEnabled: false),
        );
        await byButton.viewModel.start(autoSpeak: false);
        byButton.viewModel.finishReading();
        expect(byButton.viewModel.mode, SessionMode.comprehension);
        byButton.viewModel.resolveComprehension(ComprehensionAnswer.skipped);
        await byButton.settle();
        expect(byButton.viewModel.mode, SessionMode.finished);
        expect(
          byButton.answers.records.single.answer,
          ComprehensionAnswer.skipped,
        );
        byButton.viewModel.dispose();
      },
    );

    test(
      'último trecho só de pontuação termina sem pergunta nem registro',
      () async {
        final harness = _Harness(
          text: readingTextFixture(
            blocks: ['Texto de verdade aqui.', '... — !!!'],
          ),
          preferences: const ReadingPreferences(voiceEnabled: false),
        );
        await harness.viewModel.start(autoSpeak: false);
        await harness.viewModel.nextBlockAction();
        harness.resolveComprehension();
        expect(harness.viewModel.blockIndex, 1);

        harness.viewModel.finishReading();
        await harness.settle();
        expect(harness.viewModel.mode, SessionMode.finished);
        expect(harness.viewModel.pendingPresentation, isNull);
        expect(harness.answers.records, hasLength(1));
        expect(harness.answers.records.single.blockOrder, 0);
        harness.viewModel.dispose();
      },
    );

    test(
      'sair durante a pergunta deixa sem resposta e posição seguinte',
      () async {
        final harness = _Harness(
          preferences: const ReadingPreferences(voiceEnabled: false),
        );
        await harness.viewModel.start(autoSpeak: false);
        await harness.viewModel.nextBlockAction();
        await harness.viewModel.exit();
        await harness.settle();

        expect(
          harness.answers.records.single.answer,
          ComprehensionAnswer.unanswered,
        );
        expect(harness.saver.saves.last.block, 1);
        expect(harness.saver.saves.last.completed, 1);
        expect(harness.sessions.records.single.outcome?.name, 'interrupted');
        harness.viewModel.dispose();
      },
    );

    test(
      'sair na pergunta do último trecho mantém o texto terminado',
      () async {
        final harness = _Harness(
          text: readingTextFixture(blockPosition: 2, completed: 2),
          preferences: const ReadingPreferences(voiceEnabled: false),
        );
        await harness.viewModel.start(autoSpeak: false);
        harness.viewModel.finishReading();
        expect(harness.viewModel.mode, SessionMode.comprehension);
        await harness.viewModel.exit();
        await harness.settle();

        expect(
          harness.answers.records.single.answer,
          ComprehensionAnswer.unanswered,
        );
        expect(harness.viewModel.completedBlocks, 3);
        expect(harness.sessions.records.single.outcome?.name, 'text');
        harness.viewModel.dispose();
      },
    );

    test(
      'segundo plano persiste sem resposta e voltar mantém a pergunta',
      () async {
        final setup = timed();
        final harness = setup.harness;
        await harness.viewModel.start(autoSpeak: false);
        setup.advance(const Duration(minutes: 1));
        await harness.viewModel.nextBlockAction();
        await harness.viewModel.onAppBackgrounded();
        await harness.settle();
        expect(
          harness.answers.records.single.answer,
          ComprehensionAnswer.unanswered,
        );

        setup.advance(const Duration(hours: 2));
        harness.viewModel.onAppResumed();
        await harness.settle();
        expect(harness.viewModel.mode, SessionMode.comprehension);
        expect(setup.timer.remaining, const Duration(minutes: 9));
        expect(harness.viewModel.sessionReadSeconds, 60);

        harness.resolveComprehension();
        expect(harness.viewModel.mode, SessionMode.visual);
        harness.viewModel.dispose();
      },
    );

    test('falha ao registrar não bloqueia responder, avançar nem sair e '
        'é retentada', () async {
      final answers = FakeComprehensionRepository(failuresRemaining: 3);
      final harness = _Harness(
        preferences: const ReadingPreferences(voiceEnabled: false),
        answers: answers,
      );
      await harness.viewModel.start(autoSpeak: false);
      await harness.viewModel.nextBlockAction();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.comprehension);
      expect(answers.records, isEmpty);

      harness.viewModel.resolveComprehension(ComprehensionAnswer.notUnderstood);
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.visual);
      expect(harness.viewModel.blockIndex, 1);
      expect(answers.records, isEmpty);

      await harness.viewModel.nextBlockAction();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.comprehension);
      expect(harness.viewModel.pendingPresentation?.blockOrder, 1);
      expect(answers.records, hasLength(2));

      await harness.viewModel.exit();
      await harness.settle();
      expect(answers.records, hasLength(2));
      expect(
        answers.recordFor('sessao-1', 0)?.answer,
        ComprehensionAnswer.notUnderstood,
      );
      expect(
        answers.recordFor('sessao-1', 1)?.answer,
        ComprehensionAnswer.unanswered,
      );
      harness.viewModel.dispose();
    });

    test(
      'sair aguarda resposta em curso e preserva a resolução mais recente',
      () async {
        final harness = _Harness(
          preferences: const ReadingPreferences(voiceEnabled: false),
        );
        final viewModel = harness.viewModel;
        addTearDown(viewModel.dispose);
        await viewModel.start(autoSpeak: false);

        final gate = Completer<void>();
        harness.answers.saveGate = gate;
        await viewModel.nextBlockAction();
        expect(viewModel.mode, SessionMode.comprehension);
        expect(harness.answers.saveGate, isNull);

        harness.resolveComprehension();
        var exited = false;
        final exit = viewModel.exit().then((_) => exited = true);
        try {
          await harness.settle();
          expect(exited, isFalse);
          expect(harness.sessions.lastRecord?.outcome?.name, 'interrupted');
        } finally {
          gate.complete();
          await exit;
        }

        expect(harness.answers.saves.map((record) => record.answer), [
          ComprehensionAnswer.unanswered,
          ComprehensionAnswer.understood,
        ]);
        expect(
          harness.answers.recordFor('sessao-1', 0)?.answer,
          ComprehensionAnswer.understood,
        );
        expect(harness.saver.saves.last.completed, 1);
      },
    );

    // F1 (revisão Theo MR-08): a troca manual congela o timer para
    // a apresentação; se um toque na sessão aborta a troca durante
    // a parada do motor, a contagem tem de voltar a correr — sem
    // apresentação, sem registro e sem trocar o trecho.
    test('próximo falando e pausar durante a parada: aborta a troca '
        'e o timer volta a correr', () async {
      final setup = timed(
        preferences: const ReadingPreferences(durationMinutes: 10),
      );
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: true);
      expect(setup.timer.running, isTrue);

      final gate = Completer<void>();
      harness.speech.stopGate = gate;
      final moving = harness.viewModel.nextBlockAction();
      await harness.settle();
      expect(setup.timer.running, isFalse);

      await harness.viewModel.toggleVoice();
      expect(harness.viewModel.mode, SessionMode.paused);

      gate.complete();
      await moving;
      await harness.settle();

      expect(harness.viewModel.mode, SessionMode.paused);
      expect(setup.timer.running, isTrue);
      expect(harness.viewModel.blockIndex, 0);
      expect(harness.viewModel.pendingPresentation, isNull);
      expect(harness.answers.records, isEmpty);
      harness.viewModel.dispose();
    });

    test('próximo pausado e ouvir durante a parada: aborta a troca, '
        'fala e o timer corre', () async {
      final setup = timed(
        preferences: const ReadingPreferences(durationMinutes: 10),
      );
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: false);
      expect(harness.viewModel.mode, SessionMode.paused);

      final gate = Completer<void>();
      harness.speech.stopGate = gate;
      final moving = harness.viewModel.nextBlockAction();
      await harness.settle();
      expect(setup.timer.running, isFalse);

      await harness.viewModel.toggleVoice();
      expect(harness.viewModel.mode, SessionMode.speaking);

      gate.complete();
      await moving;
      await harness.settle();

      expect(harness.viewModel.mode, SessionMode.speaking);
      expect(setup.timer.running, isTrue);
      expect(harness.viewModel.blockIndex, 0);
      expect(harness.viewModel.pendingPresentation, isNull);
      expect(harness.answers.records, isEmpty);
      expect(harness.speech.spoken, hasLength(1));
      harness.viewModel.dispose();
    });

    test('próximo em falha de voz e tentar de novo durante a parada: '
        'aborta a troca e o timer corre', () async {
      final setup = timed(
        preferences: const ReadingPreferences(durationMinutes: 10),
      );
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: true);
      harness.speech.emitFailed();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.voiceFailed);

      final gate = Completer<void>();
      harness.speech.stopGate = gate;
      final moving = harness.viewModel.nextBlockAction();
      await harness.settle();
      expect(setup.timer.running, isFalse);

      await harness.viewModel.retryVoice();
      expect(harness.viewModel.mode, SessionMode.speaking);

      gate.complete();
      await moving;
      await harness.settle();

      expect(harness.viewModel.mode, SessionMode.speaking);
      expect(setup.timer.running, isTrue);
      expect(harness.viewModel.blockIndex, 0);
      expect(harness.viewModel.pendingPresentation, isNull);
      expect(harness.answers.records, isEmpty);
      harness.viewModel.dispose();
    });

    test('segundo plano durante a parada: aborta sem religar o '
        'timer até voltar ao app', () async {
      final setup = timed(
        preferences: const ReadingPreferences(durationMinutes: 10),
      );
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: true);
      final spokenBefore = harness.speech.spoken.length;

      final gate = Completer<void>();
      harness.speech.stopGate = gate;
      final moving = harness.viewModel.nextBlockAction();
      await harness.settle();
      expect(setup.timer.running, isFalse);

      await harness.viewModel.onAppBackgrounded();
      gate.complete();
      await moving;
      await harness.settle();

      expect(harness.viewModel.mode, SessionMode.paused);
      expect(setup.timer.running, isFalse);
      expect(harness.viewModel.blockIndex, 0);
      expect(harness.viewModel.pendingPresentation, isNull);
      expect(harness.answers.records, isEmpty);

      harness.viewModel.onAppResumed();
      expect(setup.timer.running, isTrue);
      expect(harness.viewModel.mode, SessionMode.paused);
      expect(harness.speech.spoken.length, spokenBefore);
      harness.viewModel.dispose();
    });

    test('sair durante a parada: aborta sem religar o timer nem '
        'apresentar', () async {
      final setup = timed(
        preferences: const ReadingPreferences(durationMinutes: 10),
      );
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: true);

      final gate = Completer<void>();
      harness.speech.stopGate = gate;
      final moving = harness.viewModel.nextBlockAction();
      await harness.settle();
      expect(setup.timer.running, isFalse);

      await harness.viewModel.exit();
      gate.complete();
      await moving;
      await harness.settle();

      expect(setup.timer.running, isFalse);
      expect(harness.viewModel.blockIndex, 0);
      expect(harness.viewModel.pendingPresentation, isNull);
      expect(harness.answers.records, isEmpty);
      harness.viewModel.dispose();
    });

    // F2 (revisão Theo MR-08): resolver depois de sair é ignorado.
    test('sair durante a pergunta e resolver depois: ignorado, '
        'sem resposta, timer parado e sem fala nova', () async {
      final setup = timed(
        preferences: const ReadingPreferences(durationMinutes: 10),
      );
      final harness = setup.harness;
      await harness.viewModel.start(autoSpeak: true);
      await harness.viewModel.nextBlockAction();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.comprehension);
      expect(setup.timer.running, isFalse);
      final spokenBefore = harness.speech.spoken.length;

      await harness.viewModel.exit();
      expect(
        harness.viewModel.resolveComprehension(ComprehensionAnswer.understood),
        ComprehensionResolution.ignored,
      );
      await harness.settle();

      expect(
        harness.answers.records.single.answer,
        ComprehensionAnswer.unanswered,
      );
      expect(setup.timer.running, isFalse);
      expect(harness.speech.spoken.length, spokenBefore);
      harness.viewModel.dispose();
    });
  });
}
