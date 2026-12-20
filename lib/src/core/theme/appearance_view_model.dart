import 'package:flutter/foundation.dart';

import 'appearance_preference.dart';
import 'appearance_shell_sync.dart';
import 'appearance_store.dart';

/// Estado da aparência (issue #69): a escolha aplica na hora e
/// persiste neste navegador; se guardar falhar, volta à escolha
/// anterior e diz isso com calma — nunca finge que guardou.
class AppearanceViewModel extends ChangeNotifier {
  AppearanceViewModel(
    this._store, {
    AppearancePreference initial = AppearancePreference.system,
    AppearanceShellSync? syncShell,
  }) : _preference = initial,
       _syncShell = syncShell ?? createAppearanceShellSync() {
    // A casca já nasceu certa pelo script anti-flash; sincronizar
    // aqui registra também a escuta da mudança do tema do
    // aparelho com a página aberta (Sistema muda junto).
    _syncShell(initial);
  }

  final AppearanceStore _store;
  final AppearanceShellSync _syncShell;

  AppearancePreference _preference;
  String? _errorMessage;
  bool _saving = false;
  AppearancePreference? _pending;
  bool _disposed = false;

  AppearancePreference get preference => _preference;

  /// Frase calma da última falha ao guardar; `null` sem falha.
  String? get errorMessage => _errorMessage;

  Future<void> select(AppearancePreference preference) async {
    if (_saving) {
      // Toque rápido durante a gravação: vale a última escolha,
      // mesmo se ela voltar à opção otimista já em gravação —
      // senão uma escolha intermediária ficaria na fila e venceria.
      _pending = preference;
      return;
    }
    if (preference == _preference) return;
    final previous = _preference;
    _preference = preference;
    _errorMessage = null;
    _saving = true;
    _syncShell(preference);
    notifyListeners();
    try {
      await _store.save(preference);
    } on Exception {
      _preference = previous;
      _errorMessage =
          'Não consegui guardar a aparência neste navegador. '
          'Ela continua como estava.';
      _syncShell(previous);
      notifyListeners();
    } finally {
      _saving = false;
    }
    final pending = _pending;
    _pending = null;
    if (pending != null) await select(pending);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }
}
