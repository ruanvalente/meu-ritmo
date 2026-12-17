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

    test('acentos decompostos (combining marks) somem como os compostos', () {
      // João / coração / açaí escritos com marcas combinantes.
      expect(normalizeForSearch('Joa\u0303o'), 'joao');
      expect(normalizeForSearch('corac\u0327a\u0303o'), 'coracao');
      expect(normalizeForSearch('AC\u0327AI\u0301'), 'acai');
      expect(normalizeForSearch('pa\u0303o'), normalizeForSearch('pão'));
    });

    test('não apaga marcas de escrita não latina', () {
      // Niqqud hebraico e sinal vocálico devanágari ficam intactos:
      // só os blocos de diacríticos combinantes latinos são removidos.
      expect(
        normalizeForSearch('\u05E9\u05B8\u05C1\u05DC\u05D5\u05B9\u05DD'),
        '\u05E9\u05B8\u05C1\u05DC\u05D5\u05B9\u05DD',
      );
      expect(
        normalizeForSearch('\u0915\u093F\u0924\u093E\u092C'),
        '\u0915\u093F\u0924\u093E\u092C',
      );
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

    test('acento decomposto casa nos dois sentidos', () {
      // Título guardado decomposto, busca simples.
      expect(titleMatchesSearch('Joa\u0303o e Maria', 'joao'), isTrue);
      expect(titleMatchesSearch('JOA\u0303O', 'joao'), isTrue);
      // Busca decomposta, título composto ou simples.
      expect(titleMatchesSearch('João e Maria', 'joa\u0303o'), isTrue);
      expect(titleMatchesSearch('Joao e Maria', 'JOA\u0303O'), isTrue);
      // Cedilha e til decompostos dos dois lados.
      expect(titleMatchesSearch('corac\u0327a\u0303o', 'coração'), isTrue);
      expect(titleMatchesSearch('Coração', 'corac\u0327a\u0303o'), isTrue);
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
