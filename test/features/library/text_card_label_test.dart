import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/library/presentation/widgets/text_card.dart';

import '../../fakes/library_fixtures.dart';

void main() {
  group('cartão vertical — bloco de 2 linhas sem tempo', () {
    test('em andamento: absoluto em cima, lidos + % embaixo', () {
      final text = libraryText(
        origem: TextOrigin.pasted,
        totalTrechos: 40,
        trechosConcluidos: 18,
        posicaoBloco: 18,
        minutosRestantes: 11,
      );
      expect(textCardShelfLines(text), ['18 de 40 trechos', 'lidos · 45%']);
    });

    test('texto longo de 3 dígitos mantém a quebra desenhada', () {
      final text = libraryText(
        origem: TextOrigin.pasted,
        totalTrechos: 200,
        trechosConcluidos: 199,
        posicaoBloco: 199,
      );
      expect(textCardShelfLines(text), ['199 de 200 trechos', 'lidos · 99%']);
    });

    test('não iniciado de Meus textos encurta, sem 0%', () {
      final text = libraryText(origem: TextOrigin.pasted, totalTrechos: 40);
      expect(textCardShelfLines(text), ['Não começou', '40 trechos']);
    });

    test('aberto sem concluído mostra a posição', () {
      final text = libraryText(
        origem: TextOrigin.pasted,
        totalTrechos: 40,
        aberto: true,
      );
      expect(textCardShelfLines(text), ['Você parou no', 'trecho 1 de 40']);
    });

    test('terminado mostra leitura terminada e total/total', () {
      final text = libraryText(
        origem: TextOrigin.pasted,
        totalTrechos: 40,
        trechosConcluidos: 40,
      );
      expect(textCardShelfLines(text), [
        'Leitura terminada',
        '40 de 40 trechos',
      ]);
    });

    test('pronto não iniciado: tamanho + tempo numa linha', () {
      final text = libraryText(totalTrechos: 6, minutosTotais: 5);
      expect(textCardShelfLines(text), ['6 trechos · ~5 min']);
    });

    test('pronto começado é igual a Meus textos, sem tempo', () {
      final text = libraryText(
        totalTrechos: 6,
        trechosConcluidos: 3,
        posicaoBloco: 3,
        minutosRestantes: 3,
      );
      expect(textCardShelfLines(text), ['3 de 6 trechos', 'lidos · 50%']);
    });

    test('pronto terminado mostra terminado, não só tempo', () {
      final text = libraryText(totalTrechos: 6, trechosConcluidos: 6);
      expect(textCardShelfLines(text), ['Leitura terminada', '6 de 6 trechos']);
    });
  });

  group('cartão largo e Continuar lendo', () {
    test('frase absoluta antes da porcentagem', () {
      final text = libraryText(
        origem: TextOrigin.pasted,
        totalTrechos: 200,
        trechosConcluidos: 12,
        posicaoBloco: 12,
        minutosRestantes: 94,
      );
      expect(textCardWidePhrase(text), '12 de 200 trechos lidos · 6%');
      expect(textCardContinueTime(text), isNull);
    });

    test('tempo restante só abaixo de 60 min', () {
      final text = libraryText(
        origem: TextOrigin.pasted,
        totalTrechos: 40,
        trechosConcluidos: 18,
        posicaoBloco: 18,
        minutosRestantes: 11,
      );
      expect(textCardContinueTime(text), '~11 min restantes');
      final limite = libraryText(
        origem: TextOrigin.pasted,
        totalTrechos: 40,
        trechosConcluidos: 18,
        posicaoBloco: 18,
        minutosRestantes: 60,
      );
      expect(textCardContinueTime(limite), isNull);
    });

    test('aberto sem concluído: posição + tempo total se < 60', () {
      final text = libraryText(
        origem: TextOrigin.pasted,
        totalTrechos: 40,
        aberto: true,
        minutosTotais: 20,
      );
      expect(textCardWidePhrase(text), 'Você parou no trecho 1 de 40');
      expect(textCardContinueTime(text), '~20 min no total');
    });

    test('não iniciado largo usa a frase completa', () {
      final text = libraryText(origem: TextOrigin.pasted, totalTrechos: 40);
      expect(textCardWidePhrase(text), 'Ainda não começou · 40 trechos');
    });
  });

  group('rótulo semântico', () {
    test('em andamento com tempo no Continuar lendo', () {
      final text = libraryText(
        titulo: 'Apostila',
        origem: TextOrigin.pasted,
        totalTrechos: 40,
        trechosConcluidos: 18,
        posicaoBloco: 18,
        minutosRestantes: 11,
      );
      expect(
        textCardSemanticLabel(
          text,
          isContinueReading: true,
          showContinueTime: true,
        ),
        'Apostila. 18 de 40 trechos lidos, 45 por cento. '
        'Cerca de 11 minutos restantes.',
      );
      expect(
        textCardSemanticLabel(
          text,
          isContinueReading: false,
          showContinueTime: false,
        ),
        'Apostila. 18 de 40 trechos lidos, 45 por cento.',
      );
    });

    test('não iniciado vertical lê a frase completa', () {
      final text = libraryText(
        titulo: 'Aula',
        origem: TextOrigin.pasted,
        totalTrechos: 40,
      );
      expect(
        textCardSemanticLabel(
          text,
          isContinueReading: false,
          showContinueTime: false,
        ),
        'Aula. Ainda não começou. 40 trechos.',
      );
    });

    test('pronto não iniciado lê tamanho e cerca de minutos', () {
      final text = libraryText(
        titulo: 'O caminho da água',
        totalTrechos: 6,
        minutosTotais: 5,
      );
      expect(
        textCardSemanticLabel(
          text,
          isContinueReading: false,
          showContinueTime: false,
        ),
        'O caminho da água. 6 trechos, cerca de 5 minutos.',
      );
    });
  });
}
