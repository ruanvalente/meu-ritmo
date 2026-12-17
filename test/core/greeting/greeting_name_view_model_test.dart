import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/core/greeting/greeting_name_view_model.dart';

import '../../fakes/fake_greeting_name_store.dart';

void main() {
  test('começa sem nome e guarda o nome normalizado', () async {
    final store = FakeGreetingNameStore();
    final viewModel = GreetingNameViewModel(store);

    expect(viewModel.name, isNull);

    await viewModel.saveName('  Maria   Clara ');

    expect(viewModel.name, 'Maria Clara');
    expect(store.name, 'Maria Clara');
    expect(store.saveCount, 1);
  });

  test('vazio ou só espaços não escreve nada', () async {
    final store = FakeGreetingNameStore();
    final viewModel = GreetingNameViewModel(store);

    await viewModel.saveName('');
    await viewModel.saveName('   ');

    expect(viewModel.name, isNull);
    expect(store.name, isNull);
    expect(store.saveCount, 0);
  });

  test('falha de gravação não lança e o estado fica sem nome', () async {
    final viewModel = GreetingNameViewModel(FailingGreetingNameStore());

    await viewModel.saveName('Maria');

    expect(viewModel.name, isNull);
  });

  test('nome inicial do bootstrap já nasce na saudação', () {
    final viewModel = GreetingNameViewModel(
      FakeGreetingNameStore(name: 'Maria'),
      initialName: 'Maria',
    );

    expect(viewModel.name, 'Maria');
  });

  group('editar/apagar no Progresso (MR-09, RF-MR09-08)', () {
    test('updateName normaliza, guarda e reflete no estado', () async {
      final store = FakeGreetingNameStore(name: 'Maria');
      final viewModel = GreetingNameViewModel(store, initialName: 'Maria');

      expect(await viewModel.updateName('  Maria   Clara '), isTrue);
      expect(viewModel.name, 'Maria Clara');
      expect(store.name, 'Maria Clara');
    });

    test('updateName vazio não escreve e devolve false', () async {
      final store = FakeGreetingNameStore(name: 'Maria');
      final viewModel = GreetingNameViewModel(store, initialName: 'Maria');

      expect(await viewModel.updateName('   '), isFalse);
      expect(viewModel.name, 'Maria');
      expect(store.saveCount, 0);
    });

    test(
      'updateName com falha é visível e limpa o nome exibido (fail-closed)',
      () async {
        final viewModel = GreetingNameViewModel(
          FailingGreetingNameStore(),
          initialName: 'Maria',
        );

        expect(await viewModel.updateName('João'), isFalse);
        // O store tentou remover o nome guardado na falha; exibir o
        // anterior violaria o fail-closed do AGENTS.md §6.2.
        expect(viewModel.name, isNull);
      },
    );

    test(
      'clearName apaga só o nome e volta a saudação para sem nome',
      () async {
        final store = FakeGreetingNameStore(name: 'Maria');
        final viewModel = GreetingNameViewModel(store, initialName: 'Maria');

        expect(await viewModel.clearName(), isTrue);
        expect(viewModel.name, isNull);
        expect(store.name, isNull);
      },
    );

    test('clearName sem remoção confirmada devolve false e mantém', () async {
      final store = FakeGreetingNameStore(name: 'Maria', clearSucceeds: false);
      final viewModel = GreetingNameViewModel(store, initialName: 'Maria');

      expect(await viewModel.clearName(), isFalse);
      expect(viewModel.name, 'Maria');
    });
  });
}
