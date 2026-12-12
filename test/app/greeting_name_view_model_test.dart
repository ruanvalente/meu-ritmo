import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/app/greeting_name_view_model.dart';

import '../fakes/fake_greeting_name_store.dart';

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
}
