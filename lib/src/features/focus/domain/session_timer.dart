import 'dart:async';

import 'package:flutter/foundation.dart';

/// Timer mínimo da sessão (antecipação aprovada na MR-05; a Pausa
/// guiada e o registro de minutos são da MR-07).
///
/// Conta só tempo em primeiro plano, com relógio monotônico
/// injetável (um [Stopwatch], nunca o relógio de parede: mudar a
/// hora do aparelho não muda o tempo da sessão). A barra muda por
/// salto de minuto, nunca deslizando: [fraction] é derivada dos
/// minutos exibidos e os ouvintes só são avisados quando o minuto
/// exibido muda ou quando o tempo termina.
class SessionTimer extends ChangeNotifier {
  SessionTimer({
    required Duration duration,
    Duration Function()? clock,
    this._tickInterval = const Duration(seconds: 5),
  }) : _remaining = duration,
       _total = duration,
       _clock = clock ?? _monotonicClock();

  static Duration Function() _monotonicClock() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsed;
  }

  final Duration Function() _clock;
  final Duration _tickInterval;
  Duration _total;
  Duration _remaining;
  Duration? _runningSince;
  Timer? _ticker;
  int _lastShownMinutes = -1;
  bool _expired = false;

  void Function()? onExpire;

  Duration get total => _total;
  bool get expired => _expired;
  bool get running => _runningSince != null;

  Duration get remaining {
    final since = _runningSince;
    if (since == null) return _remaining;
    final left = _remaining - (_clock() - since);
    return left.isNegative ? Duration.zero : left;
  }

  /// Minutos exibidos: teto do que resta; 0 só no fim do tempo.
  int get minutesRemaining {
    if (_expired) return 0;
    final seconds = remaining.inSeconds;
    final minutes = (seconds + 59) ~/ 60;
    return minutes < 1 ? 1 : minutes;
  }

  /// Fração da barra de tempo: salta de minuto em minuto, igual ao
  /// número exibido — nunca desliza a cada palavra ou segundo.
  double get fraction {
    final totalMinutes = (_total.inSeconds + 59) ~/ 60;
    if (totalMinutes <= 0) return 0;
    return (minutesRemaining / totalMinutes).clamp(0.0, 1.0).toDouble();
  }

  void start() {
    if (_expired || running) return;
    _runningSince = _clock();
    _lastShownMinutes = minutesRemaining;
    _ticker?.cancel();
    _ticker = Timer.periodic(_tickInterval, (_) => _check());
    notifyListeners();
  }

  void pause() {
    if (!running) return;
    _remaining = remaining;
    _runningSince = null;
    _ticker?.cancel();
    _ticker = null;
    notifyListeners();
  }

  /// "Continuar mais 5 min": reinicia a contagem com um tempo novo,
  /// a partir de agora.
  void restartWith(Duration duration) {
    _total = duration;
    _remaining = duration;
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
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _ticker = null;
    _runningSince = null;
    super.dispose();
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
      notifyListeners();
      onExpire?.call();
      return;
    }
    final shown = minutesRemaining;
    if (shown != _lastShownMinutes) {
      _lastShownMinutes = shown;
      notifyListeners();
    }
  }
}
