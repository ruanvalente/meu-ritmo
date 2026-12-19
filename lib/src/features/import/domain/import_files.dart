import 'dart:typed_data';

/// Tamanho máximo do PDF importado, conferido antes de ler os
/// bytes do arquivo (seletor e arrastar e soltar na web, seletor
/// do celular): arquivo gigante é recusado sem entrar na memória.
const maxPdfBytes = 10 * 1024 * 1024;

enum ImportFileIssue {
  unsupportedPdf,
  unsupportedPhoto,
  fileTooLarge,
  textTooLong,
  pdfUnreadable,
  pdfWithoutText,
  photoUnreadable,
  cameraUnavailable,
  pdfUnavailable,
  fileImportUnavailable,
  photoUnavailableOnWeb,
}

class ImportFileException implements Exception {
  const ImportFileException(this.issue);

  final ImportFileIssue issue;
}

abstract interface class ImportFiles {
  Future<String?> openPdf();

  /// Lê um PDF já em memória — o caminho do arrastar e soltar na
  /// web, com a mesma validação do seletor.
  Future<String> readPdfBytes(Uint8List bytes);

  Future<String?> photographPage();
}
