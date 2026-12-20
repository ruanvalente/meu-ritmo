import 'dart:convert';
import 'dart:typed_data';

import '../../import/domain/import_draft.dart';
import '../../library/domain/text_origin.dart';

/// Arquivo de biblioteca do Meu Ritmo (issue #70): JSON versionado
/// com textos, progresso, sessões e respostas — sem nome e sem
/// preferências, que ficam no aparelho (decisão do gate de
/// 2026-12-19). É a rede de segurança da versão web e o caminho
/// futuro entre celular e computador; importar nunca apaga o que
/// já existe: mescla por id e o mais recente vence.
const libraryBackupFormat = 'meu-ritmo-biblioteca';
const libraryBackupVersion = 1;
const maxLibraryBackupBytes = 64 * 1024 * 1024;

const _maxTexts = 500;
const _maxSessions = 200000;
const _maxAnswers = 500000;
const _maxBlocksPerText = 10000;
const _maxIdLength = 128;
const _maxWordPosition = 100000;
const _maxTimestampMs = 4102444800000;

enum LibraryBackupIssue { invalid, futureVersion, tooLarge }

class LibraryBackupException implements Exception {
  const LibraryBackupException(this.issue);

  final LibraryBackupIssue issue;
}

const _invalid = LibraryBackupException(LibraryBackupIssue.invalid);

class BackupText {
  const BackupText({
    required this.id,
    required this.title,
    required this.origin,
    required this.blocks,
    required this.createdAtMs,
    required this.updatedAtMs,
    required this.blockPosition,
    required this.wordPosition,
    required this.completedBlocks,
    required this.lastReadAtMs,
    this.titleUpdatedAtMs,
  });

  final String id;
  final String title;
  final TextOrigin origin;
  final List<String> blocks;
  final int createdAtMs;

  /// Relógio da posição de leitura, independente do título.
  /// Um pronto nunca lido usa zero para não vencer progresso remoto.
  final int updatedAtMs;
  final int blockPosition;
  final int wordPosition;
  final int completedBlocks;
  final int? lastReadAtMs;
  final int? titleUpdatedAtMs;

  bool get inProgress => completedBlocks > 0 && completedBlocks < blocks.length;

  bool winsOver(BackupText existing) => updatedAtMs > existing.updatedAtMs;

  BackupText titleWinnerAgainst(BackupText existing) {
    if (origin == TextOrigin.ready && existing.origin == TextOrigin.ready) {
      final incoming = titleUpdatedAtMs;
      final local = existing.titleUpdatedAtMs;
      if (incoming != null || local != null) {
        return (incoming ?? 0) > (local ?? 0) ? this : existing;
      }
    }
    // Backups v1 anteriores não guardavam o relógio do título.
    return winsOver(existing) ? this : existing;
  }
}

class BackupSession {
  const BackupSession({
    required this.id,
    required this.textId,
    required this.startedAtMs,
    required this.chosenDurationMinutes,
    required this.extensions,
    required this.readSeconds,
    required this.stopBlock,
    required this.stopWord,
    required this.outcome,
  });

  final String id;
  final String textId;
  final int startedAtMs;
  final int chosenDurationMinutes;
  final int extensions;
  final int readSeconds;
  final int stopBlock;
  final int stopWord;

  /// `tempo`, `texto`, `interrompida` ou nulo (sessão aberta).
  final String? outcome;

  /// Sessão não tem instante de atualização: vence quem leu mais;
  /// empatado, quem já tem desfecho.
  bool winsOver(BackupSession existing) {
    if (readSeconds != existing.readSeconds) {
      return readSeconds > existing.readSeconds;
    }
    if (extensions != existing.extensions) {
      return extensions > existing.extensions;
    }
    return existing.outcome == null && outcome != null;
  }
}

class BackupAnswer {
  const BackupAnswer({
    required this.sessionId,
    required this.textId,
    required this.blockOrder,
    required this.state,
    required this.presentedAtMs,
    required this.updatedAtMs,
  });

  final String sessionId;
  final String textId;
  final int blockOrder;

  /// `entendi`, `mais_ou_menos`, `nao_entendi`, `pulada` ou
  /// `sem_resposta`, como no esquema v4.
  final String state;
  final int presentedAtMs;
  final int updatedAtMs;

  /// Mais recente vence, mas `sem_resposta` nunca sobrescreve uma
  /// resposta já dada (mesma regra monotônica da escrita local).
  bool winsOver(BackupAnswer existing) {
    if (existing.state != 'sem_resposta' && state == 'sem_resposta') {
      return false;
    }
    return updatedAtMs > existing.updatedAtMs;
  }
}

class LibraryBackup {
  const LibraryBackup({
    required this.exportedAt,
    required this.texts,
    required this.sessions,
    required this.answers,
  });

  final DateTime exportedAt;
  final List<BackupText> texts;
  final List<BackupSession> sessions;
  final List<BackupAnswer> answers;

  int get inProgressCount => texts.where((text) => text.inProgress).length;

  /// Exportar obedece aos mesmos limites de importar: uma cópia
  /// que o próprio app recusaria nunca é gerada como sucesso.
  String encode() {
    if (texts.length > _maxTexts ||
        sessions.length > _maxSessions ||
        answers.length > _maxAnswers ||
        texts.any(
          (text) =>
              text.blocks.isEmpty ||
              text.blocks.length > _maxBlocksPerText ||
              text.blocks.fold<int>(0, (sum, block) => sum + block.length) >
                  maxImportTextLength,
        )) {
      throw const LibraryBackupException(LibraryBackupIssue.tooLarge);
    }
    final encoded = const JsonEncoder.withIndent('  ').convert({
      'formato': libraryBackupFormat,
      'versao': libraryBackupVersion,
      'exportadoEm': exportedAt.toUtc().toIso8601String(),
      'textos': [
        for (final text in texts)
          {
            'id': text.id,
            'titulo': text.title,
            'origem': text.origin.dbValue,
            'criadoEm': text.createdAtMs,
            'atualizadoEm': text.updatedAtMs,
            if (text.titleUpdatedAtMs != null)
              'tituloAtualizadoEm': text.titleUpdatedAtMs,
            'posicaoBloco': text.blockPosition,
            'posicaoPalavra': text.wordPosition,
            'maiorPosicaoBloco': text.completedBlocks,
            'ultimaLeituraEm': text.lastReadAtMs,
            'trechos': text.blocks,
          },
      ],
      'sessoes': [
        for (final session in sessions)
          {
            'id': session.id,
            'textoId': session.textId,
            'inicioEm': session.startedAtMs,
            'duracaoEscolhidaMin': session.chosenDurationMinutes,
            'extensoes': session.extensions,
            'segundosLidos': session.readSeconds,
            'posicaoBloco': session.stopBlock,
            'posicaoPalavra': session.stopWord,
            'desfecho': session.outcome,
          },
      ],
      'respostas': [
        for (final answer in answers)
          {
            'sessaoId': answer.sessionId,
            'textoId': answer.textId,
            'ordemBloco': answer.blockOrder,
            'estado': answer.state,
            'apresentadaEm': answer.presentedAtMs,
            'atualizadaEm': answer.updatedAtMs,
          },
      ],
    });
    if (utf8.encode(encoded).length > maxLibraryBackupBytes) {
      throw const LibraryBackupException(LibraryBackupIssue.tooLarge);
    }
    return encoded;
  }

  /// Valida o arquivo inteiro antes de qualquer escrita: arquivo
  /// inválido ou de versão futura é recusado sem tocar na
  /// biblioteca que já existe.
  static LibraryBackup parseBytes(Uint8List bytes) {
    if (bytes.length > maxLibraryBackupBytes) {
      throw const LibraryBackupException(LibraryBackupIssue.tooLarge);
    }
    final String source;
    try {
      source = utf8.decode(bytes);
    } on FormatException {
      throw _invalid;
    }
    return parse(source);
  }

  static LibraryBackup parse(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      throw _invalid;
    }
    final root = _map(decoded);
    if (root['formato'] != libraryBackupFormat) throw _invalid;
    final version = _int(root, 'versao');
    if (version > libraryBackupVersion) {
      throw const LibraryBackupException(LibraryBackupIssue.futureVersion);
    }
    if (version < 1) throw _invalid;
    final exportedAt = DateTime.tryParse(_string(root, 'exportadoEm'));
    if (exportedAt == null) throw _invalid;

    final texts = _texts(_list(root, 'textos', _maxTexts));
    final textById = {for (final text in texts) text.id: text};
    final sessions = _sessions(_list(root, 'sessoes', _maxSessions), textById);
    final sessionById = {for (final session in sessions) session.id: session};
    final answers = _answers(
      _list(root, 'respostas', _maxAnswers),
      textById,
      sessionById,
    );
    return LibraryBackup(
      exportedAt: exportedAt,
      texts: texts,
      sessions: sessions,
      answers: answers,
    );
  }
}

class LibraryBackupImportResult {
  const LibraryBackupImportResult({
    required this.appliedTexts,
    required this.appliedSessions,
    required this.appliedAnswers,
  });

  final int appliedTexts;
  final int appliedSessions;
  final int appliedAnswers;
}

abstract interface class LibraryBackupStore {
  Future<LibraryBackup> exportLibrary();

  /// Mescla transacional: ou aplica inteiro, ou nada muda.
  Future<LibraryBackupImportResult> importLibrary(LibraryBackup backup);
}

List<BackupText> _texts(List<Object?> rows) {
  final seen = <String>{};
  final texts = <BackupText>[];
  for (final row in rows) {
    final map = _map(row);
    final id = _id(map, 'id');
    if (!seen.add(id)) throw _invalid;
    final title = _string(map, 'titulo');
    if (title.trim().isEmpty || title.length > maxImportTitleLength) {
      throw _invalid;
    }
    final origin = _origin(_string(map, 'origem'));
    final blocks = _blocks(map);
    final blockPosition = _boundedInt(map, 'posicaoBloco', blocks.length - 1);
    final completed = _boundedInt(map, 'maiorPosicaoBloco', blocks.length);
    final lastReadAt = _nullableTimestamp(map, 'ultimaLeituraEm');
    texts.add(
      BackupText(
        id: id,
        title: title,
        origin: origin,
        blocks: blocks,
        createdAtMs: _timestamp(map, 'criadoEm'),
        updatedAtMs: _timestamp(map, 'atualizadoEm', allowZero: true),
        blockPosition: blockPosition,
        wordPosition: _boundedInt(map, 'posicaoPalavra', _maxWordPosition),
        completedBlocks: completed,
        lastReadAtMs: lastReadAt,
        titleUpdatedAtMs: _nullableTimestamp(map, 'tituloAtualizadoEm'),
      ),
    );
  }
  return texts;
}

List<String> _blocks(Map<String, Object?> map) {
  final rows = _list(map, 'trechos', _maxBlocksPerText);
  if (rows.isEmpty) throw _invalid;
  var totalLength = 0;
  final blocks = <String>[];
  for (final row in rows) {
    if (row is! String || row.trim().isEmpty) throw _invalid;
    totalLength += row.length;
    if (totalLength > maxImportTextLength) throw _invalid;
    blocks.add(row);
  }
  return blocks;
}

List<BackupSession> _sessions(
  List<Object?> rows,
  Map<String, BackupText> textById,
) {
  final seen = <String>{};
  final sessions = <BackupSession>[];
  for (final row in rows) {
    final map = _map(row);
    final id = _id(map, 'id');
    if (!seen.add(id)) throw _invalid;
    final textId = _id(map, 'textoId');
    if (!textById.containsKey(textId)) throw _invalid;
    final duration = _int(map, 'duracaoEscolhidaMin');
    if (!const [5, 10, 15].contains(duration)) throw _invalid;
    final outcome = map['desfecho'];
    if (outcome != null &&
        (outcome is! String ||
            !const ['tempo', 'texto', 'interrompida'].contains(outcome))) {
      throw _invalid;
    }
    sessions.add(
      BackupSession(
        id: id,
        textId: textId,
        startedAtMs: _timestamp(map, 'inicioEm'),
        chosenDurationMinutes: duration,
        extensions: _boundedInt(map, 'extensoes', 100000),
        readSeconds: _boundedInt(map, 'segundosLidos', 100000000),
        stopBlock: _boundedInt(map, 'posicaoBloco', _maxBlocksPerText),
        stopWord: _boundedInt(map, 'posicaoPalavra', _maxWordPosition),
        outcome: outcome as String?,
      ),
    );
  }
  return sessions;
}

List<BackupAnswer> _answers(
  List<Object?> rows,
  Map<String, BackupText> textById,
  Map<String, BackupSession> sessionById,
) {
  final seen = <(String, int)>{};
  final answers = <BackupAnswer>[];
  for (final row in rows) {
    final map = _map(row);
    final sessionId = _id(map, 'sessaoId');
    final textId = _id(map, 'textoId');
    final session = sessionById[sessionId];
    final text = textById[textId];
    if (session == null || text == null || session.textId != textId) {
      throw _invalid;
    }
    final blockOrder = _boundedInt(map, 'ordemBloco', text.blocks.length - 1);
    if (!seen.add((sessionId, blockOrder))) throw _invalid;
    final state = _string(map, 'estado');
    if (!const [
      'entendi',
      'mais_ou_menos',
      'nao_entendi',
      'pulada',
      'sem_resposta',
    ].contains(state)) {
      throw _invalid;
    }
    final presentedAt = _timestamp(map, 'apresentadaEm');
    final updatedAt = _timestamp(map, 'atualizadaEm');
    if (updatedAt < presentedAt) throw _invalid;
    answers.add(
      BackupAnswer(
        sessionId: sessionId,
        textId: textId,
        blockOrder: blockOrder,
        state: state,
        presentedAtMs: presentedAt,
        updatedAtMs: updatedAt,
      ),
    );
  }
  return answers;
}

TextOrigin _origin(String value) {
  for (final origin in TextOrigin.values) {
    if (origin.dbValue == value) return origin;
  }
  throw _invalid;
}

Map<String, Object?> _map(Object? value) {
  if (value is! Map) throw _invalid;
  return value.cast<String, Object?>();
}

List<Object?> _list(Map<String, Object?> map, String key, int maxLength) {
  final value = map[key];
  if (value is! List || value.length > maxLength) throw _invalid;
  return value.cast<Object?>();
}

String _string(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is! String) throw _invalid;
  return value;
}

String _id(Map<String, Object?> map, String key) {
  final value = _string(map, key);
  if (value.isEmpty || value.length > _maxIdLength) throw _invalid;
  return value;
}

int _int(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is! int) throw _invalid;
  return value;
}

int _boundedInt(Map<String, Object?> map, String key, int max) {
  final value = _int(map, key);
  if (value < 0 || value > max) throw _invalid;
  return value;
}

int _timestamp(Map<String, Object?> map, String key, {bool allowZero = false}) {
  final value = _int(map, key);
  if (value < (allowZero ? 0 : 1) || value > _maxTimestampMs) throw _invalid;
  return value;
}

int? _nullableTimestamp(Map<String, Object?> map, String key) {
  if (map[key] == null) return null;
  return _timestamp(map, key);
}
