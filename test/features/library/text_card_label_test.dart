import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/library/presentation/widgets/text_card.dart';

import '../../fakes/library_fixtures.dart';

void main() {
  group('textCardLabel', () {
    test('em progresso mostra percentual e minutos restantes', () {
      expect(
        textCardLabel(
          libraryText(percentual: 45, minutosRestantes: 8),
          showProgress: true,
        ),
        '45% · ~8 min restantes',
      );
    });

    test('compacto do cartão de prateleira omite "restantes"', () {
      expect(
        textCardLabel(
          libraryText(percentual: 65, minutosRestantes: 6),
          showProgress: true,
          compact: true,
        ),
        '65% · ~6 min',
      );
    });

    test('sem progresso mostra só o tempo, nunca 0%', () {
      expect(
        textCardLabel(
          libraryText(percentual: 0, minutosRestantes: 14),
          showProgress: true,
        ),
        '~14 min',
      );
    });

    test('texto lido mostra "Lido"', () {
      expect(
        textCardLabel(
          libraryText(lido: true, minutosRestantes: null),
          showProgress: true,
        ),
        'Lido',
      );
    });

    test('minutosRestantes nulo cai em "Lido", nunca em "~null min"', () {
      expect(
        textCardLabel(
          libraryText(lido: true, minutosRestantes: null),
          showProgress: false,
        ),
        'Lido',
      );
    });

    test('texto pronto mostra o tempo total', () {
      expect(
        textCardLabel(libraryText(minutosRestantes: 2), showProgress: false),
        '~2 min',
      );
    });

    test('texto pronto com progresso não mostra percentual', () {
      expect(
        textCardLabel(
          libraryText(percentual: 45, minutosRestantes: 2),
          showProgress: false,
        ),
        '~2 min',
      );
    });

    test('assert: minutosRestantes nulo exige texto lido', () {
      expect(
        () => libraryText(lido: false, minutosRestantes: null),
        throwsA(isA<AssertionError>()),
      );
    });

    test('assert: texto lido não aceita minutosRestantes preenchido', () {
      expect(
        () => libraryText(lido: true, minutosRestantes: 3),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
