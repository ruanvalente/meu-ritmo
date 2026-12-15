import 'package:flutter/foundation.dart';

import '../../../core/tts/speech_engine.dart';
import '../../settings/domain/reading_preferences.dart';
import '../../settings/domain/reading_preferences_store.dart';
import '../domain/reading_text.dart';
import '../domain/reading_text_repository.dart';

enum ConfigureStatus { loading, ready, unavailable }

/// Pacote de abertura da Sessão: texto já carregado e ajustes
/// escolhidos, para a Sessão não recarregar o que já está aqui.
class SessionOpening {
  SessionOpening({
    required this.text,
    required this.preferences,
    required this.voiceAvailable,
    required this.preferencesSaveFailed,
    bool? autoSpeak,
    this.initialVoiceFailed = false,
    this.resumeSavedPosition = false,
  }) : autoSpeak = autoSpeak ?? (preferences.voiceEnabled && voiceAvailable);

  final ReadingText text;
  final ReadingPreferences preferences;
  final bool voiceAvailable;
  final bool preferencesSaveFailed;

  /// Começar falando. O padrão deriva dos ajustes; a Pausa passa
  /// `true` só se a voz estava tocando quando o tempo acabou.
  final bool autoSpeak;

  /// Abrir já em falha de voz, como a sessão anterior estava
  /// (Pausa → "Voltar a ler"), sem fingir voz saudável.
  final bool initialVoiceFailed;

  /// Retomar na posição salva mesmo com o texto terminado
  /// (releitura via Pausa). Sem isto, texto terminado abre do
  /// trecho 1, como ao abrir pela biblioteca.
  final bool resumeSavedPosition;
}

class ConfigureReadingViewModel extends ChangeNotifier {
  ConfigureReadingViewModel({
    required this.textId,
    required this._readerRepository,
    required this._preferencesStore,
    required this._speechEngine,
  });

  final String textId;
  final ReadingTextRepository _readerRepository;
  final ReadingPreferencesStore _preferencesStore;
  final SpeechEngine _speechEngine;

  ConfigureStatus _status = ConfigureStatus.loading;
  ReadingText? _text;
  ReadingPreferences _preferences = const ReadingPreferences();
  ReadingPreferences? _savedPreferences;
  bool _voiceAvailable = false;
  bool _disposed = false;

  ConfigureStatus get status => _status;
  ReadingText? get text => _text;
  ReadingPreferences get preferences => _preferences;
  bool get hasSavedPreferences => _savedPreferences != null;
  bool get voiceAvailable => _voiceAvailable;

  Future<void> load() async {
    _status = ConfigureStatus.loading;
    _notify();
    try {
      final (text, saved, voiceAvailable) = await (
        _loadText(),
        _readSavedPreferences(),
        _probeVoice(),
      ).wait;
      if (text == null) {
        _status = ConfigureStatus.unavailable;
        _notify();
        return;
      }
      _text = text;
      _savedPreferences = saved;
      // Disponibilidade não é escolha: sem voz neste aparelho, a
      // preferência da pessoa continua como está (a tela mostra o
      // interruptor desligado e inerte, mas nada é sobrescrito).
      _voiceAvailable = voiceAvailable;
      _status = ConfigureStatus.ready;
    } on Exception {
      _status = ConfigureStatus.unavailable;
    }
    _notify();
  }

  Future<ReadingText?> _loadText() async {
    try {
      return await _readerRepository.loadReadingText(textId);
    } on Exception {
      return null;
    }
  }

  Future<ReadingPreferences?> _readSavedPreferences() async {
    try {
      return await _preferencesStore.read();
    } on Exception {
      return null;
    }
  }

  Future<bool> _probeVoice() async {
    try {
      return await _speechEngine.probe();
    } on Exception {
      return false;
    }
  }

  void selectDuration(int minutes) =>
      _update(_preferences.copyWith(durationMinutes: minutes));

  void selectFont(ReadingFont font) =>
      _update(_preferences.copyWith(font: font));

  void selectSpacing(ReadingSpacing spacing) =>
      _update(_preferences.copyWith(spacing: spacing));

  void selectSpeechRate(double rate) =>
      _update(_preferences.copyWith(speechRate: rate));

  void decreaseFontSize() {
    if (!_preferences.canDecreaseFontSize) return;
    _update(
      _preferences.copyWith(
        fontSize: _preferences.fontSize - ReadingPreferences.fontSizeStep,
      ),
    );
  }

  void increaseFontSize() {
    if (!_preferences.canIncreaseFontSize) return;
    _update(
      _preferences.copyWith(
        fontSize: _preferences.fontSize + ReadingPreferences.fontSizeStep,
      ),
    );
  }

  void setVoiceEnabled(bool enabled) {
    if (!_voiceAvailable) return;
    _update(_preferences.copyWith(voiceEnabled: enabled));
  }

  void setFocusMode(bool enabled) =>
      _update(_preferences.copyWith(focusMode: enabled));

  void applySavedPreferences() {
    final saved = _savedPreferences;
    if (saved == null) return;
    _preferences = saved;
    _notify();
  }

  /// Salva os ajustes como "ajustes de sempre" e devolve a abertura
  /// da Sessão. Falha ao salvar não bloqueia a leitura (RF-29).
  Future<SessionOpening?> start() async {
    final text = _text;
    if (_status != ConfigureStatus.ready || text == null) return null;
    var saveFailed = false;
    try {
      await _preferencesStore.save(_preferences);
      _savedPreferences = _preferences;
    } on Exception {
      saveFailed = true;
    }
    return SessionOpening(
      text: text,
      preferences: _preferences,
      voiceAvailable: _voiceAvailable,
      preferencesSaveFailed: saveFailed,
    );
  }

  void _update(ReadingPreferences preferences) {
    if (preferences == _preferences) return;
    _preferences = preferences;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
