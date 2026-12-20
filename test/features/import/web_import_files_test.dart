import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/import/data/web_import_files.dart';
import 'package:meu_ritmo/src/features/import/domain/import_files.dart';
import 'package:meu_ritmo/src/features/import/presentation/import_feedback.dart';

Uint8List _pdfBytes() => Uint8List.fromList('%PDF-1.7 conteúdo'.codeUnits);

void main() {
  test('seletor cancelado não é erro', () async {
    final files = WebImportFiles(pickPdfBytes: () async => null);
    expect(await files.openPdf(), isNull);
  });

  test('PDF escolhido é extraído no aparelho', () async {
    final files = WebImportFiles(
      pickPdfBytes: () async => _pdfBytes(),
      readPdf: (_) async => 'Texto do PDF.',
    );
    expect(await files.openPdf(), 'Texto do PDF.');
  });

  test('arquivo que não é PDF é recusado com frase honesta', () async {
    final files = WebImportFiles(
      pickPdfBytes: () async => Uint8List.fromList([1, 2, 3]),
      readPdf: (_) async => fail('extrator não deve rodar'),
    );
    await expectLater(
      files.openPdf(),
      throwsA(
        isA<ImportFileException>().having(
          (error) => error.issue,
          'issue',
          ImportFileIssue.unsupportedPdf,
        ),
      ),
    );
  });

  test('PDF arrastado usa a mesma validação do seletor', () async {
    final files = WebImportFiles(readPdf: (_) async => 'Texto arrastado.');
    expect(await files.readPdfBytes(_pdfBytes()), 'Texto arrastado.');

    final big = Uint8List(maxPdfBytes + 1)..setAll(0, '%PDF-'.codeUnits);
    await expectLater(
      files.readPdfBytes(big),
      throwsA(
        isA<ImportFileException>().having(
          (error) => error.issue,
          'issue',
          ImportFileIssue.fileTooLarge,
        ),
      ),
    );
  });

  test('foto na web é indisponibilidade honesta, sem fingir sucesso', () async {
    final files = WebImportFiles();
    await expectLater(
      files.photographPage(),
      throwsA(
        isA<ImportFileException>().having(
          (error) => error.issue,
          'issue',
          ImportFileIssue.photoUnavailableOnWeb,
        ),
      ),
    );
    expect(
      importErrorMessage(ImportFileIssue.photoUnavailableOnWeb, isWeb: true),
      contains('só no aplicativo do celular'),
    );
  });
}
