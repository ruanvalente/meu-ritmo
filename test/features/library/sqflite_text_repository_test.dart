import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:meu_ritmo/src/core/text/word_count.dart';
import 'package:meu_ritmo/src/features/import/domain/import_draft.dart';
import 'package:meu_ritmo/src/features/library/data/ready_text.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_parser.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_source.dart';
import 'package:meu_ritmo/src/features/library/data/sqflite_text_repository.dart';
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

  group('importação na base v1', () {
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
        expect(text.percentual, 0);
        expect(text.lido, isFalse);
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

    test(
      'Continuar de onde parei usa a última leitura não terminada',
      () async {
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
          {'posicao_bloco': 1, 'posicao_palavra': 0, 'ultima_leitura_em': 5000},
          where: 'id = ?',
          whereArgs: [text.id],
        );
        await raw.close();

        final snapshot = await repository.loadLibrary();

        final continueText = snapshot.continueText;
        expect(continueText, isNotNull);
        expect(continueText!.id, text.id);
        expect(
          continueText.percentual,
          (firstBlockWords * 100 ~/ text.palavras).clamp(1, 99),
        );
        expect(continueText.lido, isFalse);
      },
    );

    test('texto terminado não aparece em Continuar de onde parei', () async {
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
          'ultima_leitura_em': 9000,
        },
        where: 'id = ?',
        whereArgs: [text.id],
      );
      await raw.close();

      final snapshot = await repository.loadLibrary();

      expect(snapshot.continueText, isNull);
      final card = snapshot.readyTexts.firstWhere((item) => item.id == text.id);
      expect(card.lido, isTrue);
      expect(card.percentual, 100);
      expect(card.minutosRestantes, isNull);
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
