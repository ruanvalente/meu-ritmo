# ADR-0010: Registro de respostas de compreensão e esquema v4 do banco local

## Status

Accepted — decisão técnica de MR-08. Ruan aprovou a migração v3→v4 no gate G-MR08-01 (2026-12-15), como recomendado: tabela `respostas_compreensao`, um registro por apresentação, "Pulada" fora da contagem da MR-09 e cascata ao apagar texto ou sessão. No mesmo dia, o gate G-MR08-02 aprovou o "Sair" visível no topo da Compreensão, com o mesmo destino do voltar do sistema.

## Date

2026-12-15

## Context

A Compreensão leve (F-06) apresenta, ao fim de cada trecho concluído, um resumo por extração e a pergunta fixa "O que você achou deste trecho?", sempre pulável (C-01), sem nota nem "Certo/Errado" (UX-09). A MR-09 (Progresso/Relatório) vai mostrar a contagem por resposta (Entendi / Mais ou menos / Não entendi / Sem resposta); sem registro desde já, as respostas das leituras até lá se perderiam e a issue #7 fecharia pela metade. O banco local sqflite estava na versão 3 (`textos`, `blocos`, `sessoes`, ADR-0007/ADR-0009) e não havia onde guardar a resposta. A contagem precisa ser honesta: pular não pode virar "sem resposta" (UX-08), trecho nunca apresentado não pode contar, e o vai-e-volta entre trechos não pode duplicar registro.

## Decision

- **Esquema v4 com tabela `respostas_compreensao`** no mesmo banco e na mesma abertura da `SqfliteTextRepository` (quinto contrato, `ComprehensionRepository` em `features/comprehension/domain`). Colunas: `sessao_id` e `texto_id` (FK `ON DELETE CASCADE` — apagar um texto apaga as respostas dele; apagar uma sessão apaga as dela), `ordem_bloco`, `estado` (`entendi`/`mais_ou_menos`/`nao_entendi`/`pulada`/`sem_resposta`, com `CHECK`), `apresentada_em` e `atualizada_em` (epoch ms UTC, só agrupam por período na MR-09). `PRIMARY KEY (sessao_id, ordem_bloco)`: uma apresentação é (sessão, trecho) — releitura em sessão nova é linha nova, sem id aleatório para duplicar. Índices em `apresentada_em` e `texto_id`. Sem coluna de conteúdo, resumo, pergunta, tempo de decisão nem dado pessoal (minimização).
- **O registro nasce `sem_resposta` ao abrir a pergunta** e muda uma única vez para resposta ou pulo. Sair ou o app ser encerrado com a pergunta aberta já deixa o estado certo, sem depender de salvamento de saída. "Pulada" é estado próprio fora da contagem exibível; "sem resposta" só existe para apresentação aberta e deixada sem resposta nem pulo.
- **Migração v3→v4 aditiva, sem backfill, transacional.** Uma função `_createComprehensionAnswersTable` com `CREATE TABLE/INDEX IF NOT EXISTS` serve instalação nova (`onCreate`) e migração (`onUpgrade`, depois dos passos v1→v2 e v2→v3 — v1 e v2 migram até a v4 pelo mesmo caminho). Nenhuma resposta passada é inventada. A migração roda na transação exclusiva do sqflite: ou migra inteiro, ou nada muda e a próxima abertura tenta de novo. Tabela pré-existente incompatível não trava a migração nem a biblioteca: os índices são pulados sem as colunas esperadas e só a escrita da resposta falha depois, sem bloquear a leitura.
- **Escrita monotônica, transacional e compatível com SQLite antigo.** Numa transação só: `INSERT OR IGNORE` da sessão a partir do snapshot capturado (garante a FK sem sobrescrever desfecho mais novo), `UPDATE ... WHERE estado = 'sem_resposta'` só para estado resolvido (primeiro estado escolhido vence; `sem_resposta` atrasado nunca sobrescreve resposta) e `INSERT OR IGNORE` da resposta se ainda não existe. Nenhum `ON CONFLICT ... DO UPDATE` (exige SQLite 3.24+, ausente no Android API 24 — lição do P1 da MR-07). Quem escreve é um salvador coalescido com chave (sessão, trecho); apresentar e responder não esperam o disco, falha fica guardada e é retentada nos flushes vigentes e no próximo salvamento, nunca vira mensagem, spinner ou botão desabilitado — responder nunca falha para a pessoa.
- **Compreensão dentro da rota da Sessão.** A tela é troca de corpo quando o modo é `SessionMode.comprehension` (sétimo modo da mesma máquina de estados), sem rota nova: a pilha continua `[Home, Sessão]`, o timer congela durante a pergunta, a posição já avançou quando ela abre e voltar do sistema (ou o "Sair" visível do G-MR08-02) sai para a Home com o registro `sem_resposta`. Uma apresentação por trecho por sessão; trecho só de pontuação nunca apresenta; último trecho apresenta antes do estado "Leitura terminada", sem Pausa automática.
- **Rollback seguro.** Sem `onDowngrade`: um build v3 sobre um banco v4 ignora a tabela extra e rebaixa `user_version`; na re-atualização, o `IF NOT EXISTS` reaproveita tabela e respostas. Nenhum caminho apaga registro da pessoa.

## Alternatives Considered

### Coluna de resposta na tabela `blocos`

- Prós: uma coluna só, consulta simples por trecho.
- Contras: guarda só a última resposta por trecho, perde sessão, período e histórico — e também exigiria migração.
- Rejeitado.

### Respostas em `shared_preferences`

- Prós: sem migração de esquema.
- Contras: preferência não é banco de histórico — sem FK, sem cascata ao apagar texto, sem consulta por período nem escrita atômica.
- Rejeitado.

### Só contadores agregados

- Prós: quatro números, esquema mínimo.
- Contras: perde período, texto e auditabilidade; um erro de contagem vira permanente e a contagem da MR-09 não combina com o "minutos lidos nesta semana" da mesma tela.
- Rejeitado.

### Adiar o registro para a MR-09

- Prós: MR-08 menor, sem migração agora.
- Contras: perde as respostas de todas as leituras até lá e fecha a issue #7 pela metade.
- Rejeitado no gate G-MR08-01.

## Consequences

- A MR-09 consome `loadAnswers()` (todas as respostas, da mais antiga para a mais nova), filtra por período pelo instante e conta com a função pura `countComprehensionAnswers` (quatro categorias exibíveis, `pulada` fora); "Apagar meus dados" (MR-09) apaga também as respostas, e apagar um texto apaga as respostas dele pela cascata.
- O banco continua fora do backup do sistema (ADR-0007); a tabela nova não cria superfície de rede, conta ou analytics. Nada sai do aparelho.
- Testes de migração rodam sobre banco v3, v2 e v1 reais (ffi), incluindo escrita monotônica, FK, cascata, reabertura, downgrade simulado e falha sem apagar a biblioteca.
- Sem dependência nova: `sqflite` já aprovado e em uso; resumo, segmentação, tela e ViewModel são SDK.
