import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import '../../../core/text/word_count.dart';
import '../../import/domain/import_draft.dart';
import '../../reader/domain/reading_text.dart';
import '../../reader/domain/reading_text_repository.dart';
import '../../import/domain/import_repository.dart';
import '../domain/library_snapshot.dart';
import '../domain/reading_progress.dart';
import '../domain/text_origin.dart';
import '../domain/text_repository.dart';
import 'library_text_mapper.dart';
import 'ready_texts_source.dart';

const String _databaseName = 'meu_ritmo.db';
const int _databaseVersion = 2;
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
    implements TextRepository, ImportRepository, ReadingTextRepository {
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
      return database;
    } finally {
      _opening = null;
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
        criado_em INTEGER NOT NULL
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
      final count = await db.update(
        'textos',
        {'titulo': title},
        where: 'id = ? AND origem = ?',
        whereArgs: [id, _readyOriginValue],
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
