import 'reading_preferences.dart';

/// Preferências de leitura globais, guardadas só neste aparelho.
abstract class ReadingPreferencesStore {
  /// `null` quando nunca salvou ou o guardado está corrompido.
  Future<ReadingPreferences?> read();

  /// Lança quando a plataforma recusa a escrita: quem chama decide a
  /// nova tentativa, sem fingir que salvou.
  Future<void> save(ReadingPreferences preferences);

  /// Apaga os ajustes guardados ("Apagar meus dados", MR-09).
  /// Lança quando a plataforma recusa, sem fingir que apagou.
  Future<void> clear();
}
