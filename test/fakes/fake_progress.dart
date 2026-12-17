import 'package:meu_ritmo/src/core/greeting/greeting_name_view_model.dart';
import 'package:meu_ritmo/src/core/platform/report_sharer.dart';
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

/// ViewModel do Progresso com dublês, para navegação e tela.
ProgressViewModel fakeProgressViewModel({
  FakeTextRepository? textRepository,
  FakeSessionRepository? sessionRepository,
  FakeComprehensionRepository? comprehensionRepository,
  FakeProgressDataEraser? dataEraser,
  FakeReportSharer? reportSharer,
  GreetingNameViewModel? greetingNameViewModel,
  FakeReadingPreferencesStore? preferencesStore,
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
    clock: clock ?? DateTime.now,
  );
}
