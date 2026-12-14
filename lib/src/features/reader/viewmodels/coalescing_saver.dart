/// Serializa salvamentos: uma gravação por vez. Snapshots com a
/// mesma chave coalescem no mais recente; chaves distintas nunca
/// se substituem e gravam na ordem em que ficaram pendentes.
/// Falha fica guardada por chave e o [flush] tenta de novo uma
/// vez — gravar outra chave não apaga a falha anterior. Falha
/// nunca vira exceção para a tela: salvar não bloqueia ler nem
/// sair.
class CoalescingSaver<T extends Object> {
  CoalescingSaver({required this._save, this._keyOf});

  final Future<void> Function(T snapshot) _save;
  final Object Function(T snapshot)? _keyOf;

  static const _singleKey = 'single';

  final Map<Object, T> _pending = {};
  final Map<Object, T> _failed = {};
  Future<void>? _saving;

  bool get lastFailed => _failed.isNotEmpty;

  Object _key(T snapshot) => _keyOf?.call(snapshot) ?? _singleKey;

  void schedule(T snapshot) {
    _pending[_key(snapshot)] = snapshot;
    _saving ??= _drain();
  }

  Future<void> flush() async {
    await _saving;
    if (_failed.isEmpty) return;
    for (final entry in _failed.entries) {
      _pending.putIfAbsent(entry.key, () => entry.value);
    }
    _failed.clear();
    _saving ??= _drain();
    await _saving;
  }

  Future<void> _drain() async {
    while (_pending.isNotEmpty) {
      final key = _pending.keys.first;
      final snapshot = _pending.remove(key)!;
      try {
        await _save(snapshot);
        _failed.remove(key);
      } on Object {
        if (!_pending.containsKey(key)) _failed[key] = snapshot;
      }
    }
    _saving = null;
  }
}
