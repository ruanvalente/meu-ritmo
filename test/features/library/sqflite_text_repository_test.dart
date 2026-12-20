import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:meu_ritmo/src/core/text/word_count.dart';
import 'package:meu_ritmo/src/features/import/domain/import_draft.dart';
import 'package:meu_ritmo/src/features/library/data/ready_text.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_parser.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_source.dart';
import 'package:meu_ritmo/src/features/library/data/sqflite_text_repository.dart';
import 'package:meu_ritmo/src/features/library/domain/reading_progress.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';

class FakeReadyTextsSource implements ReadyTextsSource {
  FakeReadyTextsSource(this.texts, {this.failuresRemaining = 0});

  final List<ReadyText> texts;
  int failuresRemaining;
  int calls = 0;

  @override
  Future<List<ReadyText>> load() async {
    calls++;
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw Exception('falha simulada na leitura dos textos prontos');
    }
    return texts;
  }
}

List<ReadyText> _approvedTexts() {
  final json = File('assets/texts/prontos.json').readAsStringSync();
  return parseReadyTexts(json);
}

ReadyText _text(String id) {
  return _approvedTexts().firstWhere((text) => text.id == id);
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
    tempDir = Directory.systemTemp.createTempSync('meu_ritmo_db_test');
    databasePath = '${tempDir.path}/meu_ritmo.db';
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  SqfliteTextRepository buildRepository(
    ReadyTextsSource source, {
    String? path,
  }) {
    return SqfliteTextRepository(
      readyTextsSource: source,
      databaseFactory: factory,
      databasePath: path ?? databasePath,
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

  group('importação na base atual', () {
    test('grava as três origens e recupera seus blocos em ordem', () async {
      final repository = buildRepository(
        FakeReadyTextsSource(_approvedTexts()),
      );
      final origins = [TextOrigin.pasted, TextOrigin.pdf, TextOrigin.photo];
      final ids = <String>[];
      for (final origin in origins) {
        final draft = ImportDraft(
          body: 'Primeiro parágrafo.\nSegundo parágrafo.',
          origin: origin,
          title: origin.name,
        );
        ids.add((await repository.saveImport(draft, origin.name)).id);
      }
      await repository.close();

      final reopened = buildRepository(FakeReadyTextsSource(_approvedTexts()));
      addTearDown(reopened.close);
      final snapshot = await reopened.loadLibrary();
      expect(
        snapshot.myTexts.map((text) => text.origem),
        unorderedEquals(origins),
      );
      final db = await openRaw();
      addTearDown(db.close);
      for (final id in ids) {
        final rows = await db.query(
          'blocos',
          where: 'texto_id = ?',
          whereArgs: [id],
          orderBy: 'ordem',
        );
        expect(rows.map((row) => row['conteudo']), [
          'Primeiro parágrafo.',
          'Segundo parágrafo.',
        ]);
      }
    });

    test(
      'renomear texto pronto na confirmação preserva a mesma entrada',
      () async {
        final repository = buildRepository(
          FakeReadyTextsSource(_approvedTexts()),
        );
        addTearDown(repository.close);
        final catalog = await repository.loadReadyTexts();
        final first = catalog.first;
        final result = await repository.saveImport(first, 'Novo título');
        final after = await repository.loadLibrary();

        expect(result, (id: first.readyId, title: 'Novo título'));
        expect(after.readyTexts.length, catalog.length);
        expect(after.readyTexts.first.titulo, 'Novo título');
        expect(after.myTexts, isEmpty);
      },
    );

    test('falha na gravação dos blocos reverte o texto inteiro', () async {
      final repository = buildRepository(
        FakeReadyTextsSource(_approvedTexts()),
      );
      addTearDown(repository.close);
      await repository.loadLibrary();
      final db = await openRaw();
      addTearDown(db.close);
      await db.execute('''
        CREATE TRIGGER reject_import BEFORE INSERT ON blocos
        WHEN NEW.conteudo = 'falhar'
        BEGIN SELECT RAISE(ABORT, 'falha de teste'); END;
      ''');

      await expectLater(
        repository.saveImport(
          ImportDraft(
            origin: TextOrigin.pdf,
            title: 'PDF',
            body: 'primeiro\nfalhar',
          ),
          'PDF',
        ),
        throwsA(isA<DatabaseException>()),
      );
      expect((await repository.loadLibrary()).myTexts, isEmpty);
    });
  });

  group('SqfliteTextRepository — primeira abertura', () {
    test('cria o esquema e semeia os 10 textos prontos', () async {
      final repository = buildRepository(
        FakeReadyTextsSource(_approvedTexts()),
      );
      addTearDown(repository.close);

      final snapshot = await repository.loadLibrary();

      expect(snapshot.myTexts, isEmpty);
      expect(snapshot.readyTexts, hasLength(10));
      expect(snapshot.continueText, isNull);
      expect(
        snapshot.readyTexts.map((text) => text.id).toList(),
        _approvedTexts().map((text) => text.id).toList(),
      );
      for (final text in snapshot.readyTexts) {
        expect(text.progress.percent, isNull);
        expect(text.progress.completed, 0);
        expect(text.progress.total, greaterThan(0));
        expect(text.progress.isFinished, isFalse);
        expect(text.minutosRestantes, greaterThan(0));
      }
    });

    test('não semeia de novo na segunda abertura', () async {
      final repository = buildRepository(
        FakeReadyTextsSource(_approvedTexts()),
      );
      addTearDown(repository.close);

      await repository.loadLibrary();
      final second = await repository.loadLibrary();

      expect(second.readyTexts, hasLength(10));

      final raw = await openRaw();
      final count = await raw.rawQuery('SELECT COUNT(*) AS total FROM textos');
      await raw.close();
      expect(count.first['total'], 10);
    });

    test(
      'cada bloco guardado tem a contagem de palavras e a ordem certa',
      () async {
        final repository = buildRepository(
          FakeReadyTextsSource(_approvedTexts()),
        );
        addTearDown(repository.close);
        await repository.loadLibrary();

        final raw = await openRaw();
        final rows = await raw.query(
          'blocos',
          where: 'texto_id = ?',
          whereArgs: ['como-o-corpo-se-alonga'],
          orderBy: 'ordem ASC',
        );
        await raw.close();

        final expectedBlocks = _text('como-o-corpo-se-alonga').blocos;
        expect(rows, hasLength(expectedBlocks.length));
        for (var index = 0; index < rows.length; index++) {
          expect(rows[index]['ordem'], index);
          expect(rows[index]['palavras'], countWords(expectedBlocks[index]));
          expect(rows[index]['id'], 'como-o-corpo-se-alonga#$index');
        }
      },
    );

    test('a base só é aberta no primeiro load', () async {
      final source = FakeReadyTextsSource(_approvedTexts());
      final repository = buildRepository(source);
      addTearDown(repository.close);

      expect(source.calls, 0);
      await repository.loadLibrary();
      expect(source.calls, 1);
      await repository.loadLibrary();
      expect(source.calls, 1);
    });
  });

  group('SqfliteTextRepository — listas', () {
    test(
      'texto importado aparece em Meus textos, não em Textos prontos',
      () async {
        final repository = buildRepository(
          FakeReadyTextsSource(_approvedTexts()),
        );
        addTearDown(repository.close);
        await repository.loadLibrary();

        final raw = await openRaw();
        await raw.insert('textos', {
          'id': 'meu-texto',
          'titulo': 'Meu texto',
          'origem': 'colado',
          'palavras': 120,
          'posicao_bloco': 0,
          'posicao_palavra': 0,
          'ultima_leitura_em': null,
          'criado_em': DateTime.now().millisecondsSinceEpoch,
        });
        await raw.insert('blocos', {
          'id': 'meu-texto#0',
          'texto_id': 'meu-texto',
          'ordem': 0,
          'conteudo': 'Um bloco curto.',
          'palavras': 3,
        });
        await raw.close();

        final snapshot = await repository.loadLibrary();

        expect(snapshot.myTexts.map((text) => text.id), ['meu-texto']);
        expect(
          snapshot.readyTexts.map((text) => text.id),
          isNot(contains('meu-texto')),
        );
      },
    );

    test('Meus textos ordena do mais novo para o mais antigo', () async {
      final repository = buildRepository(
        FakeReadyTextsSource(_approvedTexts()),
      );
      addTearDown(repository.close);
      await repository.loadLibrary();

      final raw = await openRaw();
      for (final (index, id) in ['a', 'b', 'c'].indexed) {
        await raw.insert('textos', {
          'id': id,
          'titulo': id,
          'origem': 'pdf',
          'palavras': 1,
          'posicao_bloco': 0,
          'posicao_palavra': 0,
          'ultima_leitura_em': null,
          'criado_em': 1000 + index,
        });
        await raw.insert('blocos', {
          'id': '$id#0',
          'texto_id': id,
          'ordem': 0,
          'conteudo': 'Um.',
          'palavras': 1,
        });
      }
      await raw.close();

      final snapshot = await repository.loadLibrary();

      expect(snapshot.myTexts.map((text) => text.id).toList(), ['c', 'b', 'a']);
    });

    test('Continuar lendo usa a última leitura não terminada', () async {
      final repository = buildRepository(
        FakeReadyTextsSource(_approvedTexts()),
      );
      addTearDown(repository.close);
      await repository.loadLibrary();

      final text = _text('como-o-corpo-se-alonga');
      final firstBlockWords = countWords(text.blocos.first);
      final raw = await openRaw();
      await raw.update(
        'textos',
        {
          'posicao_bloco': 1,
          'posicao_palavra': 0,
          'maior_posicao_bloco': 1,
          'ultima_leitura_em': 5000,
        },
        where: 'id = ?',
        whereArgs: [text.id],
      );
      await raw.close();

      final snapshot = await repository.loadLibrary();

      final continueText = snapshot.continueText;
      expect(continueText, isNotNull);
      expect(continueText!.id, text.id);
      expect(continueText.progress.completed, 1);
      expect(continueText.progress.total, text.blocos.length);
      expect(
        continueText.progress.percent,
        (100 / text.blocos.length).round().clamp(1, 99),
      );
      expect(continueText.progress.isFinished, isFalse);
      expect(firstBlockWords, greaterThan(0));
    });

    test('texto terminado não aparece em Continuar lendo', () async {
      final repository = buildRepository(
        FakeReadyTextsSource(_approvedTexts()),
      );
      addTearDown(repository.close);
      await repository.loadLibrary();

      final text = _text('como-o-corpo-se-alonga');
      final raw = await openRaw();
      await raw.update(
        'textos',
        {
          'posicao_bloco': text.blocos.length,
          'posicao_palavra': 0,
          'maior_posicao_bloco': text.blocos.length,
          'ultima_leitura_em': 9000,
        },
        where: 'id = ?',
        whereArgs: [text.id],
      );
      await raw.close();

      final snapshot = await repository.loadLibrary();

      expect(snapshot.continueText, isNull);
      final card = snapshot.readyTexts.firstWhere((item) => item.id == text.id);
      expect(card.progress.isFinished, isTrue);
      expect(card.progress.percent, isNull);
      expect(card.progress.completed, card.progress.total);
      expect(card.minutosRestantes, isNull);
    });
  });

  group('SqfliteTextRepository — marca e migração v1 para v5', () {
    Future<void> createV1Database() async {
      final db = await factory.openDatabase(
        databasePath,
        options: OpenDatabaseOptions(
          version: 1,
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
            Future<void> insertText(
              String id,
              int position,
              int? lastRead,
            ) async {
              await db.insert('textos', {
                'id': id,
                'titulo': id,
                'origem': 'colado',
                'palavras': 400,
                'posicao_bloco': position,
                'posicao_palavra': 0,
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

            await insertText('meio', 2, 5000);
            await insertText('fim', 4, 6000);
            await insertText('novo', 0, null);
            await insertText('aberto', 0, 7000);
          },
        ),
      );
      await db.close();
    }

    test('migração faz backfill: meio, fim, novo e aberto', () async {
      await createV1Database();
      final repository = buildRepository(
        FakeReadyTextsSource(_approvedTexts()),
      );
      addTearDown(repository.close);

      final snapshot = await repository.loadLibrary();
      final byId = {for (final text in snapshot.myTexts) text.id: text};

      expect(byId['meio']!.progress.completed, 2);
      expect(byId['meio']!.progress.percent, 50);
      expect(byId['meio']!.progress.state, ReadingProgressState.inProgress);
      expect(byId['fim']!.progress.state, ReadingProgressState.finished);
      expect(byId['fim']!.progress.completed, 4);
      expect(byId['novo']!.progress.state, ReadingProgressState.notStarted);
      expect(
        byId['aberto']!.progress.state,
        ReadingProgressState.openedWithoutCompleted,
      );
      expect(snapshot.continueText!.id, 'aberto');

      final raw = await openRaw();
      addTearDown(raw.close);
      final rows = await raw.query(
        'textos',
        columns: ['id', 'maior_posicao_bloco'],
        orderBy: 'id',
      );
      expect(
        {for (final row in rows) row['id']: row['maior_posicao_bloco']},
        {'aberto': 0, 'fim': 4, 'meio': 2, 'novo': 0},
      );
    });

    test('avançar sobe a marca; voltar e reler nunca diminuem', () async {
      final repository = buildRepository(
        FakeReadyTextsSource(_approvedTexts()),
      );
      addTearDown(repository.close);
      await repository.loadLibrary();
      final text = _approvedTexts().firstWhere(
        (item) => item.blocos.length > 2,
      );
      final total = text.blocos.length;

      await repository.saveReadingPosition(
        textId: text.id,
        blockPosition: 1,
        wordPosition: 0,
        completedBlocks: 1,
      );
      var snapshot = await repository.loadLibrary();
      expect(snapshot.continueText!.progress.completed, 1);

      await repository.saveReadingPosition(
        textId: text.id,
        blockPosition: 0,
        wordPosition: 0,
        completedBlocks: 0,
      );
      snapshot = await repository.loadLibrary();
      expect(snapshot.continueText!.progress.completed, 1);
      expect(snapshot.continueText!.progress.position, 1);

      await repository.saveReadingPosition(
        textId: text.id,
        blockPosition: total,
        wordPosition: 0,
        completedBlocks: total,
      );
      await repository.saveReadingPosition(
        textId: text.id,
        blockPosition: 0,
        wordPosition: 0,
        completedBlocks: 0,
      );
      snapshot = await repository.loadLibrary();
      final card = snapshot.readyTexts.firstWhere((item) => item.id == text.id);
      expect(card.progress.state, ReadingProgressState.finished);
      expect(card.progress.completed, total);
      expect(snapshot.continueText, isNull);
    });

    test('posição inválida e texto desconhecido falham', () async {
      final repository = buildRepository(
        FakeReadyTextsSource(_approvedTexts()),
      );
      addTearDown(repository.close);
      await repository.loadLibrary();

      await expectLater(
        repository.saveReadingPosition(
          textId: 'inexistente',
          blockPosition: 0,
          wordPosition: 0,
          completedBlocks: 0,
        ),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        repository.saveReadingPosition(
          textId: _approvedTexts().first.id,
          blockPosition: -1,
          wordPosition: 0,
          completedBlocks: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('SqfliteTextRepository — falhas', () {
    test('só abre a base após preparar o armazenamento', () async {
      final source = FakeReadyTextsSource(_approvedTexts());
      var attempts = 0;
      final repository = SqfliteTextRepository(
        readyTextsSource: source,
        databaseFactory: factory,
        databasePath: databasePath,
        prepareStorage: () async {
          attempts++;
          if (attempts == 1) {
            throw Exception('falha simulada ao proteger a pasta do banco');
          }
        },
      );
      addTearDown(repository.close);

      await expectLater(repository.loadLibrary(), throwsA(isA<Exception>()));
      expect(File(databasePath).existsSync(), isFalse);
      expect(source.calls, 0);

      final snapshot = await repository.loadLibrary();
      expect(snapshot.readyTexts, hasLength(10));
      expect(attempts, 2);
    });

    test(
      'falha ao semear propaga e a próxima tentativa tenta de novo',
      () async {
        final source = FakeReadyTextsSource(
          _approvedTexts(),
          failuresRemaining: 1,
        );
        final repository = buildRepository(source);
        addTearDown(repository.close);

        await expectLater(repository.loadLibrary(), throwsA(isA<Exception>()));
        expect(source.calls, 1);

        final snapshot = await repository.loadLibrary();
        expect(source.calls, 2);
        expect(snapshot.readyTexts, hasLength(10));
      },
    );

    test('origem fora do contrato é rejeitada pelo CHECK da base', () async {
      final repository = buildRepository(
        FakeReadyTextsSource(_approvedTexts()),
      );
      addTearDown(repository.close);
      await repository.loadLibrary();

      final raw = await openRaw();
      await expectLater(
        raw.insert('textos', {
          'id': 'invalido',
          'titulo': 'Inválido',
          'origem': 'desconhecida',
          'palavras': 1,
          'posicao_bloco': 0,
          'posicao_palavra': 0,
          'ultima_leitura_em': null,
          'criado_em': 1,
        }),
        throwsA(isA<DatabaseException>()),
      );
      await raw.close();
    });
  });

  group('SqfliteTextRepository — integridade', () {
    test('apagar um texto apaga os blocos (ON DELETE CASCADE)', () async {
      final repository = buildRepository(
        FakeReadyTextsSource(_approvedTexts()),
      );
      addTearDown(repository.close);
      await repository.loadLibrary();

      final raw = await openRaw(foreignKeys: true);
      await raw.delete(
        'textos',
        where: 'id = ?',
        whereArgs: ['o-pao-na-cozinha'],
      );
      final remaining = await raw.query(
        'blocos',
        where: 'texto_id = ?',
        whereArgs: ['o-pao-na-cozinha'],
      );
      await raw.close();

      expect(remaining, isEmpty);
    });

    test(
      'título com aspas não quebra a consulta (SQL parametrizado)',
      () async {
        final repository = buildRepository(
          FakeReadyTextsSource(_approvedTexts()),
        );
        addTearDown(repository.close);
        await repository.loadLibrary();

        const title = "Robert'); DROP TABLE textos; --";
        final raw = await openRaw();
        await raw.insert('textos', {
          'id': 'malicioso',
          'titulo': title,
          'origem': 'colado',
          'palavras': 1,
          'posicao_bloco': 0,
          'posicao_palavra': 0,
          'ultima_leitura_em': null,
          'criado_em': 1,
        });
        await raw.insert('blocos', {
          'id': 'malicioso#0',
          'texto_id': 'malicioso',
          'ordem': 0,
          'conteudo': 'Um.',
          'palavras': 1,
        });
        await raw.close();

        final snapshot = await repository.loadLibrary();

        expect(
          snapshot.myTexts.firstWhere((text) => text.id == 'malicioso').titulo,
          title,
        );
        expect(snapshot.readyTexts, hasLength(10));
      },
    );

    test('fechar e reabrir mantém os textos sem semear de novo', () async {
      final source = FakeReadyTextsSource(_approvedTexts());
      final repository = buildRepository(source);
      await repository.loadLibrary();
      await repository.close();
      await repository.close();

      final reopened = await repository.loadLibrary();
      expect(reopened.readyTexts, hasLength(10));
      expect(source.calls, 1);
      await repository.close();
    });
  });
}
