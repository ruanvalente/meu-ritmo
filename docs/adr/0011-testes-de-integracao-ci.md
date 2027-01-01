# ADR-0011: Testes de integração com `integration_test` na CI (emulador Android e simulador iOS)

## Status

Proposed — decisão técnica da issue #47 (PO e Arquiteto PASS), aguardando o gate do Ruan sobre o diff. Só passa a Accepted com os dois jobs novos verdes na CI; o envio do workflow é pela interface web do GitHub, como os demais (a GitHub App da Muse não tem permissão de workflows).

## Date

2026-12-17

## Context

A suíte atual (`flutter test`, testes unitários e de widget com fakes) prova regras e telas isoladas, mas não prova o app montado de verdade: navegação entre Home, Importar, Configurar Leitura, Sessão, Compreensão, Pausa e Progresso/Relatório, com banco sqflite e `shared_preferences` reais, no motor de renderização e nos plugins do aparelho. Uma regressão de wiring em `lib/main.dart`, de migração de esquema ou de plugin só apareceria na mão da pessoa. A CI tinha quatro jobs (análise/testes e builds) e nenhum executava o app.

## Decision

- **`integration_test` oficial do Flutter** (`sdk: flutter`, só em `dev_dependencies`), rodando o app real em emulador Android e simulador iOS na CI. Nenhuma mudança em `lib/`, `test/`, `android/`, `ios/` ou no esquema do banco nesta issue.
- **Harness que espelha `lib/main.dart`** (`integration_test/support/test_app.dart`): `SqfliteTextRepository` real com nome de banco único por teste, `shared_preferences` reais limpas por teste, textos prontos do asset real. Só as bordas do aparelho são falsas, porque não são afirmáveis em emulador/simulador: voz (`FakeSpeechEngine` com `probe()` falso — a leitura segue visual), arquivos de importação (`FakeImportFiles` devolve `null`; PDF e câmera reais ficam fora), partilha (`FakeReportSharer` registrador, sem abrir a folha do sistema) e o relógio da sessão (`SessionTimer` com relógio falso injetado pela fábrica `timer:` do `SessionViewModel`, para expirar 5 min sem esperar 5 min).
- **Fakes mínimos próprios em `integration_test/support/fakes.dart`, sem importar `test/fakes/`.** Os fakes de `test/` são grandes e acoplados às fixtures dos testes de widget; importá-los misturaria as duas suítes e arrastaria para o aparelho código que só existe para o host. Três fakes pequenos e um relógio duplicados de propósito custam menos que esse acoplamento.
- **Cinco testes, só dados fictícios:** smoke com o `main()` real (Splash → Onboarding pulado → Home → importar colado → Configurar → Sessão → Pausar sessão → Home, sem afirmar voz) e quatro de fluxo pelo harness (fluxo completo com Compreensão, Pausa e Progresso; retomada no mesmo trecho; apagar dados com cancelamento no segundo passo; importação vazia desabilitada).
- **Anti-flake como regra:** `pumpAndSettle` proibido (o respiro calmo da coruja anima sem parar e nunca assenta); espera ativa `pumpUntil` de 100 ms com timeout de 10 s; `disableAnimations` ligado pela plataforma (`accessibilityFeaturesTestValue`, de onde o `MediaQueryData.fromView` lê — um `MediaQuery` por fora do `MaterialApp` seria substituído pelo `View` interno) e, no Android, também pelo `disable-animations` do emulador; revelar o alvo na rolagem antes de tocar e depois de digitar; asserts só em texto e semântica estáveis da interface; timeout de 3 min por teste; área de transferência esvaziada antes de colar, para o teste não depender do que o aparelho tinha copiado.
- **Dois jobs novos na CI, sem tocar nos quatro existentes:** `integration-android` (ubuntu, timeout 30 min, KVM, `reactivecircus/android-emulator-runner` pinada por SHA na v2.38.0 — tag flutuante mudaria o emulador sem revisão do diff —, API 35 `google_apis` x86_64, perfil `pixel_6`, animações desligadas, sem snapshot/janela/áudio/câmera) e `integration-ios` (macos, timeout 40 min, simulador escolhido de forma determinística por `.github/scripts/select_ios_simulator.py` sobre `xcrun simctl list devices available -j`: maior runtime iOS disponível, dentro dele o primeiro modelo da lista de preferência — iPhone 16, 15, 14… com variantes — e, sem modelo da lista, fallback em ordem alfabética; nunca "o primeiro que o simctl listar", cuja ordem muda com o runner; boot com `bootstatus`). Os dois jobs novos declaram `permissions: contents: read`. Ambos depois de `analyze-test`, **sem `continue-on-error` e sem retry**: falha é falha do PR, e flake se corrige na causa. A duração de cada um sai no `GITHUB_STEP_SUMMARY` para o custo de CI ficar visível — no Android medida com `date +%s` (POSIX: a emulator-runner executa o script via `sh -c`/dash, onde o `$SECONDS` do bash não existe e o resumo mostraria sempre 0s) e no iOS com `$SECONDS` (o passo roda em bash). A regra de seleção do simulador tem testes próprios (`.github/scripts/test_select_ios_simulator.py`, `unittest` só da biblioteca padrão) que rodam no job iOS antes do boot; saída do simctl que não seja o JSON esperado reprova o job com mensagem limpa, sem imprimir UDID nenhum (fail-closed).
- **Dependência registrada:** `integration_test` é do SDK; o lock ganha ainda, como transitivas só de desenvolvimento/teste, `flutter_driver` e `fuchsia_remote_debug_protocol` (SDK) e `sync_http`/`webdriver` (hosted, do `flutter_driver` no host) — nada disso entra no binário de release do app. Ver `AGENTS.md` §4, registo datado da issue #47.

## Alternatives Considered

### Maestro (avaliado, não adotar)

- Prós: testes black-box em YAML sobre o app instalado, boa leitura para fluxos de ponta a ponta e relatórios com capturas.
- Contras: mais uma toolchain externa para instalar, versionar e manter na CI; enxerga só a superfície, sem acesso ao relógio falso injetado nem ao estado interno — expirar a sessão de 5 min exigiria esperar ou um atalho no app; os asserts seriam os mesmos textos e semânticas que o `integration_test` já lê com a API oficial do Flutter, mantida junto do SDK e sem serviço externo.
- Rejeitado nesta issue. Se um dia for preciso testar o binário de loja como caixa-preta, volta como demanda própria com gate.

### Só testes de widget, sem integração

- Prós: zero custo novo de CI.
- Contras: não prova wiring, plugins nem banco real no aparelho; a regressão apareceria para a pessoa.
- Rejeitado.

### Firebase Test Lab / aparelhos reais já agora

- Prós: prova em hardware real, vários modelos.
- Contras: conta, custo e envio do binário a um serviço externo — decisão de gate próprio, desproporcional antes de a suíte existir e estar estável em emulador/simulador.
- Adiado: **gate posterior**, demanda própria se o Ruan quiser; nada nesta issue cria conta nem envia binário a serviço nenhum.

## Consequences

- Emulador e simulador **não provam aparelho real**: voz TTS do sistema, câmera, seletor de PDF, folha de partilha, desempenho e bateria ficam fora do que esta suíte afirma — o smoke usa o `main()` real mas não afirma voz, e os fluxos usam as bordas falsas descritas acima. Um perfil só por plataforma (Pixel 6/API 35 e um iPhone de simulador) também não cobre a variedade de telas e versões; isso continua sendo teste manual e, se aprovado depois, Test Lab.
- A CI fica mais longa (dois jobs de aparelho depois de `analyze-test`); a duração registrada no resumo de cada job é a evidência para decidir, com dados, se algum dia vale paralelizar ou reduzir. Tornar os jobs novos *required checks* na proteção de branch é decisão posterior do Ruan, fora desta issue.
- Sem retry, um flake de infraestrutura (emulador que não sobe, simulador ocupado) reprova o PR igual a um bug — é o preço de não esconder falha; a correção é na causa (timeout, espera, perfil), nunca mascarando o resultado.
- A suíte roda localmente com um emulador ou simulador ligado (`flutter test integration_test -d <aparelho>`); sem aparelho, só a CI a prova.

## Emenda de 2026-12-18 — estabilidade do job Android (PR #64)

O job `integration-android` falhou repetidamente no PR #64 com o device offline no meio da suíte, Dart Development Service que não sobe e timeout de ~30 min, sem relação com o diff do PR. Correção estrutural, sem retry e sem `continue-on-error` (a regra acima continua valendo):

- `disable-linux-hw-accel: false`: o padrão da action (`true`) lança o emulador com `-accel off` (emulação por software) mesmo com o passo Enable KVM liberando `/dev/kvm`; o passo agora também confere `/dev/kvm` legível/gravável e falha em segundos se não estiver.
- Dimensionamento para o runner de repositório privado (2 vCPU / 8 GB): `cores: 2`, `ram-size: 3072M`, heap do daemon do Gradle limitado a `-Xmx2G` só neste job (o template pede `-Xmx8G`; o `gradle.properties` versionado não muda) e APK de debug pré-compilado antes de o emulador existir, para o build não disputar CPU/RAM com a suíte.
- Gate de prontidão `.github/scripts/wait_android_ready.py` (com testes, mesmo padrão do gate iOS): device `device`, boot completo e serviços `package`/`activity` no ar em 3 sondas seguidas antes de qualquer teste; estourado o prazo, o job falha com diagnóstico e nenhum teste roda.
- Timeouts por etapa (`emulator-boot-timeout: 420`, pré-build 12 min, passo do emulador 20 min, `flutter test` limitado a 12 min com status 124) e diagnóstico do `adb` no log em caso de falha, para uma instabilidade falhar rápido e com causa legível em vez de consumir o timeout de 30 min do job.

## Emenda de 2026-12-24 — pausa temporária do job iOS na CI

Por decisão do Ruan (2026-12-24), os jobs iOS/macOS saem temporariamente da CI: `integration-ios` (este ADR) e `build-ios` (build release sem assinatura de código). Os alvos atuais da integração contínua passam a ser Android e Web; o job `integration-android` continua como está, sem `continue-on-error` e sem retry. É pausa reversível, não remoção do suporte: o código `ios/`, os scripts do simulador (`.github/scripts/select_ios_simulator.py` e `wait_ios_destination.py`) e os testes deles ficam no repo, e a suíte iOS continua rodando localmente num simulador. A decisão histórica acima não muda; retomar o job é demanda própria, com gate do Ruan.
