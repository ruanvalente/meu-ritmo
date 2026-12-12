import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:meu_ritmo/src/core/storage/shared_preferences_greeting_name_store.dart';

void main() {
  test('ausência da chave é sem nome e nada é gravado ao ler', () async {
    SharedPreferences.setMockInitialValues({});
    const store = SharedPreferencesGreetingNameStore();

    expect(await store.readGreetingName(), isNull);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey('greeting_name_v1'), isFalse);
  });

  test('grava e lê o nome na chave greeting_name_v1', () async {
    SharedPreferences.setMockInitialValues({});
    var excluded = false;
    final store = SharedPreferencesGreetingNameStore(
      excludeFromBackup: () async => excluded = true,
    );

    await store.saveGreetingName('Maria Clara');

    expect(await store.readGreetingName(), 'Maria Clara');
    expect(excluded, isTrue);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('greeting_name_v1'), 'Maria Clara');
  });

  test('valor vazio guardado conta como sem nome', () async {
    SharedPreferences.setMockInitialValues({'greeting_name_v1': '  '});
    const store = SharedPreferencesGreetingNameStore();

    expect(await store.readGreetingName(), isNull);
  });

  test('se excluir do backup falhar, o nome não fica guardado', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesGreetingNameStore(
      excludeFromBackup: () async => throw Exception('backup'),
    );

    await expectLater(store.saveGreetingName('Maria'), throwsException);
    expect(await store.readGreetingName(), isNull);
  });
}
