import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:meu_ritmo/src/features/focus/domain/session_record.dart';
import 'package:meu_ritmo/src/features/library/data/ready_text.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_parser.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_source.dart';
import 'package:meu_ritmo/src/features/library/data/sqflite_text_repository.dart';

class _FakeReadyTextsSource implements ReadyTextsSource {
  _FakeReadyTextsSource(this.texts);

  final List<ReadyText> texts;
  int calls = 0;

  @override
  Future<List<ReadyText>> load() async {
    calls++;
    return texts;
  }
}

List<ReadyText> _approvedTexts() {
  final json = File('assets/texts/prontos.json').readAsStringSync();
  return parseReadyTexts(json);
}

SessionRecord _record({
  String id = 'sessao-1',
  String textId = 'importado',
  int readSeconds = 290,
  SessionOutcome? outcome = SessionOutcome.interrupted,
  int extensions = 0,
}) {
  return SessionRecord(
    id: id,
    textId: textId,
    startedAt: DateTime.utc(2026, 12, 14, 10, 30),
    chosenDurationMinutes: 10,
    extensions: extensions,
    readSeconds: readSeconds,
    stopBlock: 2,
    stopWord: 5,
    outcome: outcome,
  );
}

void main() {
  late Directory tempDir;
  late String databasePath;
  late DatabaseFactory factory;

  setUpAll(() {
    sqfliteFfiInit();
    factory = databaseFactoryFfi;
  });

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('meu_ritmo_sessoes_test');
    databasePath = '${tempDir.path}/meu_ritmo.db';
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  SqfliteTextRepository buildRepository({_FakeReadyTextsSource? source}) {
    return SqfliteTextRepository(
      readyTextsSource: source ?? _FakeReadyTextsSource(_approvedTexts()),
      databaseFactory: factory,
      databasePath: databasePath,
    );
  }

  Future<Database> openRaw({bool foreignKeys = false}) {
    return factory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        singleInstance: false,
        onConfigure: foreignKeys
            ? (db) => db.execute('PRAGMA foreign_keys = ON')
            : null,
      ),
    );
  }

  Future<void> insertText(
    Database db,
    String id, {
    int blockPosition = 0,
    int? watermark,
    int? lastRead,
  }) async {
    await db.insert('textos', {
      'id': id,
      'titulo': id,
      'origem': 'colado',
      'palavras': 400,
      'posicao_bloco': blockPosition,
      'posicao_palavra': 3,
      'maior_posicao_bloco': ?watermark,
      'ultima_leitura_em': lastRead,
      'criado_em': 1000,
    });
    for (var order = 0; order < 4; order++) {
      await db.insert('blocos', {
        'id': '$id#$order',
        'texto_id': id,
        'ordem': order,
        'conteudo': 'Trecho $order.',
        'palavras': 100,
      });
    }
  }

  Future<void> createDatabase({
    required int version,
    required bool withWatermark,
    bool incompatibleSessions = false,
  }) async {
    final db = await factory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: version,
        singleInstance: false,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE textos ('
            'id TEXT PRIMARY KEY, titulo TEXT NOT NULL, '
            'origem TEXT NOT NULL '
            "CHECK (origem IN ('pronto', 'colado', 'pdf', 'foto')), "
            'palavras INTEGER NOT NULL CHECK (palavras >= 0), '
            'posicao_bloco INTEGER NOT NULL DEFAULT 0 '
            'CHECK (posicao_bloco >= 0), '
            'posicao_palavra INTEGER NOT NULL DEFAULT 0 '
            'CHECK (posicao_palavra >= 0), '
            '${withWatermark ? 'maior_posicao_bloco INTEGER NOT NULL DEFAULT 0 CHECK (maior_posicao_bloco >= 0), ' : ''}'
            'ultima_leitura_em INTEGER, criado_em INTEGER NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE blocos ('
            'id TEXT PRIMARY KEY, texto_id TEXT NOT NULL '
            'REFERENCES textos (id) ON DELETE CASCADE, '
            'ordem INTEGER NOT NULL CHECK (ordem >= 0), '
            'conteudo TEXT NOT NULL, '
            'palavras INTEGER NOT NULL CHECK (palavras >= 0), '
            'UNIQUE (texto_id, ordem))',
          );
          if (incompatibleSessions) {
            await db.execute(
              'CREATE TABLE sessoes (id TEXT PRIMARY KEY, lixo TEXT)',
            );
          }
          await insertText(
            db,
            'importado',
            blockPosition: 2,
            watermark: withWatermark ? 2 : null,
            lastRead: 5000,
          );
        },
      ),
    );
    await db.close();
  }

  group('migração até a v5 (MR-07/MR-08)', () {
    test(
      'banco v2 real migra preservando biblioteca, posição e marca',
      () async {
        await createDatabase(version: 2, withWatermark: true);
        final source = _FakeReadyTextsSource(_approvedTexts());
        final repository = buildRepository(source: source);
        addTearDown(repository.close);

        final snapshot = await repository.loadLibrary();
        expect(source.calls, 0);
        final text = snapshot.myTexts.single;
        expect(text.id, 'importado');
        expect(text.progress.completed, 2);
        expect(text.progress.position, 3);

        expect(await repository.loadSessions(), isEmpty);
        await repository.saveSession(_record());
        expect((await repository.loadSessions()).single.readSeconds, 290);

        final raw = await openRaw();
        addTearDown(raw.close);
        final version = await raw.rawQuery('PRAGMA user_version');
        expect(version.single.values.single, 5);
        final rows = await raw.query(
          'textos',
          columns: ['posicao_bloco', 'posicao_palavra', 'maior_posicao_bloco'],
        );
        expect(rows.single, {
          'posicao_bloco': 2,
          'posicao_palavra': 3,
          'maior_posicao_bloco': 2,
        });
      },
    );

    test('banco v1 real migra até a v5 com backfill da marca', () async {
      await createDatabase(version: 1, withWatermark: false);
      final repository = buildRepository();
      addTearDown(repository.close);

      final snapshot = await repository.loadLibrary();
      expect(snapshot.myTexts.single.progress.completed, 2);
      expect(await repository.loadSessions(), isEmpty);
      await repository.saveSession(_record());
      expect(await repository.loadSessions(), hasLength(1));

      final raw = await openRaw();
      addTearDown(raw.close);
      final version = await raw.rawQuery('PRAGMA user_version');
      expect(version.single.values.single, 5);
    });

    test('instalação nova nasce v5, semeia uma vez e registra', () async {
      final source = _FakeReadyTextsSource(_approvedTexts());
      final repository = buildRepository(source: source);
      final snapshot = await repository.loadLibrary();
      expect(snapshot.readyTexts, hasLength(10));
      final readyId = snapshot.readyTexts.first.id;
      await repository.saveSession(_record(textId: readyId));
      await repository.close();

      final reopened = buildRepository(source: source);
      addTearDown(reopened.close);
      expect((await reopened.loadLibrary()).readyTexts, hasLength(10));
      expect(source.calls, 1);
      expect(await reopened.loadSessions(), hasLength(1));
    });

    test('downgrade simulado reaproveita tabela e sessões', () async {
      await createDatabase(version: 2, withWatermark: true);
      final repository = buildRepository();
      await repository.loadLibrary();
      await repository.saveSession(_record());
      await repository.close();

      final raw = await openRaw();
      await raw.execute('PRAGMA user_version = 2');
      await raw.close();

      final reopened = buildRepository();
      addTearDown(reopened.close);
      expect((await reopened.loadLibrary()).myTexts, hasLength(1));
      expect((await reopened.loadSessions()).single.id, 'sessao-1');
    });

    test('tabela sessoes incompatível não apaga a biblioteca', () async {
      await createDatabase(
        version: 2,
        withWatermark: true,
        incompatibleSessions: true,
      );
      final repository = buildRepository();
      addTearDown(repository.close);

      final snapshot = await repository.loadLibrary();
      expect(snapshot.myTexts.single.id, 'importado');
      await expectLater(
        repository.saveSession(_record()),
        throwsA(isA<Exception>()),
      );
      expect((await repository.loadLibrary()).myTexts, hasLength(1));
    });
  });

  group('registro de sessões (MR-07)', () {
    test('upsert pelo id: checkpoint e fechamento não duplicam', () async {
      await createDatabase(version: 2, withWatermark: true);
      final repository = buildRepository();
      addTearDown(repository.close);
      await repository.loadLibrary();

      await repository.saveSession(_record(readSeconds: 0, outcome: null));
      var sessions = await repository.loadSessions();
      expect(sessions, hasLength(1));
      expect(sessions.single.readSeconds, 0);
      expect(sessions.single.outcome, isNull);

      await repository.saveSession(_record(readSeconds: 120, outcome: null));
      sessions = await repository.loadSessions();
      expect(sessions, hasLength(1));
      expect(sessions.single.readSeconds, 120);

      await repository.saveSession(_record(readSeconds: 290, extensions: 1));
      await repository.saveSession(_record(readSeconds: 290, extensions: 1));

      sessions = await repository.loadSessions();
      expect(sessions, hasLength(1));
      expect(sessions.single.readSeconds, 290);
      expect(sessions.single.extensions, 1);
      expect(sessions.single.outcome, SessionOutcome.interrupted);
      expect(sessions.single.stopBlock, 2);
      expect(sessions.single.stopWord, 5);
      expect(sessions.single.startedAt, DateTime.utc(2026, 12, 14, 10, 30));
    });

    test('recuperação fecha aberta como interrompida com o checkpoint; '
        'fechada não muda; reabrir é idempotente', () async {
      await createDatabase(version: 2, withWatermark: true);
      final repository = buildRepository();
      await repository.loadLibrary();
      await repository.saveSession(
        _record(id: 'aberta', readSeconds: 240, outcome: null),
      );
      await repository.saveSession(
        _record(id: 'tempo', readSeconds: 600, outcome: SessionOutcome.time),
      );
      await repository.saveSession(
        _record(id: 'texto', readSeconds: 300, outcome: SessionOutcome.text),
      );
      await repository.close();

      final reopened = buildRepository();
      final sessions = await reopened.loadSessions();
      final byId = {for (final session in sessions) session.id: session};
      expect(byId['aberta']!.outcome, SessionOutcome.interrupted);
      expect(byId['aberta']!.readSeconds, 240);
      expect(byId['tempo']!.outcome, SessionOutcome.time);
      expect(byId['texto']!.outcome, SessionOutcome.text);
      await reopened.close();

      final again = buildRepository();
      addTearDown(again.close);
      expect(
        await again.loadSessions(),
        sessions.map((s) {
          return s.id == 'aberta' ? _record(id: 'aberta', readSeconds: 240) : s;
        }).toList(),
      );
    });

    test('apagar um texto apaga as sessões dele em cascata', () async {
      await createDatabase(version: 2, withWatermark: true);
      final repository = buildRepository();
      await repository.loadLibrary();
      await repository.saveSession(_record());
      await repository.close();

      final raw = await openRaw(foreignKeys: true);
      await insertText(raw, 'outro', watermark: 0);
      await raw.close();

      final reopened = buildRepository();
      await reopened.saveSession(_record(id: 'sessao-2', textId: 'outro'));
      await reopened.close();

      final deleter = await openRaw(foreignKeys: true);
      await deleter.delete('textos', where: 'id = ?', whereArgs: ['importado']);
      await deleter.close();

      final after = buildRepository();
      addTearDown(after.close);
      final sessions = await after.loadSessions();
      expect(sessions.map((session) => session.id), ['sessao-2']);
    });

    test('sessão de texto inexistente viola a FK e falha a escrita', () async {
      final repository = buildRepository();
      addTearDown(repository.close);
      await repository.loadLibrary();
      await expectLater(
        repository.saveSession(_record(textId: 'nao-existe')),
        throwsA(isA<Exception>()),
      );
    });
  });
}
