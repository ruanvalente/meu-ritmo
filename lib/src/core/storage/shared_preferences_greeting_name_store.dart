import 'package:shared_preferences/shared_preferences.dart';

import 'database_backup_exclusion.dart';
import 'greeting_name_store.dart';

class SharedPreferencesGreetingNameStore implements GreetingNameStore {
  const SharedPreferencesGreetingNameStore({
    this.excludeFromBackup = excludePreferencesFromBackup,
  });

  static const String _key = 'greeting_name_v1';

  /// Exclui as preferências do backup do sistema (A-NS-01) depois de
  /// gravar, para a frase "Fica só neste aparelho" ser literal.
  final Future<void> Function() excludeFromBackup;

  @override
  Future<String?> readGreetingName() async {
    final preferences = await SharedPreferences.getInstance();
    final name = preferences.getString(_key);
    if (name == null || name.trim().isEmpty) return null;
    return name;
  }

  @override
  Future<void> saveGreetingName(String name) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(_key, name);
    if (!saved) {
      throw StateError('Não foi possível guardar o nome neste aparelho.');
    }
    try {
      await excludeFromBackup();
    } on Exception {
      await preferences.remove(_key);
      rethrow;
    }
  }
}
