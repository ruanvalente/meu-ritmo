import 'package:flutter_test/flutter_test.dart';
import 'package:meu_ritmo/src/features/import/domain/import_draft.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';

ImportDraft draft(String body, {String title = 'Título'}) =>
    ImportDraft(origin: TextOrigin.pasted, title: title, body: body);

String words(int count) => List.filled(count, 'palavra').join(' ');

void main() {
  test('128 palavras em 2 parágrafos mostram 128 palavras · 2 trechos', () {
    final text = draft('${words(64)}.\n${words(64)}.');
    expect(importPreviewPhrase(text), '128 palavras · 2 trechos');
    expect(importPreviewSemanticPhrase(text), '128 palavras, 2 trechos.');
  });

  test('singular de palavra e de trecho', () {
    expect(importPreviewPhrase(draft('Oi.')), '1 palavra · 1 trecho');
  });

  test('128 palavras num parágrafo só são 1 trecho', () {
    final text = draft('${words(64)}. ${words(64)}.');
    expect(importPreviewPhrase(text), '128 palavras · 1 trecho');
  });

  test('título não entra na contagem de palavras nem de trechos', () {
    final text = draft('Uma frase.', title: 'Título com várias palavras');
    expect(importPreviewPhrase(text), '2 palavras · 1 trecho');
  });

  test('parágrafo longo divide na fronteira de frase, como o domínio', () {
    final text = draft('${words(100)}. ${words(100)}.');
    expect(text.blockCount, text.toBlocks().length);
    expect(text.blockCount, 2);
    expect(importPreviewPhrase(text), '200 palavras · 2 trechos');
  });

  test('texto vazio ou só espaços não tem palavras nem trechos', () {
    for (final body in ['', '   ', '\n\n  \n']) {
      final text = draft(body);
      expect(text.wordCount, 0);
      expect(text.blockCount, 0);
      expect(text.toBlocks(), isEmpty);
    }
  });

  test('milhar em pt-BR, sem zero à esquerda', () {
    final text = draft('${words(1200)}.');
    expect(importPreviewPhrase(text), startsWith('1.200 palavras · '));
  });
}
