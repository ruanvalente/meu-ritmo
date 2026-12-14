import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/reader/viewmodels/coalescing_saver.dart';

import '../../fakes/fake_text_repository.dart';

void main() {
  group('CoalescingSaver', () {
    CoalescingSaver<({int block, int word, int completed})> positionSaver(
      FakeTextRepository repository,
    ) {
      return CoalescingSaver(
        save: (snapshot) => repository.saveReadingPosition(
          textId: 'texto',
          blockPosition: snapshot.block,
          wordPosition: snapshot.word,
          completedBlocks: snapshot.completed,
        ),
      );
    }

    test('grava sempre a posição mais recente', () async {
      final repository = FakeTextRepository();
      final saver = positionSaver(repository);

      saver.schedule((block: 0, word: 0, completed: 0));
      saver.schedule((block: 1, word: 2, completed: 1));
      await saver.flush();

      expect(repository.saves.last.block, 1);
      expect(repository.saves.last.word, 2);
      expect(repository.saves.last.completed, 1);
    });

    test('falha na saída é tentada de novo uma vez', () async {
      final repository = FakeTextRepository()..saveFailuresRemaining = 1;
      final saver = positionSaver(repository);

      saver.schedule((block: 0, word: 1, completed: 0));
      await saver.flush();

      expect(saver.lastFailed, isFalse);
      expect(repository.saves, isNotEmpty);
    });

    test('falha repetida continua marcada', () async {
      final repository = FakeTextRepository()..saveFailuresRemaining = 2;
      final saver = positionSaver(repository);

      saver.schedule((block: 0, word: 1, completed: 0));
      await saver.flush();

      expect(saver.lastFailed, isTrue);
      expect(repository.saves, isEmpty);
    });

    test('genérico: um snapshot por vez, sempre o mais recente', () async {
      final saved = <int>[];
      var failures = 1;
      final saver = CoalescingSaver<int>(
        save: (snapshot) async {
          if (failures > 0) {
            failures--;
            throw Exception('falha simulada');
          }
          saved.add(snapshot);
        },
      );

      saver.schedule(1);
      saver.schedule(2);
      await saver.flush();

      expect(saver.lastFailed, isFalse);
      expect(saved, [2]);
    });

    test('Error na gravação não trava o salvador nem o flush '
        '(F-MR07-QA3)', () async {
      final saved = <int>[];
      var failures = 1;
      final saver = CoalescingSaver<int>(
        save: (snapshot) async {
          if (failures > 0) {
            failures--;
            throw StateError('falha simulada');
          }
          saved.add(snapshot);
        },
      );

      saver.schedule(1);
      await Future<void>.delayed(Duration.zero);
      expect(saver.lastFailed, isTrue);
      saver.schedule(2);
      await saver.flush();

      expect(saver.lastFailed, isFalse);
      expect(saved, [2]);
    });

    test('chaves distintas não coalescem; mesma chave, só a mais '
        'recente, na ordem pendente', () async {
      final saved = <String>[];
      final gate = Completer<void>();
      var first = true;
      final saver = CoalescingSaver<({String id, int value})>(
        save: (snapshot) async {
          if (first) {
            first = false;
            await gate.future;
          }
          saved.add('${snapshot.id}:${snapshot.value}');
        },
        keyOf: (snapshot) => snapshot.id,
      );

      saver.schedule((id: 'a', value: 0));
      saver.schedule((id: 'a', value: 1));
      saver.schedule((id: 'b', value: 0));
      saver.schedule((id: 'a', value: 2));
      gate.complete();
      await saver.flush();

      expect(saved, ['a:0', 'a:2', 'b:0']);
    });

    test('falha de uma chave é tentada de novo no flush mesmo após '
        'outra chave gravar', () async {
      final saved = <String>[];
      var failures = 1;
      final saver = CoalescingSaver<({String id, int value})>(
        save: (snapshot) async {
          if (snapshot.id == 'a' && failures > 0) {
            failures--;
            throw Exception('falha simulada');
          }
          saved.add('${snapshot.id}:${snapshot.value}');
        },
        keyOf: (snapshot) => snapshot.id,
      );

      saver.schedule((id: 'a', value: 1));
      await Future<void>.delayed(Duration.zero);
      expect(saver.lastFailed, isTrue);
      saver.schedule((id: 'b', value: 0));
      await saver.flush();

      expect(saver.lastFailed, isFalse);
      expect(saved, ['b:0', 'a:1']);
    });
  });
}
