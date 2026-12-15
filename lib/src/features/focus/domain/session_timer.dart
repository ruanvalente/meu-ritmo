import 'dart:async';

import 'package:flutter/foundation.dart';

/// Timer da sessão de foco: fonte única de tempo (MR-05/MR-07).
///
/// Conta só tempo em primeiro plano, com relógio monotônico
/// injetável (um [Stopwatch], nunca o relógio de parede: mudar a
/// hora do aparelho não muda o tempo da sessão). A barra muda por
/// salto de minuto, nunca deslizando: [fraction] é derivada dos
/// minutos exibidos e os ouvintes só são avisados quando o minuto
/// exibido muda ou quando o tempo termina. [onTick] é chamado a
/// cada conferência, para quem precisa de cadência própria (o
/// checkpoint da sessão) sem redesenhar a tela. [elapsedForeground]
/// acumula os segundos em primeiro plano entre segmentos e
/// extensões, para o registro da sessão (MR-07).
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
  Duration _accumulated = Duration.zero;
  Duration _segmentBudget = Duration.zero;
  Duration? _runningSince;
  Timer? _ticker;
  int _lastShownMinutes = -1;
  bool _expired = false;

  void Function()? onExpire;
  void Function()? onTick;

  Duration get total => _total;
  bool get expired => _expired;
  bool get running => _runningSince != null;

  /// Segundos em primeiro plano desde a construção, somando os
  /// segmentos já fechados e o corrente. O trecho corrente é
  /// limitado ao orçamento do segmento (o que restava ao começar):
  /// um ticker atrasado nunca credita mais tempo do que o concedido.
  Duration get elapsedForeground {
    final since = _runningSince;
    if (since == null) return _accumulated;
    final segment = _clock() - since;
    final capped = segment > _segmentBudget ? _segmentBudget : segment;
    return _accumulated + (capped.isNegative ? Duration.zero : capped);
  }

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
    _segmentBudget = _remaining;
    _runningSince = _clock();
    _lastShownMinutes = minutesRemaining;
    _ticker?.cancel();
    _ticker = Timer.periodic(_tickInterval, (_) => _check());
    notifyListeners();
  }

  void pause() {
    if (!running) return;
    _remaining = remaining;
    _foldSegment();
    notifyListeners();
  }

  /// "Continuar mais 5 min": reinicia a contagem com um tempo novo,
  /// a partir de agora, sem descartar o já decorrido.
  void restartWith(Duration duration) {
    _foldSegment();
    _total = duration;
    _remaining = duration;
    _expired = false;
    start();
  }

  /// Nova contagem sem começar (quem chama dá [start]); o decorrido
  /// permanece acumulado — a fronteira de sessão é do ViewModel.
  void reset(Duration duration) {
    _foldSegment();
    _total = duration;
    _remaining = duration;
    _expired = false;
    _lastShownMinutes = -1;
    notifyListeners();
  }

  @override
  void dispose() {
    _foldSegment();
    super.dispose();
  }

  /// Fecha o segmento corrente no acumulador. Idempotente: limpar
  /// `_runningSince` faz pausar/expirar/dispor duas vezes não somar
  /// duas vezes.
  void _foldSegment() {
    if (_runningSince == null) return;
    _accumulated = elapsedForeground;
    _runningSince = null;
    _ticker?.cancel();
    _ticker = null;
  }

  /// Avança a conferência sem esperar o relógio real (testes).
  void checkNow() => _check();

  void _check() {
    if (!running || _expired) return;
    if (remaining == Duration.zero) {
      _foldSegment();
      _remaining = Duration.zero;
      _expired = true;
      notifyListeners();
      onTick?.call();
      onExpire?.call();
      return;
    }
    final shown = minutesRemaining;
    if (shown != _lastShownMinutes) {
      _lastShownMinutes = shown;
      notifyListeners();
    }
    onTick?.call();
  }
}
