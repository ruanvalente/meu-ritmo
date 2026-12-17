import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_record.dart';
import 'package:meu_ritmo/src/features/focus/domain/session_record.dart';
import 'package:meu_ritmo/src/features/import/domain/import_draft.dart';
import 'package:meu_ritmo/src/features/library/data/ready_text.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_parser.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_source.dart';
import 'package:meu_ritmo/src/features/library/data/sqflite_text_repository.dart';
import 'package:meu_ritmo/src/features/library/domain/reading_progress.dart';
import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';

class _FileReadyTextsSource implements ReadyTextsSource {
  @override
  Future<List<ReadyText>> load() async =>
      parseReadyTexts(File('assets/texts/prontos.json').readAsStringSync());
}

/// "Apagar meus dados" no banco real (MR-09, AC-MR09-06): alcance
/// exato do gate G-MR09-04, prontos resetados uma vez e
/// idempotência, sem migração nova.
void main() {
  late Directory tempDir;
  late String databasePath;

  setUpAll(sqfliteFfiInit);

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('meu_ritmo_apagar_test');
    databasePath = '${tempDir.path}/meu_ritmo.db';
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  SqfliteTextRepository buildRepository() => SqfliteTextRepository(
    readyTextsSource: _FileReadyTextsSource(),
    databaseFactory: databaseFactoryFfi,
    databasePath: databasePath,
  );

  test(
    'apaga importado/progresso/sessões/respostas e reseta prontos',
    () async {
      final repository = buildRepository();
      final imported = await repository.saveImport(
        ImportDraft(
          origin: TextOrigin.pasted,
          title: 'Meu texto',
          body: 'Primeiro trecho.\nSegundo trecho.\nTerceiro trecho.',
        ),
        'Meu texto',
      );
      final library = await repository.loadLibrary();
      final ready = library.readyTexts.first;
      await repository.saveReadingPosition(
        textId: imported.id,
        blockPosition: 1,
        wordPosition: 2,
        completedBlocks: 1,
      );
      await repository.saveReadingPosition(
        textId: ready.id,
        blockPosition: 1,
        wordPosition: 0,
        completedBlocks: ready.progress.total,
      );
      final startedAt = DateTime.utc(2026, 12, 17, 12);
      final session = SessionRecord(
        id: 'sessao-apagar',
        textId: imported.id,
        startedAt: startedAt,
        chosenDurationMinutes: 5,
        extensions: 0,
        readSeconds: 120,
        stopBlock: 1,
        stopWord: 0,
        outcome: SessionOutcome.time,
      );
      await repository.saveSession(session);
      await repository.saveAnswer(
        ComprehensionRecord(
          sessionId: session.id,
          textId: imported.id,
          blockOrder: 0,
          answer: ComprehensionAnswer.understood,
          presentedAt: startedAt,
          updatedAt: startedAt,
        ),
        session: session,
      );

      await repository.eraseProgressData();

      final after = await repository.loadLibrary();
      expect(after.myTexts, isEmpty);
      expect(after.readyTexts, hasLength(10));
      expect(after.continueText, isNull);
      for (final text in after.readyTexts) {
        expect(text.progress.state, ReadingProgressState.notStarted);
        expect(text.progress.completed, 0);
        expect(text.lastReadAt, isNull);
      }
      expect(await repository.loadSessions(), isEmpty);
      expect(await repository.loadAnswers(), isEmpty);

      await repository.eraseProgressData();
      final again = await repository.loadLibrary();
      expect(again.myTexts, isEmpty);
      expect(again.readyTexts, hasLength(10));
      await repository.close();
    },
  );

  test('pronto renomeado volta ao título e ao começo', () async {
    final repository = buildRepository();
    final library = await repository.loadLibrary();
    final ready = library.readyTexts.first;
    await repository.saveImport(
      ImportDraft(
        origin: TextOrigin.ready,
        readyId: ready.id,
        title: 'Nome que eu dei',
        body: 'corpo ignorado no pronto',
      ),
      'Nome que eu dei',
    );
    expect(
      (await repository.loadLibrary()).readyTexts.first.titulo,
      'Nome que eu dei',
    );

    await repository.eraseProgressData();

    expect(
      (await repository.loadLibrary()).readyTexts.first.titulo,
      ready.titulo,
    );
    await repository.close();
  });

  test('pronto fora do catálogo atual também é resetado', () async {
    final repository = buildRepository();
    await repository.loadLibrary();
    await repository.close();

    // Pronto de uma versão anterior, já lido, que não está mais em
    // prontos.json: o loop de título/ressemeadura não o alcança,
    // mas o reset de todo origem='pronto' sim.
    final db = await databaseFactoryFfi.openDatabase(databasePath);
    await db.insert('textos', {
      'id': 'pronto-removido-do-catalogo',
      'titulo': 'Pronto antigo',
      'origem': 'pronto',
      'palavras': 4,
      'posicao_bloco': 1,
      'posicao_palavra': 2,
      'maior_posicao_bloco': 1,
      'ultima_leitura_em': DateTime.utc(2026, 12, 17).millisecondsSinceEpoch,
      'criado_em': DateTime.utc(2026, 12, 1).millisecondsSinceEpoch,
    });
    await db.insert('blocos', {
      'id': 'pronto-removido-do-catalogo#0',
      'texto_id': 'pronto-removido-do-catalogo',
      'ordem': 0,
      'conteudo': 'Primeiro trecho antigo.',
      'palavras': 3,
    });
    await db.insert('blocos', {
      'id': 'pronto-removido-do-catalogo#1',
      'texto_id': 'pronto-removido-do-catalogo',
      'ordem': 1,
      'conteudo': 'Segundo trecho.',
      'palavras': 2,
    });
    await db.close();

    final reopened = buildRepository();
    final before = await reopened.loadLibrary();
    final legacy = before.readyTexts.singleWhere(
      (text) => text.id == 'pronto-removido-do-catalogo',
    );
    expect(legacy.progress.completed, 1);
    expect(legacy.lastReadAt, isNotNull);

    await reopened.eraseProgressData();

    final after = await reopened.loadLibrary();
    final reset = after.readyTexts.singleWhere(
      (text) => text.id == 'pronto-removido-do-catalogo',
    );
    expect(reset.progress.state, ReadingProgressState.notStarted);
    expect(reset.progress.completed, 0);
    expect(reset.lastReadAt, isNull);
    expect(after.continueText, isNull);
    await reopened.close();
  });
}
