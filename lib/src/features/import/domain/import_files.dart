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
}

class ImportFileException implements Exception {
  const ImportFileException(this.issue);

  final ImportFileIssue issue;
}

abstract interface class ImportFiles {
  Future<String?> openPdf();

  Future<String?> photographPage();
}
