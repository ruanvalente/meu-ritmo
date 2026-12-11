import 'dart:convert';

import '../../../core/text/word_count.dart';
import 'ready_text.dart';

const int _supportedVersion = 1;
const int _maxWordsPerBlock = 120;

/// Lê e valida o JSON de textos prontos (`assets/texts/prontos.json`).
///
/// Qualquer desvio do contrato lança [FormatException] descritiva. O
/// parser não fixa a quantidade de textos: valida o que encontra.
List<ReadyText> parseReadyTexts(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException {
    throw const FormatException('JSON inválido: não foi possível decodificar.');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('JSON inválido: a raiz deve ser um objeto.');
  }
  if (decoded['versao'] != _supportedVersion) {
    throw FormatException(
      'Versão de textos prontos não suportada: ${decoded['versao']}.',
    );
  }
  final rawTexts = decoded['textos'];
  if (rawTexts is! List || rawTexts.isEmpty) {
    throw const FormatException(
      'A lista "textos" deve existir e não ser vazia.',
    );
  }

  final ids = <String>{};
  return [for (final raw in rawTexts) _parseText(raw, ids)];
}

ReadyText _parseText(Object? raw, Set<String> ids) {
  if (raw is! Map<String, Object?>) {
    throw const FormatException('Cada texto deve ser um objeto.');
  }
  final id = raw['id'];
  if (id is! String || id.trim().isEmpty) {
    throw const FormatException('Cada texto precisa de "id" não vazio.');
  }
  final trimmedId = id.trim();
  if (!ids.add(trimmedId)) {
    throw FormatException('Id de texto duplicado: "$trimmedId".');
  }
  final titulo = raw['titulo'];
  if (titulo is! String || titulo.trim().isEmpty) {
    throw FormatException(
      'O texto "$trimmedId" precisa de "titulo" não vazio.',
    );
  }
  final rawParagraphs = raw['paragrafos'];
  if (rawParagraphs is! List || rawParagraphs.isEmpty) {
    throw FormatException(
      'O texto "$trimmedId" precisa de "paragrafos" não vazia.',
    );
  }

  final paragraphs = <String>[];
  for (final rawParagraph in rawParagraphs) {
    if (rawParagraph is! String || countWords(rawParagraph) < 1) {
      throw FormatException('O texto "$trimmedId" tem um parágrafo vazio.');
    }
    paragraphs.add(rawParagraph);
  }

  final text = ReadyText(
    id: trimmedId,
    titulo: titulo.trim(),
    paragrafos: paragraphs,
  );
  for (final bloco in text.blocos) {
    final words = countWords(bloco);
    if (words < 1 || words > _maxWordsPerBlock) {
      throw FormatException(
        'O texto "$trimmedId" tem um bloco fora do limite de '
        '$_maxWordsPerBlock palavras.',
      );
    }
  }
  return text;
}
