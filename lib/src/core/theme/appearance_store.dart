import 'appearance_preference.dart';

/// Guarda só a escolha de aparência, neste aparelho/navegador.
/// Sem conta, sem envio e sem nenhum dado de leitura.
abstract class AppearanceStore {
  Future<AppearancePreference> read();

  Future<void> save(AppearancePreference preference);
}

class AppearanceStorageException implements Exception {
  const AppearanceStorageException(this.message);

  final String message;

  @override
  String toString() => message;
}
