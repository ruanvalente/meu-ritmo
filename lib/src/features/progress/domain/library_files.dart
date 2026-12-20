import 'dart:typed_data';

/// Arquivo de biblioteca escolhido/guardado pela pessoa. Cancelar
/// é silêncio (`null`/`false`), nunca erro.
abstract interface class LibraryFiles {
  Future<Uint8List?> pickLibraryFile();

  Future<bool> saveLibraryFile(String fileName, Uint8List bytes);
}
