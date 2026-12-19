import 'package:shared_preferences/shared_preferences.dart';

import 'appearance_preference.dart';
import 'appearance_store.dart';

class SharedPreferencesAppearanceStore implements AppearanceStore {
  const SharedPreferencesAppearanceStore();

  /// A casca web (web/index.html) lê esta chave no `localStorage`
  /// antes da primeira pintura, com o prefixo e o formato JSON do
  /// `shared_preferences` na web: `flutter.appearance_preference_v1`
  /// guardando `"system"`/`"light"`/`"dark"`. Mudar a chave ou os
  /// valores exige mudar a casca junto — o teste da casca amarra os
  /// dois lados.
  static const String storageKey = 'appearance_preference_v1';

  @override
  Future<AppearancePreference> read() async {
    final preferences = await SharedPreferences.getInstance();
    // get() + teste de valor: dado corrompido conta como Sistema,
    // sem o TypeError que getString lançaria no cast.
    return AppearancePreference.fromStoredValue(preferences.get(storageKey));
  }

  @override
  Future<void> save(AppearancePreference preference) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      storageKey,
      preference.storedValue,
    );
    if (!saved) {
      throw const AppearanceStorageException(
        'O navegador recusou guardar a aparência neste aparelho.',
      );
    }
  }
}
