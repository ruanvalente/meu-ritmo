# ADR-0009: Registro de sessões e esquema v3 do banco local

## Status

Accepted — decisão técnica de MR-07. Ruan aprovou a migração v2→v3 no gate G-MR07-01 (2026-12-14), como recomendado: tabela `sessoes`, recuperação de sessão aberta como interrompida e cascata ao apagar um texto.

## Date

2026-12-14

## Context

A Sessão de foco (F-05, MR-07) precisa registrar cada sessão no aparelho — texto, início, duração escolhida, extensões, segundos lidos, trecho/palavra de parada e desfecho — para a MR-09 (Progresso/Relatório) somar minutos honestos. O banco local sqflite estava na versão 2 (`textos`, `blocos`, ADR-0007) e não havia onde guardar sessões. Adiar o registro para a MR-09 perderia os minutos de todas as sessões lidas até lá. Minutos não podem ser inflados: tempo de ausência, da caixa de fim do tempo e da Pausa não conta, e nada é arredondado para cima por sessão.

## Decision

- **Esquema v3 com tabela `sessoes`** no mesmo banco e na mesma abertura da `SqfliteTextRepository` (quarto contrato, `SessionRepository` em `features/focus/domain`). Colunas: `id`, `texto_id` (FK `ON DELETE CASCADE` — apagar um texto apaga as sessões e os minutos dele), `inicio_em` (epoch ms UTC, só agrupa por período), `duracao_escolhida_min` (`CHECK` 5/10/15), `extensoes`, `segundos_lidos`, `posicao_bloco`, `posicao_palavra` e `desfecho` (`tempo`/`texto`/`interrompida`, nulo = sessão aberta), com `CHECK` de não-negativos e índice em `inicio_em`. Sem coluna de fim, sem conteúdo do texto, sem dado pessoal e sem contagem de trechos da sessão (minimização).
- **Migração v2→v3 aditiva, sem backfill, transacional.** Uma função `_createSessionsTable` com `CREATE TABLE/INDEX IF NOT EXISTS` serve instalação nova (`onCreate`) e migração (`onUpgrade`, depois do passo v1→v2 — v1 migra até a v3 pelo mesmo caminho). Nenhuma sessão passada é inventada. A migração roda na transação exclusiva do sqflite: ou migra inteiro, ou nada muda e a próxima abertura tenta de novo.
- **Segundos, não minutos.** O acumulador vive dentro do `SessionTimer` (fonte única de tempo, relógio monotônico, teto por segmento igual ao orçamento concedido). O registro guarda segundos reais em primeiro plano; minutos são derivados da soma na MR-09 (piso do total). Sessão interrompida conta o tempo real, inclusive menos de 1 min. "Continuar mais 5 min" soma no mesmo registro e conta a extensão à parte; "Voltar a ler" e "Ler de novo" abrem registro novo.
- **Desfecho gravado no evento, checkpoint no funil existente.** A sessão nasce aberta no `start()` (checkpoint de 0 s), grava checkpoint a cada minuto e nos pontos de salvamento de posição já existentes (coalescido, upsert por `id` — checkpoint e fechamento são a mesma escrita idempotente), e o desfecho é definido no evento terminal (fim do tempo, fim do texto, saída), nunca sobrescrito depois.
- **Recuperação na abertura.** Na primeira abertura bem-sucedida de cada processo, sessões abertas são fechadas como `interrompida` com os segundos do último checkpoint (perda menor que 1 min, ausência nunca contada). Falha nessa atualização ou em qualquer escrita do registro não bloqueia leitura, Pausa nem saída; a próxima abertura/checkpoint tenta de novo.
- **Rollback seguro.** Sem `onDowngrade`: um build v2 sobre um banco v3 ignora a tabela extra e rebaixa `user_version`; na re-atualização, o `IF NOT EXISTS` reaproveita tabela e sessões. Nenhum caminho apaga registro da pessoa.

## Alternatives Considered

### Sessões em `shared_preferences`

- Prós: sem migração de esquema.
- Contras: preferência não é banco de histórico — sem FK, sem consulta por período, sem escrita atômica por registro; criaria uma segunda fonte de verdade para apagar depois.
- Rejeitado.

### Adiar o registro para a MR-09

- Prós: MR-07 menor, sem migração agora.
- Contras: perde os minutos de todas as sessões até a MR-09 e fecha a issue #6 pela metade; o contrato `Sessão` já estava aprovado desde a fase de documentos.
- Rejeitado no gate G-MR07-01.

### Guardar minutos arredondados por sessão

- Contras: dez sessões de 20 s virariam 10 minutos — número falso no relatório do acompanhante.
- Rejeitado: guarda-se segundos; o piso é só na soma exibida.

## Consequences

- A MR-09 consome `loadSessions()` (todas as sessões, da mais antiga para a mais nova) e agrega no domínio dela; "Apagar meus dados" (MR-09) apaga também as sessões.
- O banco continua fora do backup do sistema (ADR-0007); a tabela nova não cria superfície de rede, conta ou analytics. Nada sai do aparelho.
- Testes de migração rodam sobre banco v2 e v1 reais (ffi), incluindo reabertura, recuperação, cascata, downgrade simulado e falha sem apagar a biblioteca.
- Sem dependência nova: `sqflite` já aprovado e em uso.
