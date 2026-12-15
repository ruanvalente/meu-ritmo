import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/focus/domain/session_timer.dart';

void main() {
  group('SessionTimer', () {
    late Duration now;
    late SessionTimer timer;
    var ticks = 0;
    var expires = 0;

    setUp(() {
      now = Duration.zero;
      ticks = 0;
      expires = 0;
      timer = SessionTimer(
        duration: const Duration(minutes: 10),
        clock: () => now,
        tickInterval: const Duration(days: 1),
      );
      timer.addListener(() => ticks++);
      timer.onExpire = () => expires++;
    });

    tearDown(() => timer.dispose());

    test('minutos restantes é o teto e nunca 0 antes do fim', () {
      timer.start();
      expect(timer.minutesRemaining, 10);
      now += const Duration(minutes: 3, seconds: 30);
      expect(timer.minutesRemaining, 7);
      now += const Duration(minutes: 6, seconds: 29);
      expect(timer.minutesRemaining, 1);
    });

    test('avisa só quando o minuto exibido muda', () {
      timer.start();
      ticks = 0;
      now += const Duration(seconds: 20);
      timer.checkNow();
      expect(ticks, 0);
      now += const Duration(seconds: 41);
      timer.checkNow();
      expect(ticks, 1);
      expect(timer.minutesRemaining, 9);
    });

    test('onTick avisa a cada conferência, sem avisar a tela', () {
      var internalTicks = 0;
      timer.onTick = () => internalTicks++;
      timer.start();
      ticks = 0;
      now += const Duration(seconds: 20);
      timer.checkNow();
      now += const Duration(seconds: 20);
      timer.checkNow();
      expect(internalTicks, 2);
      expect(ticks, 0);
      expect(timer.minutesRemaining, 10);
    });

    test('fração da barra salta por minuto, não desliza (F4)', () {
      timer.start();
      expect(timer.fraction, 1);
      now += const Duration(seconds: 30);
      expect(timer.fraction, 1);
      now += const Duration(seconds: 31);
      expect(timer.fraction, 0.9);
      now += const Duration(seconds: 30);
      expect(timer.fraction, 0.9);
    });

    test('expira uma vez e mostra 0', () {
      timer.start();
      now += const Duration(minutes: 11);
      timer.checkNow();
      timer.checkNow();
      expect(expires, 1);
      expect(timer.expired, isTrue);
      expect(timer.minutesRemaining, 0);
      expect(timer.fraction, 0);
    });

    test('pausado não consome tempo (segundo plano)', () {
      timer.start();
      now += const Duration(minutes: 2);
      timer.pause();
      now += const Duration(hours: 1);
      expect(timer.minutesRemaining, 8);
      timer.start();
      now += const Duration(minutes: 1);
      expect(timer.minutesRemaining, 7);
    });

    test('continuar mais 5 min concede tempo novo', () {
      timer.start();
      now += const Duration(minutes: 10);
      timer.checkNow();
      expect(timer.expired, isTrue);
      timer.restartWith(const Duration(minutes: 5));
      expect(timer.expired, isFalse);
      expect(timer.minutesRemaining, 5);
      expect(timer.fraction, 1);
    });

    test('reset volta à duração escolhida', () {
      timer.start();
      now += const Duration(minutes: 4);
      timer.reset(const Duration(minutes: 15));
      expect(timer.minutesRemaining, 15);
      expect(timer.running, isFalse);
    });
  });

  group('SessionTimer acumulador de segundos lidos (MR-07)', () {
    late Duration now;
    late SessionTimer timer;

    setUp(() {
      now = Duration.zero;
      timer = SessionTimer(
        duration: const Duration(minutes: 10),
        clock: () => now,
        tickInterval: const Duration(days: 1),
      );
    });

    tearDown(() => timer.dispose());

    test('acumula só primeiro plano, entre pausas', () {
      timer.start();
      now += const Duration(minutes: 3);
      expect(timer.elapsedForeground, const Duration(minutes: 3));
      timer.pause();
      now += const Duration(hours: 1);
      expect(timer.elapsedForeground, const Duration(minutes: 3));
      timer.start();
      now += const Duration(minutes: 2);
      expect(timer.elapsedForeground, const Duration(minutes: 5));
    });

    test('pausar duas vezes não soma duas vezes', () {
      timer.start();
      now += const Duration(minutes: 4);
      timer.pause();
      timer.pause();
      expect(timer.elapsedForeground, const Duration(minutes: 4));
    });

    test('teto por segmento: relógio pula 11 min, credita 10', () {
      timer.start();
      now += const Duration(minutes: 11);
      expect(timer.elapsedForeground, const Duration(minutes: 10));
      timer.checkNow();
      expect(timer.expired, isTrue);
      expect(timer.elapsedForeground, const Duration(minutes: 10));
      now += const Duration(minutes: 5);
      expect(timer.elapsedForeground, const Duration(minutes: 10));
    });

    test('continuar mais 5 min soma no mesmo acumulado', () {
      timer.start();
      now += const Duration(minutes: 10);
      timer.checkNow();
      timer.restartWith(const Duration(minutes: 5));
      now += const Duration(minutes: 5);
      timer.checkNow();
      expect(timer.elapsedForeground, const Duration(minutes: 15));
    });

    test('reset não descarta o decorrido', () {
      timer.start();
      now += const Duration(minutes: 4);
      timer.reset(const Duration(minutes: 10));
      expect(timer.elapsedForeground, const Duration(minutes: 4));
      timer.start();
      now += const Duration(minutes: 1);
      expect(timer.elapsedForeground, const Duration(minutes: 5));
    });

    test('dispose fecha o segmento sem somar de novo', () {
      final other = SessionTimer(
        duration: const Duration(minutes: 10),
        clock: () => now,
        tickInterval: const Duration(days: 1),
      );
      other.start();
      now += const Duration(minutes: 2);
      other.dispose();
      expect(other.elapsedForeground, const Duration(minutes: 2));
    });
  });
}
