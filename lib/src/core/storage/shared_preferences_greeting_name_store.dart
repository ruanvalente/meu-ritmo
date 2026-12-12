import 'package:shared_preferences/shared_preferences.dart';

import '../text/greeting.dart';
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
    // get() + teste de tipo: valor corrompido de outro tipo conta como
    // sem nome, sem o TypeError (Error) que getString lançaria no cast.
    final stored = preferences.get(_key);
    if (stored is! String) {
      if (stored != null) await _clear(preferences);
      return null;
    }
    final normalized = normalizeGreetingName(stored);
    if (normalized == null && stored.isNotEmpty) {
      // Só invisíveis/controles guardados: não é nome exibível.
      await _clear(preferences);
    }
    return normalized;
  }

  @override
  Future<void> saveGreetingName(String name) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(_key, name);
    if (!saved) {
      // A plataforma recusou a escrita, mas o cache em memória já tem o
      // valor: limpar para a sessão não ler um nome não guardado.
      await _clear(preferences);
      throw const GreetingNameStorageException(
        'A plataforma recusou guardar o nome neste aparelho.',
      );
    }
    try {
      await excludeFromBackup();
    } on Exception {
      // Fail-closed: sem exclusão de backup confirmada, o nome não fica
      // guardado. Se remover/esvaziar também não confirmar, a exceção
      // registra isso — nunca se finge que apagou.
      final cleared = await _clear(preferences);
      throw GreetingNameStorageException(
        cleared
            ? 'Exclusão do backup não confirmada; nome removido.'
            : 'Exclusão do backup e remoção não confirmadas; '
                  'o nome pode continuar guardado sem exclusão.',
      );
    }
  }

  @override
  Future<bool> clearGreetingName() async {
    final preferences = await SharedPreferences.getInstance();
    return _clear(preferences);
  }

  /// Remove a chave; se a remoção não confirmar, sobrescreve com vazio
  /// para o conteúdo sumir mesmo que a chave fique. Só retorna `true`
  /// com remoção ou esvaziamento confirmado pela plataforma.
  Future<bool> _clear(SharedPreferences preferences) async {
    try {
      if (await preferences.remove(_key)) return true;
    } on Exception {
      // Tenta esvaziar abaixo.
    }
    final emptied = await _trySetEmpty(preferences);
    if (!emptied) return false;
    try {
      await preferences.remove(_key);
    } on Exception {
      // O conteúdo já sumiu; a chave vazia restante é inofensiva.
    }
    return true;
  }

  Future<bool> _trySetEmpty(SharedPreferences preferences) async {
    try {
      return await preferences.setString(_key, '');
    } on Exception {
      return false;
    }
  }
}
