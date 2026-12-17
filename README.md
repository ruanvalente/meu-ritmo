# Meu Ritmo

Meu Ritmo é um aplicativo Flutter para terminar um texto, no seu ritmo: leitor adaptativo com TTS em pt-BR e destaque palavra a palavra, sessão de foco curta e compreensão leve — em pt-BR, grátis no core, offline-first e sem login. O produto **não** diagnostica, não trata e não promete melhora clínica ([`PRODUCT.md`](PRODUCT.md) §3.4).

> **Nome de trabalho:** "Meu Ritmo" é nome de trabalho, não marca registrada; decisão no gate humano.

## Estado atual

- Release: nenhuma ainda — sem tag; o scaffold começa em `0.1.0+1` (ver "Releases e versionamento").
- Branches: `develop` integra features via PR; `main` recebe releases.
- Stack: Flutter/Dart (`sdk: ^3.14.0`, a confirmar no setup — ver `pubspec.yaml`), Material 3 via `material_ui` com os tokens de [`DESIGN.md`](DESIGN.md).
- Persistência: local no MVP, atrás de repositórios — `sqflite` para textos e blocos, `shared_preferences` para preferências; sem login obrigatório, sem conta, sem sincronização em nuvem no MVP ([ADR-0007](docs/adr/0007-banco-local-sqflite.md)).
- **Firebase ausente no MVP:** nem `firebase_core` é inicializado no build do MVP (D-05/C-06 — só depois do MVP, só plano gratuito Spark, só conta opcional/backup/sincronização). Não há `firebase_options.dart`, `google-services.json` nem `GoogleService-Info.plist` neste repositório.
- Versões mínimas de iOS e Android: **definidas no setup (MR-01)** — iOS 15.0 e Android API 24, conforme `AGENTS.md` §3; confirmação no gate humano.
- Identificador do app (`--org` / `applicationId` / bundle id): `com.ruanvalente.meuRitmo` no setup (MR-01), conforme `AGENTS.md` §3; confirmação no gate humano — nunca `com.example.*` em release.
- Estado: `ChangeNotifier` + `ListenableBuilder` do SDK, um ViewModel por tela — sem biblioteca externa de estado (MR-01).
- Dependências de app: `material_ui`, `shared_preferences`, `sqflite`; de teste: `flutter_test`, `integration_test` (SDK), `flutter_lints`, `sqflite_common_ffi`. Nenhuma dependência Firebase, de analytics ou de rede.

## Quick start

Pré-requisitos:

- Flutter SDK compatível com o `sdk:` de `pubspec.yaml`.
- Android SDK para builds Android; Xcode/macOS para builds iOS.

```sh
git clone git@github.com:ruanvalente/meu-ritmo.git
cd meu-ritmo
flutter pub get
flutter run
```

Nenhuma credencial, chave, token ou segredo deve entrar no repositório; veja [`docs/ai/security.md`](docs/ai/security.md). As pastas `android/` e `ios/` existem desde o setup (MR-01).

## Comandos

| Comando | Descrição |
| --- | --- |
| `flutter pub get` | Instala as dependências declaradas em `pubspec.yaml`. |
| `flutter analyze` | Executa a análise estática do projeto. |
| `flutter test` | Executa os testes unitários e de widget. |
| `flutter test integration_test -d <aparelho>` | Executa os testes de integração no emulador/simulador indicado (ver "Testes de integração"). |
| `flutter build apk` | Gera o APK de debug/release; depende de Android SDK. |
| `flutter build ios` | Gera o app iOS; depende de Xcode/macOS. |

## CI

O workflow [`.github/workflows/ci.yml`](.github/workflows/ci.yml) (GitHub Actions) roda em todo PR para `develop` e `main` e em pushes para essas branches:

- **Analyze & test**: `flutter pub get`, `flutter analyze` e `flutter test` (canal stable, runner `ubuntu-latest`).
- **Build debug APK**: `flutter build apk --debug`, após o job de análise e testes.
- **Build release Android**: `flutter build apk --release` e `flutter build appbundle --release` (runner `ubuntu-latest`), após o job de análise e testes; o APK e o App Bundle são publicados como artifacts do workflow (`meu-ritmo-release-apk`, `meu-ritmo-release-aab`, retenção de 14 dias).
- **Build release iOS**: `flutter build ios --release --no-codesign` (runner `macos-latest`), após o job de análise e testes; o `.app` é publicado como artifact (`meu-ritmo-release-ios-app`, retenção de 14 dias). Não exige conta Apple Developer nem assinatura.
- **Integration tests (Android emulator)**: `flutter test integration_test -d emulator-5554` num emulador API 35 (perfil Pixel 6, animações desligadas), após o job de análise e testes, sem retry nem `continue-on-error`; a duração sai no resumo do job.
- **Integration tests (iOS simulator)**: `flutter test integration_test -d <udid>` num iPhone de simulador escolhido de forma determinística (`.github/scripts/select_ios_simulator.py`: maior runtime iOS disponível, modelo por lista de preferência iPhone 16, 15, 14…, fallback alfabético; runner `macos-latest`; os testes da regra de seleção rodam antes do boot do simulador), após o job de análise e testes, sem retry nem `continue-on-error`; a duração sai no resumo do job.

Não há segredos, deploy nem assinatura de release neste workflow. O build de release Android usa a chave de debug; a assinatura de release e o deploy em lojas ficam para demanda própria.

## Testes de integração

Os testes em [`integration_test/`](integration_test/) executam o app real num emulador Android ou simulador iOS ([ADR-0011](docs/adr/0011-testes-de-integracao-ci.md)): um smoke com o `main()` real (Splash → Onboarding → Home → importar → configurar → sessão) e quatro fluxos pelo harness de `integration_test/support/` (fluxo completo com Compreensão/Pausa/Progresso, retomada, apagar dados e importação vazia), com banco sqflite e `shared_preferences` reais e só as bordas do aparelho falsas (voz, arquivos, partilha e relógio da sessão). Só dados fictícios.

Pré-requisitos locais: um emulador Android ou simulador iOS ligado (`flutter devices` lista os alvos).

```sh
flutter test integration_test -d emulator-5554   # Android
flutter test integration_test -d <udid>          # iOS (udid de `xcrun simctl list devices available`)
```

Limitações honestas: emulador e simulador não provam aparelho real — a voz TTS do sistema não é afirmada (o smoke não a verifica e os fluxos leem sem voz), câmera, seletor de PDF e folha de partilha reais ficam fora, e um único perfil por plataforma não cobre a variedade de telas e versões. Sem emulador/simulador local, quem prova a suíte é a CI.

> **Entrega do workflow:** a GitHub App da Muse não tem permissão de workflows — a escrita em `.github/workflows/` pelo conector retorna 403. O arquivo `ci.yml` vai pela **web UI do GitHub** depois do gate (issue MR-02) e é lido de volta do branch e comparado com o conteúdo pretendido antes de declarar sucesso.

## Arquitetura

O código segue MVVM com agrupamento **feature-first** ([ADR-0005](docs/adr/0005-feature-first-com-mvvm-interno.md), [`docs/architecture/layers.md`](docs/architecture/layers.md)) — divergência registrada e aprovada em relação ao MVVM por camadas do Ninho: a disciplina de camadas é a mesma, muda só o agrupamento (camadas dentro de cada feature, em vez de camadas no topo).

| Diretório | Papel |
| --- | --- |
| `lib/src/app/` | bootstrap, tema, rotas e wiring de dependências. |
| `lib/src/core/` | primitivos reutilizados, sem regra de negócio (`design/`, `storage/`, `text/`, `tts/`, `platform/`). |
| `lib/src/features/<feature>/` | uma pasta por funcionalidade, com `presentation/`, `viewmodels/`, `domain/` e `data/` dentro dela. |

A apresentação não conhece armazenamento nem TTS diretamente; um ViewModel por tela coordena o caso de uso. Os tokens de [`DESIGN.md`](DESIGN.md) são a única fonte de valores no código, em `lib/src/core/design/`.

As pastas `src/core/firebase/` e `src/features/sync/` são **futuras** e não existem no MVP (D-05/C-06).

## Funcionalidades

A Home/Biblioteca (F-01) está implementada em MR-03; as demais funcionalidades do MVP seguem planejadas. A lista abaixo é o escopo do MVP ([`PRODUCT.md`](PRODUCT.md) §5.1), com o estado de cada uma:

| ID | Funcionalidade | Estado |
| --- | --- | --- |
| F-01 | Biblioteca | implementada — MR-03 |
| F-02 | Importação | a implementar — MR-04 |
| F-03 | Leitor adaptativo | a implementar — MR-05 |
| F-04 | Modo foco | a implementar — MR-06 |
| F-05 | Sessão de foco | a implementar — MR-07 |
| F-06 | Compreensão leve | a implementar — MR-08 |
| F-07 | Progresso sem culpa | a implementar — MR-09 |
| F-08 | Apoie o projeto | a implementar — MR-10 |
| F-09 | Offline-first | a implementar — MR-11 |

A jornada fixa é: **Home/Biblioteca → Importar → Configurar Leitura → Sessão → Compreensão → Pausa → Progresso/Relatório → Apoie** (mais `Onboarding`, 1 tela pulável, na primeira abertura). Não há tela de login no MVP.

## Limites do MVP

As 5 limitações honestas de [`PRODUCT.md`](PRODUCT.md) §8, na mesma ordem:

1. PDF de 2 colunas: ordem de leitura não garantida no MVP.
2. OCR básico on-device — foto com pouca luz, página torta ou texto muito pequeno pode não ser lida.
3. Resumo por extração, sem IA — 2 a 3 linhas das primeiras frases do bloco; sem resumo pronto, só a pergunta, nunca um resumo inventado.
4. TTS dependente do aparelho — destaque palavra a palavra só quando o motor do sistema expõe a fronteira de palavra; sem ela, o fallback é avanço por parágrafo, sem travar.
5. Sem sincronização — o progresso vive no aparelho; trocar de aparelho sem backup não carrega o progresso.

Fora do MVP (lista completa em [`PRODUCT.md`](PRODUCT.md) §5.4 e [`AGENTS.md`](AGENTS.md) §2): login obrigatório, sincronização em nuvem, conta para escolas, IA de resumo, flashcards avançados, assinatura/mensalidade/paywall, anúncios, venda de dados, jogos de alfabetização, rotina visual completa, notificação com cobrança, badge vermelho, ranking, validação clínica e qualquer promessa de eficácia, diagnóstico ou tratamento.

## Landing page

A landing page estática vive em [`landing/`](landing/) (MR-12): HTML + CSS, sem JavaScript obrigatório, sem backend, sem formulário, sem analytics — publicada no GitHub Pages (D-P2-01). Até a publicação, os botões de loja e de apoio ficam em estado "em breve", desabilitados, sem data, sem contador, sem formulário. Veja [`landing/README.md`](landing/README.md).

## Documentação

- Produto, escopo e voz: [`PRODUCT.md`](PRODUCT.md).
- Visual e Design System: [`DESIGN.md`](DESIGN.md) (fonte canônica dos tokens).
- Arquitetura: [`docs/architecture/`](docs/architecture/).
- Decisões: [`docs/adr/`](docs/adr/).
- Regras para agentes e IA: [`AGENTS.md`](AGENTS.md), [`docs/ai/`](docs/ai/).
- Issues do MVP (MR-01..MR-13): plano em `factory/REPO-ISSUES-PLAN.md` (área de trabalho, fora do repositório); as issues são criadas no GitHub depois do gate.

## Releases e versionamento

- Feature branch → PR para `develop`; release → merge de `develop` em `main`, seguido de tag e release no GitHub.
- Regra de versionamento: `version` em `pubspec.yaml` segue a última tag de release (semVer), no formato `version: <versão da tag, sem o v>+<build>`. A versão atual é `0.1.0+1`, inicial, sem tag ainda — nunca invente uma versão à frente das tags.
- `pubspec.yaml` nunca deve divergir das tags: ao criar uma release, atualize `version` no mesmo trabalho.
- PRs abrem como **DRAFT**, comenta-se `@codex review`, só se marca pronta com CI verde + Codex OK; merge exige Codex OK **e** aprovação do Ruan.

## Manutenção deste README

Atualize este arquivo no **mesmo trabalho** que entrega a mudança. Isso inclui, no mínimo:

- nova tela, rota, feature ou mudança de comportamento visível;
- mudança de comando, dependência, SDK ou configuração de build;
- mudança de arquitetura, persistência ou autenticação (com ADR quando aplicável);
- nova release, tag ou mudança relevante no status de uma issue;
- mudança nos limites de produto, privacidade ou linguagem.

Ao editar:

- preserve fatos verificáveis — nomes, comandos, números, caminhos, links e condições;
- não transforme incerteza em garantia: se algo não pôde ser verificado, marque como pendente;
- não reescreva histórico de releases ou ADRs — acrescente novas entradas quando necessário;
- confira drift: se o código mudou depois do README, o README está desatualizado.
