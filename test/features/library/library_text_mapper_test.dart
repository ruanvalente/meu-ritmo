import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/library/data/library_text_mapper.dart';
import 'package:meu_ritmo/src/features/library/domain/reading_progress.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';

Map<String, Object?> _row({
  String origem = 'pronto',
  int palavras = 1400,
  int posicaoBloco = 0,
  int posicaoPalavra = 0,
  int? ultimaLeituraEm,
  int? maiorPosicaoBloco,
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
    'maior_posicao_bloco': maiorPosicaoBloco ?? posicaoBloco,
    'total_blocos': totalBlocos,
    'palavras_antes_do_bloco': palavrasAntesDoBloco,
    'palavras_ate_bloco': palavrasAteBloco,
  };
}

void main() {
  group('libraryTextFromRow', () {
    test('linha nova: não iniciado, sem %, tempo total presente', () {
      final text = libraryTextFromRow(_row());
      expect(text.progress.state, ReadingProgressState.notStarted);
      expect(text.progress.percent, isNull);
      expect(text.progress.total, 1);
      expect(text.minutosRestantes, 14);
      expect(text.minutosTotais, 14);
      expect(text.progress.isFinished, isFalse);
    });

    test('intermediária: % por trechos concluídos, tempo por palavras', () {
      final text = libraryTextFromRow(
        _row(
          posicaoBloco: 1,
          posicaoPalavra: 280,
          maiorPosicaoBloco: 1,
          ultimaLeituraEm: 1000,
          totalBlocos: 2,
          palavrasAntesDoBloco: 700,
          palavrasAteBloco: 1400,
        ),
      );
      expect(text.progress.completed, 1);
      expect(text.progress.total, 2);
      expect(text.progress.position, 2);
      expect(text.progress.percent, 50);
      expect(text.minutosRestantes, 5);
      expect(text.progress.isFinished, isFalse);
    });

    test('aberto no trecho 1: posição sem %', () {
      final text = libraryTextFromRow(
        _row(ultimaLeituraEm: 1000, totalBlocos: 40),
      );
      expect(text.progress.state, ReadingProgressState.openedWithoutCompleted);
      expect(text.progress.percent, isNull);
      expect(text.progress.position, 1);
    });

    test('voltar não diminui: marca maior que a posição manda', () {
      final text = libraryTextFromRow(
        _row(
          posicaoBloco: 2,
          maiorPosicaoBloco: 18,
          ultimaLeituraEm: 1000,
          totalBlocos: 40,
        ),
      );
      expect(text.progress.completed, 18);
      expect(text.progress.percent, 45);
      expect(text.progress.position, 3);
    });

    test('terminado pela marca: sem % e sem minutos restantes', () {
      final text = libraryTextFromRow(
        _row(
          posicaoBloco: 0,
          maiorPosicaoBloco: 2,
          totalBlocos: 2,
          ultimaLeituraEm: 1000,
          palavrasAntesDoBloco: 1400,
          palavrasAteBloco: 1400,
        ),
      );
      expect(text.progress.isFinished, isTrue);
      expect(text.progress.percent, isNull);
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
