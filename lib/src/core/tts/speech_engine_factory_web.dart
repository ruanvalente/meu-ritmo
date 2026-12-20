import 'lazy_speech_engine.dart';
import 'speech_engine.dart';
import 'web_speech_engine.dart';

/// Voz do navegador só local pt-BR (#67), criada preguiçosamente
/// na primeira abertura de Configurar Leitura.
SpeechEngine createSpeechEngine() => LazySpeechEngine(WebSpeechEngine.new);
