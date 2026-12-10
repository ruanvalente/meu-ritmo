# ADR-0002: Offline-first, persistência local atrás de repositórios

## Status

Accepted

## Date

2026-12-10

## Context

O core do Meu Ritmo funciona sem internet após a importação (D-02, RNF-01); sem login obrigatório (D-06). Dados de leitura — textos importados, posição de leitura, minutos e respostas de compreensão — ficam no aparelho, sem envio a servidor no MVP (`AGENTS.md` §6). A transição futura local → remoto não deve reescrever a apresentação.

## Decision

O MVP persiste localmente, atrás de repositórios: contratos em `domain/`/`data/` dentro de cada feature; a implementação da fonte local fica em `data/`; os ViewModels dependem somente dos contratos, nunca da implementação; as Views não acessam persistência (ADR-0005).

A biblioteca concreta de persistência (banco local + preferências) é escolhida em MR-01 entre as candidatas de `AGENTS.md` §4, pelos critérios da tabela — e cada dependência nova precisa de confirmação explícita do Ruan. **Nenhuma dependência é adicionada sem aprovação explícita.**

## Alternatives Considered

### Cloud-first / Firebase como base do MVP

- Prós: sincronização imediata entre dispositivos.
- Contras: dependência de rede, custo, exposição desnecessária de dados de leitura e conflito com offline-first e com D-05 (Firebase só depois do MVP).
- Rejeitado.

### Sem persistência (estado apenas em memória)

- Prós: menos código.
- Contras: biblioteca, posição de leitura e progresso não sobrevivem ao reinício; quebra critérios de aceite (`PRODUCT.md` §14).
- Rejeitado.

## Consequences

- Repositórios são testáveis com fakes; regras puras (ex.: D-11) ficam em `domain/` e não dependem de Flutter.
- Trocar a fonte local por remota no futuro não altera `presentation/` nem o contrato dos ViewModels — a mudança é interna a `data/` (e, na fase futura, ao adaptador de sincronização em `features/sync/`).
- Dados locais seguem LGPD: minimização, sem nome/idade/diagnóstico/e-mail, "Apagar meus dados" em 2 passos.
- Nenhuma credencial ou chave de serviço é necessária no MVP.
- A transição futura para o Firestore passa por ADR próprio (ver `docs/ai/firebase.md`).
