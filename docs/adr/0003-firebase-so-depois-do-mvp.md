# ADR-0003: Firebase só depois do MVP

## Status

Accepted

## Date

2026-12-10

## Context

O Ruan decidiu "usar Firebase para armazenamento de dados"; não decidiu trazer o Firebase para dentro do MVP, nem mudar offline-first, login ou escopo (C-06, decidida no gate de 2026-12-10 conforme a recomendação do Arquiteto). O MVP é offline-first, sem login obrigatório, sem envio de dados a servidor (D-02, D-05, D-06, D-09).

## Decision

**Firebase só depois do MVP**, só plano gratuito Spark, só conta opcional/backup/sincronização (Firestore; Firebase Auth opcional; Cloud Storage só se aplicável). Nenhum SDK Firebase é inicializado no build do MVP — nem `firebase_core`, sem Firebase Analytics, sem Crashlytics (T-10, T-11).

O projeto Firebase do Meu Ritmo é próprio, a criar em demanda própria — nunca a conta ou o projeto do Ninho, nunca `project_ref` alheio.

## Alternatives Considered

### Firebase como base do MVP

- Prós: sincronização desde o início.
- Contras: muda offline-first, login e escopo do MVP; cria identidade em nuvem para criança sem consentimento explícito; custo de sincronização mal desenhada.
- Rejeitado: contradiz a decisão C-06 do gate.

### Outro fornecedor de backend no MVP

- Prós: nenhum identificado para o MVP.
- Contras: mesmo problema do Firebase como base, sem o alinhamento já existente com o Ninho.
- Rejeitado: o fornecedor futuro é o Firebase, depois do MVP.

## Consequences

- Nenhum `firebase_options.dart`, `google-services.json`, `GoogleService-Info.plist` ou `firebase.json` no repositório até a demanda futura (todos ignorados pelo `.gitignore`).
- As pastas `src/core/firebase/` e `src/features/sync/` são futuras e não existem no MVP.
- A persistência offline do Firestore não substitui o armazenamento local do MVP; na fase futura, a sincronização mapeia os contratos locais para o Firestore e o banco local continua fonte de verdade.
- Security Rules com negação por omissão, validação nas regras e "Apagar meus dados" com cópia em nuvem — ver `docs/ai/firebase.md`.
- O esquema de coleções (`users/{uid}/textos`, `users/{uid}/sessoes`, `users/{uid}/progresso`) é proposta para demanda futura, não congelado.
