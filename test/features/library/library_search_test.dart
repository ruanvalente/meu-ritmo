import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/library/domain/library_search.dart';

void main() {
  group('normalizeForSearch', () {
    test('minúsculas, acentos e espaços', () {
      expect(
        normalizeForSearch('  A Cigarra   e a Formiga '),
        'a cigarra e a formiga',
      );
      expect(normalizeForSearch('O pão na cozinha'), 'o pao na cozinha');
      expect(normalizeForSearch('AÇAÍ'), 'acai');
      expect(normalizeForSearch(''), '');
      expect(normalizeForSearch('   '), '');
    });
  });

  group('titleMatchesSearch', () {
    test('insensível a maiúsculas nos dois sentidos', () {
      expect(titleMatchesSearch('A Cigarra e a Formiga', 'cigarra'), isTrue);
      expect(titleMatchesSearch('A Cigarra e a Formiga', 'Cigarra'), isTrue);
      expect(titleMatchesSearch('a cigarra', 'CIGARRA'), isTrue);
    });

    test('insensível a acentos nos dois sentidos', () {
      expect(titleMatchesSearch('O pão na cozinha', 'pao'), isTrue);
      expect(titleMatchesSearch('O pao na cozinha', 'pão'), isTrue);
      expect(titleMatchesSearch('Coração', 'coracao'), isTrue);
    });

    test('consulta vazia casa com tudo', () {
      expect(titleMatchesSearch('Qualquer título', ''), isTrue);
      expect(titleMatchesSearch('Qualquer título', '   '), isTrue);
    });

    test('não casa título diferente', () {
      expect(titleMatchesSearch('A Cigarra e a Formiga', 'tartaruga'), isFalse);
    });
  });
}
