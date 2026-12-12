import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/tts/speech_engine.dart';
import '../../focus/domain/session_timer.dart';
import '../../library/domain/text_repository.dart';
import '../../settings/domain/reading_preferences.dart';
import '../../settings/domain/reading_preferences_store.dart';
import '../domain/reading_text.dart';
import '../domain/word_tokens.dart';
import 'configure_reading_view_model.dart';

enum SessionMode { visual, speaking, paused, voiceFailed, finished, timeUp }

enum _BoundaryMode { unknown, word, block }

/// Máquina de estados da Sessão: posição em trechos, voz, destaque,
/// marca d'água, salvamento e tempo. Sem `BuildContext`, sem rota.
class SessionViewModel extends ChangeNotifier {
  SessionViewModel({
    required SessionOpening opening,
    required this._positionSaver,
    required this._speechEngine,
    this._preferencesStore,
    SessionTimer? timer,
    this._exitTimeout = const Duration(seconds: 2),
  }) : _text = opening.text,
       _preferences = opening.preferences,
       _voiceAvailable = opening.voiceAvailable,
       _preferencesSaveFailed = opening.preferencesSaveFailed,
       _timer =
           timer ??
           SessionTimer(
             duration: Duration(minutes: opening.preferences.durationMinutes),
           ) {
    _watermark = _text.progress.completed;
    final finished = _text.progress.isFinished;
    _blockIndex = finished ? 0 : _text.blockPosition;
    _tokens = tokenizeWords(currentBlock.content);
    _tokenIndex = finished
        ? 0
        : _text.wordPosition.clamp(0, _tokens.length).toInt();
    if (_tokenIndex >= _tokens.length && _tokens.isNotEmpty) {
      _tokenIndex = _tokens.length - 1;
    }
    _mode = _voiceUsable ? SessionMode.paused : SessionMode.visual;
    _timer.onExpire = _onTimeUp;
    _subscription = _speechEngine.events.listen(_onSpeechEvent);
  }

  final ReadingText _text;
  final ReadingPreferences _preferences;
  final TextRepository _positionSaver;
  final SpeechEngine _speechEngine;
  final ReadingPreferencesStore? _preferencesStore;
  final SessionTimer _timer;
  final Duration _exitTimeout;
  bool _voiceAvailable;
  bool _preferencesSaveFailed;

  late final StreamSubscription<SpeechEvent> _subscription;
  SessionMode _mode = SessionMode.visual;
  int _blockIndex = 0;
  int _tokenIndex = 0;
  int _watermark = 0;
  List<WordToken> _tokens = const [];
  _BoundaryMode _boundaryMode = _BoundaryMode.unknown;
  bool _blockBoundaryDegraded = false;
  int _generation = 0;
  int _lastBoundaryStart = -1;
  int _invalidBoundaries = 0;
  bool _sawBoundaryInBlock = false;
  int _tokensSinceSave = 0;
  bool _disposed = false;
  bool _started = false;
  SessionMode _modeBeforeTimeUp = SessionMode.visual;

  /// Destaque da palavra num ouvinte estreito: trocar de palavra
  /// redesenha só o trecho atual, nunca a tela toda (nem a barra
  /// de tempo, que tem o ouvinte próprio do timer).
  final ValueNotifier<int?> _highlightedToken = ValueNotifier<int?>(null);

  ValueListenable<int?> get highlightedTokenListenable => _highlightedToken;

  Future<void>? _saving;
  ({int block, int word, int completed})? _pendingSave;
  bool _lastSaveFailed = false;

  ReadingText get text => _text;
  ReadingPreferences get preferences => _preferences;
  SessionMode get mode => _mode;
  SessionTimer get timer => _timer;
  int get blockIndex => _blockIndex;
  int get tokenIndex => _tokenIndex;
  int get completedBlocks => _watermark;
  bool get lastSaveFailed => _lastSaveFailed;
  bool get voiceAvailable => _voiceAvailable;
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
    if (_boundaryMode != _BoundaryMode.word || _blockBoundaryDegraded) {
      return null;
    }
    if (_tokens.isEmpty || _tokenIndex >= _tokens.length) return null;
    return _tokenIndex;
  }

  List<WordToken> get currentTokens => _tokens;

  Future<void> start({required bool autoSpeak}) async {
    if (_started) return;
    _started = true;
    _timer.start();
    _scheduleSave();
    if (autoSpeak && _voiceUsable) {
      await _speakCurrent();
    }
    _notify();
  }

  Future<void> toggleVoice() async {
    if (!_voiceUsable) return;
    if (_mode == SessionMode.speaking) {
      _generation++;
      await _speechEngine.stop();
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
    if (isFirstBlock || _mode == SessionMode.finished) return;
    await _moveTo(_blockIndex - 1, completing: false);
  }

  Future<void> nextBlockAction() async {
    if (isLastBlock || _mode == SessionMode.finished) return;
    await _moveTo(_blockIndex + 1, completing: true);
  }

  Future<void> _moveTo(int block, {required bool completing}) async {
    final wasSpeaking = _mode == SessionMode.speaking;
    if (completing && block > _watermark) _watermark = block;
    _generation++;
    await _speechEngine.stop();
    _enterBlock(block, token: 0);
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

  void finishReading() {
    if (!showFinishButton) return;
    _completeText();
  }

  Future<void> retryVoice() async {
    if (_mode != SessionMode.voiceFailed) return;
    _voiceAvailable = await _speechEngine.probe();
    if (!_voiceAvailable || !_preferences.voiceEnabled) {
      _notify();
      return;
    }
    await _speakCurrent();
  }

  Future<void> continueFiveMore() async {
    if (_mode != SessionMode.timeUp) return;
    _timer.extend(const Duration(minutes: 5));
    // Retoma do modo em que o tempo acabou: voz só volta a tocar se
    // estava tocando; pausada, em falha ou visual continua como estava.
    _mode = _modeBeforeTimeUp;
    _notify();
    if (_mode == SessionMode.speaking) await _speakCurrent();
  }

  void readAgain() {
    if (_mode != SessionMode.finished) return;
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
    if (_mode == SessionMode.speaking) {
      _generation++;
      await _speechEngine.stop();
      _mode = SessionMode.paused;
    }
    _timer.pause();
    _scheduleSave();
    await _flushSaves();
    _notify();
  }

  void onAppResumed() {
    if (_mode != SessionMode.finished && _mode != SessionMode.timeUp) {
      _timer.start();
    }
    _notify();
  }

  /// Sair/Pausar sessão/voltar do sistema: para, salva e sinaliza.
  /// Timeout curto: motor ou disco travados não prendem a saída.
  Future<void> exit() async {
    _generation++;
    await _withExitTimeout(_speechEngine.stop());
    _timer.pause();
    _scheduleSave();
    await _withExitTimeout(_flushSaves());
    if (_preferencesSaveFailed && _preferencesStore != null) {
      try {
        await _withExitTimeout(_preferencesStore.save(_preferences));
        _preferencesSaveFailed = false;
      } on Exception {
        // Nova tentativa feita; sair não fica preso por isso.
      }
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
    _lastBoundaryStart = -1;
    _invalidBoundaries = 0;
    _sawBoundaryInBlock = false;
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
    if (_boundaryMode == _BoundaryMode.block || _blockBoundaryDegraded) {
      return;
    }
    final index = tokenIndexAtOffset(_tokens, event.start);
    final valid =
        index != null &&
        event.start >= _lastBoundaryStart &&
        event.end > event.start &&
        event.end <= currentBlock.content.length;
    if (!valid) {
      _invalidBoundaries++;
      if (_invalidBoundaries >= 2) {
        _blockBoundaryDegraded = true;
        _highlightedToken.value = highlightedToken;
      }
      return;
    }
    _lastBoundaryStart = event.start;
    _sawBoundaryInBlock = true;
    _boundaryMode = _BoundaryMode.word;
    if (index != _tokenIndex) {
      _tokenIndex = index;
      _tokensSinceSave++;
      if (_tokensSinceSave >= 10) {
        _tokensSinceSave = 0;
        _scheduleSave();
      }
    }
    _highlightedToken.value = highlightedToken;
  }

  void _onBlockSpoken() {
    if (_mode != SessionMode.speaking) return;
    if (!_sawBoundaryInBlock && _boundaryMode == _BoundaryMode.unknown) {
      _boundaryMode = _BoundaryMode.block;
    }
    if (isLastBlock) {
      _completeText();
      return;
    }
    final next = _blockIndex + 1;
    if (next > _watermark) _watermark = next;
    _enterBlock(next, token: 0);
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
    _scheduleSave();
    _notify();
  }

  void _onTimeUp() {
    if (_mode == SessionMode.finished) return;
    _modeBeforeTimeUp = _mode;
    _generation++;
    unawaited(_speechEngine.stop());
    _mode = SessionMode.timeUp;
    _scheduleSave();
    _notify();
  }

  void _enterBlock(int block, {required int token}) {
    _blockIndex = block;
    _tokens = tokenizeWords(currentBlock.content);
    _tokenIndex = token;
    _blockBoundaryDegraded = false;
    _lastBoundaryStart = -1;
    _invalidBoundaries = 0;
    _sawBoundaryInBlock = false;
    _tokensSinceSave = 0;
  }

  void _scheduleSave() {
    _pendingSave = (
      block: _blockIndex,
      word: _tokenIndex,
      completed: _watermark,
    );
    _saving ??= _drainSaves();
  }

  Future<void> _drainSaves() async {
    while (_pendingSave != null) {
      final save = _pendingSave!;
      _pendingSave = null;
      try {
        await _positionSaver.saveReadingPosition(
          textId: _text.id,
          blockPosition: save.block,
          wordPosition: save.word,
          completedBlocks: save.completed,
        );
        _lastSaveFailed = false;
      } on Exception {
        _lastSaveFailed = true;
      }
    }
    _saving = null;
  }

  Future<void> _flushSaves() async {
    await _saving;
    if (_lastSaveFailed) {
      _scheduleSave();
      await _saving;
    }
  }

  void _notify() {
    _highlightedToken.value = highlightedToken;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    unawaited(_speechEngine.stop());
    unawaited(_subscription.cancel());
    _highlightedToken.dispose();
    _timer.dispose();
    super.dispose();
  }
}
