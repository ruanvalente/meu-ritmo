import 'dart:math';

/// Desfecho de uma sessão de foco (MR-07). Sessão aberta é
/// [SessionRecord.outcome] nulo — não há quarto desfecho.
enum SessionOutcome { time, text, interrupted }

/// Registro local de uma sessão: o contrato `Sessão` de AGENTS.md
/// §3. Sem conteúdo do texto e sem dado pessoal; a contagem de
/// trechos da sessão não entra (é informação da Pausa, não do
/// relatório — minimização).
class SessionRecord {
  SessionRecord({
    required this.id,
    required this.textId,
    required this.startedAt,
    required this.chosenDurationMinutes,
    required this.extensions,
    required this.readSeconds,
    required this.stopBlock,
    required this.stopWord,
    required this.outcome,
  }) {
    if (!const [5, 10, 15].contains(chosenDurationMinutes)) {
      throw ArgumentError.value(
        chosenDurationMinutes,
        'chosenDurationMinutes',
        'duração escolhida é 5, 10 ou 15 min',
      );
    }
    for (final (name, value) in [
      ('extensions', extensions),
      ('readSeconds', readSeconds),
      ('stopBlock', stopBlock),
      ('stopWord', stopWord),
    ]) {
      if (value < 0) {
        throw ArgumentError.value(value, name, 'não pode ser negativo');
      }
    }
  }

  final String id;
  final String textId;

  /// Instante de início (UTC). Só agrupa por período na MR-09; a
  /// duração lida nunca deriva do relógio de parede.
  final DateTime startedAt;
  final int chosenDurationMinutes;
  final int extensions;

  /// Segundos reais em primeiro plano, sem arredondar para cima:
  /// minutos são derivados da soma, na MR-09.
  final int readSeconds;
  final int stopBlock;
  final int stopWord;
  final SessionOutcome? outcome;

  @override
  bool operator ==(Object other) {
    return other is SessionRecord &&
        other.id == id &&
        other.textId == textId &&
        other.startedAt == startedAt &&
        other.chosenDurationMinutes == chosenDurationMinutes &&
        other.extensions == extensions &&
        other.readSeconds == readSeconds &&
        other.stopBlock == stopBlock &&
        other.stopWord == stopWord &&
        other.outcome == outcome;
  }

  @override
  int get hashCode => Object.hash(
    id,
    textId,
    startedAt,
    chosenDurationMinutes,
    extensions,
    readSeconds,
    stopBlock,
    stopWord,
    outcome,
  );
}

/// Id aleatório seguro, gerado uma vez por sessão: é a chave do
/// upsert que torna checkpoint e fechamento idempotentes.
String generateSessionId() {
  final random = Random.secure();
  final suffix = List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  return 'sessao-$suffix';
}
