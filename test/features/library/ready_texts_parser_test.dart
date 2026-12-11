import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/core/text/word_count.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_parser.dart';

const List<String> _approvedIds = [
  'o-caminho-da-agua',
  'o-pao-na-cozinha',
  'o-sono-do-gato',
  'por-que-o-gelo-flutua',
  'um-passeio-pela-praca',
  'o-ritmo-de-uma-musica',
  'arrumar-a-mochila',
  'como-o-corpo-se-alonga',
  'uma-volta-pela-lua',
  'as-cartas-que-viajavam',
];

String _singleTextJson({
  String id = 'texto',
  String titulo = 'Um texto',
  String paragrafos = '["Uma frase curta."] ',
}) {
  return '{"versao":1,"textos":[{"id":"$id","titulo":"$titulo",'
      '"paragrafos":$paragrafos}]}';
}

void main() {
  group('parseReadyTexts — arquivo real aprovado', () {
    final json = File('assets/texts/prontos.json').readAsStringSync();
    final texts = parseReadyTexts(json);

    test('tem 10 textos', () {
      expect(texts, hasLength(10));
    });

    test('ids são únicos e seguem a ordem aprovada', () {
      expect(texts.map((text) => text.id).toList(), _approvedIds);
      expect(texts.map((text) => text.id).toSet(), hasLength(10));
    });

    test('cada bloco respeita o limite de 120 palavras', () {
      for (final text in texts) {
        for (final bloco in text.blocos) {
          final words = countWords(bloco);
          expect(words, greaterThanOrEqualTo(1));
          expect(words, lessThanOrEqualTo(120));
        }
      }
    });

    test('cada texto tem palavras e não fica sem blocos', () {
      for (final text in texts) {
        expect(text.palavras, greaterThan(0));
        expect(text.blocos, isNotEmpty);
      }
    });
  });

  group('parseReadyTexts — casos negativos', () {
    void expectThrows(String json) {
      expect(() => parseReadyTexts(json), throwsA(isA<FormatException>()));
    }

    test('JSON inválido', () {
      expectThrows('{ isto não é json');
    });

    test('versão diferente de 1', () {
      expectThrows(
        '{"versao":2,"textos":[{"id":"a","titulo":"A",'
        '"paragrafos":["Uma frase."]}]}',
      );
    });

    test('lista de textos vazia', () {
      expectThrows('{"versao":1,"textos":[]}');
    });

    test('id duplicado', () {
      expectThrows(
        '{"versao":1,"textos":['
        '{"id":"a","titulo":"A","paragrafos":["Uma frase."]},'
        '{"id":"a","titulo":"B","paragrafos":["Outra frase."]}]}',
      );
    });

    test('id vazio', () {
      expectThrows(_singleTextJson(id: '   '));
    });

    test('título vazio', () {
      expectThrows(_singleTextJson(titulo: '   '));
    });

    test('parágrafo vazio', () {
      expectThrows(_singleTextJson(paragrafos: '["   "]'));
    });
  });
}
