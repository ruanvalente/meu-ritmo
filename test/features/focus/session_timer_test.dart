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
}
