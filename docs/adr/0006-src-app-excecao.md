# ADR-0006: `src/app/` como exceção documentada à estrutura feature-first

## Status

Accepted

## Date

2026-12-10

## Context

`AGENTS.md` §3 define a estrutura `lib/` feature-first (core + 8 features) e não
lista `src/app/`. O scaffold já trazia `lib/src/app/` (`app.dart`,
`onboarding_screen.dart`, `theme/app_theme.dart`) e o `REPO-PLAN.md` (D-R-07)
já o previa como exceção — bootstrap, tema, rotas e wiring — sem regra de
domínio. A PO (MR-01, §4) deixou a decisão ao Arquiteto: permanecer como
exceção documentada, ser absorvido por `src/features/` + `src/core/design/`,
ou ser removido. Sem decisão registada, o AC-02 (estrutura exata de §3)
reprova a MR-01.

## Decision

`lib/src/app/` **permanece** como exceção documentada à estrutura de
`AGENTS.md` §3 (D-R-07, confirmada no PLAN de MR-01).

**Pode viver em `src/app/`:** `app.dart` (MaterialApp, tema, rotas, wiring dos
ViewModels com os repositórios); `theme/app_theme.dart` (ThemeData a partir dos
tokens — sem valor literal, só referência a `core/design/`); `onboarding_screen.dart`
+ `onboarding_view_model.dart` (tela de primeira abertura e seu ViewModel — a
tela não é feature, é porta de entrada do app); futuros arquivos de roteamento
central, se surgirem.

**Não pode viver em `src/app/`:** regra de domínio, acesso a armazenamento ou
TTS direto, contrato de dados, lógica de feature. Se um arquivo de `src/app/`
começar a conhecer regra de negócio, ele pertence a uma feature e a revisão o
move.

## Alternatives Considered

### Absorção por `src/features/` + `src/core/design/`

- Prós: nenhuma pasta fora de §3.
- Contras: não há lar em §3 para o que vive em `src/app/` — o tema não é token
  (é wiring do ThemeData a partir dos tokens; pô-lo em `core/design/`
  misturaria valores com wiring e quebraria o AC-03); o `app.dart` em
  `main.dart` incharia o bootstrap; o Onboarding não é uma das 8 features —
  criar `features/onboarding/` inventaria uma feature fora de §3, que é
  exatamente o problema que se quer evitar.
- Rejeitado.

### Remoção de `src/app/`

- Prós: estrutura 100% conforme §3, sem exceções.
- Contras: obrigaria a espalhar bootstrap por `core/` ou por features — o que
  o `REPO-PLAN.md` D-R-07 já rejeitou — e descartaria código do scaffold já
  aprovado (app + tema + Onboarding) sem benefício.
- Rejeitado.

## Consequences

- `AGENTS.md` §3 ganha o adendo da exceção; o AC-02 é satisfeito porque a
  pasta fora de §3 existe com decisão registada do Arquiteto.
- O Ninho tem `lib/app/` com o mesmo papel — `src/app/` é o ponto onde os
  dois projetos se encontram, não uma segunda divergência (a divergência
  feature-first vs. por camadas já está registada no ADR-0005).
- Revisões verificam: nada de domínio em `src/app/`; o tema só referencia
  tokens, sem valor literal.
