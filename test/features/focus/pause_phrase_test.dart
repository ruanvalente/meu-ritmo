import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/focus/domain/pause_phrase.dart';
import 'package:meu_ritmo/src/features/library/domain/reading_progress.dart';

ReadingProgress _progress({required int completed, int total = 40}) {
  return ReadingProgress.from(
    total: total,
    completedWatermark: completed,
    blockPosition: completed,
    opened: true,
  );
}

void main() {
  group('pausePhrases (UX-MR07 seção 4)', () {
    test('linha 1: sessão e texto em andamento', () {
      final phrases = pausePhrases(
        completedInSession: 3,
        progress: _progress(completed: 18),
      );
      expect(phrases.sessionPhrase, 'Você leu 3 trechos nesta sessão');
      expect(phrases.textPhrase, 'No texto: 18 de 40 trechos lidos · 45%');
      expect(
        phrases.semanticHeader,
        'Respire. Você já leu bastante. '
        'Você leu 3 trechos nesta sessão. '
        'No texto: 18 de 40 trechos lidos, 45 por cento. '
        'Pausa sugerida de 1 minuto, sem obrigatoriedade.',
      );
    });

    test('linhas 2+3: singular na sessão e no texto', () {
      final phrases = pausePhrases(
        completedInSession: 1,
        progress: _progress(completed: 1),
      );
      expect(phrases.sessionPhrase, 'Você leu 1 trecho nesta sessão');
      expect(phrases.textPhrase, 'No texto: 1 de 40 trecho lido · 3%');
      expect(phrases.semanticHeader, contains('1 de 40 trecho lido, 3'));
    });

    test('linha 4: zero na sessão omite a primeira frase', () {
      final phrases = pausePhrases(
        completedInSession: 0,
        progress: _progress(completed: 18),
      );
      expect(phrases.sessionPhrase, isNull);
      expect(phrases.textPhrase, 'No texto: 18 de 40 trechos lidos · 45%');
      expect(phrases.semanticHeader, isNot(contains('leu 0')));
      expect(
        phrases.semanticHeader,
        'Respire. Você já leu bastante. '
        'No texto: 18 de 40 trechos lidos, 45 por cento. '
        'Pausa sugerida de 1 minuto, sem obrigatoriedade.',
      );
    });

    test('linha 5: nenhum concluído no texto omite a segunda', () {
      final phrases = pausePhrases(
        completedInSession: 2,
        progress: _progress(completed: 0),
      );
      expect(phrases.sessionPhrase, 'Você leu 2 trechos nesta sessão');
      expect(phrases.textPhrase, isNull);
    });

    test('linha 6: nenhuma frase', () {
      final phrases = pausePhrases(
        completedInSession: 0,
        progress: _progress(completed: 0),
      );
      expect(phrases.sessionPhrase, isNull);
      expect(phrases.textPhrase, isNull);
      expect(
        phrases.semanticHeader,
        'Respire. Você já leu bastante. '
        'Pausa sugerida de 1 minuto, sem obrigatoriedade.',
      );
    });

    test('linha 7: releitura de texto terminado, sem %', () {
      final phrases = pausePhrases(
        completedInSession: 2,
        progress: _progress(completed: 40),
      );
      expect(phrases.sessionPhrase, 'Você leu 2 trechos nesta sessão');
      expect(phrases.textPhrase, 'Leitura terminada · 40 de 40 trechos');
      expect(
        phrases.semanticHeader,
        contains('Leitura terminada. 40 de 40 trechos.'),
      );
    });

    test('linha 8: terminado com zero na sessão', () {
      final phrases = pausePhrases(
        completedInSession: 0,
        progress: _progress(completed: 40),
      );
      expect(phrases.sessionPhrase, isNull);
      expect(phrases.textPhrase, 'Leitura terminada · 40 de 40 trechos');
    });

    test('terminado de 1 trecho: singular', () {
      final phrases = pausePhrases(
        completedInSession: 1,
        progress: _progress(completed: 1, total: 1),
      );
      expect(phrases.textPhrase, 'Leitura terminada · 1 de 1 trecho');
    });

    test('milhar pt-BR e trava de porcentagem 1–99%', () {
      final many = pausePhrases(
        completedInSession: 1200,
        progress: _progress(completed: 1200, total: 2000),
      );
      expect(many.sessionPhrase, 'Você leu 1.200 trechos nesta sessão');
      expect(many.textPhrase, 'No texto: 1.200 de 2.000 trechos lidos · 60%');

      final almost = pausePhrases(
        completedInSession: 1,
        progress: _progress(completed: 199, total: 200),
      );
      expect(almost.textPhrase, contains('· 99%'));
      final barely = pausePhrases(
        completedInSession: 1,
        progress: _progress(completed: 1, total: 200),
      );
      expect(barely.textPhrase, contains('· 1%'));
    });

    test('nunca faltam/restam nem capítulos', () {
      for (final completed in [0, 1, 18, 40]) {
        final phrases = pausePhrases(
          completedInSession: 3,
          progress: _progress(completed: completed),
        );
        final all =
            '${phrases.sessionPhrase} ${phrases.textPhrase} '
            '${phrases.semanticHeader}';
        expect(all, isNot(contains('faltam')));
        expect(all, isNot(contains('restam')));
        expect(all, isNot(contains('capítulo')));
      }
    });
  });
}
