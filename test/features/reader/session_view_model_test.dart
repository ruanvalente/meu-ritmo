import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/focus/domain/session_timer.dart';
import 'package:meu_ritmo/src/features/reader/domain/reading_text.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/configure_reading_view_model.dart';
import 'package:meu_ritmo/src/features/reader/viewmodels/session_view_model.dart';
import 'package:meu_ritmo/src/features/settings/domain/reading_preferences.dart';

import '../../fakes/fake_reader.dart';
import '../../fakes/fake_text_repository.dart';

class _Harness {
  _Harness({
    ReadingText? text,
    ReadingPreferences preferences = const ReadingPreferences(),
    bool voiceAvailable = true,
    SessionTimer? timer,
    FakeTextRepository? saver,
    Duration? exitTimeout,
  }) : speech = FakeSpeechEngine(available: voiceAvailable),
       saver = saver ?? FakeTextRepository() {
    viewModel = SessionViewModel(
      opening: SessionOpening(
        text: text ?? readingTextFixture(),
        preferences: preferences,
        voiceAvailable: voiceAvailable,
        preferencesSaveFailed: false,
      ),
      positionSaver: this.saver,
      speechEngine: speech,
      timer: timer,
      exitTimeout: exitTimeout ?? const Duration(seconds: 2),
    );
  }

  final FakeSpeechEngine speech;
  final FakeTextRepository saver;
  late final SessionViewModel viewModel;

  Future<void> settle() => Future<void>.delayed(Duration.zero);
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
      harness.speech.emitCompleted();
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

    test('tempo esgotado durante a sondagem mantém a escolha de continuar', () async {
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
    });

    test('tempo esgotado durante a parada não troca o trecho nem retoma a voz', () async {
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

      setup.expire();
      await harness.settle();
      expect(harness.viewModel.mode, SessionMode.timeUp);

      gate.complete();
      await moving;
      await harness.settle();

      expect(harness.viewModel.mode, SessionMode.timeUp);
      expect(harness.viewModel.blockIndex, 0);
      expect(harness.speech.spoken.length, spokenBefore);
      harness.viewModel.dispose();
    });

    test('segundo plano durante a parada não troca o trecho nem retoma a voz', () async {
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
    });

    test('voltar durante a parada retoma o timer e não conta a espera', () async {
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
    });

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
}
