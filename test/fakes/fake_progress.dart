import 'dart:typed_data';

import 'package:meu_ritmo/src/core/greeting/greeting_name_view_model.dart';
import 'package:meu_ritmo/src/core/platform/report_sharer.dart';
import 'package:meu_ritmo/src/features/progress/domain/library_backup.dart';
import 'package:meu_ritmo/src/features/progress/domain/library_files.dart';
import 'package:meu_ritmo/src/features/progress/domain/progress_data_eraser.dart';
import 'package:meu_ritmo/src/features/progress/viewmodels/progress_view_model.dart';

import 'fake_comprehension_repository.dart';
import 'fake_greeting_name_store.dart';
import 'fake_reader.dart';
import 'fake_session_repository.dart';
import 'fake_text_repository.dart';

class FakeReportSharer implements ReportSharer {
  FakeReportSharer({this.outcome = ShareOutcome.shared, this.fail = false});

  ShareOutcome outcome;
  bool fail;
  final List<String> sharedTexts = [];

  @override
  Future<ShareOutcome> shareText(String text) async {
    sharedTexts.add(text);
    if (fail) throw Exception('falha simulada ao partilhar');
    return outcome;
  }
}

class FakeProgressDataEraser implements ProgressDataEraser {
  FakeProgressDataEraser({this.failuresRemaining = 0, this.onErase});

  int failuresRemaining;
  void Function()? onErase;
  int calls = 0;

  @override
  Future<void> eraseProgressData() async {
    calls++;
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw Exception('falha simulada ao apagar');
    }
    onErase?.call();
  }
}

class FakeLibraryBackupStore implements LibraryBackupStore {
  FakeLibraryBackupStore({this.backup, this.failImport = false});

  LibraryBackup? backup;
  bool failImport;
  LibraryBackup? imported;

  @override
  Future<LibraryBackup> exportLibrary() async =>
      backup ??
      LibraryBackup(
        exportedAt: DateTime.utc(2026, 12, 19),
        texts: const [],
        sessions: const [],
        answers: const [],
      );

  @override
  Future<LibraryBackupImportResult> importLibrary(LibraryBackup backup) async {
    if (failImport) throw Exception('falha simulada ao importar');
    imported = backup;
    return LibraryBackupImportResult(
      appliedTexts: backup.texts.length,
      appliedSessions: backup.sessions.length,
      appliedAnswers: backup.answers.length,
    );
  }
}

class FakeLibraryFiles implements LibraryFiles {
  FakeLibraryFiles({this.picked, this.saveResult = true});

  Uint8List? picked;
  bool saveResult;
  String? savedName;
  Uint8List? savedBytes;

  @override
  Future<Uint8List?> pickLibraryFile() async => picked;

  @override
  Future<bool> saveLibraryFile(String fileName, Uint8List bytes) async {
    savedName = fileName;
    savedBytes = bytes;
    return saveResult;
  }
}

/// ViewModel do Progresso com dublês, para navegação e tela.
ProgressViewModel fakeProgressViewModel({
  FakeTextRepository? textRepository,
  FakeSessionRepository? sessionRepository,
  FakeComprehensionRepository? comprehensionRepository,
  FakeProgressDataEraser? dataEraser,
  FakeReportSharer? reportSharer,
  GreetingNameViewModel? greetingNameViewModel,
  FakeReadingPreferencesStore? preferencesStore,
  FakeLibraryBackupStore? backupStore,
  FakeLibraryFiles? libraryFiles,
  DateTime Function()? clock,
}) {
  return ProgressViewModel(
    textRepository: textRepository ?? FakeTextRepository(),
    sessionRepository: sessionRepository ?? FakeSessionRepository(),
    comprehensionRepository:
        comprehensionRepository ?? FakeComprehensionRepository(),
    dataEraser: dataEraser ?? FakeProgressDataEraser(),
    reportSharer: reportSharer ?? FakeReportSharer(),
    greetingNameViewModel:
        greetingNameViewModel ?? GreetingNameViewModel(FakeGreetingNameStore()),
    preferencesStore: preferencesStore ?? FakeReadingPreferencesStore(),
    backupStore: backupStore,
    libraryFiles: libraryFiles,
    clock: clock ?? DateTime.now,
  );
}
