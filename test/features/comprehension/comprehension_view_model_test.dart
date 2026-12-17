import 'package:flutter_test/flutter_test.dart';

import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_presentation.dart';
import 'package:meu_ritmo/src/features/comprehension/domain/comprehension_record.dart';
import 'package:meu_ritmo/src/features/comprehension/viewmodels/comprehension_view_model.dart';

void main() {
  group('ComprehensionViewModel (MR-08)', () {
    const presentation = ComprehensionPresentation(
      summary: null,
      question: comprehensionQuestion,
      blockOrder: 0,
    );

    test('primeiro toque vence: responder, pular e sair idempotentes', () {
      final resolved = <ComprehensionAnswer>[];
      var exits = 0;
      final viewModel = ComprehensionViewModel(
        presentation: presentation,
        onResolve: resolved.add,
        onExit: () => exits++,
      );
      viewModel.answer(ComprehensionAnswer.notUnderstood);
      viewModel.skip();
      viewModel.answer(ComprehensionAnswer.understood);
      viewModel.exit();
      expect(resolved, [ComprehensionAnswer.notUnderstood]);
      expect(exits, 0);
      viewModel.dispose();
    });

    test('pular resolve como pulada; sair não resolve', () {
      final resolved = <ComprehensionAnswer>[];
      var exits = 0;
      final skipping = ComprehensionViewModel(
        presentation: presentation,
        onResolve: resolved.add,
        onExit: () => exits++,
      );
      skipping.skip();
      expect(resolved, [ComprehensionAnswer.skipped]);
      skipping.dispose();

      final leaving = ComprehensionViewModel(
        presentation: presentation,
        onResolve: resolved.add,
        onExit: () => exits++,
      );
      leaving.exit();
      leaving.answer(ComprehensionAnswer.understood);
      expect(exits, 1);
      expect(resolved, hasLength(1));
      leaving.dispose();
    });

    test('sem resposta não é resposta tocável; cabeçalho exposto', () {
      final resolved = <ComprehensionAnswer>[];
      final viewModel = ComprehensionViewModel(
        presentation: presentation,
        onResolve: resolved.add,
        onExit: () {},
      );
      viewModel.answer(ComprehensionAnswer.unanswered);
      expect(resolved, isEmpty);
      expect(
        viewModel.semanticHeader,
        'Compreensão. Você acabou de ler. O que você achou deste trecho?',
      );
      viewModel.dispose();
    });
  });
}
