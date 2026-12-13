/// Eventos da voz do sistema, já traduzidos pelo adaptador.
///
/// [generation] identifica a fala corrente: evento de geração velha
/// (fala cancelada que responde tarde) é ignorado por quem consome.
sealed class SpeechEvent {
  const SpeechEvent(this.generation);

  final int generation;
}

/// Fronteira de palavra: `[start, end)` em unidades UTF-16 relativos
/// ao texto inteiro do trecho (o adaptador já somou o deslocamento).
class SpeechWordBoundary extends SpeechEvent {
  const SpeechWordBoundary(super.generation, this.start, this.end);

  final int start;
  final int end;
}

class SpeechCompleted extends SpeechEvent {
  const SpeechCompleted(super.generation);
}

class SpeechFailed extends SpeechEvent {
  const SpeechFailed(super.generation);
}

/// Contrato da voz do sistema em pt-BR (D-03).
///
/// A tela nunca chama o motor diretamente: só este contrato, com a
/// implementação isolada em `core/tts`. Voz somente local já
/// instalada; nenhum texto sai do aparelho por este caminho.
abstract class SpeechEngine {
  Stream<SpeechEvent> get events;

  /// Há voz local pt-BR utilizável neste aparelho?
  Future<bool> probe();

  /// Fala [text] (um trecho ou o restante dele a partir de uma
  /// palavra). [baseOffset] é onde [text] começa dentro do trecho,
  /// para as fronteiras voltarem relativas ao trecho inteiro.
  /// Devolve `false` quando o motor recusa começar.
  Future<bool> speak({
    required String text,
    required int baseOffset,
    required double rate,
    required int generation,
  });

  Future<void> stop();
}
