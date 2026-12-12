import 'package:meu_ritmo/src/core/storage/greeting_name_store.dart';

class FakeGreetingNameStore implements GreetingNameStore {
  FakeGreetingNameStore({this.name, this.clearSucceeds = true});

  String? name;
  int saveCount = 0;
  int clearCount = 0;
  bool clearSucceeds;

  @override
  Future<String?> readGreetingName() async => name;

  @override
  Future<void> saveGreetingName(String name) async {
    saveCount++;
    this.name = name;
  }

  @override
  Future<bool> clearGreetingName() async {
    clearCount++;
    if (clearSucceeds) name = null;
    return clearSucceeds;
  }
}

/// Falha com o tipo real do contrato, como o store de produção quando a
/// plataforma recusa a escrita — nunca um Exception genérico.
class FailingGreetingNameStore implements GreetingNameStore {
  @override
  Future<String?> readGreetingName() async {
    throw const GreetingNameStorageException('leitura falhou');
  }

  @override
  Future<void> saveGreetingName(String name) async {
    throw const GreetingNameStorageException('escrita falhou');
  }

  @override
  Future<bool> clearGreetingName() async => false;
}
