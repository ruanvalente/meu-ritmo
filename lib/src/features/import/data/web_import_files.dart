import '../domain/import_files.dart';

/// Importação de arquivo ainda não existe no navegador (#65):
/// PDF/foto chegam na fatia de importação web (#70). Colar texto e
/// textos prontos funcionam; aqui nada finge sucesso.
class WebImportFiles implements ImportFiles {
  const WebImportFiles();

  @override
  Future<String?> openPdf() async => throw _unavailable;

  @override
  Future<String?> photographPage() async => throw _unavailable;
}

const _unavailable = ImportFileException(ImportFileIssue.fileImportUnavailable);
