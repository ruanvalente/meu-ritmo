import 'package:material_ui/material_ui.dart';

/// Escolha de aparência da versão web (issue #69, D-WEB-08):
/// [system] é o padrão da primeira visita e segue o aparelho/
/// navegador; [light]/[dark] fixam a escolha naquele navegador,
/// sem conta e sem envio. Voltar a [system] devolve a decisão
/// ao aparelho.
enum AppearancePreference {
  system('Sistema', 'system'),
  light('Claro', 'light'),
  dark('Escuro', 'dark');

  const AppearancePreference(this.label, this.storedValue);

  /// Rótulo pt-BR do seletor, sempre junto do ícone.
  final String label;

  /// Valor gravado localmente; a casca web lê o mesmo valor antes
  /// da primeira pintura (web/index.html, sem flash).
  final String storedValue;

  ThemeMode get themeMode => switch (this) {
    AppearancePreference.system => ThemeMode.system,
    AppearancePreference.light => ThemeMode.light,
    AppearancePreference.dark => ThemeMode.dark,
  };

  /// Leitura defensiva: valor ausente ou desconhecido é [system],
  /// o padrão — nunca um erro na abertura.
  static AppearancePreference fromStoredValue(Object? value) {
    for (final preference in values) {
      if (preference.storedValue == value) return preference;
    }
    return AppearancePreference.system;
  }
}
