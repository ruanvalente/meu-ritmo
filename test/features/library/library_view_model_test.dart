import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/library/domain/library_filter.dart';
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

  group('busca local e chips (G-NI-03/G-NI-04)', () {
    Future<LibraryViewModel> loadedViewModel() async {
      final viewModel = LibraryViewModel(
        FakeTextRepository(
          snapshot: librarySnapshot(
            myTexts: [
              libraryText(id: 'meu-1', titulo: 'O pão na cozinha'),
              libraryText(id: 'meu-2', titulo: 'Meu diário'),
              libraryText(id: 'meu-3', titulo: 'Pão de queijo'),
              libraryText(id: 'meu-4', titulo: 'Pão caseiro'),
              libraryText(id: 'meu-5', titulo: 'Pão integral'),
            ],
            readyTexts: [
              libraryText(id: 'pronto-1', titulo: 'A Cigarra e a Formiga'),
              libraryText(id: 'pronto-2', titulo: 'A Tartaruga'),
            ],
            continueText: libraryText(
              id: 'continuar',
              titulo: 'A Cigarra e a Formiga',
              totalTrechos: 40,
              trechosConcluidos: 18,
              posicaoBloco: 18,
              minutosRestantes: 11,
              minutosTotais: 20,
            ),
          ),
        ),
      );
      await viewModel.load();
      return viewModel;
    }

    test('busca filtra as três prateleiras, sem acento nem caixa', () async {
      final viewModel = await loadedViewModel();

      viewModel.setSearchQuery('PAO');
      expect(viewModel.filteredMyTexts, hasLength(4));
      expect(viewModel.filteredReadyTexts, isEmpty);
      expect(viewModel.filteredContinueText, isNull);

      viewModel.setSearchQuery('cigarra');
      expect(viewModel.filteredReadyTexts, hasLength(1));
      expect(viewModel.filteredContinueText?.id, 'continuar');
      expect(viewModel.hasNoSearchResults, isFalse);
    });

    test('com busca, o teto de expansão não esconde resultado', () async {
      final viewModel = await loadedViewModel();
      expect(viewModel.visibleMyTexts, hasLength(3));

      viewModel.setSearchQuery('pão');
      expect(viewModel.visibleMyTexts, hasLength(4));

      viewModel.clearSearch();
      expect(viewModel.visibleMyTexts, hasLength(3));
      expect(viewModel.searchQuery, '');
    });

    test('limpar restaura a expansão anterior', () async {
      final viewModel = await loadedViewModel();
      viewModel.expandMyTexts();
      viewModel.setSearchQuery('diário');
      expect(viewModel.visibleMyTexts, hasLength(1));

      viewModel.clearSearch();
      expect(viewModel.showAllMyTexts, isTrue);
      expect(viewModel.visibleMyTexts, hasLength(5));
    });

    test('busca e chip combinam; nada encontrado é dentro do chip', () async {
      final viewModel = await loadedViewModel();

      viewModel.selectFilter(LibraryFilter.myTexts);
      viewModel.setSearchQuery('cigarra');
      expect(viewModel.hasNoSearchResults, isTrue);

      viewModel.selectFilter(LibraryFilter.all);
      expect(viewModel.hasNoSearchResults, isFalse);

      viewModel.setSearchQuery('inexistente');
      expect(viewModel.hasNoSearchResults, isTrue);
    });

    test('load limpa busca e volta o chip para Todos', () async {
      final viewModel = await loadedViewModel();
      viewModel.selectFilter(LibraryFilter.readyTexts);
      viewModel.setSearchQuery('cigarra');

      await viewModel.load();

      expect(viewModel.searchQuery, '');
      expect(viewModel.filter, LibraryFilter.all);
      expect(viewModel.visibleReadyTexts, hasLength(2));
    });

    test('mesma busca ou mesmo chip não notifica de novo', () async {
      final viewModel = await loadedViewModel();
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      viewModel.setSearchQuery('pão');
      viewModel.setSearchQuery('pão');
      viewModel.selectFilter(LibraryFilter.myTexts);
      viewModel.selectFilter(LibraryFilter.myTexts);

      expect(notifications, 2);
    });
  });
}
