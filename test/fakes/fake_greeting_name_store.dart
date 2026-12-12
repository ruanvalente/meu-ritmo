import 'package:meu_ritmo/src/core/storage/greeting_name_store.dart';

class FakeGreetingNameStore implements GreetingNameStore {
  FakeGreetingNameStore({this.name});

  String? name;
  int saveCount = 0;

  @override
  Future<String?> readGreetingName() async => name;

  @override
  Future<void> saveGreetingName(String name) async {
    saveCount++;
    this.name = name;
  }
}

class FailingGreetingNameStore implements GreetingNameStore {
  @override
  Future<String?> readGreetingName() async {
    throw Exception('leitura falhou');
  }

  @override
  Future<void> saveGreetingName(String name) async {
    throw Exception('escrita falhou');
  }
}
