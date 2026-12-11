import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/library/viewmodels/library_view_model.dart';

import '../../fakes/fake_text_repository.dart';
import '../../fakes/library_fixtures.dart';

void main() {
  group('LibraryViewModel', () {
    test('começa carregando e fica pronto após load', () async {
      final repository = FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(2)),
      );
      final viewModel = LibraryViewModel(repository);

      expect(viewModel.status, LibraryStatus.loading);

      await viewModel.load();

      expect(viewModel.status, LibraryStatus.ready);
      expect(viewModel.snapshot, isNotNull);
      expect(viewModel.snapshot!.readyTexts, hasLength(2));
    });

    test('exceção vira estado de erro sem lançar', () async {
      final repository = FakeTextRepository(failuresRemaining: 1);
      final viewModel = LibraryViewModel(repository);

      await viewModel.load();

      expect(viewModel.status, LibraryStatus.error);
      expect(viewModel.snapshot, isNull);
      expect(viewModel.errorMessage, isNotNull);
    });

    test('retry após falha carrega com sucesso', () async {
      final repository = FakeTextRepository(
        snapshot: librarySnapshot(readyTexts: readyFixtures(1)),
        failuresRemaining: 1,
      );
      final viewModel = LibraryViewModel(repository);

      await viewModel.load();
      expect(viewModel.status, LibraryStatus.error);

      await viewModel.load();
      expect(viewModel.status, LibraryStatus.ready);
    });

    test('duas chamadas concorrentes fazem uma só consulta', () async {
      final repository = FakeTextRepository();
      final viewModel = LibraryViewModel(repository);

      await Future.wait([viewModel.load(), viewModel.load()]);

      expect(repository.calls, 1);
      expect(viewModel.status, LibraryStatus.ready);
    });

    test('listas visíveis limitam a 3 até expandir', () async {
      final repository = FakeTextRepository(
        snapshot: librarySnapshot(
          myTexts: myFixtures(5),
          readyTexts: readyFixtures(5),
        ),
      );
      final viewModel = LibraryViewModel(repository);
      await viewModel.load();

      expect(viewModel.visibleMyTexts, hasLength(3));
      expect(viewModel.visibleReadyTexts, hasLength(3));

      viewModel.expandMyTexts();
      expect(viewModel.visibleMyTexts, hasLength(5));
      expect(viewModel.visibleReadyTexts, hasLength(3));

      viewModel.expandReadyTexts();
      expect(viewModel.visibleReadyTexts, hasLength(5));
    });

    test('reload volta a mostrar 3 por lista', () async {
      final repository = FakeTextRepository(
        snapshot: librarySnapshot(
          myTexts: myFixtures(5),
          readyTexts: readyFixtures(5),
        ),
      );
      final viewModel = LibraryViewModel(repository);
      await viewModel.load();
      viewModel.expandMyTexts();
      viewModel.expandReadyTexts();
      expect(viewModel.visibleMyTexts, hasLength(5));

      await viewModel.load();

      expect(viewModel.showAllMyTexts, isFalse);
      expect(viewModel.showAllReadyTexts, isFalse);
      expect(viewModel.visibleMyTexts, hasLength(3));
      expect(viewModel.visibleReadyTexts, hasLength(3));
    });

    test('load e expand notificam os ouvintes', () async {
      final repository = FakeTextRepository(
        snapshot: librarySnapshot(
          myTexts: myFixtures(5),
          readyTexts: readyFixtures(5),
        ),
      );
      final viewModel = LibraryViewModel(repository);
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      await viewModel.load();
      expect(notifications, 2);

      viewModel.expandMyTexts();
      expect(notifications, 3);

      viewModel.expandReadyTexts();
      expect(notifications, 4);
    });

    test('não notifica depois de dispose', () async {
      final repository = FakeTextRepository();
      final viewModel = LibraryViewModel(repository);
      var notifications = 0;
      viewModel.addListener(() => notifications++);
      viewModel.dispose();

      await viewModel.load();
      viewModel.expandMyTexts();

      expect(notifications, 0);
    });
  });
}
