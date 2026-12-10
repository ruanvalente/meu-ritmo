# Configuração de IA do Projeto

Catálogo das ferramentas de IA versionadas neste repositório. Regras de uso: [`AGENTS.md`](../../AGENTS.md) · segurança: [`security.md`](security.md) · fluxo: [`workflow.md`](workflow.md) · skills Flutter: [`flutter-skills.md`](flutter-skills.md) · IA no produto: [`ai-in-product.md`](ai-in-product.md) · Firebase adiado: [`firebase.md`](firebase.md).

## MCP

| Servidor | Escopo | Modo | Uso |
| --- | --- | --- | --- |
| `context7` | global (harness) | documentação | dúvidas de bibliotecas/APIs Flutter, Dart e pacotes |
| `supabase` | **não configurado** | — | o Meu Ritmo não usa Supabase; o fornecedor futuro é o Firebase, só depois do MVP (ver [`firebase.md`](firebase.md)) |
| `firebase` | **não configurado** | — | adiado até a demanda futura do Firebase (D-05/C-06); nenhum projeto Firebase existe para este app |

Não há `opencode.json` com MCPs de projeto no Meu Ritmo. Nenhum `project_ref` de outro repositório pode ser reaproveitado. Configurar MCP é decisão que exige confirmação explícita.

## Skills aprovadas

Aprovadas no gate da fase 1 (2026-12-10) — ver [`flutter-skills.md`](flutter-skills.md). **Nada instalado ainda.** As skills externas aprovadas (Tier 3) estão marcadas "a instalar"; nenhuma skill é versionada em `.agents/skills/` neste scaffold. Quando uma skill for instalada para o repo, ela é versionada então, com aprovação.

| Skill | Gatilho |
| --- | --- |
| `flutter-testing` | testes Flutter: pirâmide unit > widget > integração, AAA, padrão Robot, mocks (ressalva: guardas de BLoC só valem se BLoC for escolhido no gate) |
| `flutter-performance` | performance de runtime: `const`, listas lazy, `compute`/Isolate, dispose, medição em profile mode |
| `ninho-flutter-ci` | reproduzir-falha-corrigir-verificar em CI Flutter; bloqueio de escrita em `.github/workflows/` (403) |
| `github-actions-builder` | construção de workflows (estrutura; passos reescritos para Flutter) |
| `test-driven-development` | ciclo red-green-refactor, pirâmide de testes |
| `code-review-and-quality` / `code-review` | revisão de PR |
| `dependabot` | configuração de Dependabot (ecossistema `pub`) |
| `accessibility-compliance` | checklist de auditoria WCAG 2.2 AA |
| `prototype_fidelity_qa` | QA de implementação contra o protótipo aprovado |
| `systematic-debugging`, `codebase-design`, `audit-dependency-versions` / `dependency-audit` | apoio |
| `github_workflow_file_delivery` | entrega de workflow via web UI por causa do 403 |
| `dart-flutter-patterns` (Tier 3, a instalar) | padrões Dart/Flutter — usar seletivamente (Dio/GoRouter não entram no MVP) |
| `platform-design-skills` — android + ios (Tier 3, a instalar) | Material Design 3 e HIG destilados das documentações oficiais — orientadas a código nativo, não fazem o mapeamento para widgets Flutter |

Detalhes, origem e critérios de seleção em [`flutter-skills.md`](flutter-skills.md).

## Testes

- Stack atual: **Flutter test** (`flutter test`) para testes unitários e de widget; `flutter analyze` para análise estática.
- Testes unitários: regras puras em `domain/` (ex.: divisão em blocos D-11) e estado/ações em `viewmodels/` (com repositórios falsos).
- Widget tests: `presentation/` — preferir testes de comportamento do usuário, não detalhes de implementação.
- Não adicionar framework de testes nem trocar o existente sem aprovação explícita.

## Comandos

| Comando | Uso |
| --- | --- |
| `flutter pub get` | instalar dependências |
| `flutter analyze` | análise estática (gate obrigatório) |
| `flutter test` | testes unitários e de widget |
| `flutter build apk` / `flutter build ios` | validação de build quando aplicável |
| `npx skills find <termo>` | descobrir skills (via skill `find-skills`) |

## Fontes de verdade

- Produto e escopo: `PRODUCT.md`
- Visual: `DESIGN.md` (fonte canônica dos tokens)
- Arquitetura: `docs/architecture/`
- Decisões: `docs/adr/`
- IA e fluxo: `docs/ai/`
