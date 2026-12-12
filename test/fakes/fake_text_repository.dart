import 'package:meu_ritmo/src/features/library/domain/library_snapshot.dart';
import 'package:meu_ritmo/src/features/library/domain/text_repository.dart';

import 'library_fixtures.dart';

class FakeTextRepository implements TextRepository {
  FakeTextRepository({LibrarySnapshot? snapshot, this.failuresRemaining = 0})
    : snapshot = snapshot ?? librarySnapshot();

  LibrarySnapshot snapshot;
  int failuresRemaining;
  int calls = 0;

  int savedPositions = 0;

  @override
  Future<void> saveReadingPosition({
    required String textId,
    required int blockPosition,
    required int wordPosition,
    required int completedBlocks,
  }) async {
    savedPositions++;
  }

  @override
  Future<LibrarySnapshot> loadLibrary() async {
    calls++;
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw Exception('falha simulada');
    }
    return snapshot;
  }
}
