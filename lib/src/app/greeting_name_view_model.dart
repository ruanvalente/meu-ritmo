import 'package:material_ui/material_ui.dart';

import '../core/storage/greeting_name_store.dart';
import '../core/text/greeting.dart';

/// Dono do nome opcional da saudação (estado do app, não da biblioteca):
/// o Onboarding escreve, a Home lê como [ValueListenable], e
/// Progresso/Relatório editará na MR-09.
class GreetingNameViewModel extends ValueNotifier<String?> {
  GreetingNameViewModel(this._store, {String? initialName})
    : super(initialName == null ? null : normalizeGreetingName(initialName));

  final GreetingNameStore _store;

  String? get name => value;

  /// Guarda o nome informado no "Começar". Vazio/só espaços não escreve
  /// nada. Falha de gravação nunca bloqueia a entrada nem mostra erro:
  /// o estado em memória fica sem nome, honesto com o que foi guardado.
  /// O store sinaliza falha confirmada com [GreetingNameStorageException]
  /// (Exception); um [Error] inesperado propaga, mas o Onboarding entra
  /// na mesma pelo `finally` de `_enter`.
  Future<void> saveName(String rawName) async {
    final normalized = normalizeGreetingName(rawName);
    if (normalized == null) return;
    try {
      await _store.saveGreetingName(normalized);
    } on Exception {
      return;
    }
    value = normalized;
  }
}
