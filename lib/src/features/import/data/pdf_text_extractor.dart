import 'dart:math';
import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import '../domain/import_draft.dart';
import '../domain/import_files.dart';

const _maxPdfPages = 100;
const _paragraphGapRatio = 0.75;
const _headingHeightRatio = 1.35;

/// Validação comum do PDF em memória (seletor do celular, seletor
/// do navegador e arrastar e soltar): tamanho, assinatura e
/// extração local, com as mesmas mensagens honestas.
Future<String> readPdfBytesValidated(
  Uint8List bytes, {
  Future<String> Function(Uint8List) read = extractPdfText,
  ImportFileIssue signatureIssue = ImportFileIssue.unsupportedPdf,
}) async {
  if (bytes.length > maxPdfBytes) {
    throw const ImportFileException(ImportFileIssue.fileTooLarge);
  }
  if (!_startsWithPdfSignature(bytes)) {
    throw ImportFileException(signatureIssue);
  }
  try {
    return await read(bytes);
  } on ImportFileException {
    rethrow;
  } on Exception {
    throw const ImportFileException(ImportFileIssue.pdfUnreadable);
  }
}

bool _startsWithPdfSignature(Uint8List bytes) {
  const signature = [0x25, 0x50, 0x44, 0x46, 0x2d];
  if (bytes.length < signature.length) return false;
  for (var index = 0; index < signature.length; index++) {
    if (bytes[index] != signature[index]) return false;
  }
  return true;
}

Future<String> extractPdfText(Uint8List data) async {
  await pdfrxFlutterInitialize();
  final document = await PdfDocument.openData(
    data,
    maxSizeToCacheOnMemory: data.length,
  );
  try {
    if (document.pages.isEmpty) {
      throw const ImportFileException(ImportFileIssue.pdfUnreadable);
    }
    if (document.pages.length > _maxPdfPages) {
      throw const ImportFileException(ImportFileIssue.fileTooLarge);
    }

    final body = StringBuffer();
    for (final page in document.pages) {
      final formatted = await page.loadStructuredText();
      if (formatted.fullText.trim().isEmpty) continue;
      if (body.length + formatted.fullText.length > maxImportTextLength) {
        throw const ImportFileException(ImportFileIssue.textTooLong);
      }
      final text = _toParagraphs(formatted);
      if (text.isNotEmpty) body.writeln(text);
    }

    final text = body.toString().trim();
    if (text.isEmpty) {
      throw const ImportFileException(ImportFileIssue.pdfWithoutText);
    }
    return text;
  } finally {
    await document.dispose();
  }
}

String _toParagraphs(PdfPageText formatted) {
  final lines =
      [
        for (final fragment in formatted.fragments)
          if (fragment.text.trim().isNotEmpty) fragment,
      ]..sort((a, b) {
        final vertical = b.bounds.center.y.compareTo(a.bounds.center.y);
        return vertical == 0
            ? a.bounds.left.compareTo(b.bounds.left)
            : vertical;
      });
  final paragraphs = StringBuffer();
  PdfRect? previous;
  for (var index = 0; index < lines.length; index++) {
    final line = lines[index];
    final bounds = line.bounds;
    final text = line.text.trim();
    final next = index + 1 < lines.length ? lines[index + 1] : null;
    if (index == 0 &&
        formatted.pageNumber == 1 &&
        next != null &&
        bounds.height > next.bounds.height * _headingHeightRatio &&
        next.bounds.height > 0 &&
        !text.contains('\n')) {
      paragraphs.writeln('# $text');
      continue;
    }
    if (previous != null) {
      final gap = previous.bottom - bounds.top;
      final breaksParagraph =
          gap > max(previous.height, bounds.height) * _paragraphGapRatio;
      paragraphs.write(breaksParagraph ? '\n' : ' ');
    }
    paragraphs.write(text);
    previous = bounds;
  }
  return paragraphs.toString();
}
