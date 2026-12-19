import 'dart:async';
import 'dart:typed_data';

import 'package:meu_ritmo/src/core/platform/report_sharer.dart';
import 'package:meu_ritmo/src/core/tts/speech_engine.dart';
import 'package:meu_ritmo/src/features/import/domain/import_files.dart';

/// Bordas falsas mínimas dos testes de integração (ADR-0011): só o
/// que depende do aparelho e não pode ser afirmado em emulador ou
/// simulador. Banco e preferências são os reais.
class FakeSpeechEngine implements SpeechEngine {
  final _events = StreamController<SpeechEvent>.broadcast();

  @override
  Stream<SpeechEvent> get events => _events.stream;

  @override
  Future<bool> probe() async => false;

  @override
  Future<bool> speak({
    required String text,
    required int baseOffset,
    required double rate,
    required int generation,
  }) async => false;

  @override
  Future<void> stop() async {}
}

class FakeImportFiles implements ImportFiles {
  @override
  Future<String?> openPdf() async => null;

  @override
  Future<String> readPdfBytes(Uint8List bytes) async =>
      throw const ImportFileException(ImportFileIssue.unsupportedPdf);

  @override
  Future<String?> photographPage() async => null;
}

class FakeReportSharer implements ReportSharer {
  final sharedTexts = <String>[];

  @override
  Future<ShareOutcome> shareText(String text) async {
    sharedTexts.add(text);
    return ShareOutcome.shared;
  }
}

/// Relógio monotônico falso do `SessionTimer`: o tempo da sessão
/// só anda quando o teste manda, sem esperar minutos reais.
class FakeClock {
  Duration _now = Duration.zero;

  Duration call() => _now;

  void advance(Duration duration) => _now += duration;
}
