# ADR-0008: Leitor adaptativo com TTS do sistema atrás de adaptador

## Status

Accepted — decisão técnica de MR-05. Ruan aprovou os gates G-MR05-01..04
em 2026-12-12: antecipação mínima funcional de duração/modo foco/barra
de tempo, `flutter_tts: ^4.2.5` (MIT), fontes Regular/Bold com OFL 1.1 e
o token `primary-text-dark` igual a `bg-dark`.

## Date

2026-12-12

## Context

A MR-05 (issue #5) entrega Configurar Leitura e Sessão: voz do sistema
em pt-BR com destaque palavra a palavra quando o motor expõe a
fronteira, fonte Padrão/Para dislexia, tamanho e espaçamento com prévia,
trechos com marca d'água e retomada por trecho/palavra. O texto da
pessoa não pode sair do aparelho (D-03, D-09, `AGENTS.md` §6) e a
leitura precisa funcionar offline e sem voz disponível.

## Decision

- **Contrato `SpeechEngine` em `core/tts`** com eventos
  (fronteira de palavra, conclusão, falha) carregando token de geração;
  evento de geração velha é ignorado. A tela e os ViewModels nunca
  chamam o motor diretamente. A implementação é o adaptador
  `FlutterTtsSpeechEngine` sobre `flutter_tts` 4.2.5; trocar a
  implementação (ex.: canais nativos) não toca telas nem ViewModels.
- **Voz somente local pt-BR já instalada.** A seleção rejeita voz de
  outro idioma, voz que exige rede (`network_required`) e voz não
  instalada (`KEY_FEATURE_NOT_INSTALLED`). Sem essa voz, a voz é
  indisponível e a leitura visual é o caminho completo. O app não baixa
  voz, não declara permissão de internet nova e, no Android, só adiciona
  a `<queries>` de visibilidade do serviço de TTS. O motor é do sistema:
  nenhum app cliente do `TextToSpeech` controla um motor mal-comportado;
  a mitigação é não pedir rede nem selecionar voz de rede.
- **Pausar é parar e retomar da palavra** nas duas plataformas: pausa
  guarda o token atual, para o motor; ouvir de novo fala do início desse
  token com `baseOffset`. Não depende de pausa nativa nem do `pause()`
  do plugin. Uma utterance por vez; quem avança, conclui trecho, salva e
  decide fim do texto/tempo é o `SessionViewModel`.
- **Offsets em unidades UTF-16** (índices de `String` Dart = Android =
  `NSRange` iOS). Tokenizador próprio produz spans `[start, end)`; a
  fronteira do motor mapeia para token por busca binária. Fronteira
  inválida repetida degrada o trecho para avanço sem destaque; trecho
  inteiro sem fronteira marca o motor como sem fronteira na sessão.
  Nunca se simula karaokê por estimativa de tempo.
- **Semântica de posição:** `blockPosition` 0-based é o trecho atual;
  `wordPosition` 0-based é o token atual dentro do trecho;
  `completedBlocks` candidato é o número de trechos já saídos (índice do
  trecho atual ao entrar nele; total ao concluir o último). O
  repositório continua guardando `MAX(maior, MIN(candidato, total))` —
  a marca d'água nunca diminui, inclusive ao reler texto terminado.
  Sem migração de esquema: as colunas já existiam na v2.
- **Preferências de leitura** globais em `shared_preferences`, chave
  `reading_preferences_v1` com JSON versionado e leitura defensiva:
  valor fora das opções invalida o conjunto e conta como sem
  preferência salva. Salvas só no "Começar a ler".
- **Fontes** Atkinson Hyperlegible e OpenDyslexic, Regular (400) e Bold
  (700), sem modificação nem subset, em `assets/fonts/`, com aviso de
  copyright e texto da SIL OFL 1.1 em `assets/licenses/fonts/`.
- **Timer mínimo em `features/focus`** (antecipação G-MR05-01): conta só
  tempo em primeiro plano, muda por salto de minuto e expira uma vez.
  Pausa guiada e registro de minutos continuam sendo da MR-07; refino do
  modo foco, da MR-06.

## Alternatives Considered

### Canais nativos próprios (sem dependência)

- Prós: zero dependência nova; controle total de voz, foco de áudio e
  erros.
- Contras: escrever e manter um mini-plugin Android/iOS (inicialização e
  reconexão do motor, ciclo de vida, sessão de áudio), com testes
  nativos que a CI atual não roda. O comportamento observável é o mesmo
  e o limite do motor do sistema vale igual nas duas rotas.
- Rejeitado nesta MR; o contrato `SpeechEngine` mantém a troca localizada
  se o plugin reprovar em aparelho.

### TTS em nuvem ou neural on-device

- Rejeitados: enviam texto a terceiro ou fogem do D-03 (TTS do sistema,
  sem servidor de voz e sem modelo próprio no MVP).

## Consequences

- Sem voz local pt-BR ou sem fronteira de palavra, valem os fallbacks de
  leitura visual/por trecho — nenhum texto do app promete karaokê em
  qualquer aparelho.
- A voz não se prova em CI: a matriz manual Android/iOS (fronteira,
  velocidades, modo avião, interrupções, 200% de fonte, leitor de tela)
  é condição de aceite registrada no relatório de QA.
- Reverter a MR restaura a tela provisória sem perder posição nem marca
  d'água já gravadas; preferências novas são chave aditiva ignorada por
  versões anteriores.
