import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/library/data/library_text_mapper.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';

Map<String, Object?> _row({
  String origem = 'pronto',
  int palavras = 1400,
  int posicaoBloco = 0,
  int posicaoPalavra = 0,
  int? ultimaLeituraEm,
  int totalBlocos = 1,
  int palavrasAntesDoBloco = 0,
  int palavrasAteBloco = 1400,
}) {
  return {
    'id': 'texto',
    'titulo': 'Um texto',
    'origem': origem,
    'palavras': palavras,
    'posicao_bloco': posicaoBloco,
    'posicao_palavra': posicaoPalavra,
    'ultima_leitura_em': ultimaLeituraEm,
    'total_blocos': totalBlocos,
    'palavras_antes_do_bloco': palavrasAntesDoBloco,
    'palavras_ate_bloco': palavrasAteBloco,
  };
}

void main() {
  group('libraryTextFromRow', () {
    test('linha nova (0%) mostra o tempo total, sem percentual', () {
      final text = libraryTextFromRow(_row());
      expect(text.percentual, 0);
      expect(text.minutosRestantes, 14);
      expect(text.lido, isFalse);
    });

    test('linha intermediária calcula percentual e restante', () {
      final text = libraryTextFromRow(
        _row(
          posicaoBloco: 1,
          posicaoPalavra: 280,
          totalBlocos: 2,
          palavrasAntesDoBloco: 700,
          palavrasAteBloco: 1400,
        ),
      );
      expect(text.percentual, 70);
      expect(text.minutosRestantes, 5);
      expect(text.lido, isFalse);
    });

    test('texto lido é 100%, sem minutos restantes', () {
      final text = libraryTextFromRow(
        _row(
          posicaoBloco: 2,
          totalBlocos: 2,
          ultimaLeituraEm: 1000,
          palavrasAntesDoBloco: 1400,
          palavrasAteBloco: 1400,
        ),
      );
      expect(text.lido, isTrue);
      expect(text.percentual, 100);
      expect(text.minutosRestantes, isNull);
    });

    test('texto pronto mantém a origem', () {
      final text = libraryTextFromRow(_row(origem: 'pronto'));
      expect(text.origem, TextOrigin.ready);
    });

    test('origem inválida lança FormatException', () {
      expect(
        () => libraryTextFromRow(_row(origem: 'desconhecida')),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
