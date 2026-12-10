# Skills Flutter — Seleção e Uso

Como as skills foram descobertas, quais foram aprovadas no gate da fase 1 e como usar o `find-skills` para ampliar o conjunto.

## 1. Descoberta e pesquisa

Em 2026-12-10 o Arquiteto pesquisou skills para o Meu Ritmo (pesquisa registrada na área de trabalho da factory, fora do repositório). Foram avaliadas 19 skills locais já disponíveis, 7 candidatas externas e as lacunas sem skill. Critérios de verificação aplicados antes de aprovar:

1. **Reputação da fonte** — preferência por fontes oficiais e bem mantidas.
2. **Contagem de instalações** — verificada no ranking antes de recomendar.
3. **Alinhamento com o produto** — só skills que ajudam a cumprir `PRODUCT.md`, `DESIGN.md` e o [ADR-0005](../adr/0005-feature-first-com-mvvm-interno.md): arquitetura feature-first com MVVM interno, estado desacoplado da UI, tokens próprios, navegação linear, responsividade, acessibilidade, testes e offline-first.
4. **Auditoria de segurança** — avaliações da fonte antes de instalar.

> Ressalva registrada na pesquisa: no Flutter não há componentes nativos SwiftUI/Compose — são widgets Material/Cupertino que emulam os padrões; nenhuma skill faz o mapeamento HIG/M3 → widget Flutter (lacuna L6).

## 2. Conjunto aprovado no gate da fase 1 (2026-12-10)

**Nada instalado ainda.** As skills abaixo estão aprovadas para uso; as externas (Tier 3) estão aprovadas para instalar — a instalação acontece na execução da implementação, com a lista exata já aprovada. Nenhuma skill é versionada em `.agents/skills/` neste scaffold.

### Tier 1 — Adotar já, no início da implementação (skills locais, sem instalação)

| Skill | Gatilho no Meu Ritmo |
| --- | --- |
| `flutter-testing` | padrões de teste Flutter (ressalva: assume BLoC + Patrol + GetIt + mocktail — as guardas de BLoC só valem se BLoC for escolhido no gate) |
| `flutter-performance` | performance de runtime: `const`, listas lazy, `compute`/Isolate, dispose, medição em profile mode |
| `ninho-flutter-ci` | reproduzir-falha-corrigir-verificar em CI Flutter; bloqueio 403 em `.github/workflows/` |
| `github-actions-builder` | construção de workflows (estrutura; passos reescritos para Flutter) |
| `test-driven-development` | ciclo red-green-refactor, pirâmide de testes |
| `code-review-and-quality` + `code-review` | revisão de PR |
| `dependabot` | configuração de Dependabot (ecossistema `pub` suportado) |
| `accessibility-compliance` | checklist de auditoria WCAG 2.2 AA |
| `prototype_fidelity_qa` | QA de implementação contra o protótipo aprovado |
| `systematic-debugging`, `codebase-design`, `audit-dependency-versions` / `dependency-audit` | apoio |
| `github_workflow_file_delivery` | entrega de workflow via web UI por causa do 403 |

### Tier 2 — Adotar quando houver o que auditar / lançar

| Skill | Quando |
| --- | --- |
| `ci-secure`, `ci-speedup`, `ci-score` | quando o primeiro workflow existir (e, no caso do `ci-speedup`, quando houver histórico de runs) |
| `mobile-release` | no lançamento |
| `flaky-test-diagnoser` | quando surgir o primeiro teste flaky |
| `ci-cd-and-automation` | só como referência de forma de pipeline (comandos JS não servem) |

### Tier 3 — Externas, aprovadas para instalar

| Skill | Fonte / instalação | O que cobre | Ressalva |
| --- | --- | --- | --- |
| `dart-flutter-patterns` (E1) | `npx skills add https://github.com/affaan-m/ECC --skill dart-flutter-patterns` — 11,7 mil instalações | padrões Dart/Flutter: null safety, estado imutável, BLoC, Riverpod, Provider, GoRouter, Dio, arquitetura limpa, testes de provider | empurra BLoC/Riverpod/Provider sem escolher por nós; inclui Dio/HTTP e GoRouter, que o MVP não precisa (sem rede, sem navegação por rotas complexas) — usar seletivamente |
| `platform-design-skills` — android + ios (E4) | `npx skills add ehmo/platform-design-skills` — coleção open-source que destila as documentações oficiais (HIG da Apple 2025 + Material Design 3 + WCAG 2.2) | android: Material Design 3, Material You, navegação, componentes; ios: HIG para iPhone, regras de navegação, layout, acessibilidade, gestos | orientadas a **código nativo** (Jetpack Compose/XML e SwiftUI/UIKit) — não a Flutter; não fazem o mapeamento para widgets Material/Cupertino |

### Não instalar

- `app-ui-design` (E6) — conflito direto com o `DESIGN.md`: exige SF Pro no iOS e Roboto no Android e "não misturar padrões de plataforma"; o app usa 1 fonte (Atkinson Hyperlegible) nas duas plataformas e 1 jornada linear, sem navegação por abas.
- `flutter-expert` (E2), `oma-mobile` (E3), `mobile-ux` (E5), `mobile-app-design-standards` (E7) — sobreposição ou evidência fraca; só se E1/E4 forem rejeitadas.
- `firebase-auth-basics`, `firestore-security-rules-auditor` — **só na demanda futura do Firebase** (D-05: Firebase só depois do MVP; nada disso entra agora).

### Lacunas a cobrir sem skill (regra própria ou documentação oficial)

L1 lint Dart · L2 template de workflow Flutter · L3 meta de cobertura · L4 golden tests · L5 setup do Patrol · L6 mapeamento HIG/M3 → Flutter · L7 Semantics do Flutter · L8 componentes próprios de leitura adaptativa.

## 3. Regras de uso

- Uma skill por necessidade explícita. Registre no plano qual foi usada — ou por que não foi necessária (`docs/ai/workflow.md` §1).
- `DESIGN.md` prevalece sobre qualquer recomendação genérica de theming/animação. O Meu Ritmo exige **baixa estimulação**: nenhuma animação piscando, nenhum som sem toque, reduced motion respeitado (`DESIGN.md` §6, §7).
- Nenhuma skill pode introduzir diagnóstico, recomendação clínica, ranking, competição ou linguagem de culpa.
- Ao usar uma skill de theming, converter os tokens do `DESIGN.md` em `src/core/design/`; nunca inferir cores ou fontes.
- Ao usar skill de persistência, manter a fronteira `Local Data → Repository → Remote Data Source` (ADR-0002).
- Instalar skill nova exige confirmação explícita do usuário (`docs/ai/security.md` §4).

## 4. Como usar o `find-skills` para ampliar

1. Carregue a skill `find-skills` quando o usuário pedir uma capacidade nova ou perguntar "existe skill para X?".
2. Consulte primeiro o [ranking](https://skills.sh/); se não cobrir, rode `npx skills find <termo>` com termos específicos (`flutter testing`, `dart unit test`, etc.).
3. Verifique reputação, instalações e auditorias antes de recomendar.
4. Apresente nome, função, instalações, comando de instalação e link da skills.sh.
5. Instale somente após aprovação: `npx skills add <owner>/<repo>@<skill> -y -a opencode --copy`.
6. Atualize esta tabela e `docs/ai/README.md` após instalar.
