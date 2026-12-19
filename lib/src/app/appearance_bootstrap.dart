import 'package:flutter/foundation.dart';

import '../core/theme/appearance_preference.dart';
import '../core/theme/appearance_store.dart';
import '../core/theme/appearance_view_model.dart';
import '../core/theme/shared_preferences_appearance_store.dart';

/// Aparência lida no bootstrap (#69): a primeira tela já nasce no
/// tema escolhido, sem piscar. Só na web; o nativo segue o sistema,
/// sem seletor nesta etapa. Sem leitura, vale Sistema e o app abre —
/// sem estado de erro.
Future<AppearanceViewModel> loadAppearanceViewModel() async {
  const store = SharedPreferencesAppearanceStore();
  final initial = kIsWeb
      ? await _loadAppearance(store)
      : AppearancePreference.system;
  return AppearanceViewModel(store, initial: initial);
}

Future<AppearancePreference> _loadAppearance(AppearanceStore store) async {
  try {
    return await store.read();
  } on Exception {
    return AppearancePreference.system;
  }
}
