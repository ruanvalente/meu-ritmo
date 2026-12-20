import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../../core/platform/file_picker_options.dart';
import '../domain/import_files.dart';
import 'pdf_text_extractor.dart';

typedef PdfFilePicker = Future<Uint8List?> Function();

/// Importação de arquivo no navegador (issue #70): PDF pelo
/// seletor do navegador, extraído no aparelho com o mesmo extrator
/// do celular. Foto/OCR fica fora da v1 web (D-WEB-05) com
/// mensagem honesta; nada é enviado para servidor.
class WebImportFiles implements ImportFiles {
  WebImportFiles({
    PdfFilePicker? pickPdfBytes,
    Future<String> Function(Uint8List)? readPdf,
  }) : _pickPdfBytes = pickPdfBytes ?? _pickPdfWithBrowser,
       _readPdf = readPdf ?? extractPdfText;

  final PdfFilePicker _pickPdfBytes;
  final Future<String> Function(Uint8List) _readPdf;

  @override
  Future<String?> openPdf() async {
    final Uint8List? bytes;
    try {
      bytes = await _pickPdfBytes();
    } on ImportFileException {
      rethrow;
    } on Exception {
      throw const ImportFileException(ImportFileIssue.pdfUnavailable);
    }
    if (bytes == null) return null;
    return readPdfBytes(bytes);
  }

  @override
  Future<String> readPdfBytes(Uint8List bytes) =>
      readPdfBytesValidated(bytes, read: _readPdf);

  @override
  Future<String?> photographPage() async =>
      throw const ImportFileException(ImportFileIssue.photoUnavailableOnWeb);
}

Future<Uint8List?> _pickPdfWithBrowser() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['pdf'],
    webOptions: filePickerNoPreloadOptions(),
  );
  if (file == null) return null;
  // Tamanho conferido antes de ler qualquer byte do arquivo.
  final length = file.lengthSync() ?? await file.length();
  if (length != null && length > maxPdfBytes) {
    throw const ImportFileException(ImportFileIssue.fileTooLarge);
  }
  return file.readAsBytes();
}
