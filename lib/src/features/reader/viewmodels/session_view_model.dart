import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/tts/speech_engine.dart';
import '../../comprehension/domain/comprehension_presentation.dart';
import '../../comprehension/domain/comprehension_record.dart';
import '../../comprehension/domain/comprehension_repository.dart';
import '../../focus/domain/session_record.dart';
import '../../focus/domain/session_repository.dart';
import '../../focus/domain/session_timer.dart';
import '../../library/domain/reading_progress.dart';
import '../../library/domain/text_repository.dart';
import '../../settings/domain/reading_preferences.dart';
import '../../settings/domain/reading_preferences_store.dart';
import '../domain/reading_text.dart';
import '../domain/speech_progress_tracker.dart';
import '../domain/word_tokens.dart';
import 'coalescing_saver.dart';
import 'configure_reading_view_model.dart';

enum SessionMode {
  visual,
  speaking,
  paused,
  voiceFailed,
  finished,
  timeUp,
  comprehension,
}

/// Desfecho de responder/pular a Compreensão, para a tela decidir
/// anúncio de posição e revelação do trecho sem duplicar regra.
enum ComprehensionResolution {
  nextBlockSpeaking,
  nextBlockSilent,
  finished,
  timeUp,
  ignored,
}

/// Pacote de abertura da Pausa: o que a tela mostra e a abertura da
/// sessão nova de "Voltar a ler" (mesmo texto, posição, ajustes e
/// duração originalmente escolhida).
class PauseOpening {
  const PauseOpening({
    required this.completedInSession,
    required this.progress,
    required this.nextSession,
  });

  final int completedInSession;
  final ReadingProgress progress;
  final SessionOpening nextSession;
}

/// Máquina de estados da Sessão: posição em trechos, voz, destaque,
/// marca d'água, salvamento e tempo. Sem `BuildContext`, sem rota.
class SessionViewModel extends ChangeNotifier {
  SessionViewModel({
    required SessionOpening opening,
    required TextRepository positionSaver,
    required SessionRepository sessionRepository,
    required ComprehensionRepository comprehensionRepository,
    required this._speechEngine,
    this._preferencesStore,
    SessionTimer? timer,
    this._exitTimeout = const Duration(seconds: 2),
    String Function()? sessionIdFactory,
    DateTime Function()? now,
  }) : _text = opening.text,
       _preferences = opening.preferences,
       _voiceAvailable = opening.voiceAvailable,
       _preferencesSaveFailed = opening.preferencesSaveFailed,
       _initialVoiceFailed = opening.initialVoiceFailed,
       _sessionIdFactory = sessionIdFactory ?? generateSessionId,
       _now = now ?? DateTime.now,
       _timer =
           timer ??
           SessionTimer(
             duration: Duration(minutes: opening.preferences.durationMinutes),
           ) {
    _saver = CoalescingSaver<({int block, int word, int completed})>(
      save: (snapshot) => positionSaver.saveReadingPosition(
        textId: _text.id,
        blockPosition: snapshot.block,
        wordPosition: snapshot.word,
        completedBlocks: snapshot.completed,
      ),
    );
    _sessionSaver = CoalescingSaver<SessionRecord>(
      save: sessionRepository.saveSession,
      keyOf: (record) => record.id,
    );
    _answerSaver =
        CoalescingSaver<({ComprehensionRecord record, SessionRecord session})>(
          save: (snapshot) => comprehensionRepository.saveAnswer(
            snapshot.record,
            session: snapshot.session,
          ),
          keyOf: (snapshot) =>
              (snapshot.record.sessionId, snapshot.record.blockOrder),
        );
    _watermark = _text.progress.completed;
    final restartFinished =
        _text.progress.isFinished && !opening.resumeSavedPosition;
    _blockIndex = restartFinished ? 0 : _text.blockPosition;
    _tokens = tokenizeWords(currentBlock.content);
    _tokenIndex = restartFinished
        ? 0
        : _text.wordPosition.clamp(0, _tokens.length).toInt();
    if (_tokenIndex >= _tokens.length && _tokens.isNotEmpty) {
      _tokenIndex = _tokens.length - 1;
    }
    _mode = _initialVoiceFailed
        ? SessionMode.voiceFailed
        : _voiceUsable
        ? SessionMode.paused
        : SessionMode.visual;
    _timer.onExpire = _onTimeUp;
    _timer.onTick = _onTimerTick;
    _subscription = _speechEngine.events.listen(_onSpeechEvent);
  }

  final ReadingText _text;
  final ReadingPreferences _preferences;
  final SpeechEngine _speechEngine;
  final ReadingPreferencesStore? _preferencesStore;
  final SessionTimer _timer;
  final Duration _exitTimeout;
  final bool _initialVoiceFailed;
  final String Function() _sessionIdFactory;
  final DateTime Function() _now;
  bool _voiceAvailable;
  bool _preferencesSaveFailed;

  late final StreamSubscription<SpeechEvent> _subscription;
  SessionMode _mode = SessionMode.visual;
  int _blockIndex = 0;
  int _tokenIndex = 0;
  int _watermark = 0;
  List<WordToken> _tokens = const [];
  final SpeechProgressTracker _tracker = SpeechProgressTracker();
  int _generation = 0;
  int _retryEpoch = 0;
  bool _disposed = false;
  bool _started = false;
  bool _exited = false;
  bool _inBackground = false;
  SessionMode _modeBeforeTimeUp = SessionMode.visual;

  /// Trechos distintos concluídos nesta sessão (frase da Pausa).
  /// Não é persistido: a MR-09 não soma trechos da semana.
  final Set<int> _completedInSession = {};

  /// Trechos que já apresentaram a Compreensão nesta sessão: uma
  /// apresentação por trecho por sessão, mesmo no vai-e-volta.
  final Set<int> _comprehensionHandledInSession = {};
  ComprehensionPresentation? _pendingPresentation;
  ComprehensionRecord? _pendingRecord;
  SessionMode _modeBeforeComprehension = SessionMode.visual;
  bool _pendingFinish = false;
  bool _moveInProgress = false;
  bool _timeExhaustedPending = false;
  Future<void>? _answerRetry;

  String? _sessionId;
  DateTime? _sessionStartedAt;
  int _extensions = 0;
  SessionOutcome? _outcome;
  Duration _elapsedBaseline = Duration.zero;
  int _lastCheckpointSeconds = 0;

  /// Margem para o tick de 5 s do timer e para o piso dos segundos
  /// gravados: o checkpoint sai antes de acumular 1 min sem gravar.
  static const _checkpointIntervalSeconds = 55;

  /// Destaque da palavra num ouvinte estreito: trocar de palavra
  /// redesenha só o trecho atual, nunca a tela toda (nem a barra
  /// de tempo, que tem o ouvinte próprio do timer).
  final ValueNotifier<int?> _highlightedToken = ValueNotifier<int?>(null);

  ValueListenable<int?> get highlightedTokenListenable => _highlightedToken;

  late final CoalescingSaver<({int block, int word, int completed})> _saver;
  late final CoalescingSaver<SessionRecord> _sessionSaver;
  late final CoalescingSaver<
    ({ComprehensionRecord record, SessionRecord session})
  >
  _answerSaver;

  ReadingText get text => _text;
  ReadingPreferences get preferences => _preferences;
  SessionMode get mode => _mode;
  ComprehensionPresentation? get pendingPresentation => _pendingPresentation;
  SessionTimer get timer => _timer;
  int get blockIndex => _blockIndex;
  int get tokenIndex => _tokenIndex;
  int get completedBlocks => _watermark;
  int get completedInSession => _completedInSession.length;

  /// Segundos lidos nesta sessão: piso do decorrido em primeiro
  /// plano desde a linha de base, nunca arredondado para cima.
  int get sessionReadSeconds {
    final elapsed = _timer.elapsedForeground - _elapsedBaseline;
    return elapsed.isNegative ? 0 : elapsed.inSeconds;
  }

  bool get lastSaveFailed => _saver.lastFailed;
  bool get voiceAvailable => _voiceAvailable;
  bool get _isTerminalOrComprehension =>
      _mode == SessionMode.finished ||
      _mode == SessionMode.timeUp ||
      _mode == SessionMode.comprehension;
  bool get _voiceUsable => _preferences.voiceEnabled && _voiceAvailable;

  ReadingBlock get currentBlock => _text.blocks[_blockIndex];
  ReadingBlock? get previousBlock =>
      _blockIndex > 0 ? _text.blocks[_blockIndex - 1] : null;
  ReadingBlock? get nextBlock => _blockIndex + 1 < _text.totalBlocks
      ? _text.blocks[_blockIndex + 1]
      : null;
  bool get isFirstBlock => _blockIndex == 0;
  bool get isLastBlock => _blockIndex == _text.totalBlocks - 1;
  bool get showFinishButton =>
      isLastBlock &&
      (_mode == SessionMode.visual ||
          _mode == SessionMode.paused ||
          _mode == SessionMode.voiceFailed);

  /// Palavra destacada, ou `null` sem voz/fronteira confiável.
  int? get highlightedToken {
    if (_mode != SessionMode.speaking && _mode != SessionMode.paused) {
      return null;
    }
    if (!_tracker.wordHighlightUsable) return null;
    if (_tokens.isEmpty || _tokenIndex >= _tokens.length) return null;
    return _tokenIndex;
  }

  List<WordToken> get currentTokens => _tokens;

  Future<void> start({required bool autoSpeak}) async {
    if (_started) return;
    _started = true;
    _beginSessionRecord();
    _timer.start();
    _scheduleSave();
    if (autoSpeak && _voiceUsable && _mode != SessionMode.voiceFailed) {
      await _speakCurrent();
    }
    _notify();
  }

  void _beginSessionRecord() {
    _sessionId = _sessionIdFactory();
    _sessionStartedAt = _now().toUtc();
    _extensions = 0;
    _outcome = null;
    _elapsedBaseline = _timer.elapsedForeground;
    _completedInSession.clear();
    _comprehensionHandledInSession.clear();
    _pendingPresentation = null;
    _pendingRecord = null;
    _pendingFinish = false;
    _timeExhaustedPending = false;
    _lastCheckpointSeconds = 0;
  }

  Future<void> toggleVoice() async {
    if (!_voiceUsable) return;
    if (_mode != SessionMode.speaking && _mode != SessionMode.paused) return;
    if (_mode == SessionMode.speaking) {
      final generation = ++_generation;
      await _speechEngine.stop();
      if (!_isCurrent(generation)) return;
      _mode = SessionMode.paused;
      _scheduleSave();
      _notify();
      return;
    }
    if (_mode == SessionMode.paused) {
      await _speakCurrent();
    }
  }

  Future<void> previousBlockAction() async {
    if (isFirstBlock || _isTerminalOrComprehension) return;
    await _moveTo(_blockIndex - 1, completing: false);
  }

  Future<void> nextBlockAction() async {
    if (isLastBlock || _isTerminalOrComprehension) return;
    await _moveTo(_blockIndex + 1, completing: true);
  }

  Future<void> _moveTo(int block, {required bool completing}) async {
    if (_moveInProgress) return;
    _moveInProgress = true;
    try {
      await _moveToBlock(block, completing: completing);
    } finally {
      _moveInProgress = false;
    }
  }

  Future<void> _moveToBlock(int block, {required bool completing}) async {
    final wasSpeaking = _mode == SessionMode.speaking;
    final modeBefore = _mode;
    final presentation = completing ? _presentationFor(_blockIndex) : null;
    if (completing) {
      // O toque concluiu o trecho que sai, como já vale para a
      // marca d'água — antes da espera do motor parar.
      _completedInSession.add(_blockIndex);
      if (block > _watermark) _watermark = block;
    }
    if (presentation != null) {
      // Congela já no toque que concluiu: a espera do motor e o
      // tempo de decisão não são tempo de leitura.
      _timer.pause();
    }
    final generation = ++_generation;
    await _speechEngine.stop();
    // O tempo pode esgotar, o app ir para segundo plano ou a pessoa sair
    // enquanto o motor para: a troca não pode então sobrescrever o modo
    // nem retomar a voz por cima do que interrompeu a sessão. Nada foi
    // apresentado nem registrado se a troca abortar aqui.
    if (!_isCurrent(generation)) {
      // A troca congelou o timer para a apresentação que não abriu:
      // se quem interrompeu foi um toque na própria sessão (pausar,
      // ouvir, tentar a voz de novo), a contagem volta a correr. Se
      // o congelamento é de quem interrompeu — segundo plano, saída,
      // fim do tempo ou texto terminado — ele fica até esse estado
      // se resolver (voltar ao app religa; os demais são finais).
      if (presentation != null &&
          !_inBackground &&
          !_exited &&
          !_disposed &&
          !_isTerminalOrComprehension) {
        _timer.start();
      }
      return;
    }
    _enterBlock(block, token: 0);
    if (presentation != null) {
      _presentComprehension(
        presentation,
        modeBefore: modeBefore,
        pendingFinish: false,
      );
      return;
    }
    if (_mode == SessionMode.voiceFailed) {
      _scheduleSave();
      _notify();
      return;
    }
    _mode = _voiceUsable ? SessionMode.paused : SessionMode.visual;
    _scheduleSave();
    _notify();
    if (wasSpeaking && _voiceUsable) {
      await _speakCurrent();
    }
  }

  /// Apresentação do trecho concluído, ou `null` quando ele já
  /// apresentou nesta sessão, é só de pontuação ou o estado
  /// defensivo sem resumo e sem pergunta manda seguir sem tela.
  ComprehensionPresentation? _presentationFor(int blockIndex) {
    if (_comprehensionHandledInSession.contains(blockIndex)) return null;
    final block = _text.blocks[blockIndex];
    if (tokenizeWords(block.content).isEmpty) return null;
    final presentation = ComprehensionPresentation.forBlock(
      content: block.content,
      blockOrder: blockIndex,
    );
    if (presentation.isEmpty) {
      _comprehensionHandledInSession.add(blockIndex);
      return null;
    }
    return presentation;
  }

  /// Abre a Compreensão com a posição já avançada e o timer
  /// congelado, num único aviso: o próximo trecho nunca pisca
  /// atrás da pergunta. O registro nasce `sem_resposta` — sair
  /// ou o app ser encerrado com a pergunta aberta já deixa o
  /// estado certo, sem depender de salvamento de saída.
  void _presentComprehension(
    ComprehensionPresentation presentation, {
    required SessionMode modeBefore,
    required bool pendingFinish,
  }) {
    // Depois de sair (ou com a tela fechada) nenhuma pergunta nova
    // abre nem registro nasce: a sessão já foi encerrada.
    if (_exited || _disposed) return;
    _comprehensionHandledInSession.add(presentation.blockOrder);
    _pendingPresentation = presentation;
    _modeBeforeComprehension = modeBefore;
    _pendingFinish = pendingFinish;
    _timeExhaustedPending = _timer.remaining == Duration.zero;
    _generation++;
    _timer.pause();
    _mode = SessionMode.comprehension;
    final sessionId = _sessionId;
    if (sessionId != null) {
      final presentedAt = _now().toUtc();
      _pendingRecord = ComprehensionRecord(
        sessionId: sessionId,
        textId: _text.id,
        blockOrder: presentation.blockOrder,
        answer: ComprehensionAnswer.unanswered,
        presentedAt: presentedAt,
        updatedAt: presentedAt,
      );
      _scheduleAnswerSave(_pendingRecord!);
    }
    _scheduleSave();
    _notify();
  }

  /// Responder ou pular: volta direto, sem julgamento. A voz só
  /// retoma se já estava tocando — o toque é a escolha explícita
  /// que autoriza o som; pausada, visual ou em falha volta como
  /// estava. Toques repetidos são idempotentes.
  ComprehensionResolution resolveComprehension(ComprehensionAnswer answer) {
    // Sair com a pergunta aberta já deixou o registro
    // `sem_resposta`: resolver depois não grava resposta, não
    // religa o timer nem retoma a voz.
    if (_exited || _disposed) return ComprehensionResolution.ignored;
    if (_mode != SessionMode.comprehension ||
        _pendingPresentation == null ||
        answer == ComprehensionAnswer.unanswered) {
      return ComprehensionResolution.ignored;
    }
    final pendingFinish = _pendingFinish;
    final timeExhausted = _timeExhaustedPending;
    final modeBefore = _modeBeforeComprehension;
    final record = _pendingRecord;
    _pendingPresentation = null;
    _pendingRecord = null;
    _pendingFinish = false;
    _timeExhaustedPending = false;
    if (record != null) {
      _scheduleAnswerSave(record.resolved(answer, _now().toUtc()));
    }
    if (pendingFinish) {
      _mode = SessionMode.finished;
      _scheduleSave();
      _notify();
      return ComprehensionResolution.finished;
    }
    _mode = modeBefore;
    if (timeExhausted) {
      // O tempo já tinha se esgotado quando a pergunta abriu: a
      // volta mostra a caixa de fim do tempo vigente, nunca a
      // Pausa direto nem o próximo trecho falando sozinho.
      if (_timer.expired) {
        _onTimeUp();
      } else {
        _timer.start();
        _timer.checkNow();
      }
      return ComprehensionResolution.timeUp;
    }
    _timer.start();
    _scheduleSave();
    _notify();
    if (modeBefore == SessionMode.speaking) {
      unawaited(_speakCurrent());
      return ComprehensionResolution.nextBlockSpeaking;
    }
    return ComprehensionResolution.nextBlockSilent;
  }

  void finishReading() {
    if (_exited || _disposed || !showFinishButton) return;
    _completedInSession.add(_blockIndex);
    final presentation = _presentationFor(_blockIndex);
    if (presentation == null) {
      _completeText();
      return;
    }
    _watermark = _text.totalBlocks;
    _outcome ??= SessionOutcome.text;
    unawaited(_speechEngine.stop());
    _presentComprehension(presentation, modeBefore: _mode, pendingFinish: true);
  }

  Future<void> retryVoice() async {
    if (_mode != SessionMode.voiceFailed) return;
    final epoch = _retryEpoch;
    final available = await _speechEngine.probe();
    // A sessão pode ter sido interrompida durante a sondagem (segundo
    // plano, saída ou fim do tempo): só retoma a voz se a tentativa
    // ainda vale e a tela continua em falha de voz.
    if (_disposed || epoch != _retryEpoch || _mode != SessionMode.voiceFailed) {
      return;
    }
    _voiceAvailable = available;
    if (!_voiceAvailable || !_preferences.voiceEnabled) {
      _notify();
      return;
    }
    await _speakCurrent();
  }

  Future<void> continueFiveMore() async {
    if (_mode != SessionMode.timeUp) return;
    // Mesma sessão, mesmo registro: reabre o desfecho e conta a
    // extensão à parte, sem tocar na linha de base nem nos trechos.
    _outcome = null;
    _extensions++;
    _timer.restartWith(const Duration(minutes: 5));
    // Retoma do modo em que o tempo acabou: voz só volta a tocar se
    // estava tocando; pausada, em falha ou visual continua como estava.
    _mode = _modeBeforeTimeUp;
    _scheduleSave();
    _notify();
    if (_mode == SessionMode.speaking) await _speakCurrent();
  }

  void readAgain() {
    if (_mode != SessionMode.finished) return;
    // Sessão nova: registro novo, contadores zerados; a marca
    // d'água e o terminado não recomeçam.
    _beginSessionRecord();
    _timer.reset(Duration(minutes: _preferences.durationMinutes));
    _timer.start();
    _enterBlock(0, token: 0);
    _mode = _voiceUsable ? SessionMode.paused : SessionMode.visual;
    _scheduleSave();
    _notify();
    if (_voiceUsable) unawaited(_speakCurrent());
  }

  /// Segundo plano/bloqueio: voz para, posição salva, tempo pausa.
  /// Voltar nunca recomeça o som sozinho.
  Future<void> onAppBackgrounded() async {
    _inBackground = true;
    _retryEpoch++;
    // Sempre: fecha a janela em que uma troca manual em curso com
    // voz pausada/visual concluía em segundo plano.
    _generation++;
    // Pausa antes de esperar o motor: se a pessoa voltar ao app durante
    // a parada, `onAppResumed()` retoma a contagem e esta continuação
    // não pode pausá-la de novo, nem contar a espera como leitura.
    _timer.pause();
    if (_mode == SessionMode.speaking) {
      final generation = _generation;
      await _speechEngine.stop();
      if (!_isCurrent(generation)) return;
      _mode = SessionMode.paused;
    }
    _scheduleSave();
    await _flushSaves();
    _notify();
  }

  void onAppResumed() {
    _inBackground = false;
    if (!_exited && !_disposed && !_isTerminalOrComprehension) {
      _timer.start();
    }
    _notify();
  }

  /// "Terminar sessão" no fim do tempo: fecha e devolve a abertura
  /// da Pausa. Fora do fim do tempo (ou após sair) devolve `null` e
  /// a tela não navega — toques repetidos são idempotentes.
  Future<PauseOpening?> finishByTime() async {
    if (_mode != SessionMode.timeUp || _exited) return null;
    _exited = true;
    _retryEpoch++;
    _generation++;
    _timer.pause();
    _outcome ??= SessionOutcome.time;
    _scheduleSave();
    await _withExitTimeout(_flushSaves());
    await _retryPreferencesSave();
    final progress = ReadingProgress.from(
      total: _text.totalBlocks,
      completedWatermark: _watermark,
      blockPosition: _blockIndex,
      opened: true,
    );
    return PauseOpening(
      completedInSession: _completedInSession.length,
      progress: progress,
      nextSession: SessionOpening(
        text: ReadingText(
          id: _text.id,
          title: _text.title,
          blocks: _text.blocks,
          blockPosition: _blockIndex,
          wordPosition: _tokenIndex,
          progress: progress,
          totalMinutes: _text.totalMinutes,
        ),
        preferences: _preferences,
        voiceAvailable: _voiceAvailable,
        preferencesSaveFailed: _preferencesSaveFailed,
        autoSpeak: _modeBeforeTimeUp == SessionMode.speaking,
        initialVoiceFailed: _modeBeforeTimeUp == SessionMode.voiceFailed,
        resumeSavedPosition: true,
      ),
    );
  }

  /// Sair/Pausar sessão/voltar do sistema: para, salva e sinaliza.
  /// Timeout curto: motor ou disco travados não prendem a saída.
  /// Idempotente; desfecho já definido (tempo/texto) é preservado.
  Future<void> exit() async {
    if (_exited) {
      // Segunda chamada não muda desfecho nem navega de novo; só
      // retenta os ajustes de sempre se a gravação tinha falhado.
      await _retryPreferencesSave();
      return;
    }
    _exited = true;
    _retryEpoch++;
    _generation++;
    // Congela o tempo lido no toque de sair, antes de esperar o
    // motor parar (a espera não é leitura).
    _timer.pause();
    // Duração já vencida mas o tick ainda não chegou (janela de
    // até ~5 s): o desfecho é tempo, não interrupção.
    _outcome ??= _timer.remaining == Duration.zero
        ? SessionOutcome.time
        : SessionOutcome.interrupted;
    await _withExitTimeout(_speechEngine.stop());
    _scheduleSave();
    await _withExitTimeout(_flushSaves());
    await _retryPreferencesSave();
  }

  Future<void> _retryPreferencesSave() async {
    if (!_preferencesSaveFailed || _preferencesStore == null) return;
    try {
      await _withExitTimeout(_preferencesStore.save(_preferences));
      _preferencesSaveFailed = false;
    } on Exception {
      // Nova tentativa feita; sair não fica preso por isso.
    }
  }

  Future<void> _withExitTimeout(Future<void> operation) {
    return operation.timeout(_exitTimeout, onTimeout: () {});
  }

  Future<void> _speakCurrent() async {
    if (_tokens.isEmpty) {
      _skipWordlessBlocks();
      return;
    }
    final token = _tokens[_tokenIndex.clamp(0, _tokens.length - 1).toInt()];
    final generation = ++_generation;
    _tracker.resetForSpeech();
    _mode = SessionMode.speaking;
    _notify();
    final started = await _speechEngine.speak(
      text: currentBlock.content.substring(token.start),
      baseOffset: token.start,
      rate: _preferences.speechRate,
      generation: generation,
    );
    if (generation != _generation || _disposed) {
      // Pausaram/saíram durante o setup e a fala começou tarde:
      // para o motor, a menos que uma fala nova já esteja tocando.
      if (started && _mode != SessionMode.speaking) {
        unawaited(_speechEngine.stop());
      }
      return;
    }
    if (!started) {
      _mode = SessionMode.voiceFailed;
      _scheduleSave();
      _notify();
    }
  }

  /// Trecho só de pontuação não tem o que falar: conclui e segue
  /// para o próximo (ou termina o texto), sem travar a voz.
  void _skipWordlessBlocks() {
    while (_tokens.isEmpty && !isLastBlock) {
      final next = _blockIndex + 1;
      if (next > _watermark) _watermark = next;
      _enterBlock(next, token: 0);
    }
    _scheduleSave();
    if (_tokens.isEmpty) {
      _completeText();
      return;
    }
    _notify();
    unawaited(_speakCurrent());
  }

  void _onSpeechEvent(SpeechEvent event) {
    if (_disposed || event.generation != _generation) return;
    switch (event) {
      case SpeechWordBoundary():
        _onBoundary(event);
      case SpeechCompleted():
        _onBlockSpoken();
      case SpeechFailed():
        if (_mode == SessionMode.speaking) {
          _mode = SessionMode.voiceFailed;
          _scheduleSave();
          _notify();
        }
    }
  }

  void _onBoundary(SpeechWordBoundary event) {
    if (_mode != SessionMode.speaking) return;
    final index = _tracker.onBoundary(
      start: event.start,
      end: event.end,
      blockLength: currentBlock.content.length,
      tokens: _tokens,
    );
    if (index != null && index != _tokenIndex) {
      _tokenIndex = index;
      if (_tracker.noteTokenAdvanced()) _scheduleSave();
    }
    _highlightedToken.value = highlightedToken;
  }

  void _onBlockSpoken() {
    if (_mode != SessionMode.speaking) return;
    _tracker.onCompleted();
    _completedInSession.add(_blockIndex);
    final presentation = _presentationFor(_blockIndex);
    if (isLastBlock) {
      if (presentation == null) {
        _completeText();
        return;
      }
      _watermark = _text.totalBlocks;
      _outcome ??= SessionOutcome.text;
      _presentComprehension(
        presentation,
        modeBefore: SessionMode.speaking,
        pendingFinish: true,
      );
      return;
    }
    final next = _blockIndex + 1;
    if (next > _watermark) _watermark = next;
    _enterBlock(next, token: 0);
    if (presentation != null) {
      _presentComprehension(
        presentation,
        modeBefore: SessionMode.speaking,
        pendingFinish: false,
      );
      return;
    }
    _scheduleSave();
    _notify();
    unawaited(_speakCurrent());
  }

  void _completeText() {
    _generation++;
    unawaited(_speechEngine.stop());
    _watermark = _text.totalBlocks;
    _mode = SessionMode.finished;
    _timer.pause();
    // Desfecho gravado no evento, um só: corrida fim do tempo ×
    // fim do texto não sobrescreve o que já foi definido.
    _outcome ??= SessionOutcome.text;
    _scheduleSave();
    _notify();
  }

  void _onTimeUp() {
    if (_mode == SessionMode.finished) return;
    if (_mode == SessionMode.comprehension) {
      // Defesa: o ticker está cancelado com a pergunta aberta,
      // mas se a expiração chegar, ela espera a resolução.
      _timeExhaustedPending = true;
      return;
    }
    _modeBeforeTimeUp = _mode;
    _retryEpoch++;
    _generation++;
    unawaited(_speechEngine.stop());
    _mode = SessionMode.timeUp;
    _outcome ??= SessionOutcome.time;
    _scheduleSave();
    _notify();
  }

  void _enterBlock(int block, {required int token}) {
    _blockIndex = block;
    _tokens = tokenizeWords(currentBlock.content);
    _tokenIndex = token;
    _tracker.resetForBlock();
  }

  /// Funil único de salvamento: posição e registro da sessão são
  /// agendados juntos, nos mesmos pontos de mudança.
  void _scheduleSave() {
    _saver.schedule((
      block: _blockIndex,
      word: _tokenIndex,
      completed: _watermark,
    ));
    _scheduleSessionCheckpoint();
    _maybeRetryAnswers();
  }

  SessionRecord? _sessionSnapshot() {
    final id = _sessionId;
    final startedAt = _sessionStartedAt;
    if (id == null || startedAt == null) return null;
    return SessionRecord(
      id: id,
      textId: _text.id,
      startedAt: startedAt,
      chosenDurationMinutes: _preferences.durationMinutes,
      extensions: _extensions,
      readSeconds: sessionReadSeconds,
      stopBlock: _blockIndex,
      stopWord: _tokenIndex,
      outcome: _outcome,
    );
  }

  void _scheduleSessionCheckpoint() {
    final snapshot = _sessionSnapshot();
    if (snapshot == null) return;
    _lastCheckpointSeconds = snapshot.readSeconds;
    _sessionSaver.schedule(snapshot);
  }

  void _scheduleAnswerSave(ComprehensionRecord record) {
    final session = _sessionSnapshot();
    if (session == null) return;
    _answerSaver.schedule((record: record, session: session));
  }

  /// Falha ao registrar nunca bloqueia a leitura: fica guardada
  /// no coalescedor e é retentada no próximo salvamento e nos
  /// flushes vigentes, sem mensagem nem spinner.
  void _maybeRetryAnswers() {
    if (!_answerSaver.lastFailed || _answerRetry != null) return;
    _answerRetry = _answerSaver.flush().whenComplete(() {
      _answerRetry = null;
    });
    unawaited(_answerRetry!);
  }

  /// Checkpoint por tempo desde a última gravação, no tick do
  /// timer — nunca na mudança do minuto exibido, cuja fase muda
  /// ao retomar de segundo plano em tempo fracionário e poderia
  /// pular o checkpoint por quase 2 min. Leitura parada no mesmo
  /// trecho também deixa rastro, com perda menor que 1 min se o
  /// app morrer.
  void _onTimerTick() {
    if (_disposed || _exited || _sessionId == null) return;
    if (_mode == SessionMode.timeUp ||
        _mode == SessionMode.finished ||
        _mode == SessionMode.comprehension) {
      return;
    }
    if (sessionReadSeconds - _lastCheckpointSeconds <
        _checkpointIntervalSeconds) {
      return;
    }
    _scheduleSessionCheckpoint();
  }

  Future<void> _flushSaves() async {
    await Future.wait([_saver.flush(), _sessionSaver.flush()]);
    final retry = _answerRetry;
    if (retry != null) await retry;
    await _answerSaver.flush();
  }

  /// Uma continuação assíncrona só pode mexer na sessão se nada a
  /// interrompeu depois do `await` (fim do tempo, segundo plano, saída).
  bool _isCurrent(int generation) => !_disposed && generation == _generation;

  void _notify() {
    _highlightedToken.value = highlightedToken;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _timer.onTick = null;
    // Sem desfecho definido, fechar a tela é interrupção; com
    // desfecho (tempo/texto), o registro já está fechado e o
    // upsert do mesmo id não duplica nem troca o desfecho.
    if (_started) {
      if (!_exited) _outcome ??= SessionOutcome.interrupted;
      _scheduleSave();
    }
    unawaited(_speechEngine.stop());
    unawaited(_flushSaves());
    unawaited(_subscription.cancel());
    _highlightedToken.dispose();
    _timer.dispose();
    super.dispose();
  }
}
