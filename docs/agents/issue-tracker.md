# Issue tracker

Repositório: `ruanvalente/meu-ritmo`. As issues do MVP (MR-01..MR-13) estão planejadas na área de trabalho da factory (`factory/REPO-ISSUES-PLAN.md`, fora do repositório) e só são criadas no GitHub depois do gate humano.

> **Ressalva de ambiente:** o `gh` CLI não está autenticado neste ambiente (`gh auth status`: "You are not logged into any GitHub hosts"). Até haver `gh` autenticado, as operações passam pelo conector GitHub, com as mesmas convenções abaixo.

## Convenções

- Use o `gh` CLI para todas as operações no GitHub Issues (quando autenticado).
- **Criar issue**: `gh issue create --title "..." --body "..."` (use heredoc para corpos com múltiplas linhas). Títulos e corpos de issues e PRs seguem a convenção definida em `docs/ai/workflow.md`, incluindo o prefixo de tipo (`BUG`, `FEAT`, `REFACTOR`, `CI`, `DOC`, `TEST`). Títulos e corpos em pt-BR.
- **Ler issue**: `gh issue view <numero> --json number,title,body,labels,comments`.
- **Listar issues**: `gh issue list --state open --json number,title,labels --jq '.[] | {number, title, labels: [.labels[].name]}'`, com filtros `--label` e `--state` conforme necessário.
- **Sub-issue**: `gh issue create --parent <pai> ...` ou `gh issue edit <pai> --add-sub-issue <filha>` (`gh` 2.94+). Sem sub-issues, coloque `Part of #<pai>` no topo da issue filha.
- **Dependências**: `gh issue create --blocked-by <n>,<n> ...` ou `gh issue edit <filha> --add-blocked-by <bloqueador>` (`gh` 2.94+). Sem dependências nativas, registre `Blocked by: #<n>` no topo da issue filha.
- **Comentar**: `gh issue comment <numero> --body "..."`.
- **Labels**: `gh issue edit <numero> --add-label "..."` / `--remove-label "..."`. Criar label ausente só após aprovação explícita e quando nenhuma existente representar o trabalho.
- **Fechar**: publique a explicação com `gh issue comment` e depois `gh issue close <numero>`.

## Mapeamento MR-XX → número real

Os IDs MR-01..MR-13 do plano são temporários — os números reais de issue não existem ainda e não foram inventados. Quando as issues forem criadas no GitHub, cada MR-XX vira o número real; o mapeamento é registrado na issue correspondente no momento da criação:

| MR | Título (resumo) | Número real |
| --- | --- | --- |
| MR-01 | FEAT: Setup do projeto Flutter | — |
| MR-02 | CI: Pipeline de CI do app | — |
| MR-03 | FEAT: Biblioteca (F-01) | — |
| MR-04 | FEAT: Importação (F-02) | — |
| MR-05 | FEAT: Leitor adaptativo (F-03) | — |
| MR-06 | FEAT: Modo foco (F-04) | — |
| MR-07 | FEAT: Sessão de foco (F-05) | — |
| MR-08 | FEAT: Compreensão leve (F-06) | — |
| MR-09 | FEAT: Progresso sem culpa (F-07) | — |
| MR-10 | FEAT: Apoie o projeto (F-08) | — |
| MR-11 | FEAT: Offline-first (F-09) | — |
| MR-12 | FEAT: Landing page estática | — |
| MR-13 | DOC: Verificar licenças das fontes (T-05) | — |

## Labels

Prioridade (`P1` ou `P2`) + tipo (`feature`, `ci`, `documentation`, `audit`), no esquema Ninho/ver-o-preço. As labels ainda não existem no repositório — são criadas no momento da criação das issues, só após aprovação explícita e quando nenhuma existente representar o trabalho.

## Assignee

`ruanvalente` em todas as issues.

## Regras

- Crie issues **apenas no repositório do usuário**. Antes da primeira criação, confirme o destino com `gh repo view --json nameWithOwner` — deve ser `ruanvalente/meu-ritmo`; nunca abra issues em repos de terceiros usados apenas como origem de ferramentas ou skills.
- Não crie label, branch, commit ou PR por iniciativa própria — `docs/ai/security.md` exige confirmação explícita.
- Bug fix segue o gate 3 de `docs/ai/workflow.md`: registrar o bug antes de qualquer código.
- Nenhuma issue cria conta, domínio, publicação ou pagamento. Publicação nas lojas, contas de desenvolvedor, domínio próprio, chave Pix e links de apoio são decisões do gate humano e não entram em nenhuma issue.
