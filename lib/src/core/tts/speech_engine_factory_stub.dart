import 'speech_engine.dart';
import 'unavailable_speech_engine.dart';

SpeechEngine createSpeechEngine() => const UnavailableSpeechEngine();
