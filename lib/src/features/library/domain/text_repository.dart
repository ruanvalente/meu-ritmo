import 'library_snapshot.dart';

/// Fonte da Home/Biblioteca. A implementação concreta vive em `data/`.
abstract class TextRepository {
  Future<LibrarySnapshot> loadLibrary();
}
