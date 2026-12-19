import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:meu_ritmo/src/app/theme/app_theme.dart';
import 'package:meu_ritmo/src/core/design/responsive_layout.dart';
import 'package:meu_ritmo/src/core/greeting/greeting_name_view_model.dart';
import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_record.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_record.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/progress/presentation/progress_screen.dart';
import 'package:meu_ritmo/src/features/progress/viewmodels/progress_view_model.dart';

import '../../fakes/fake_comprehension_repository.dart';
import '../../fakes/fake_greeting_name_store.dart';
import '../../fakes/fake_progress.dart';
import '../../fakes/fake_session_repository.dart';
import '../../fakes/fake_text_repository.dart';
import '../../fakes/library_fixtures.dart';

SessionRecord _session(String id, DateTime local, int seconds) {
  return SessionRecord(
    id: id,
    textId: 'apostila',
    startedAt: local.toUtc(),
    chosenDurationMinutes: 10,
    extensions: 0,
    readSeconds: seconds,
    stopBlock: 0,
    stopWord: 0,
    outcome: SessionOutcome.time,
  );
}

ProgressViewModel _viewModel() {
  final sessions = FakeSessionRepository()
    ..saveSession(_session('hoje', DateTime(2026, 12, 17, 9), 1800));
  final answers = FakeComprehensionRepository()
    ..saveAnswer(
      ComprehensionRecord(
        sessionId: 'hoje',
        textId: 'apostila',
        blockOrder: 0,
        answer: ComprehensionAnswer.understood,
        presentedAt: DateTime.utc(2026, 12, 17, 12),
        updatedAt: DateTime.utc(2026, 12, 17, 12),
      ),
      session: _session('hoje', DateTime(2026, 12, 17, 9), 1800),
    );
  final nameStore = FakeGreetingNameStore(name: 'Maria');
  return fakeProgressViewModel(
    textRepository: FakeTextRepository(
      snapshot: librarySnapshot(
        myTexts: [
          libraryText(
            id: 'apostila',
            titulo: 'Apostila de história',
            origem: TextOrigin.pasted,
            totalTrechos: 40,
            trechosConcluidos: 12,
            lastReadAt: DateTime.utc(2026, 12, 17),
          ),
        ],
      ),
    ),
    sessionRepository: sessions,
    comprehensionRepository: answers,
    dataEraser: FakeProgressDataEraser(),
    reportSharer: FakeReportSharer(),
    greetingNameViewModel: GreetingNameViewModel(
      nameStore,
      initialName: 'Maria',
    ),
    clock: () => DateTime(2026, 12, 17, 12),
  );
}

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required bool isWeb,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 2400);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: ResponsiveColumn(
        isWeb: isWeb,
        child: ProgressScreen(viewModel: _viewModel(), isWeb: isWeb),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('desktop web: compreensão e dias lado a lado nos 720', (
    tester,
  ) async {
    await _pump(tester, width: 1440, isWeb: true);

    final comprehension = tester.getTopLeft(
      find.text('Como foi a compreensão'),
    );
    final days = tester.getTopLeft(find.text('Dias com leitura'));
    expect(days.dy, comprehension.dy);
    expect(days.dx, greaterThan(comprehension.dx));
    expect(comprehension.dx, greaterThanOrEqualTo((1440 - 720) / 2));

    final share = tester.getCenter(
      find.text('Compartilhar relatório simples'),
    );
    final erase = tester.getCenter(find.text('Apagar meus dados'));
    expect(erase.dy, closeTo(share.dy, 2));
    expect(erase.dx, greaterThan(share.dx));
    expect(find.textContaining('12 de 40 trechos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('celular web: empilhado como no app', (tester) async {
    await _pump(tester, width: 390, isWeb: true);

    final comprehension = tester.getTopLeft(
      find.text('Como foi a compreensão'),
    );
    final days = tester.getTopLeft(find.text('Dias com leitura'));
    expect(days.dy, greaterThan(comprehension.dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('nativo largo: empilhado, sem pares da web', (tester) async {
    await _pump(tester, width: 1440, isWeb: false);

    final comprehension = tester.getTopLeft(
      find.text('Como foi a compreensão'),
    );
    final days = tester.getTopLeft(find.text('Dias com leitura'));
    expect(days.dy, greaterThan(comprehension.dy));
    expect(tester.takeException(), isNull);
  });
}
