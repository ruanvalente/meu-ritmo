import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/reader/domain/configure_phrase.dart';

import '../../fakes/fake_reader.dart';

void main() {
  group('configurePhrase', () {
    test('texto novo mostra tamanho e tempo, sem 0%', () {
      final text = readingTextFixture(
        blocks: List.filled(40, 'trecho'),
        totalMinutes: 20,
      );
      expect(configurePhrase(text), '40 trechos · ~20 min no total');
      expect(
        configureSemanticPhrase(text),
        '40 trechos, cerca de 20 minutos no total.',
      );
    });

    test('texto novo de 1 trecho, singular', () {
      final text = readingTextFixture(blocks: ['só'], totalMinutes: 1);
      expect(configurePhrase(text), '1 trecho · ~1 min no total');
    });

    test('aberto sem concluído mostra posição, sem %', () {
      final text = readingTextFixture(
        blocks: List.filled(40, 'trecho'),
        opened: true,
      );
      expect(configurePhrase(text), 'Você parou no trecho 1 de 40');
    });

    test('em andamento mostra concluídos e %, com trava 1-99', () {
      final one = readingTextFixture(
        blocks: List.filled(200, 'trecho'),
        completed: 1,
        blockPosition: 1,
      );
      expect(configurePhrase(one), '1 de 200 trecho lido · 1%');
      final almost = readingTextFixture(
        blocks: List.filled(200, 'trecho'),
        completed: 199,
        blockPosition: 199,
      );
      expect(configurePhrase(almost), '199 de 200 trechos lidos · 99%');
      final six = readingTextFixture(
        blocks: List.filled(6, 'trecho'),
        completed: 1,
        blockPosition: 1,
      );
      expect(configurePhrase(six), '1 de 6 trecho lido · 17%');
      expect(configureSemanticPhrase(six), '1 de 6 trecho lido, 17 por cento.');
    });

    test('terminado sem %, singular correto', () {
      final text = readingTextFixture(
        blocks: List.filled(40, 'trecho'),
        completed: 40,
        blockPosition: 39,
      );
      expect(configurePhrase(text), 'Leitura terminada · 40 de 40 trechos');
      final single = readingTextFixture(blocks: ['só'], completed: 1);
      expect(configurePhrase(single), 'Leitura terminada · 1 de 1 trecho');
    });

    test('milhar em pt-BR, sem zero à esquerda', () {
      final text = readingTextFixture(blocks: List.filled(1200, 'trecho'));
      expect(configurePhrase(text), contains('1.200 trechos'));
      expect(sessionPositionPhrase(0, 1200), 'Trecho 1 de 1.200');
      expect(finishedPhrase(6), 'Leitura terminada · 6 de 6 trechos');
      expect(finishedPhrase(1), 'Leitura terminada · 1 de 1 trecho');
    });
  });
}
