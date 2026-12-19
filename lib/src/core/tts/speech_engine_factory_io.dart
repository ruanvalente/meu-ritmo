import 'flutter_tts_speech_engine.dart';
import 'lazy_speech_engine.dart';
import 'speech_engine.dart';

/// Preguiçoso: o motor só nasce na primeira abertura de Configurar
/// Leitura; abrir o app/Home não inicializa TTS.
SpeechEngine createSpeechEngine() =>
    LazySpeechEngine(FlutterTtsSpeechEngine.new);
