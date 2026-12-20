import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import '../../../core/text/word_count.dart';
import '../../comprehension/domain/comprehension_record.dart';
import '../../comprehension/domain/comprehension_repository.dart';
import '../../focus/domain/session_record.dart';
import '../../focus/domain/session_repository.dart';
import '../../import/domain/import_draft.dart';
import '../../import/domain/import_repository.dart';
import '../../progress/domain/library_backup.dart';
import '../../progress/domain/progress_data_eraser.dart';
import '../../reader/domain/reading_text.dart';
import '../../reader/domain/reading_text_repository.dart';
import '../domain/library_snapshot.dart';
import '../domain/reading_progress.dart';
import '../domain/text_origin.dart';
import '../domain/text_repository.dart';
import 'library_text_mapper.dart';
import 'ready_texts_source.dart';

const String _databaseName = 'meu_ritmo.db';
const int _databaseVersion = 5;
const String _readyOriginValue = 'pronto';

const String _commonSelect = '''
SELECT t.*,
  (SELECT COUNT(*) FROM blocos b WHERE b.texto_id = t.id) AS total_blocos,
  (SELECT COALESCE(SUM(b.palavras), 0) FROM blocos b
     WHERE b.texto_id = t.id AND b.ordem < t.posicao_bloco)
       AS palavras_antes_do_bloco,
  (SELECT COALESCE(SUM(b.palavras), 0) FROM blocos b
     WHERE b.texto_id = t.id AND b.ordem <= t.posicao_bloco)
       AS palavras_ate_bloco
FROM textos t
''';

/// Persistência local da Home/Biblioteca com sqflite (ADR-0007).
///
/// A base é aberta no primeiro [loadLibrary] e só é cacheada em caso de
/// sucesso; uma falha de abertura não fica cacheada, então a próxima
/// tentativa tenta de novo.
class SqfliteTextRepository
    implements
        TextRepository,
        ImportRepository,
        ReadingTextRepository,
        SessionRepository,
        ComprehensionRepository,
        ProgressDataEraser,
        LibraryBackupStore {
  SqfliteTextRepository({
    required this.readyTextsSource,
    this.databaseFactory,
    this.databasePath = _databaseName,
    this.prepareStorage,
  });

  final ReadyTextsSource readyTextsSource;
  final sqflite.DatabaseFactory? databaseFactory;
  final String databasePath;
  final Future<void> Function()? prepareStorage;

  sqflite.Database? _database;
  Future<sqflite.Database>? _opening;

  Future<sqflite.Database> _open() {
    final cached = _database;
    if (cached != null) {
      return Future.value(cached);
    }
    return _opening ??= _openOnce();
  }

  Future<sqflite.Database> _openOnce() async {
    try {
      await prepareStorage?.call();
      final factory = databaseFactory ?? sqflite.databaseFactory;
      final database = await factory.openDatabase(
        databasePath,
        options: sqflite.OpenDatabaseOptions(
          version: _databaseVersion,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, _) => _createSchemaAndSeed(db),
          onUpgrade: _upgradeSchema,
        ),
      );
      _database = database;
      await _recoverOpenSessions(database);
      return database;
    } finally {
      _opening = null;
    }
  }

  /// Sessão que ficou aberta (sistema encerrou o app no meio) é
  /// fechada como interrompida com os segundos do último
  /// checkpoint — ausência nunca é contada. Quem morreu no fim do
  /// tempo/texto já tinha desfecho gravado e não é tocado. Falha
  /// aqui não bloqueia a biblioteca: a próxima abertura tenta de
  /// novo (a abertura cacheada não roda de novo neste processo,
  /// então a sessão corrente nunca é fechada por isto).
  Future<void> _recoverOpenSessions(sqflite.Database db) async {
    try {
      await db.rawUpdate(
        "UPDATE sessoes SET desfecho = 'interrompida' "
        'WHERE desfecho IS NULL',
      );
    } on Exception {
      // Registro não bloqueia leitura; tenta na próxima abertura.
    }
  }

  Future<void> _createSchemaAndSeed(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE textos (
        id TEXT PRIMARY KEY,
        titulo TEXT NOT NULL,
        origem TEXT NOT NULL
          CHECK (origem IN ('pronto', 'colado', 'pdf', 'foto')),
        palavras INTEGER NOT NULL CHECK (palavras >= 0),
        posicao_bloco INTEGER NOT NULL DEFAULT 0 CHECK (posicao_bloco >= 0),
        posicao_palavra INTEGER NOT NULL DEFAULT 0
          CHECK (posicao_palavra >= 0),
        maior_posicao_bloco INTEGER NOT NULL DEFAULT 0
          CHECK (maior_posicao_bloco >= 0),
        ultima_leitura_em INTEGER,
        criado_em INTEGER NOT NULL,
        titulo_atualizado_em INTEGER
      );
    ''');
    await db.execute(
      'CREATE INDEX idx_textos_origem_criado_em '
      'ON textos (origem, criado_em DESC);',
    );
    await db.execute('''
      CREATE TABLE blocos (
        id TEXT PRIMARY KEY,
        texto_id TEXT NOT NULL
          REFERENCES textos (id) ON DELETE CASCADE,
        ordem INTEGER NOT NULL CHECK (ordem >= 0),
        conteudo TEXT NOT NULL,
        palavras INTEGER NOT NULL CHECK (palavras >= 0),
        UNIQUE (texto_id, ordem)
      );
    ''');

    await _createSessionsTable(db);
    await _createComprehensionAnswersTable(db);

    final readyTexts = await readyTextsSource.load();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final batch = db.batch();
    for (var index = 0; index < readyTexts.length; index++) {
      final text = readyTexts[index];
      final createdAt = now - (readyTexts.length - 1 - index) * 1000;
      _insertText(
        batch,
        id: text.id,
        title: text.titulo,
        origin: _readyOriginValue,
        blocks: text.blocos,
        words: text.palavras,
        createdAt: createdAt,
      );
    }
    await batch.commit(noResult: true);
  }

  /// v1→v2: marca d'água de trechos concluídos, com backfill a
  /// partir da posição salva (melhor aproximação legada).
  /// v2→v3: tabela de sessões (MR-07, ADR-0009), aditiva e sem
  /// backfill — sessão passada não é inventada. v3→v4: tabela de
  /// respostas de compreensão (MR-08, ADR-0010), também aditiva e
  /// sem backfill. v4→v5: relógio separado para títulos de prontos.
  /// Tudo numa transação do sqflite.
  Future<void> _upgradeSchema(
    sqflite.Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE textos ADD COLUMN maior_posicao_bloco '
        'INTEGER NOT NULL DEFAULT 0 CHECK (maior_posicao_bloco >= 0)',
      );
      await db.execute('UPDATE textos SET maior_posicao_bloco = posicao_bloco');
    }
    if (oldVersion < 3) {
      await _createSessionsTable(db);
    }
    if (oldVersion < 4) {
      await _createComprehensionAnswersTable(db);
    }
    if (oldVersion < 5) {
      await _migrateReadyTitleTimestamps(db);
    }
  }

  Future<void> _migrateReadyTitleTimestamps(sqflite.Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(textos)');
    if (!columns.any((column) => column['name'] == 'titulo_atualizado_em')) {
      await db.execute(
        'ALTER TABLE textos ADD COLUMN titulo_atualizado_em INTEGER',
      );
    }

    final untracked = await db.query(
      'textos',
      columns: ['id'],
      where: 'origem = ? AND titulo_atualizado_em IS NULL',
      whereArgs: [_readyOriginValue],
      limit: 1,
    );
    if (untracked.isEmpty) return;

    // A v4 não registrava edições de título. Para títulos que diferem do
    // catálogo, use a atividade anterior como aproximação, não a migração.
    final catalog = await readyTextsSource.load();
    final batch = db.batch();
    for (final entry in catalog) {
      batch.rawUpdate(
        'UPDATE textos SET titulo_atualizado_em = '
        'MAX(criado_em, COALESCE(ultima_leitura_em, 0)) '
        'WHERE id = ? AND origem = ? AND titulo != ? '
        'AND titulo_atualizado_em IS NULL',
        [entry.id, _readyOriginValue, entry.titulo],
      );
    }
    await batch.commit(noResult: true);
  }

  /// `IF NOT EXISTS` é o rollback seguro: um build v2 sobre um
  /// banco v3 ignora a tabela extra e rebaixa a versão; na
  /// re-atualização, a tabela e as sessões são reaproveitadas em
  /// vez de a migração falhar para sempre. Sem `onDowngrade`:
  /// apagar tabela em downgrade destruiria registro da pessoa.
  Future<void> _createSessionsTable(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sessoes (
        id TEXT PRIMARY KEY,
        texto_id TEXT NOT NULL
          REFERENCES textos (id) ON DELETE CASCADE,
        inicio_em INTEGER NOT NULL,
        duracao_escolhida_min INTEGER NOT NULL
          CHECK (duracao_escolhida_min IN (5, 10, 15)),
        extensoes INTEGER NOT NULL DEFAULT 0 CHECK (extensoes >= 0),
        segundos_lidos INTEGER NOT NULL DEFAULT 0
          CHECK (segundos_lidos >= 0),
        posicao_bloco INTEGER NOT NULL DEFAULT 0
          CHECK (posicao_bloco >= 0),
        posicao_palavra INTEGER NOT NULL DEFAULT 0
          CHECK (posicao_palavra >= 0),
        desfecho TEXT
          CHECK (desfecho IN ('tempo', 'texto', 'interrompida'))
      );
    ''');
    // Tabela pré-existente de esquema incompatível (corrupção) não
    // pode travar a migração nem a biblioteca: sem a coluna, o
    // índice é pulado e só a escrita do registro falha depois.
    final columns = await db.rawQuery('PRAGMA table_info(sessoes)');
    if (columns.any((column) => column['name'] == 'inicio_em')) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_sessoes_inicio_em '
        'ON sessoes (inicio_em DESC);',
      );
    }
  }

  /// Mesmo `IF NOT EXISTS` das sessões: build v3 sobre banco v4
  /// ignora a tabela extra e rebaixa a versão; na re-atualização,
  /// tabela e respostas são reaproveitadas. Sem `onDowngrade`.
  Future<void> _createComprehensionAnswersTable(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS respostas_compreensao (
        sessao_id TEXT NOT NULL
          REFERENCES sessoes (id) ON DELETE CASCADE,
        texto_id TEXT NOT NULL
          REFERENCES textos (id) ON DELETE CASCADE,
        ordem_bloco INTEGER NOT NULL CHECK (ordem_bloco >= 0),
        estado TEXT NOT NULL CHECK (estado IN
          ('entendi', 'mais_ou_menos', 'nao_entendi', 'pulada',
           'sem_resposta')),
        apresentada_em INTEGER NOT NULL,
        atualizada_em INTEGER NOT NULL,
        PRIMARY KEY (sessao_id, ordem_bloco)
      );
    ''');
    // Tabela pré-existente incompatível não trava a migração nem
    // a biblioteca: sem as colunas, os índices são pulados e só a
    // escrita da resposta falha depois, sem bloquear a leitura.
    final columns = await db.rawQuery(
      'PRAGMA table_info(respostas_compreensao)',
    );
    final names = {for (final column in columns) column['name']};
    if (names.contains('apresentada_em')) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_respostas_apresentada_em '
        'ON respostas_compreensao (apresentada_em DESC);',
      );
    }
    if (names.contains('texto_id')) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_respostas_texto_id '
        'ON respostas_compreensao (texto_id);',
      );
    }
  }

  void _insertText(
    sqflite.Batch batch, {
    required String id,
    required String title,
    required String origin,
    required List<String> blocks,
    required int words,
    required int createdAt,
  }) {
    batch.insert('textos', {
      'id': id,
      'titulo': title,
      'origem': origin,
      'palavras': words,
      'criado_em': createdAt,
    });
    for (var order = 0; order < blocks.length; order++) {
      final block = blocks[order];
      batch.insert('blocos', {
        'id': '$id#$order',
        'texto_id': id,
        'ordem': order,
        'conteudo': block,
        'palavras': countWords(block),
      });
    }
  }

  @override
  Future<List<ImportDraft>> loadReadyTexts() async {
    final db = await _open();
    final rows = await db.rawQuery(
      'SELECT t.id, t.titulo, b.conteudo FROM textos t '
      'JOIN blocos b ON b.texto_id = t.id WHERE t.origem = ? '
      'ORDER BY t.criado_em ASC, t.id ASC, b.ordem ASC',
      [_readyOriginValue],
    );
    final bodies = <String, StringBuffer>{};
    final titles = <String, String>{};
    for (final row in rows) {
      final id = row['id'] as String;
      titles[id] = row['titulo'] as String;
      bodies.putIfAbsent(id, StringBuffer.new).writeln(row['conteudo']);
    }
    return [
      for (final entry in bodies.entries)
        ImportDraft(
          origin: TextOrigin.ready,
          readyId: entry.key,
          title: titles[entry.key]!,
          body: entry.value.toString().trimRight(),
        ),
    ];
  }

  @override
  Future<ImportedText> saveImport(ImportDraft draft, String title) async {
    final db = await _open();
    if (draft.origin == TextOrigin.ready) {
      final id = draft.readyId;
      if (id == null) throw StateError('Texto pronto sem ID.');
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      final count = await db.rawUpdate(
        'UPDATE textos SET titulo = ?, titulo_atualizado_em = '
        'CASE WHEN titulo <> ? THEN '
        'MAX(?, COALESCE(titulo_atualizado_em, 0) + 1) '
        'ELSE titulo_atualizado_em END WHERE id = ? AND origem = ?',
        [title, title, now, id, _readyOriginValue],
      );
      if (count != 1) throw const FormatException('Texto pronto indisponível.');
      return (id: id, title: title);
    }

    final random = Random.secure();
    final suffix = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final id = 'import-$suffix';
    final blocks = await compute(_splitImport, draft);
    final batch = db.batch();
    _insertText(
      batch,
      id: id,
      title: title,
      origin: draft.origin.dbValue,
      blocks: blocks,
      words: draft.wordCount,
      createdAt: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    // O batch grava o texto e seus blocos na mesma transação.
    await batch.commit(noResult: true);
    return (id: id, title: title);
  }

  @override
  Future<LibrarySnapshot> loadLibrary() async {
    final db = await _open();
    return db.transaction((txn) async {
      final myRows = await txn.rawQuery(
        '$_commonSelect WHERE t.origem != ? '
        'ORDER BY t.criado_em DESC, t.id DESC',
        [TextOrigin.ready.dbValue],
      );
      final readyRows = await txn.rawQuery(
        '$_commonSelect WHERE t.origem = ? '
        'ORDER BY t.criado_em ASC, t.id ASC',
        [TextOrigin.ready.dbValue],
      );
      final continueRows = await txn.rawQuery(
        '$_commonSelect WHERE t.ultima_leitura_em IS NOT NULL '
        'AND t.maior_posicao_bloco < '
        '(SELECT COUNT(*) FROM blocos b WHERE b.texto_id = t.id) '
        'ORDER BY t.ultima_leitura_em DESC, t.id DESC LIMIT 1',
      );

      return LibrarySnapshot(
        myTexts: myRows.map(libraryTextFromRow).toList(),
        readyTexts: readyRows.map(libraryTextFromRow).toList(),
        continueText: continueRows.isEmpty
            ? null
            : libraryTextFromRow(continueRows.first),
      );
    });
  }

  @override
  Future<void> saveReadingPosition({
    required String textId,
    required int blockPosition,
    required int wordPosition,
    required int completedBlocks,
  }) async {
    if (blockPosition < 0 || wordPosition < 0 || completedBlocks < 0) {
      throw ArgumentError('posição e concluídos não podem ser negativos');
    }
    final db = await _open();
    final count = await db.rawUpdate(
      'UPDATE textos SET posicao_bloco = ?, posicao_palavra = ?, '
      'maior_posicao_bloco = MAX(maior_posicao_bloco, MIN(?, '
      '(SELECT COUNT(*) FROM blocos b WHERE b.texto_id = textos.id))), '
      'ultima_leitura_em = ? WHERE id = ?',
      [
        blockPosition,
        wordPosition,
        completedBlocks,
        DateTime.now().toUtc().millisecondsSinceEpoch,
        textId,
      ],
    );
    if (count != 1) {
      throw StateError('Texto indisponível para salvar a posição.');
    }
  }

  @override
  Future<ReadingText> loadReadingText(String textId) async {
    final db = await _open();
    return db.transaction((txn) async {
      final textRows = await txn.query(
        'textos',
        where: 'id = ?',
        whereArgs: [textId],
        limit: 1,
      );
      if (textRows.isEmpty) {
        throw const ReadingTextUnavailableException();
      }
      final blockRows = await txn.query(
        'blocos',
        columns: ['ordem', 'conteudo', 'palavras'],
        where: 'texto_id = ?',
        whereArgs: [textId],
        orderBy: 'ordem ASC',
      );
      final blocks = <ReadingBlock>[];
      for (var index = 0; index < blockRows.length; index++) {
        final row = blockRows[index];
        final content = row['conteudo'] as String;
        if (row['ordem'] != index || content.trim().isEmpty) {
          throw const ReadingTextUnavailableException();
        }
        blocks.add(
          ReadingBlock(
            order: index,
            content: content,
            wordCount: row['palavras'] as int,
          ),
        );
      }
      if (blocks.isEmpty) {
        throw const ReadingTextUnavailableException();
      }
      final row = textRows.first;
      final blockPosition = (row['posicao_bloco'] as int)
          .clamp(0, blocks.length - 1)
          .toInt();
      final watermark = row['maior_posicao_bloco'] as int? ?? blockPosition;
      return ReadingText(
        id: row['id'] as String,
        title: row['titulo'] as String,
        blocks: blocks,
        blockPosition: blockPosition,
        wordPosition: row['posicao_palavra'] as int,
        progress: ReadingProgress.from(
          total: blocks.length,
          completedWatermark: watermark,
          blockPosition: blockPosition,
          opened:
              row['ultima_leitura_em'] != null ||
              blockPosition > 0 ||
              watermark > 0,
        ),
        totalMinutes: totalMinutesFrom(totalWords: row['palavras'] as int),
      );
    });
  }

  /// Update-then-insert numa transação em vez de
  /// `ON CONFLICT ... DO UPDATE`: essa sintaxe exige SQLite
  /// 3.24+, mas o Android API 24 (piso do app) traz SQLite
  /// anterior e toda escrita de sessão falharia nele.
  @override
  Future<void> saveSession(SessionRecord record) async {
    final db = await _open();
    await db.transaction((txn) async {
      final updated = await txn.update(
        'sessoes',
        {
          'extensoes': record.extensions,
          'segundos_lidos': record.readSeconds,
          'posicao_bloco': record.stopBlock,
          'posicao_palavra': record.stopWord,
          'desfecho': _sessionOutcomeValue(record),
        },
        where: 'id = ?',
        whereArgs: [record.id],
      );
      if (updated == 0) {
        await txn.insert('sessoes', _sessionRow(record));
      }
    });
  }

  Map<String, Object?> _sessionRow(SessionRecord record) {
    return {
      'id': record.id,
      'texto_id': record.textId,
      'inicio_em': record.startedAt.toUtc().millisecondsSinceEpoch,
      'duracao_escolhida_min': record.chosenDurationMinutes,
      'extensoes': record.extensions,
      'segundos_lidos': record.readSeconds,
      'posicao_bloco': record.stopBlock,
      'posicao_palavra': record.stopWord,
      'desfecho': _sessionOutcomeValue(record),
    };
  }

  String? _sessionOutcomeValue(SessionRecord record) {
    return switch (record.outcome) {
      SessionOutcome.time => 'tempo',
      SessionOutcome.text => 'texto',
      SessionOutcome.interrupted => 'interrompida',
      null => null,
    };
  }

  /// Escrita monotônica numa transação, sem
  /// `ON CONFLICT ... DO UPDATE` (SQLite 3.24+, ausente no
  /// Android API 24 — lição do P1 da MR-07): garante a linha da
  /// sessão sem sobrescrever desfecho mais novo, resolve só a
  /// partir de `sem_resposta` (primeiro estado escolhido vence)
  /// e insere se ainda não existe. `sem_resposta` atrasado nunca
  /// sobrescreve resposta.
  @override
  Future<void> saveAnswer(
    ComprehensionRecord record, {
    required SessionRecord session,
  }) async {
    final db = await _open();
    await db.transaction((txn) async {
      await txn.insert(
        'sessoes',
        _sessionRow(session),
        conflictAlgorithm: sqflite.ConflictAlgorithm.ignore,
      );
      if (record.answer != ComprehensionAnswer.unanswered) {
        final updated = await txn.update(
          'respostas_compreensao',
          {
            'estado': _answerValue(record.answer),
            'atualizada_em': record.updatedAt.toUtc().millisecondsSinceEpoch,
          },
          where: 'sessao_id = ? AND ordem_bloco = ? AND estado = ?',
          whereArgs: [record.sessionId, record.blockOrder, 'sem_resposta'],
        );
        if (updated > 0) return;
      }
      await txn.insert(
        'respostas_compreensao',
        {
          'sessao_id': record.sessionId,
          'texto_id': record.textId,
          'ordem_bloco': record.blockOrder,
          'estado': _answerValue(record.answer),
          'apresentada_em': record.presentedAt.toUtc().millisecondsSinceEpoch,
          'atualizada_em': record.updatedAt.toUtc().millisecondsSinceEpoch,
        },
        conflictAlgorithm: sqflite.ConflictAlgorithm.ignore,
      );
    });
  }

  String _answerValue(ComprehensionAnswer answer) {
    return switch (answer) {
      ComprehensionAnswer.understood => 'entendi',
      ComprehensionAnswer.partlyUnderstood => 'mais_ou_menos',
      ComprehensionAnswer.notUnderstood => 'nao_entendi',
      ComprehensionAnswer.skipped => 'pulada',
      ComprehensionAnswer.unanswered => 'sem_resposta',
    };
  }

  @override
  Future<List<ComprehensionRecord>> loadAnswers() async {
    final db = await _open();
    final rows = await db.query(
      'respostas_compreensao',
      orderBy: 'apresentada_em ASC, sessao_id ASC, ordem_bloco ASC',
    );
    return [
      for (final row in rows)
        ComprehensionRecord(
          sessionId: row['sessao_id'] as String,
          textId: row['texto_id'] as String,
          blockOrder: row['ordem_bloco'] as int,
          answer: switch (row['estado']) {
            'entendi' => ComprehensionAnswer.understood,
            'mais_ou_menos' => ComprehensionAnswer.partlyUnderstood,
            'nao_entendi' => ComprehensionAnswer.notUnderstood,
            'pulada' => ComprehensionAnswer.skipped,
            'sem_resposta' => ComprehensionAnswer.unanswered,
            _ => throw const FormatException(
              'Estado de resposta desconhecido no banco local.',
            ),
          },
          presentedAt: DateTime.fromMillisecondsSinceEpoch(
            row['apresentada_em'] as int,
            isUtc: true,
          ),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(
            row['atualizada_em'] as int,
            isUtc: true,
          ),
        ),
    ];
  }

  @override
  Future<List<SessionRecord>> loadSessions() async {
    final db = await _open();
    final rows = await db.query('sessoes', orderBy: 'inicio_em ASC, id ASC');
    return [
      for (final row in rows)
        SessionRecord(
          id: row['id'] as String,
          textId: row['texto_id'] as String,
          startedAt: DateTime.fromMillisecondsSinceEpoch(
            row['inicio_em'] as int,
            isUtc: true,
          ),
          chosenDurationMinutes: row['duracao_escolhida_min'] as int,
          extensions: row['extensoes'] as int,
          readSeconds: row['segundos_lidos'] as int,
          stopBlock: row['posicao_bloco'] as int,
          stopWord: row['posicao_palavra'] as int,
          outcome: switch (row['desfecho']) {
            'tempo' => SessionOutcome.time,
            'texto' => SessionOutcome.text,
            'interrompida' => SessionOutcome.interrupted,
            _ => null,
          },
        ),
    ];
  }

  /// "Apagar meus dados" no banco (RF-MR09-10, D-MR09-06), numa
  /// transação só: respostas, sessões, blocos e textos importados
  /// saem; os prontos ficam, resetados ao estado inicial (posição,
  /// marca d'água, última leitura e título). Pronto ausente é
  /// ressemeado uma vez. Repetir é idempotente.
  @override
  Future<void> eraseProgressData() async {
    final db = await _open();
    final readyTexts = await readyTextsSource.load();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.delete('respostas_compreensao');
      await txn.delete('sessoes');
      await txn.rawDelete(
        'DELETE FROM blocos WHERE texto_id IN '
        '(SELECT id FROM textos WHERE origem != ?)',
        [_readyOriginValue],
      );
      await txn.delete(
        'textos',
        where: 'origem != ?',
        whereArgs: [_readyOriginValue],
      );
      // Reset de TODO pronto antes do loop: pronto fora do catálogo
      // atual (removido de prontos.json numa versão futura) também
      // volta ao começo — o loop abaixo só repõe título dos do
      // catálogo e ressemeia os ausentes.
      await txn.update(
        'textos',
        {
          'posicao_bloco': 0,
          'posicao_palavra': 0,
          'maior_posicao_bloco': 0,
          'ultima_leitura_em': null,
        },
        where: 'origem = ?',
        whereArgs: [_readyOriginValue],
      );
      for (var index = 0; index < readyTexts.length; index++) {
        final text = readyTexts[index];
        // Posição já resetada para todo pronto acima; aqui só o
        // título do catálogo volta (renomeação da pessoa sai).
        final updated = await txn.update(
          'textos',
          {'titulo': text.titulo, 'titulo_atualizado_em': null},
          where: 'id = ? AND origem = ?',
          whereArgs: [text.id, _readyOriginValue],
        );
        if (updated == 0) {
          final batch = txn.batch();
          _insertText(
            batch,
            id: text.id,
            title: text.titulo,
            origin: _readyOriginValue,
            blocks: text.blocos,
            words: text.palavras,
            createdAt: now - (readyTexts.length - 1 - index) * 1000,
          );
          await batch.commit(noResult: true);
        }
      }
    });
  }

  /// Exporta a biblioteca inteira (issue #70): textos com trechos
  /// e progresso, sessões e respostas. Nome e preferências ficam
  /// fora por decisão do gate.
  @override
  Future<LibraryBackup> exportLibrary() async {
    final db = await _open();
    return db.transaction((txn) async {
      final textRows = await txn.query(
        'textos',
        orderBy: 'criado_em ASC, id ASC',
      );
      final blockRows = await txn.query(
        'blocos',
        columns: ['texto_id', 'conteudo'],
        orderBy: 'texto_id ASC, ordem ASC',
      );
      final blocksByText = <String, List<String>>{};
      for (final row in blockRows) {
        blocksByText
            .putIfAbsent(row['texto_id'] as String, () => [])
            .add(row['conteudo'] as String);
      }
      final sessionRows = await txn.query(
        'sessoes',
        orderBy: 'inicio_em ASC, id ASC',
      );
      final answerRows = await txn.query(
        'respostas_compreensao',
        orderBy: 'apresentada_em ASC, sessao_id ASC, ordem_bloco ASC',
      );
      return LibraryBackup(
        exportedAt: DateTime.now().toUtc(),
        texts: [
          for (final row in textRows)
            _backupTextFromRow(row, blocksByText[row['id']] ?? const []),
        ],
        sessions: [for (final row in sessionRows) _backupSessionFromRow(row)],
        answers: [for (final row in answerRows) _backupAnswerFromRow(row)],
      );
    });
  }

  BackupText _backupTextFromRow(Map<String, Object?> row, List<String> blocks) {
    final origin = TextOrigin.fromDb(row['origem'] as String);
    final createdAt = row['criado_em'] as int;
    final lastReadAt = row['ultima_leitura_em'] as int?;
    return BackupText(
      id: row['id'] as String,
      title: row['titulo'] as String,
      origin: origin,
      blocks: blocks,
      createdAtMs: createdAt,
      updatedAtMs: lastReadAt ?? (origin == TextOrigin.ready ? 0 : createdAt),
      blockPosition: row['posicao_bloco'] as int,
      wordPosition: row['posicao_palavra'] as int,
      completedBlocks: row['maior_posicao_bloco'] as int,
      lastReadAtMs: lastReadAt,
      titleUpdatedAtMs: row['titulo_atualizado_em'] as int?,
    );
  }

  BackupSession _backupSessionFromRow(Map<String, Object?> row) =>
      BackupSession(
        id: row['id'] as String,
        textId: row['texto_id'] as String,
        startedAtMs: row['inicio_em'] as int,
        chosenDurationMinutes: row['duracao_escolhida_min'] as int,
        extensions: row['extensoes'] as int,
        readSeconds: row['segundos_lidos'] as int,
        stopBlock: row['posicao_bloco'] as int,
        stopWord: row['posicao_palavra'] as int,
        outcome: row['desfecho'] as String?,
      );

  BackupAnswer _backupAnswerFromRow(Map<String, Object?> row) => BackupAnswer(
    sessionId: row['sessao_id'] as String,
    textId: row['texto_id'] as String,
    blockOrder: row['ordem_bloco'] as int,
    state: row['estado'] as String,
    presentedAtMs: row['apresentada_em'] as int,
    updatedAtMs: row['atualizada_em'] as int,
  );

  /// Importa mesclando por id, o mais recente vence, numa
  /// transação só: arquivo já validado inteiro na fronteira, e
  /// nada do que existe é apagado — texto/sessão/resposta que
  /// perde a mescla fica como está.
  @override
  Future<LibraryBackupImportResult> importLibrary(LibraryBackup backup) async {
    final db = await _open();
    return db.transaction((txn) async {
      var appliedTexts = 0;
      final blockCounts = <String, int>{};
      for (final text in backup.texts) {
        final existing = await txn.query(
          'textos',
          where: 'id = ?',
          whereArgs: [text.id],
          limit: 1,
        );
        if (existing.isEmpty) {
          await _writeBackupText(txn, text, insert: true);
          appliedTexts++;
          blockCounts[text.id] = text.blocks.length;
          continue;
        }
        final current = _backupTextFromRow(existing.first, const []);
        final titleSource = text.titleWinnerAgainst(current);
        if (text.winsOver(current)) {
          await txn.delete(
            'blocos',
            where: 'texto_id = ?',
            whereArgs: [text.id],
          );
          // A marca de conclusão nunca diminui, mesmo quando a
          // posição mais recente vem de quem leu menos trechos.
          await _writeBackupText(
            txn,
            text,
            insert: false,
            watermarkFloor: current.completedBlocks,
            titleSource: titleSource,
          );
          appliedTexts++;
          blockCounts[text.id] = text.blocks.length;
        } else {
          final count = await txn.rawQuery(
            'SELECT COUNT(*) AS total FROM blocos WHERE texto_id = ?',
            [text.id],
          );
          final total = count.first['total'] as int;
          blockCounts[text.id] = total;
          if (identical(titleSource, text) &&
              (current.title != text.title ||
                  current.titleUpdatedAtMs != text.titleUpdatedAtMs)) {
            await txn.update(
              'textos',
              {
                'titulo': text.title,
                'titulo_atualizado_em': text.titleUpdatedAtMs,
              },
              where: 'id = ?',
              whereArgs: [text.id],
            );
            appliedTexts++;
          }
          // Posição perde, mas a marca mescla monotonicamente.
          await txn.rawUpdate(
            'UPDATE textos SET maior_posicao_bloco = '
            'MAX(maior_posicao_bloco, MIN(?, ?)) WHERE id = ?',
            [text.completedBlocks, total, text.id],
          );
        }
      }

      var appliedSessions = 0;
      for (final session in backup.sessions) {
        final existing = await txn.query(
          'sessoes',
          where: 'id = ?',
          whereArgs: [session.id],
          limit: 1,
        );
        if (existing.isNotEmpty &&
            !session.winsOver(_backupSessionFromRow(existing.first))) {
          continue;
        }
        final row = {
          'texto_id': session.textId,
          'inicio_em': session.startedAtMs,
          'duracao_escolhida_min': session.chosenDurationMinutes,
          'extensoes': session.extensions,
          'segundos_lidos': session.readSeconds,
          'posicao_bloco': session.stopBlock,
          'posicao_palavra': session.stopWord,
          'desfecho': session.outcome,
        };
        if (existing.isEmpty) {
          await txn.insert('sessoes', {'id': session.id, ...row});
        } else {
          await txn.update(
            'sessoes',
            row,
            where: 'id = ?',
            whereArgs: [session.id],
          );
        }
        appliedSessions++;
      }

      var appliedAnswers = 0;
      for (final answer in backup.answers) {
        if (answer.blockOrder >= (blockCounts[answer.textId] ?? 0)) {
          continue;
        }
        final existing = await txn.query(
          'respostas_compreensao',
          where: 'sessao_id = ? AND ordem_bloco = ?',
          whereArgs: [answer.sessionId, answer.blockOrder],
          limit: 1,
        );
        if (existing.isNotEmpty &&
            !answer.winsOver(_backupAnswerFromRow(existing.first))) {
          continue;
        }
        final row = {
          'texto_id': answer.textId,
          'estado': answer.state,
          'apresentada_em': answer.presentedAtMs,
          'atualizada_em': answer.updatedAtMs,
        };
        if (existing.isEmpty) {
          await txn.insert('respostas_compreensao', {
            'sessao_id': answer.sessionId,
            'ordem_bloco': answer.blockOrder,
            ...row,
          });
        } else {
          await txn.update(
            'respostas_compreensao',
            row,
            where: 'sessao_id = ? AND ordem_bloco = ?',
            whereArgs: [answer.sessionId, answer.blockOrder],
          );
        }
        appliedAnswers++;
      }

      return LibraryBackupImportResult(
        appliedTexts: appliedTexts,
        appliedSessions: appliedSessions,
        appliedAnswers: appliedAnswers,
      );
    });
  }

  Future<void> _writeBackupText(
    sqflite.Transaction txn,
    BackupText text, {
    required bool insert,
    int watermarkFloor = 0,
    BackupText? titleSource,
  }) async {
    final words = text.blocks.fold(0, (sum, block) => sum + countWords(block));
    final row = {
      'titulo': (titleSource ?? text).title,
      'titulo_atualizado_em': (titleSource ?? text).titleUpdatedAtMs,
      'origem': text.origin.dbValue,
      'palavras': words,
      'posicao_bloco': text.blockPosition,
      'posicao_palavra': text.wordPosition,
      'maior_posicao_bloco': text.completedBlocks > watermarkFloor
          ? text.completedBlocks
          : (watermarkFloor > text.blocks.length
                ? text.blocks.length
                : watermarkFloor),
      'ultima_leitura_em': text.lastReadAtMs,
      'criado_em': text.createdAtMs,
    };
    if (insert) {
      await txn.insert('textos', {'id': text.id, ...row});
    } else {
      await txn.update('textos', row, where: 'id = ?', whereArgs: [text.id]);
    }
    final batch = txn.batch();
    for (var order = 0; order < text.blocks.length; order++) {
      batch.insert('blocos', {
        'id': '${text.id}#$order',
        'texto_id': text.id,
        'ordem': order,
        'conteudo': text.blocks[order],
        'palavras': countWords(text.blocks[order]),
      });
    }
    await batch.commit(noResult: true);
  }

  /// Fecha a base aberta. O fluxo da Home/Biblioteca não fecha o banco;
  /// os testes de reabertura e o descarte em teste usam este ponto.
  @visibleForTesting
  Future<void> close() async {
    final database = _database;
    _database = null;
    await database?.close();
  }
}

List<String> _splitImport(ImportDraft draft) => draft.toBlocks();
