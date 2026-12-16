import 'package:flutter/foundation.dart';

import '../domain/comprehension_phrase.dart';
import '../domain/comprehension_presentation.dart';
import '../domain/comprehension_record.dart';

/// ViewModel de uma apresentação da Compreensão: expõe o que a
/// tela mostra e torna responder, pular e sair idempotentes —
/// vale o primeiro toque. Quem orquestra timer, voz e registro é
/// o `SessionViewModel`, pelos callbacks.
class ComprehensionViewModel extends ChangeNotifier {
  ComprehensionViewModel({
    required this.presentation,
    required this._onResolve,
    required this._onExit,
  });

  final ComprehensionPresentation presentation;
  final ValueChanged<ComprehensionAnswer> _onResolve;
  final VoidCallback _onExit;
  bool _resolved = false;

  String get semanticHeader => comprehensionSemanticHeader(presentation);

  void answer(ComprehensionAnswer answer) {
    if (_resolved || answer == ComprehensionAnswer.unanswered) return;
    _resolved = true;
    _onResolve(answer);
  }

  void skip() => answer(ComprehensionAnswer.skipped);

  void exit() {
    if (_resolved) return;
    _resolved = true;
    _onExit();
  }
}
