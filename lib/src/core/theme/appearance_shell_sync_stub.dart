import 'appearance_preference.dart';

/// Fora da web não há casca de navegador para sincronizar: o tema
/// do app já é toda a superfície.
typedef AppearanceShellSync = void Function(AppearancePreference preference);

AppearanceShellSync createAppearanceShellSync() => _nothingToSync;

void _nothingToSync(AppearancePreference preference) {}
