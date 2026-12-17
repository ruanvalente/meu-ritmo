import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/reader/domain/speech_progress_tracker.dart';
import 'package:meu_ritmo/src/features/reader/domain/word_tokens.dart';

void main() {
  const content = 'Uma frase curta aqui.';
  final tokens = tokenizeWords(content);

  group('SpeechProgressTracker', () {
    test('fronteira válida habilita o destaque e devolve a palavra', () {
      final tracker = SpeechProgressTracker()..resetForBlock();
      final token = tokens[1];
      final index = tracker.onBoundary(
        start: token.start,
        end: token.end,
        blockLength: content.length,
        tokens: tokens,
      );
      expect(index, 1);
      expect(tracker.wordHighlightUsable, isTrue);
    });

    test('depois de uma fronteira válida, duas inválidas degradam', () {
      final tracker = SpeechProgressTracker()..resetForBlock();
      final token = tokens[1];
      tracker.onBoundary(
        start: token.start,
        end: token.end,
        blockLength: content.length,
        tokens: tokens,
      );
      expect(tracker.wordHighlightUsable, isTrue);
      for (var i = 0; i < 2; i++) {
        tracker.onBoundary(
          start: 0,
          end: 1,
          blockLength: content.length,
          tokens: tokens,
        );
      }
      expect(tracker.wordHighlightUsable, isFalse);
    });

    test('sem fronteira, concluir o trecho avança por parágrafo', () {
      final tracker = SpeechProgressTracker()..resetForBlock();
      tracker.onCompleted();
      expect(tracker.wordHighlightUsable, isFalse);
      final token = tokens.first;
      expect(
        tracker.onBoundary(
          start: token.start,
          end: token.end,
          blockLength: content.length,
          tokens: tokens,
        ),
        isNull,
      );
    });

    test('pede salvamento a cada 10 palavras', () {
      final tracker = SpeechProgressTracker();
      var saves = 0;
      for (var i = 1; i <= 20; i++) {
        if (tracker.noteTokenAdvanced()) saves++;
      }
      expect(saves, 2);
    });

    test('novo trecho zera a contagem de salvamento', () {
      final tracker = SpeechProgressTracker();
      for (var i = 1; i <= 9; i++) {
        tracker.noteTokenAdvanced();
      }
      tracker.resetForBlock();
      expect(tracker.noteTokenAdvanced(), isFalse);
    });
  });
}
