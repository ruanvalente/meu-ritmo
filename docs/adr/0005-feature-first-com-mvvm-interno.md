# ADR-0005: Feature-first com MVVM interno

## Status

Accepted

## Date

2026-12-10

## Context

O Ninho adotou MVVM por camadas (ADR-0001 do Ninho, decisão explícita do owner em 2026-11-24, rejeitando feature-first): `lib/app/`, `lib/core/`, `lib/models/`, `lib/viewmodels/`, `lib/views/`.

O Meu Ritmo aprovou no gate da fase 1 (2026-12-10) a estrutura de `AGENTS.md` §3: **separação por funcionalidade (feature-first), com separação apresentação / domínio / dados dentro de cada funcionalidade**, na linha do MVVM já usado no Ninho. Sem este ADR, um revisor leria a estrutura como drift do Ninho — com ele, é decisão.

## Decision

Organizar `lib/` por **feature-first com MVVM interno**:

```text
lib/
├── main.dart
└── src/
    ├── app/                 # bootstrap, tema, rotas, wiring
    │   ├── app.dart
    │   └── theme/
    ├── core/                # primitivos compartilhados, sem regra de negócio
    │   ├── design/          # tokens de DESIGN.md — única fonte no código
    │   ├── storage/
    │   ├── tts/
    │   └── platform/
    └── features/<feature>/  # library, import, reader, focus,
                              # comprehension, progress, support, settings
        ├── presentation/    # screens + widgets; só renderizam estado
        ├── viewmodels/      # um ViewModel por tela/fluxo
        ├── domain/          # entidades, contratos, regras puras
        └── data/            # datasources + implementações de repositório
```

Fluxo de dados (o mesmo do Ninho, dentro da feature):

```text
View (evento do usuário)
  → ViewModel (ação, chama repositório)
  → Model (entidades, regras, persistência)
  → ViewModel (novo estado notificado)
  → View (rebuild)
```

Regras das camadas (as mesmas do Ninho, adaptadas ao agrupamento por feature):

- **presentation/** não chama repositório nem calcula regra de negócio.
- **viewmodels/** não importa widgets nem `BuildContext`; não conhece rotas.
- **domain/** nunca importa `presentation/` nem `viewmodels/`.
- **core/** só recebe código genuinamente compartilhado e sem regra de negócio.
- **Não criar diretórios vazios antecipadamente**: cada subpasta de feature só é criada quando o primeiro arquivo dela existir. Exceção: `core/design/` nasce no scaffold, com os tokens.

O mecanismo concreto de notificação de estado é escolhido na fase técnica (MR-01), pelos critérios de `AGENTS.md` §3. **Nenhuma dependência é adicionada sem aprovação explícita.**

## Alternatives Considered

### MVVM por camadas no topo (espelho do Ninho)

- Prós: idêntico ao Ninho; revisor familiar reconhece de imediato.
- Contras: contraria a estrutura aprovada em `AGENTS.md` §3 no gate da fase 1; as áreas do produto (Biblioteca, Leitor, Sessão, Compreensão...) espalham-se por 4 pastas no topo.
- Rejeitado: a decisão aprovada é feature-first com MVVM interno.

### Clean Architecture com casos de uso explícitos

- Prós: limites rígidos e ótima testabilidade.
- Contras: mais camadas e indireção do que o MVP precisa.
- Rejeitado por agora: o `domain/` MVVM já guarda entidades, repositórios e regras; casos de uso podem ser extraídos depois se uma regra ficar complexa.

## Consequences

- Toda mudança começa pela pergunta "qual feature, e é presentation, viewmodel, domain ou data?"; a camada define onde o código vive.
- Revisões verificam: nenhum repositório em `presentation/`, nenhum widget ou `BuildContext` em `viewmodels/`, nenhuma regra de UI em `domain/`.
- Testes: unitários para regras em `domain/` e para estado/ações em `viewmodels/`; widget tests para `presentation/`.
- A transição futura local → remoto acontece dentro de `data/` e do adaptador `features/sync/`, sem tocar `presentation/` e sem mudar o contrato dos ViewModels.
- `src/app/` não está em `AGENTS.md` §3 — foi acrescentado para bootstrap/rotas/tema (D-R-07), espelhando `lib/app/` do Ninho, sem regra de domínio.
