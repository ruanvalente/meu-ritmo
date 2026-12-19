import '../domain/import_files.dart';

typedef ImportFilesBundle = ({
  ImportFiles files,
  Future<void> Function() discardInterruptedCapture,
});

ImportFilesBundle createImportFiles() =>
    throw UnsupportedError('Importação de arquivo sem plataforma conhecida.');
