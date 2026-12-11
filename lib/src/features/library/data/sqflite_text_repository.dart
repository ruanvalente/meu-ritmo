import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import '../../../core/text/word_count.dart';
import '../domain/library_snapshot.dart';
import '../domain/text_origin.dart';
import '../domain/text_repository.dart';
import 'library_text_mapper.dart';
import 'ready_texts_source.dart';

const String _databaseName = 'meu_ritmo.db';
const int _databaseVersion = 1;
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
class SqfliteTextRepository implements TextRepository {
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
      batch.insert('textos', {
        'id': text.id,
        'titulo': text.titulo,
        'origem': _readyOriginValue,
        'palavras': text.palavras,
        'posicao_bloco': 0,
        'posicao_palavra': 0,
        'ultima_leitura_em': null,
        'criado_em': createdAt,
      });
      for (var order = 0; order < text.blocos.length; order++) {
        final block = text.blocos[order];
        batch.insert('blocos', {
          'id': '${text.id}#$order',
          'texto_id': text.id,
          'ordem': order,
          'conteudo': block,
          'palavras': countWords(block),
        });
      }
    }
    await batch.commit(noResult: true);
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
        'AND t.posicao_bloco < '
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

  /// Fecha a base aberta. O fluxo da Home/Biblioteca não fecha o banco;
  /// os testes de reabertura e o descarte em teste usam este ponto.
  @visibleForTesting
  Future<void> close() async {
    final database = _database;
    _database = null;
    await database?.close();
  }
}
