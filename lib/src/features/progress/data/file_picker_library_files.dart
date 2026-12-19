import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../../core/platform/file_picker_options.dart';
import '../domain/library_backup.dart';
import '../domain/library_files.dart';

/// Seletor e download do arquivo de biblioteca pelo navegador
/// (issue #70), atrás de [LibraryFiles]. O arquivo não sai do
/// aparelho: escolher lê os bytes aqui, guardar baixa aqui.
class FilePickerLibraryFiles implements LibraryFiles {
  const FilePickerLibraryFiles();

  @override
  Future<Uint8List?> pickLibraryFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      webOptions: filePickerNoPreloadOptions(),
    );
    if (file == null) return null;
    // Tamanho conferido antes de ler qualquer byte do arquivo.
    final length = file.lengthSync() ?? await file.length();
    if (length != null && length > maxLibraryBackupBytes) {
      throw const LibraryBackupException(LibraryBackupIssue.tooLarge);
    }
    return file.readAsBytes();
  }

  @override
  Future<bool> saveLibraryFile(String fileName, Uint8List bytes) async {
    final saved = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/json',
    );
    return saved != null;
  }
}
