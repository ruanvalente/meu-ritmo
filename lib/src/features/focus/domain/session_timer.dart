import 'dart:async';

/// Timer mínimo da sessão (antecipação aprovada na MR-05; a Pausa
/// guiada e o registro de minutos são da MR-07).
///
/// Conta só tempo em primeiro plano, com relógio injetável para teste
/// sem esperar minutos. A barra muda por salto de minuto, nunca
/// deslizando: [onTick] só é chamado quando o minuto exibido muda ou
/// quando o tempo termina.
class SessionTimer {
  SessionTimer({
    required Duration duration,
    DateTime Function()? clock,
    this._tickInterval = const Duration(seconds: 5),
  }) : _remaining = duration,
       _total = duration,
       _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Duration _tickInterval;
  Duration _total;
  Duration _remaining;
  DateTime? _runningSince;
  Timer? _ticker;
  int _lastShownMinutes = -1;
  bool _expired = false;

  void Function()? onTick;
  void Function()? onExpire;

  Duration get total => _total;
  bool get expired => _expired;
  bool get running => _runningSince != null;

  Duration get remaining {
    final since = _runningSince;
    if (since == null) return _remaining;
    final left = _remaining - _clock().difference(since);
    return left.isNegative ? Duration.zero : left;
  }

  /// Minutos exibidos: teto do que resta; 0 só no fim do tempo.
  int get minutesRemaining {
    if (_expired) return 0;
    final seconds = remaining.inSeconds;
    final minutes = (seconds + 59) ~/ 60;
    return minutes < 1 ? 1 : minutes;
  }

  double get fraction {
    if (_total == Duration.zero) return 0;
    return (remaining.inMilliseconds / _total.inMilliseconds)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  void start() {
    if (_expired || running) return;
    _runningSince = _clock();
    _lastShownMinutes = minutesRemaining;
    _ticker?.cancel();
    _ticker = Timer.periodic(_tickInterval, (_) => _check());
  }

  void pause() {
    if (!running) return;
    _remaining = remaining;
    _runningSince = null;
    _ticker?.cancel();
    _ticker = null;
  }

  /// "Continuar mais 5 min": tempo novo a partir do ponto parado.
  void extend(Duration extra) {
    _total = extra;
    _remaining = extra;
    _expired = false;
    _runningSince = null;
    start();
  }

  void reset(Duration duration) {
    pause();
    _total = duration;
    _remaining = duration;
    _expired = false;
    _lastShownMinutes = -1;
  }

  void dispose() {
    _ticker?.cancel();
    _ticker = null;
    _runningSince = null;
  }

  /// Avança a conferência sem esperar o relógio real (testes).
  void checkNow() => _check();

  void _check() {
    if (!running || _expired) return;
    if (remaining == Duration.zero) {
      _remaining = Duration.zero;
      _runningSince = null;
      _ticker?.cancel();
      _ticker = null;
      _expired = true;
      onTick?.call();
      onExpire?.call();
      return;
    }
    final shown = minutesRemaining;
    if (shown != _lastShownMinutes) {
      _lastShownMinutes = shown;
      onTick?.call();
    }
  }
}
