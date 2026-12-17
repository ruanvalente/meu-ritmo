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
  int saveFailuresRemaining = 0;
  final List<({String textId, int block, int word, int completed})> saves = [];

  @override
  Future<void> saveReadingPosition({
    required String textId,
    required int blockPosition,
    required int wordPosition,
    required int completedBlocks,
  }) async {
    savedPositions++;
    if (saveFailuresRemaining > 0) {
      saveFailuresRemaining--;
      throw Exception('falha simulada ao salvar posição');
    }
    saves.add((
      textId: textId,
      block: blockPosition,
      word: wordPosition,
      completed: completedBlocks,
    ));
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
