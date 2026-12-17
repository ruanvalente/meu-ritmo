import 'dart:async';

import 'package:meu_ritmo/src/core/tts/speech_engine.dart';
import 'package:meu_ritmo/src/features/library/domain/reading_progress.dart';
import 'package:meu_ritmo/src/features/reader/domain/reading_text.dart';
import 'package:meu_ritmo/src/features/reader/domain/reading_text_repository.dart';
import 'package:meu_ritmo/src/features/settings/domain/reading_preferences.dart';
import 'package:meu_ritmo/src/features/settings/domain/reading_preferences_store.dart';

ReadingText readingTextFixture({
  String id = 'texto',
  String title = 'Um texto',
  List<String> blocks = const [
    'Primeiro trecho com algumas palavras.',
    'Segundo trecho também tem palavras aqui.',
    'Terceiro trecho fecha o texto todo.',
  ],
  int blockPosition = 0,
  int wordPosition = 0,
  int completed = 0,
  bool opened = false,
  int totalMinutes = 2,
}) {
  return ReadingText(
    id: id,
    title: title,
    blocks: [
      for (var index = 0; index < blocks.length; index++)
        ReadingBlock(
          order: index,
          content: blocks[index],
          wordCount: blocks[index].split(' ').length,
        ),
    ],
    blockPosition: blockPosition,
    wordPosition: wordPosition,
    progress: ReadingProgress.from(
      total: blocks.length,
      completedWatermark: completed,
      blockPosition: blockPosition,
      opened: opened || completed > 0,
    ),
    totalMinutes: totalMinutes,
  );
}

class FakeReadingTextRepository implements ReadingTextRepository {
  FakeReadingTextRepository({ReadingText? text, this.fail = false})
    : text = text ?? readingTextFixture();

  ReadingText text;
  bool fail;

  @override
  Future<ReadingText> loadReadingText(String textId) async {
    if (fail) throw const ReadingTextUnavailableException();
    return text;
  }
}

class FakeReadingPreferencesStore implements ReadingPreferencesStore {
  FakeReadingPreferencesStore({
    this.saved,
    this.failSave = false,
    this.failClear = false,
  });

  ReadingPreferences? saved;
  bool failSave;
  bool failClear;
  int saves = 0;
  int clears = 0;

  @override
  Future<ReadingPreferences?> read() async => saved;

  @override
  Future<void> save(ReadingPreferences preferences) async {
    saves++;
    if (failSave) throw Exception('falha simulada ao salvar');
    saved = preferences;
  }

  @override
  Future<void> clear() async {
    clears++;
    if (failClear) throw Exception('falha simulada ao apagar');
    saved = null;
  }
}

/// Voz dublê roteirizada: o teste emite fronteiras, conclusão e
/// falha na geração corrente (ou numa velha, para o descarte).
class FakeSpeechEngine implements SpeechEngine {
  FakeSpeechEngine({this.available = true, this.startResult = true});

  bool available;
  bool startResult;
  int probes = 0;
  int stops = 0;

  /// Quando posto, a próxima sondagem só conclui quando o teste liberar.
  Completer<bool>? probeGate;

  /// Quando posto, a próxima fala só "começa" quando o teste liberar:
  /// reproduz a pausa durante o setup assíncrono do motor.
  Completer<bool>? speakGate;

  /// Quando posto, a próxima parada só conclui quando o teste liberar:
  /// reproduz o motor demorando a parar (`stop()` pendente).
  Completer<void>? stopGate;
  final List<({String text, int baseOffset, double rate, int generation})>
  spoken = [];

  final StreamController<SpeechEvent> _events =
      StreamController<SpeechEvent>.broadcast();

  int get generation => spoken.isEmpty ? -1 : spoken.last.generation;

  @override
  Stream<SpeechEvent> get events => _events.stream;

  @override
  Future<bool> probe() async {
    probes++;
    final gate = probeGate;
    if (gate != null) {
      probeGate = null;
      return gate.future;
    }
    return available;
  }

  @override
  Future<bool> speak({
    required String text,
    required int baseOffset,
    required double rate,
    required int generation,
  }) async {
    spoken.add((
      text: text,
      baseOffset: baseOffset,
      rate: rate,
      generation: generation,
    ));
    final gate = speakGate;
    if (gate != null) {
      speakGate = null;
      return gate.future;
    }
    return startResult;
  }

  @override
  Future<void> stop() async {
    stops++;
    final gate = stopGate;
    if (gate != null) {
      stopGate = null;
      await gate.future;
    }
  }

  void emitBoundary(int start, int end, {int? generation}) {
    _events.add(SpeechWordBoundary(generation ?? this.generation, start, end));
  }

  void emitCompleted({int? generation}) {
    _events.add(SpeechCompleted(generation ?? this.generation));
  }

  void emitFailed({int? generation}) {
    _events.add(SpeechFailed(generation ?? this.generation));
  }
}
