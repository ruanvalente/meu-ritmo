import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/core/text/greeting.dart';

void main() {
  group('período do dia (faixas da saudação)', () {
    final cases = <(int, int, String)>[
      (4, 59, 'Boa noite'),
      (5, 0, 'Bom dia'),
      (11, 59, 'Bom dia'),
      (12, 0, 'Boa tarde'),
      (17, 59, 'Boa tarde'),
      (18, 0, 'Boa noite'),
      (0, 0, 'Boa noite'),
      (23, 59, 'Boa noite'),
    ];
    for (final (hour, minute, expected) in cases) {
      test('${hour.toString().padLeft(2, '0')}:'
          '${minute.toString().padLeft(2, '0')} é $expected', () {
        expect(dayPeriodGreeting(dayPeriodForHour(hour)), expected);
      });
    }
  });

  group('normalização do nome', () {
    test('apara pontas e colapsa espaços repetidos', () {
      expect(normalizeGreetingName('  Maria   Clara  '), 'Maria Clara');
    });

    test('tab e quebra colados viram um espaço só', () {
      expect(normalizeGreetingName('Maria\t\nClara'), 'Maria Clara');
    });

    test('vazio e só espaços contam como sem nome', () {
      expect(normalizeGreetingName(''), isNull);
      expect(normalizeGreetingName('   '), isNull);
      expect(normalizeGreetingName('\t\n'), isNull);
    });

    test('preserva acentos, hífen, apóstrofo e capitalização', () {
      expect(
        normalizeGreetingName("maria-clara d'Ávila"),
        "maria-clara d'Ávila",
      );
      expect(normalizeGreetingName('JOSÉ'), 'JOSÉ');
    });

    test('limita a 30 grafemas sem cortar acento composto', () {
      final composed = 'é' * 31;
      final normalized = normalizeGreetingName(composed);
      expect(graphemeCount(normalized!), 30);
      expect(normalized, 'é' * 30);
    });
  });

  group('grafemas', () {
    test('acento composto conta um', () {
      expect(graphemeCount('é'), 1);
      expect(graphemeCount('José'), 4);
    });

    test('emoji com tom de pele e ZWJ conta um', () {
      expect(graphemeCount('👍🏽'), 1);
      expect(graphemeCount('👨‍👩‍👧'), 1);
    });

    test('bandeira conta um', () {
      expect(graphemeCount('🇧🇷'), 1);
      expect(graphemeCount('🇧🇷🇧🇷'), 2);
    });
  });
}
