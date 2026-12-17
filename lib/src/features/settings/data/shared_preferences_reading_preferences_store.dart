import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/database_backup_exclusion.dart';
import '../domain/reading_preferences.dart';
import '../domain/reading_preferences_store.dart';

class ReadingPreferencesStorageException implements Exception {
  const ReadingPreferencesStorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SharedPreferencesReadingPreferencesStore
    implements ReadingPreferencesStore {
  const SharedPreferencesReadingPreferencesStore({
    this.excludeFromBackup = excludePreferencesFromBackup,
  });

  static const String _key = 'reading_preferences_v1';

  final Future<void> Function() excludeFromBackup;

  @override
  Future<ReadingPreferences?> read() async {
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.get(_key);
    if (stored is! String) return null;
    Object? decoded;
    try {
      decoded = jsonDecode(stored);
    } on FormatException {
      return null;
    }
    return ReadingPreferences.fromJson(decoded);
  }

  @override
  Future<void> save(ReadingPreferences preferences) async {
    // Excluir antes de gravar: se a exclusão falhar, nada fica
    // guardado sem a promessa de "só neste aparelho".
    await excludeFromBackup();
    final store = await SharedPreferences.getInstance();
    final saved = await store.setString(_key, jsonEncode(preferences.toJson()));
    if (!saved) {
      throw const ReadingPreferencesStorageException(
        'A plataforma recusou guardar os ajustes neste aparelho.',
      );
    }
  }

  @override
  Future<void> clear() async {
    final store = await SharedPreferences.getInstance();
    // `remove` muta o cache antes de a plataforma confirmar, então o
    // cache não prova a remoção: só o retorno da plataforma conta. Se
    // ela não confirmar, sobrescreve com vazio para o conteúdo sumir
    // mesmo que a chave fique; sem confirmação nenhuma, falha honesta
    // em vez de sucesso fingido no apagar (AGENTS.md §6.6).
    if (await store.remove(_key)) return;
    final emptied = await store.setString(_key, '');
    if (!emptied) {
      throw const ReadingPreferencesStorageException(
        'A plataforma recusou apagar os ajustes deste aparelho.',
      );
    }
    await store.remove(_key);
  }
}
