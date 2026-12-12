import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/reader/viewmodels/reading_position_saver.dart';

import '../../fakes/fake_text_repository.dart';

void main() {
  group('ReadingPositionSaver', () {
    test('grava sempre a posição mais recente', () async {
      final repository = FakeTextRepository();
      final saver = ReadingPositionSaver(
        repository: repository,
        textId: 'texto',
      );

      saver.schedule(block: 0, word: 0, completed: 0);
      saver.schedule(block: 1, word: 2, completed: 1);
      await saver.flush();

      expect(repository.saves.last.block, 1);
      expect(repository.saves.last.word, 2);
      expect(repository.saves.last.completed, 1);
    });

    test('falha na saída é tentada de novo uma vez', () async {
      final repository = FakeTextRepository()..saveFailuresRemaining = 1;
      final saver = ReadingPositionSaver(
        repository: repository,
        textId: 'texto',
      );

      saver.schedule(block: 0, word: 1, completed: 0);
      await saver.flush();

      expect(saver.lastFailed, isFalse);
      expect(repository.saves, isNotEmpty);
    });

    test('falha repetida continua marcada', () async {
      final repository = FakeTextRepository()..saveFailuresRemaining = 2;
      final saver = ReadingPositionSaver(
        repository: repository,
        textId: 'texto',
      );

      saver.schedule(block: 0, word: 1, completed: 0);
      await saver.flush();

      expect(saver.lastFailed, isTrue);
      expect(repository.saves, isEmpty);
    });
  });
}
