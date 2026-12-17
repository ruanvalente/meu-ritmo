import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_record.dart';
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

SessionRecord _session({
  String id = 'sessao-1',
  String textId = 'importado',
  SessionOutcome? outcome,
  int readSeconds = 60,
}) {
  return SessionRecord(
    id: id,
    textId: textId,
    startedAt: DateTime.utc(2026, 12, 15, 10),
    chosenDurationMinutes: 10,
    extensions: 0,
    readSeconds: readSeconds,
    stopBlock: 1,
    stopWord: 0,
    outcome: outcome,
  );
}

ComprehensionRecord _answer(
  ComprehensionAnswer answer, {
  String sessionId = 'sessao-1',
  String textId = 'importado',
  int blockOrder = 0,
  DateTime? presentedAt,
  DateTime? updatedAt,
}) {
  final presented = presentedAt ?? DateTime.utc(2026, 12, 15, 10, 5);
  return ComprehensionRecord(
    sessionId: sessionId,
    textId: textId,
    blockOrder: blockOrder,
    answer: answer,
    presentedAt: presented,
    updatedAt: updatedAt ?? presented,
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
    tempDir = Directory.systemTemp.createTempSync('meu_ritmo_respostas_test');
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

  Future<void> insertText(Database db, String id) async {
    await db.insert('textos', {
      'id': id,
      'titulo': id,
      'origem': 'colado',
      'palavras': 400,
      'posicao_bloco': 2,
      'posicao_palavra': 3,
      'ultima_leitura_em': 5000,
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

  /// Banco no esquema exato da versão pedida: v1 sem marca, v2 com
  /// marca, v3 com marca e `sessoes` (com uma sessão gravada).
  Future<void> createDatabase({
    required int version,
    bool incompatibleAnswers = false,
  }) async {
    final db = await factory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: version,
        singleInstance: false,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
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
            '${version >= 2 ? 'maior_posicao_bloco INTEGER NOT NULL DEFAULT 2 CHECK (maior_posicao_bloco >= 0), ' : ''}'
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
          if (version >= 3) {
            await db.execute(
              'CREATE TABLE sessoes ('
              'id TEXT PRIMARY KEY, texto_id TEXT NOT NULL '
              'REFERENCES textos (id) ON DELETE CASCADE, '
              'inicio_em INTEGER NOT NULL, '
              'duracao_escolhida_min INTEGER NOT NULL '
              'CHECK (duracao_escolhida_min IN (5, 10, 15)), '
              'extensoes INTEGER NOT NULL DEFAULT 0 '
              'CHECK (extensoes >= 0), '
              'segundos_lidos INTEGER NOT NULL DEFAULT 0 '
              'CHECK (segundos_lidos >= 0), '
              'posicao_bloco INTEGER NOT NULL DEFAULT 0 '
              'CHECK (posicao_bloco >= 0), '
              'posicao_palavra INTEGER NOT NULL DEFAULT 0 '
              'CHECK (posicao_palavra >= 0), '
              'desfecho TEXT '
              "CHECK (desfecho IN ('tempo', 'texto', 'interrompida')))",
            );
          }
          if (incompatibleAnswers) {
            await db.execute('CREATE TABLE respostas_compreensao (lixo TEXT)');
          }
          await insertText(db, 'importado');
          if (version >= 3) {
            await db.insert('sessoes', {
              'id': 'sessao-antiga',
              'texto_id': 'importado',
              'inicio_em': DateTime.utc(
                2026,
                12,
                14,
                10,
              ).millisecondsSinceEpoch,
              'duracao_escolhida_min': 10,
              'extensoes': 0,
              'segundos_lidos': 290,
              'posicao_bloco': 2,
              'posicao_palavra': 3,
              'desfecho': 'interrompida',
            });
          }
        },
      ),
    );
    await db.close();
  }

  group('migração para a v4 (MR-08)', () {
    test(
      'banco v3 real migra preservando tudo, sem inventar resposta',
      () async {
        await createDatabase(version: 3);
        final source = _FakeReadyTextsSource(_approvedTexts());
        final repository = buildRepository(source: source);
        addTearDown(repository.close);

        final snapshot = await repository.loadLibrary();
        expect(source.calls, 0);
        final text = snapshot.myTexts.single;
        expect(text.progress.completed, 2);
        expect(text.progress.position, 3);
        expect((await repository.loadSessions()).single.id, 'sessao-antiga');
        expect(await repository.loadAnswers(), isEmpty);

        final raw = await openRaw();
        addTearDown(raw.close);
        final version = await raw.rawQuery('PRAGMA user_version');
        expect(version.single.values.single, 4);

        await repository.saveAnswer(
          _answer(ComprehensionAnswer.unanswered),
          session: _session(),
        );
        expect(await repository.loadAnswers(), hasLength(1));
      },
    );

    test('bancos v2 e v1 reais migram até a v4 pelo mesmo caminho', () async {
      for (final version in [2, 1]) {
        await createDatabase(version: version);
        final repository = buildRepository();
        final snapshot = await repository.loadLibrary();
        expect(snapshot.myTexts.single.progress.completed, 2);
        expect(await repository.loadSessions(), isEmpty);
        expect(await repository.loadAnswers(), isEmpty);
        await repository.close();
        File(databasePath).deleteSync();
      }
    });

    test(
      'instalação nova nasce v4, semeia uma vez e respostas sobrevivem',
      () async {
        final source = _FakeReadyTextsSource(_approvedTexts());
        final repository = buildRepository(source: source);
        final snapshot = await repository.loadLibrary();
        expect(snapshot.readyTexts, hasLength(10));
        final readyId = snapshot.readyTexts.first.id;
        await repository.saveAnswer(
          _answer(ComprehensionAnswer.understood, textId: readyId),
          session: _session(textId: readyId),
        );
        await repository.close();

        final raw = await openRaw();
        final tables = await raw.rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name NOT LIKE 'sqlite_%' ORDER BY name",
        );
        expect(tables.map((row) => row['name']).toList(), [
          'blocos',
          'respostas_compreensao',
          'sessoes',
          'textos',
        ]);
        await raw.close();

        final reopened = buildRepository(source: source);
        addTearDown(reopened.close);
        expect((await reopened.loadLibrary()).readyTexts, hasLength(10));
        expect(source.calls, 1);
        expect(await reopened.loadAnswers(), hasLength(1));
      },
    );

    test('downgrade simulado reaproveita tabela e respostas', () async {
      await createDatabase(version: 3);
      final repository = buildRepository();
      await repository.loadLibrary();
      await repository.saveAnswer(
        _answer(ComprehensionAnswer.skipped),
        session: _session(),
      );
      await repository.close();

      final raw = await openRaw();
      await raw.execute('PRAGMA user_version = 3');
      await raw.close();

      final reopened = buildRepository();
      addTearDown(reopened.close);
      expect((await reopened.loadLibrary()).myTexts, hasLength(1));
      final answers = await reopened.loadAnswers();
      expect(answers.single.answer, ComprehensionAnswer.skipped);
    });

    test('tabela de respostas incompatível não apaga a biblioteca', () async {
      await createDatabase(version: 3, incompatibleAnswers: true);
      final repository = buildRepository();
      addTearDown(repository.close);

      final snapshot = await repository.loadLibrary();
      expect(snapshot.myTexts.single.id, 'importado');
      await expectLater(
        repository.saveAnswer(
          _answer(ComprehensionAnswer.unanswered),
          session: _session(),
        ),
        throwsA(isA<Exception>()),
      );
      expect((await repository.loadLibrary()).myTexts, hasLength(1));
    });
  });

  group('escrita monotônica da resposta (MR-08)', () {
    Future<SqfliteTextRepository> openWithText() async {
      await createDatabase(version: 3);
      final repository = buildRepository();
      addTearDown(repository.close);
      await repository.loadLibrary();
      return repository;
    }

    test(
      'sem resposta → entendi atualiza a mesma linha; primeiro vence',
      () async {
        final repository = await openWithText();
        await repository.saveAnswer(
          _answer(ComprehensionAnswer.unanswered),
          session: _session(),
        );
        await repository.saveAnswer(
          _answer(
            ComprehensionAnswer.understood,
            updatedAt: DateTime.utc(2026, 12, 15, 10, 6),
          ),
          session: _session(),
        );
        var answers = await repository.loadAnswers();
        expect(answers, hasLength(1));
        expect(answers.single.answer, ComprehensionAnswer.understood);
        expect(answers.single.updatedAt, DateTime.utc(2026, 12, 15, 10, 6));

        await repository.saveAnswer(
          _answer(
            ComprehensionAnswer.skipped,
            updatedAt: DateTime.utc(2026, 12, 15, 10, 7),
          ),
          session: _session(),
        );
        await repository.saveAnswer(
          _answer(ComprehensionAnswer.unanswered),
          session: _session(),
        );
        answers = await repository.loadAnswers();
        expect(answers, hasLength(1));
        expect(answers.single.answer, ComprehensionAnswer.understood);
        expect(answers.single.updatedAt, DateTime.utc(2026, 12, 15, 10, 6));
      },
    );

    test('primeira escrita já respondida insere com a apresentação', () async {
      final repository = await openWithText();
      final presented = DateTime.utc(2026, 12, 15, 10, 5);
      await repository.saveAnswer(
        _answer(
          ComprehensionAnswer.partlyUnderstood,
          presentedAt: presented,
          updatedAt: DateTime.utc(2026, 12, 15, 10, 5, 30),
        ),
        session: _session(),
      );
      final answers = await repository.loadAnswers();
      expect(answers.single.presentedAt, presented);
      expect(answers.single.answer, ComprehensionAnswer.partlyUnderstood);
    });

    test('sessão ausente é criada pelo snapshot; snapshot velho não '
        'sobrescreve desfecho fechado', () async {
      final repository = await openWithText();
      await repository.saveAnswer(
        _answer(ComprehensionAnswer.unanswered),
        session: _session(),
      );
      expect(
        (await repository.loadSessions()).where(
          (session) => session.id == 'sessao-1',
        ),
        hasLength(1),
      );

      await repository.saveSession(
        _session(outcome: SessionOutcome.text, readSeconds: 300),
      );
      await repository.saveAnswer(
        _answer(ComprehensionAnswer.understood),
        session: _session(readSeconds: 60),
      );
      final closed = (await repository.loadSessions()).firstWhere(
        (session) => session.id == 'sessao-1',
      );
      expect(closed.outcome, SessionOutcome.text);
      expect(closed.readSeconds, 300);
    });

    test('texto inexistente viola a FK e falha a escrita', () async {
      final repository = await openWithText();
      await expectLater(
        repository.saveAnswer(
          _answer(ComprehensionAnswer.unanswered, textId: 'sumido'),
          session: _session(id: 'sessao-nova', textId: 'sumido'),
        ),
        throwsA(isA<Exception>()),
      );
      expect(await repository.loadAnswers(), isEmpty);
      expect((await repository.loadLibrary()).myTexts, hasLength(1));
    });

    test('apagar texto ou sessão apaga as respostas em cascata', () async {
      final repository = await openWithText();
      await repository.saveAnswer(
        _answer(ComprehensionAnswer.understood),
        session: _session(),
      );
      await repository.saveAnswer(
        _answer(
          ComprehensionAnswer.skipped,
          sessionId: 'sessao-2',
          blockOrder: 1,
        ),
        session: _session(id: 'sessao-2'),
      );
      await repository.close();

      var raw = await openRaw(foreignKeys: true);
      await raw.delete('sessoes', where: 'id = ?', whereArgs: ['sessao-2']);
      await raw.close();

      var reopened = buildRepository();
      var answers = await reopened.loadAnswers();
      expect(answers, hasLength(1));
      expect(answers.single.sessionId, 'sessao-1');
      await reopened.close();

      raw = await openRaw(foreignKeys: true);
      await raw.delete('textos', where: 'id = ?', whereArgs: ['importado']);
      await raw.close();

      reopened = buildRepository();
      addTearDown(reopened.close);
      answers = await reopened.loadAnswers();
      expect(answers, isEmpty);
    });

    test('contagem da sequência roteirizada e período (AC-MR08-14)', () async {
      final repository = await openWithText();
      final sequence = [
        ComprehensionAnswer.understood,
        ComprehensionAnswer.understood,
        ComprehensionAnswer.partlyUnderstood,
        ComprehensionAnswer.notUnderstood,
        ComprehensionAnswer.skipped,
        ComprehensionAnswer.skipped,
        ComprehensionAnswer.unanswered,
      ];
      for (var order = 0; order < sequence.length; order++) {
        await repository.saveAnswer(
          _answer(
            sequence[order],
            blockOrder: order,
            presentedAt: DateTime.utc(2026, 12, 15, 10, order),
          ),
          session: _session(),
        );
      }
      await repository.saveAnswer(
        _answer(
          ComprehensionAnswer.understood,
          sessionId: 'sessao-semana-passada',
          presentedAt: DateTime.utc(2026, 12, 7, 10),
        ),
        session: _session(id: 'sessao-semana-passada'),
      );

      final answers = await repository.loadAnswers();
      expect(answers.first.sessionId, 'sessao-semana-passada');
      final thisWeek = answers.where(
        (record) => !record.presentedAt.isBefore(DateTime.utc(2026, 12, 14)),
      );
      final counts = countComprehensionAnswers(thisWeek);
      expect(counts.understood, 2);
      expect(counts.partlyUnderstood, 1);
      expect(counts.notUnderstood, 1);
      expect(counts.unanswered, 1);
    });

    test('estado desconhecido no banco é erro de leitura', () async {
      final repository = await openWithText();
      await repository.saveAnswer(
        _answer(ComprehensionAnswer.understood),
        session: _session(),
      );
      await repository.close();

      final raw = await openRaw();
      await raw.execute('DROP TABLE respostas_compreensao');
      await raw.execute(
        'CREATE TABLE respostas_compreensao ('
        'sessao_id TEXT, texto_id TEXT, ordem_bloco INTEGER, '
        'estado TEXT, apresentada_em INTEGER, atualizada_em INTEGER)',
      );
      await raw.insert('respostas_compreensao', {
        'sessao_id': 'sessao-1',
        'texto_id': 'importado',
        'ordem_bloco': 0,
        'estado': 'estranho',
        'apresentada_em': 1000,
        'atualizada_em': 1000,
      });
      await raw.close();

      final reopened = buildRepository();
      addTearDown(reopened.close);
      await expectLater(
        reopened.loadAnswers(),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
