import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/core/greeting/greeting_name_view_model.dart';
import 'package:meu_ritmo/src/core/platform/report_sharer.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_record.dart';
import 'package:meu_ritmo/src/features/progress/viewmodels/progress_view_model.dart';
import 'package:meu_ritmo/src/features/settings/domain/reading_preferences.dart';

import '../../fakes/fake_greeting_name_store.dart';
import '../../fakes/fake_progress.dart';
import '../../fakes/fake_reader.dart';
import '../../fakes/fake_session_repository.dart';
import '../../fakes/fake_text_repository.dart';
import '../../fakes/library_fixtures.dart';

SessionRecord _sessionToday() {
  return SessionRecord(
    id: 'sessao-hoje',
    textId: 'texto-secreto',
    startedAt: DateTime(2026, 12, 17, 9).toUtc(),
    chosenDurationMinutes: 10,
    extensions: 0,
    readSeconds: 600,
    stopBlock: 0,
    stopWord: 0,
    outcome: SessionOutcome.time,
  );
}

void main() {
  late FakeTextRepository texts;
  late FakeSessionRepository sessions;
  late FakeProgressDataEraser eraser;
  late FakeReportSharer sharer;
  late FakeGreetingNameStore nameStore;
  late GreetingNameViewModel greeting;
  late FakeReadingPreferencesStore preferences;

  ProgressViewModel build() {
    return fakeProgressViewModel(
      textRepository: texts,
      sessionRepository: sessions,
      dataEraser: eraser,
      reportSharer: sharer,
      greetingNameViewModel: greeting,
      preferencesStore: preferences,
      clock: () => DateTime(2026, 12, 17, 12),
    );
  }

  setUp(() {
    texts = FakeTextRepository(
      snapshot: librarySnapshot(
        myTexts: [
          libraryText(
            id: 'texto-secreto',
            titulo: 'Título que não sai do aparelho',
            totalTrechos: 40,
            trechosConcluidos: 19,
          ),
        ],
      ),
    );
    sessions = FakeSessionRepository();
    eraser = FakeProgressDataEraser();
    sharer = FakeReportSharer();
    nameStore = FakeGreetingNameStore(name: 'Maria');
    greeting = GreetingNameViewModel(nameStore, initialName: 'Maria');
    preferences = FakeReadingPreferencesStore(
      saved: const ReadingPreferences(),
    );
  });

  test(
    'load agrega e fica pronto; falha vira erro com nova tentativa',
    () async {
      await sessions.saveSession(_sessionToday());
      final viewModel = build();
      await viewModel.load();

      expect(viewModel.status, ProgressStatus.ready);
      expect(viewModel.summary!.weekReadSeconds, 600);
      expect(viewModel.summary!.inProgress.single.titulo, contains('Título'));

      texts.failuresRemaining = 1;
      await viewModel.load();
      expect(viewModel.status, ProgressStatus.error);
      expect(viewModel.summary, isNull);

      await viewModel.load();
      expect(viewModel.status, ProgressStatus.ready);
    },
  );

  test('partilhar só com sessão e sem nome/título no texto', () async {
    final viewModel = build();
    await viewModel.load();
    await viewModel.shareReport();
    expect(sharer.sharedTexts, isEmpty);

    await sessions.saveSession(_sessionToday());
    await viewModel.load();
    await viewModel.shareReport();

    expect(sharer.sharedTexts, hasLength(1));
    expect(sharer.sharedTexts.single, contains('Esta semana: 10 min'));
    expect(sharer.sharedTexts.single, isNot(contains('Maria')));
    expect(sharer.sharedTexts.single, isNot(contains('Título')));
    expect(viewModel.notice, isNull);
  });

  test('cancelar a partilha é silêncio; falhar mostra a frase', () async {
    await sessions.saveSession(_sessionToday());
    final viewModel = build();
    await viewModel.load();

    sharer.outcome = ShareOutcome.cancelled;
    await viewModel.shareReport();
    expect(viewModel.notice, isNull);

    sharer.outcome = ShareOutcome.failed;
    await viewModel.shareReport();
    expect(
      viewModel.notice,
      'Não consegui abrir o compartilhamento. Tente de novo.',
    );

    sharer.fail = true;
    await viewModel.shareReport();
    expect(
      viewModel.notice,
      'Não consegui abrir o compartilhamento. Tente de novo.',
    );
  });

  test('apagar tudo: banco, nome e preferências, nesta ordem', () async {
    await sessions.saveSession(_sessionToday());
    final viewModel = build();
    await viewModel.load();

    expect(await viewModel.eraseAll(), isTrue);
    expect(eraser.calls, 1);
    expect(nameStore.name, isNull);
    expect(greeting.name, isNull);
    expect(preferences.saved, isNull);
    expect(preferences.clears, 1);
    expect(viewModel.notice, 'Seus dados foram apagados deste aparelho.');
  });

  test(
    'falha no banco não apaga nome/preferências nem finge sucesso',
    () async {
      eraser.failuresRemaining = 1;
      final viewModel = build();
      await viewModel.load();

      expect(await viewModel.eraseAll(), isFalse);
      expect(nameStore.name, 'Maria');
      expect(preferences.saved, isNotNull);
      expect(viewModel.notice, 'Não consegui apagar tudo. Tente de novo.');

      expect(await viewModel.eraseAll(), isTrue);
      expect(nameStore.name, isNull);
      expect(preferences.saved, isNull);
    },
  );

  test(
    'falha depois do banco é honesta e tentar de novo é idempotente',
    () async {
      preferences.failClear = true;
      final viewModel = build();
      await viewModel.load();

      expect(await viewModel.eraseAll(), isFalse);
      expect(eraser.calls, 1);
      expect(viewModel.notice, 'Não consegui apagar tudo. Tente de novo.');

      preferences.failClear = false;
      expect(await viewModel.eraseAll(), isTrue);
      expect(eraser.calls, 2);
      expect(preferences.saved, isNull);
    },
  );

  test('nome não confirmado no apagar também é falha honesta', () async {
    nameStore.clearSucceeds = false;
    final viewModel = build();
    await viewModel.load();

    expect(await viewModel.eraseAll(), isFalse);
    expect(preferences.saved, isNotNull);
    expect(viewModel.notice, 'Não consegui apagar tudo. Tente de novo.');
  });
}
