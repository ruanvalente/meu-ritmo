import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:meu_ritmo/src/features/library/data/ready_text.dart';
import 'package:meu_ritmo/src/features/library/data/ready_texts_source.dart';
import 'package:meu_ritmo/src/features/library/data/sqflite_text_repository.dart';
import 'package:meu_ritmo/src/features/library/domain/reading_progress.dart';
import 'package:meu_ritmo/src/features/reader/domain/reading_text.dart';

class _FakeReadyTextsSource implements ReadyTextsSource {
  @override
  Future<List<ReadyText>> load() async {
    return [
      ReadyText(
        id: 'pronto-1',
        titulo: 'Texto pronto',
        paragrafos: ['Primeiro trecho.', 'Segundo trecho.', 'Terceiro trecho.'],
      ),
    ];
  }
}

void main() {
  late Directory tempDir;
  late String databasePath;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('meu_ritmo_reader_test');
    databasePath = '${tempDir.path}/meu_ritmo.db';
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  SqfliteTextRepository buildRepository() {
    return SqfliteTextRepository(
      readyTextsSource: _FakeReadyTextsSource(),
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
  }

  Future<Database> openRaw() {
    return databaseFactoryFfi.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
  }

  test('carrega trechos, posição e progresso do texto', () async {
    final repository = buildRepository();
    await repository.loadLibrary();
    await repository.saveReadingPosition(
      textId: 'pronto-1',
      blockPosition: 1,
      wordPosition: 1,
      completedBlocks: 1,
    );

    final text = await repository.loadReadingText('pronto-1');
    expect(text.title, 'Texto pronto');
    expect(text.totalBlocks, 3);
    expect(text.blocks[1].content, 'Segundo trecho.');
    expect(text.blockPosition, 1);
    expect(text.wordPosition, 1);
    expect(text.progress.state, ReadingProgressState.inProgress);
    expect(text.progress.completed, 1);
    await repository.close();
  });

  test('texto inexistente é indisponível, sem crash', () async {
    final repository = buildRepository();
    await repository.loadLibrary();
    await expectLater(
      repository.loadReadingText('não-existe'),
      throwsA(isA<ReadingTextUnavailableException>()),
    );
    await repository.close();
  });

  test('texto sem trechos é indisponível, nunca 0 de 0', () async {
    final repository = buildRepository();
    await repository.loadLibrary();
    final raw = await openRaw();
    await raw.delete('blocos', where: 'texto_id = ?', whereArgs: ['pronto-1']);
    await raw.close();
    await expectLater(
      repository.loadReadingText('pronto-1'),
      throwsA(isA<ReadingTextUnavailableException>()),
    );
    await repository.close();
  });

  test('ordem não contígua e conteúdo vazio são indisponíveis', () async {
    final repository = buildRepository();
    await repository.loadLibrary();
    final raw = await openRaw();
    await raw.update(
      'blocos',
      {'ordem': 7},
      where: 'texto_id = ? AND ordem = ?',
      whereArgs: ['pronto-1', 1],
    );
    await raw.close();
    await expectLater(
      repository.loadReadingText('pronto-1'),
      throwsA(isA<ReadingTextUnavailableException>()),
    );
    await repository.close();
  });

  test('posição além do fim é limitada ao último trecho', () async {
    final repository = buildRepository();
    await repository.loadLibrary();
    await repository.saveReadingPosition(
      textId: 'pronto-1',
      blockPosition: 99,
      wordPosition: 0,
      completedBlocks: 2,
    );
    final text = await repository.loadReadingText('pronto-1');
    expect(text.blockPosition, 2);
    await repository.close();
  });
}
