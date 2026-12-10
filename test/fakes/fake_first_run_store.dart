import 'package:meu_ritmo/src/core/storage/first_run_store.dart';

class FakeFirstRunStore implements FirstRunStore {
  FakeFirstRunStore({this.seen = false});

  bool seen;

  @override
  Future<bool> hasSeenOnboarding() async => seen;

  @override
  Future<void> markOnboardingSeen() async {
    seen = true;
  }
}

class ThrowingFirstRunStore implements FirstRunStore {
  @override
  Future<bool> hasSeenOnboarding() async {
    throw Exception('leitura falhou');
  }

  @override
  Future<void> markOnboardingSeen() async {
    throw Exception('escrita falhou');
  }
}
