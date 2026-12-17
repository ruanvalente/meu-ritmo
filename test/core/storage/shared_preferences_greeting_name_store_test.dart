import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// A plataforma falsa precisa do tipo da interface para recusar
// escrita/remoção como a plataforma real (retorno false), em vez de
// mascarar a falha com um Exception genérico.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'package:meu_ritmo/src/core/storage/greeting_name_store.dart';
import 'package:meu_ritmo/src/core/storage/shared_preferences_greeting_name_store.dart';

/// Plataforma em memória que pode recusar escrita e/ou remoção
/// retornando `false`, como a plataforma real faz quando determina
/// que guardar/remover falhou.
class _RefusingPreferencesStore extends InMemorySharedPreferencesStore {
  _RefusingPreferencesStore(super.data) : super.withData();

  bool refuseWrites = false;
  bool refuseRemovals = false;
  int writeCount = 0;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    writeCount++;
    if (refuseWrites) return false;
    return super.setValue(valueType, key, value);
  }

  @override
  Future<bool> remove(String key) async {
    if (refuseRemovals) return false;
    return super.remove(key);
  }

  Future<Map<String, Object>> get platformData => getAll();
}

_RefusingPreferencesStore _installPlatform([
  Map<String, Object> values = const {},
]) {
  final platform = _RefusingPreferencesStore({
    for (final entry in values.entries) 'flutter.${entry.key}': entry.value,
  });
  SharedPreferencesStorePlatform.instance = platform;
  SharedPreferences.resetStatic();
  return platform;
}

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

  test('leitura normaliza e limita o valor guardado', () async {
    SharedPreferences.setMockInitialValues({
      'greeting_name_v1': '  Maria\n\tClara\u200B\u202E  ',
    });
    const store = SharedPreferencesGreetingNameStore();

    expect(await store.readGreetingName(), 'Maria Clara');
  });

  test('nome guardado longo é limitado a 30 grafemas ao ler', () async {
    SharedPreferences.setMockInitialValues({'greeting_name_v1': 'a' * 40});
    const store = SharedPreferencesGreetingNameStore();

    expect(await store.readGreetingName(), 'a' * 30);
  });

  test('valor de tipo corrompido conta como sem nome, sem Error', () async {
    SharedPreferences.setMockInitialValues({'greeting_name_v1': 42});
    const store = SharedPreferencesGreetingNameStore();

    expect(await store.readGreetingName(), isNull);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey('greeting_name_v1'), isFalse);
  });

  test('só invisíveis guardados contam como sem nome e são limpos', () async {
    SharedPreferences.setMockInitialValues({
      'greeting_name_v1': '\u200B\u202E\uFEFF',
    });
    const store = SharedPreferencesGreetingNameStore();

    expect(await store.readGreetingName(), isNull);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey('greeting_name_v1'), isFalse);
  });

  test(
    'setString recusado (false) lança a exceção definida, nunca Error',
    () async {
      final platform = _installPlatform()..refuseWrites = true;
      final store = SharedPreferencesGreetingNameStore(
        excludeFromBackup: () async {},
      );

      await expectLater(
        store.saveGreetingName('Maria'),
        throwsA(isA<GreetingNameStorageException>()),
      );
      // Nem a sessão lê o nome que a plataforma recusou guardar.
      expect(await store.readGreetingName(), isNull);
      expect(await platform.platformData, isEmpty);
    },
  );

  test('se excluir do backup falhar, o nome não fica guardado', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesGreetingNameStore(
      excludeFromBackup: () async => throw Exception('backup'),
    );

    await expectLater(
      store.saveGreetingName('Maria'),
      throwsA(isA<GreetingNameStorageException>()),
    );
    expect(await store.readGreetingName(), isNull);
  });

  test(
    'exclusão falha e remoção recusada: esvazia o conteúdo guardado',
    () async {
      final platform = _installPlatform()..refuseRemovals = true;
      final store = SharedPreferencesGreetingNameStore(
        excludeFromBackup: () async => throw Exception('backup'),
      );

      await expectLater(
        store.saveGreetingName('Maria'),
        throwsA(isA<GreetingNameStorageException>()),
      );
      expect(await store.readGreetingName(), isNull);
      // A chave pode ficar, mas sem o nome dentro.
      expect(await platform.platformData, {'flutter.greeting_name_v1': ''});
    },
  );

  test('exclusão, remoção e esvaziamento recusados: exceção honesta', () async {
    final platform = _installPlatform();
    final store = SharedPreferencesGreetingNameStore(
      excludeFromBackup: () async {
        platform
          ..refuseWrites = true
          ..refuseRemovals = true;
        throw Exception('backup');
      },
    );

    await expectLater(
      store.saveGreetingName('Maria'),
      throwsA(
        isA<GreetingNameStorageException>().having(
          (error) => error.message,
          'message',
          contains('pode continuar guardado'),
        ),
      ),
    );
    // Não se finge sucesso: a plataforma ainda tem o nome, e é o
    // próximo arranque (fail-closed) que tenta remover de novo.
    expect(await platform.platformData, {'flutter.greeting_name_v1': 'Maria'});
  });

  group('loadGreetingNameForSession (bootstrap fail-closed)', () {
    test('exclusão confirmada exibe o nome guardado', () async {
      final store = FakeBootstrapStore(name: 'Maria');

      final name = await loadGreetingNameForSession(
        store: store,
        excludeFromBackup: () async {},
      );

      expect(name, 'Maria');
      expect(store.clearCount, 0);
    });

    test('sem nome guardado não chama a exclusão', () async {
      final store = FakeBootstrapStore();
      var exclusionCalled = false;

      final name = await loadGreetingNameForSession(
        store: store,
        excludeFromBackup: () async => exclusionCalled = true,
      );

      expect(name, isNull);
      expect(exclusionCalled, isFalse);
    });

    test(
      'exclusão não confirmada: não exibe e tenta remover o guardado',
      () async {
        final store = FakeBootstrapStore(name: 'Maria');

        final name = await loadGreetingNameForSession(
          store: store,
          excludeFromBackup: () async => throw Exception('backup'),
        );

        expect(name, isNull);
        expect(store.clearCount, 1);
        expect(store.name, isNull);
      },
    );

    test(
      'exclusão e remoção não confirmadas: sessão sem nome, sem fingir',
      () async {
        final store = FakeBootstrapStore(name: 'Maria', clearSucceeds: false);

        final name = await loadGreetingNameForSession(
          store: store,
          excludeFromBackup: () async => throw Exception('backup'),
        );

        expect(name, isNull);
        expect(store.clearCount, 1);
        // O conteúdo continua guardado; o próximo arranque retenta.
        expect(store.name, 'Maria');
      },
    );

    test('falha de leitura abre sem nome', () async {
      final name = await loadGreetingNameForSession(
        store: FakeBootstrapStore(readFails: true),
        excludeFromBackup: () async {},
      );

      expect(name, isNull);
    });
  });
}

class FakeBootstrapStore implements GreetingNameStore {
  FakeBootstrapStore({
    this.name,
    this.clearSucceeds = true,
    this.readFails = false,
  });

  String? name;
  final bool clearSucceeds;
  final bool readFails;
  int clearCount = 0;

  @override
  Future<String?> readGreetingName() async {
    if (readFails) {
      throw const GreetingNameStorageException('leitura falhou');
    }
    return name;
  }

  @override
  Future<void> saveGreetingName(String name) async => this.name = name;

  @override
  Future<bool> clearGreetingName() async {
    clearCount++;
    if (clearSucceeds) name = null;
    return clearSucceeds;
  }
}
