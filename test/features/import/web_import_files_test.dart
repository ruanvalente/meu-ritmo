import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/import/data/web_import_files.dart';
import 'package:meu_ritmo/src/features/import/domain/import_files.dart';
import 'package:meu_ritmo/src/features/import/presentation/import_feedback.dart';

void main() {
  test('PDF e foto na web lançam indisponibilidade honesta', () async {
    const files = WebImportFiles();
    for (final open in [files.openPdf, files.photographPage]) {
      await expectLater(
        open(),
        throwsA(
          isA<ImportFileException>().having(
            (error) => error.issue,
            'issue',
            ImportFileIssue.fileImportUnavailable,
          ),
        ),
      );
    }
  });

  test('frase da indisponibilidade é a proposta aprovada no plano', () {
    expect(
      importErrorMessage(ImportFileIssue.fileImportUnavailable),
      'Isso ainda não funciona no navegador. Você pode colar o texto ou '
      'escolher um texto pronto.',
    );
  });
}
