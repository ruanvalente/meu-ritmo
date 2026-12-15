/// Estado de uma apresentação da Compreensão. `skipped` é estado
/// próprio fora da contagem por resposta (UX-08: pular sem alterar
/// contagem); `unanswered` só nasce de apresentação aberta e
/// deixada sem resposta nem pulo.
enum ComprehensionAnswer {
  understood,
  partlyUnderstood,
  notUnderstood,
  skipped,
  unanswered,
}

/// Registro local de uma apresentação: sessão, texto, trecho,
/// estado e instantes. Sem conteúdo do texto, resumo, pergunta,
/// tempo de decisão nem dado pessoal (minimização).
class ComprehensionRecord {
  ComprehensionRecord({
    required this.sessionId,
    required this.textId,
    required this.blockOrder,
    required this.answer,
    required this.presentedAt,
    required this.updatedAt,
  }) {
    if (sessionId.isEmpty) {
      throw ArgumentError.value(sessionId, 'sessionId', 'não pode ser vazio');
    }
    if (textId.isEmpty) {
      throw ArgumentError.value(textId, 'textId', 'não pode ser vazio');
    }
    if (blockOrder < 0) {
      throw ArgumentError.value(
        blockOrder,
        'blockOrder',
        'não pode ser negativo',
      );
    }
    if (updatedAt.isBefore(presentedAt)) {
      throw ArgumentError.value(
        updatedAt,
        'updatedAt',
        'não pode ser anterior à apresentação',
      );
    }
  }

  final String sessionId;
  final String textId;
  final int blockOrder;
  final ComprehensionAnswer answer;
  final DateTime presentedAt;
  final DateTime updatedAt;

  ComprehensionRecord resolved(ComprehensionAnswer next, DateTime at) {
    return ComprehensionRecord(
      sessionId: sessionId,
      textId: textId,
      blockOrder: blockOrder,
      answer: next,
      presentedAt: presentedAt,
      updatedAt: at.isBefore(presentedAt) ? presentedAt : at,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ComprehensionRecord &&
        other.sessionId == sessionId &&
        other.textId == textId &&
        other.blockOrder == blockOrder &&
        other.answer == answer &&
        other.presentedAt == presentedAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    sessionId,
    textId,
    blockOrder,
    answer,
    presentedAt,
    updatedAt,
  );
}

typedef ComprehensionAnswerCounts = ({
  int understood,
  int partlyUnderstood,
  int notUnderstood,
  int unanswered,
});

/// Contagem por resposta para a MR-09: as quatro categorias
/// exibíveis; `skipped` fica fora e trecho nunca apresentado não
/// tem registro para contar.
ComprehensionAnswerCounts countComprehensionAnswers(
  Iterable<ComprehensionRecord> records,
) {
  var understood = 0;
  var partlyUnderstood = 0;
  var notUnderstood = 0;
  var unanswered = 0;
  for (final record in records) {
    switch (record.answer) {
      case ComprehensionAnswer.understood:
        understood++;
      case ComprehensionAnswer.partlyUnderstood:
        partlyUnderstood++;
      case ComprehensionAnswer.notUnderstood:
        notUnderstood++;
      case ComprehensionAnswer.unanswered:
        unanswered++;
      case ComprehensionAnswer.skipped:
        break;
    }
  }
  return (
    understood: understood,
    partlyUnderstood: partlyUnderstood,
    notUnderstood: notUnderstood,
    unanswered: unanswered,
  );
}
