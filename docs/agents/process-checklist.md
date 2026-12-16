# Checklist de processo (issue, branch, commit e PR)

Registro da issue #34.

Consolidação das regras já vigentes em [`workflow.md`](../ai/workflow.md), [`security.md`](../ai/security.md) e [`issue-tracker.md`](issue-tracker.md). Não cria regra nova: apenas reúne, num único lugar, a sequência e os artefatos exigidos para levar uma mudança do gate de proposta ao PR em draft. Em caso de divergência, valem os arquivos de origem — em especial a intenção explícita do usuário e a política de segurança.

## 1. Sequência dos gates

1. **Análise** — ler `AGENTS.md`, `PRODUCT.md`, `DESIGN.md` e a documentação afetada; verificar `git status --short` para não sobrescrever trabalho do usuário. Não criar branch nem tocar em arquivos de implementação.
2. **Proposta** — apresentar solução, arquivos afetados, riscos e critérios de aceite; aguardar autorização explícita.
3. **Bug primeiro** — se for correção de bug, registrar a issue antes de qualquer branch ou código, com título prefixado; a issue também passa pela revisão do usuário.
4. **Branch e implementação** — após a autorização, criar `fix/issue-<n>-<slug>` ou `feat/issue-<n>-<slug>` a partir do HEAD de `develop` **antes do primeiro push**. Criar a branch a partir de `main` já gerou diff errado em outro projeto.
5. **Revisão da implementação** — rodar os gates de validação e devolver o trabalho ao usuário. Regra geral: não commitar, fazer push nem abrir PR neste ponto; o gate 6 só acontece com autorização explícita.
6. **Commit, push e PR** — com autorização explícita: commit, push e PR aberto como **DRAFT** para `develop`, com comentário `@codex review`. Só marcar pronto com CI verde + Codex OK; o merge exige Codex OK **e** aprovação do Ruan ("Approved ✅"). Ao mesclar, fechar a issue correspondente e marcar os itens do checklist como concluídos.
7. **Push e deploy** — continuam exigindo confirmação explícita e separada (`security.md` §4).

## 2. Issue

- **Repositório:** confirmar com `gh repo view --json nameWithOwner`; deve ser `ruanvalente/meu-ritmo`. Nunca abrir issue em repositório de terceiros.
- **Título:** prefixo em maiúsculas seguido de `:` e resumo curto em pt-BR. Prefixos: `BUG` (regressão/comportamento incorreto), `FEAT` (nova funcionalidade), `REFACTOR` (mudança interna sem alterar comportamento), `CI` (pipeline/build/automação), `DOC` (documentação), `TEST` (testes).
- **Labels:** prioridade (`P1` ou `P2`) **e** tipo (`feature`, `ci`, `documentation`, `audit`, `fix`). O prefixo do título não substitui as labels. Criar label nova só com aprovação explícita e quando nenhuma existente representar o trabalho.
- **Assignee:** `ruanvalente` em todas as issues.
- **Corpo em pt-BR**, com seções usadas pelas issues da série de redesign: `## Contexto`, `## Escopo`, `## Fora de escopo`, `## Critérios de aceite` (checkboxes) e, quando aplicável, referências validadas e regras que valem para a issue.
- **Comandos:** `gh issue create --title "..." --body "..."` (heredoc para corpos longos), `gh issue view <n> ...`, `gh issue edit <n> --add-label "..."`, `gh issue comment <n> --body "..."`.
- **Sub-issues/dependências:** `gh issue create --parent <pai>` / `--blocked-by <n>` quando disponíveis; na falta, registrar `Part of #<pai>` / `Blocked by: #<n>` no topo da issue filha.

## 3. Branch

- Nome: `fix/issue-<n>-<slug>` para bugs; `feat/issue-<n>-<slug>` para funcionalidades. Para trabalho de documentação, `docs/issue-<n>-<slug>`.
- Origem obrigatória: HEAD de `develop` atualizado (`git fetch origin develop` antes de criar a branch).
- Se houver alterações não commitadas em `develop`, preservá-las: criar a branch em worktree separado a partir de `origin/develop`, sem checkout que misture o trabalho do usuário.

## 4. Commit e push

- O comando `git push` exige confirmação explícita do usuário (`security.md` §4). Nunca commitar automaticamente, nunca reescrever histórico sem pedido, nunca descartar alterações do usuário.
- Commits em pt-BR ou no padrão `tipo(escopo): resumo (#<issue>)`, conforme os exemplos já mesclados no repositório; referenciar a issue no corpo ou no título.
- Não incluir segredos, tokens ou conteúdo de arquivos de ambiente em mensagem de commit, diff ou log.

## 5. PR

- **Base:** `develop`. **Estado inicial:** DRAFT.
- **Título:** `tipo(escopo): resumo curto (#<issue>)`, em pt-BR quando descritivo.
- **Corpo:** `## Summary`, `## What changed` (ou seções equivalentes), gates de validação/revisão, pendências de gate e `## Status` deixando claro que o PR está em draft, aguardando CI, Codex e teste local do Ruan antes de ficar pronto. Fechar com `Refs #<n>` ou `Closes #<n>` (somente `Closes` quando for fechar na mesclagem, conforme o gate 6).
- **Review:** comentar `@codex review` no PR recém-aberto.
- **Labels:** mesmas do tipo/prioridade da issue quando fizerem sentido.
- Antes de marcar pronto: CI verde + Codex OK; antes de mesclar: também aprovação do Ruan sobre o head final. **Qualquer mudança depois da aprovação invalida a aprovação e o diff volta para revisão** (`AGENTS.md` §11) — é necessária nova revisão e nova aprovação do head final antes do merge.

## 6. Validação antes da entrega

Rodar os gates disponíveis e reportar resultados: `flutter analyze`, `flutter test`, `flutter build apk` quando aplicável; para a landing, `astro check` e `astro build`. Revisar `git status` e o diff, arquivos novos, segurança, performance, acessibilidade e escopo. Não desabilitar lint ou teste para "passar" e não declarar sucesso sem executar as verificações.
