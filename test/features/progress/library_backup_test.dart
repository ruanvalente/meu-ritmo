import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/library/domain/text_origin.dart';
import 'package:meu_ritmo/src/features/progress/domain/library_backup.dart';

LibraryBackup _backup() => LibraryBackup(
  exportedAt: DateTime.utc(2026, 12, 19, 12),
  texts: const [
    BackupText(
      id: 'import-abc',
      title: 'Meu texto',
      origin: TextOrigin.pasted,
      blocks: ['Primeiro trecho.', 'Segundo trecho.'],
      createdAtMs: 1000,
      updatedAtMs: 2000,
      blockPosition: 1,
      wordPosition: 2,
      completedBlocks: 1,
      lastReadAtMs: 2000,
    ),
  ],
  sessions: const [
    BackupSession(
      id: 'sessao-1',
      textId: 'import-abc',
      startedAtMs: 1500,
      chosenDurationMinutes: 10,
      extensions: 1,
      readSeconds: 300,
      stopBlock: 1,
      stopWord: 0,
      outcome: 'tempo',
    ),
  ],
  answers: const [
    BackupAnswer(
      sessionId: 'sessao-1',
      textId: 'import-abc',
      blockOrder: 0,
      state: 'entendi',
      presentedAtMs: 1600,
      updatedAtMs: 1700,
    ),
  ],
);

void main() {
  test('exportar e importar o arquivo preserva textos e progresso', () {
    final parsed = LibraryBackup.parse(_backup().encode());

    expect(parsed.texts.single.title, 'Meu texto');
    expect(parsed.texts.single.blocks, hasLength(2));
    expect(parsed.texts.single.completedBlocks, 1);
    expect(parsed.inProgressCount, 1);
    expect(parsed.sessions.single.readSeconds, 300);
    expect(parsed.answers.single.state, 'entendi');
    expect(_backup().encode(), isNot(contains('nome')));
  });

  test('arquivo inválido é recusado sem exceção de formato vazando', () {
    for (final source in [
      'não é json',
      '{"formato":"outro","versao":1}',
      '{"formato":"meu-ritmo-biblioteca","versao":1}',
      _backup().encode().replaceAll('"import-abc"', '"import-abc" "x"'),
    ]) {
      expect(
        () => LibraryBackup.parse(source),
        throwsA(
          isA<LibraryBackupException>().having(
            (error) => error.issue,
            'issue',
            LibraryBackupIssue.invalid,
          ),
        ),
      );
    }
  });

  test('versão futura é recusada com motivo próprio', () {
    final future = _backup().encode().replaceAll('"versao": 1', '"versao": 2');
    expect(
      () => LibraryBackup.parse(future),
      throwsA(
        isA<LibraryBackupException>().having(
          (error) => error.issue,
          'issue',
          LibraryBackupIssue.futureVersion,
        ),
      ),
    );
  });

  test('referência quebrada e duplicidade são inválidas', () {
    final decoded = jsonDecode(_backup().encode()) as Map<String, Object?>;
    (decoded['sessoes'] as List).first['textoId'] = 'sumiu';
    expect(
      () => LibraryBackup.parse(jsonEncode(decoded)),
      throwsA(isA<LibraryBackupException>()),
    );

    final duplicated = jsonDecode(_backup().encode()) as Map<String, Object?>;
    final texts = duplicated['textos'] as List;
    texts.add(texts.first);
    expect(
      () => LibraryBackup.parse(jsonEncode(duplicated)),
      throwsA(isA<LibraryBackupException>()),
    );
  });

  test('arquivo grande demais é recusado antes de ler', () {
    expect(
      () => LibraryBackup.parseBytes(Uint8List(maxLibraryBackupBytes + 1)),
      throwsA(
        isA<LibraryBackupException>().having(
          (error) => error.issue,
          'issue',
          LibraryBackupIssue.tooLarge,
        ),
      ),
    );
  });

  test('exportar acima do limite de importar é recusado', () {
    final many = LibraryBackup(
      exportedAt: DateTime.utc(2026, 12, 19, 12),
      texts: [
        for (var i = 0; i < 501; i++)
          BackupText(
            id: 'texto-$i',
            title: 'Texto $i',
            origin: TextOrigin.pasted,
            blocks: const ['Um trecho.'],
            createdAtMs: 1000,
            updatedAtMs: 1000,
            blockPosition: 0,
            wordPosition: 0,
            completedBlocks: 0,
            lastReadAtMs: null,
          ),
      ],
      sessions: const [],
      answers: const [],
    );

    expect(
      many.encode,
      throwsA(
        isA<LibraryBackupException>().having(
          (error) => error.issue,
          'issue',
          LibraryBackupIssue.tooLarge,
        ),
      ),
    );
  });

  test('exportar texto acima do limite de trechos é recusado', () {
    final backup = LibraryBackup(
      exportedAt: DateTime.utc(2026, 12, 19, 12),
      texts: [
        BackupText(
          id: 'muitos-trechos',
          title: 'Muitos trechos',
          origin: TextOrigin.pasted,
          blocks: [for (var i = 0; i < 10001; i++) 'a'],
          createdAtMs: 1000,
          updatedAtMs: 1000,
          blockPosition: 0,
          wordPosition: 0,
          completedBlocks: 0,
          lastReadAtMs: null,
        ),
      ],
      sessions: const [],
      answers: const [],
    );

    expect(
      backup.encode,
      throwsA(
        isA<LibraryBackupException>().having(
          (error) => error.issue,
          'issue',
          LibraryBackupIssue.tooLarge,
        ),
      ),
    );
  });

  test('mescla: mais recente vence e sem_resposta não apaga resposta', () {
    const older = BackupText(
      id: 't',
      title: 'Antigo',
      origin: TextOrigin.pasted,
      blocks: ['Um.'],
      createdAtMs: 1000,
      updatedAtMs: 1000,
      blockPosition: 0,
      wordPosition: 0,
      completedBlocks: 0,
      lastReadAtMs: null,
    );
    const newer = BackupText(
      id: 't',
      title: 'Novo',
      origin: TextOrigin.pasted,
      blocks: ['Um.'],
      createdAtMs: 1000,
      updatedAtMs: 2000,
      blockPosition: 0,
      wordPosition: 0,
      completedBlocks: 1,
      lastReadAtMs: 2000,
    );
    expect(newer.winsOver(older), isTrue);
    expect(older.winsOver(newer), isFalse);
    expect(newer.winsOver(newer), isFalse);

    const answered = BackupAnswer(
      sessionId: 's',
      textId: 't',
      blockOrder: 0,
      state: 'entendi',
      presentedAtMs: 1000,
      updatedAtMs: 1000,
    );
    const unansweredLater = BackupAnswer(
      sessionId: 's',
      textId: 't',
      blockOrder: 0,
      state: 'sem_resposta',
      presentedAtMs: 1000,
      updatedAtMs: 9000,
    );
    expect(unansweredLater.winsOver(answered), isFalse);
  });
}
