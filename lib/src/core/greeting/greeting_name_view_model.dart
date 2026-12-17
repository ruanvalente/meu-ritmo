import 'package:material_ui/material_ui.dart';

import '../storage/greeting_name_store.dart';
import '../text/greeting.dart';

/// Dono do nome opcional da saudação (estado compartilhado em
/// `core/greeting/`, fora de `src/app/` para nenhuma feature importar
/// de `app/`): o Onboarding escreve, a Home lê como [ValueListenable]
/// e Progresso/Relatório edita/apaga (MR-09).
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

  /// Edita o nome em Progresso/Relatório (RF-MR09-08): mesma
  /// normalização do Onboarding, mas a falha é visível — devolve
  /// `false`, sem fingir sucesso. Na falha o store já tentou
  /// remover/esvaziar o nome guardado (fail-closed, AGENTS.md §6.2),
  /// então o nome exibido também sai: manter o anterior mostraria
  /// nesta sessão um nome que já não está guardado nem com exclusão
  /// de backup confirmada. Vazio não escreve nada: apagar é a ação
  /// própria [clearName].
  Future<bool> updateName(String rawName) async {
    final normalized = normalizeGreetingName(rawName);
    if (normalized == null) return false;
    try {
      await _store.saveGreetingName(normalized);
    } on Exception {
      value = null;
      return false;
    }
    value = normalized;
    return true;
  }

  /// Apaga só o nome, sem tocar em mais nada. Devolve `true` só com
  /// a remoção confirmada pelo store; sem confirmação, o estado
  /// fica como estava e quem chamou mostra a frase honesta.
  Future<bool> clearName() async {
    final bool cleared;
    try {
      cleared = await _store.clearGreetingName();
    } on Exception {
      return false;
    }
    if (cleared) value = null;
    return cleared;
  }
}
