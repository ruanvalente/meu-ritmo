import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_ritmo/src/features/import/data/pdf_text_extractor.dart';
import 'package:meu_ritmo/src/features/import/domain/import_files.dart';
import 'package:pdfrx/pdfrx.dart';

Uint8List _pdf(List<String> extraObjects, String content, String resources) {
  final objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] '
        '/Resources $resources /Contents 4 0 R >>',
    '<< /Length ${content.length} >>\nstream\n$content\nendstream',
    ...extraObjects,
  ];
  final buffer = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var index = 0; index < objects.length; index++) {
    offsets.add(buffer.length);
    buffer.write('${index + 1} 0 obj\n${objects[index]}\nendobj\n');
  }
  final startXref = buffer.length;
  buffer.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    buffer.writeln('${offset.toString().padLeft(10, '0')} 00000 n ');
  }
  buffer.write(
    'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
    'startxref\n$startXref\n%%EOF\n',
  );
  return Uint8List.fromList(latin1.encode(buffer.toString()));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => Pdfrx.cacheDirectoryPath = Directory.systemTemp.path);

  test(
    'PDF de uma coluna mantém a ordem visual e junta linhas do parágrafo',
    () async {
      final data = _pdf(
        ['<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>'],
        'BT /F1 12 Tf 1 0 0 1 72 650 Tm (Segundo paragrafo.) Tj '
            '1 0 0 1 72 700 Tm (Primeiro paragrafo) Tj '
            '0 -14 Td (continua nesta linha.) Tj ET',
        '<< /Font << /F1 5 0 R >> >>',
      );

      expect(
        await extractPdfText(data),
        'Primeiro paragrafo continua nesta linha.\nSegundo paragrafo.',
      );
    },
  );

  test('PDF válido só com imagem informa ausência de texto', () async {
    final data = _pdf(
      [
        '<< /Type /XObject /Subtype /Image /Width 1 /Height 1 '
            '/ColorSpace /DeviceGray /BitsPerComponent 8 /Length 1 >>\nstream\nx\nendstream',
      ],
      'q 400 0 0 400 72 72 cm /Img Do Q',
      '<< /XObject << /Img 5 0 R >> >>',
    );

    await expectLater(
      extractPdfText(data),
      throwsA(
        isA<ImportFileException>().having(
          (exception) => exception.issue,
          'issue',
          ImportFileIssue.pdfWithoutText,
        ),
      ),
    );
  });
}
