# Meu Ritmo — Architecture Overview

## 1. Purpose

O Meu Ritmo é um aplicativo mobile de leitura adaptativa com sessão de foco e compreensão leve, em pt-BR, grátis no core e offline-first (`PRODUCT.md` §1). É uma ferramenta de apoio à leitura: não diagnostica, não substitui profissionais e não promete evolução clínica.

Este documento descreve a arquitetura em alto nível. Decisões de produto ficam em `PRODUCT.md` e regras visuais no `DESIGN.md`. A estrutura adotada é **feature-first com MVVM interno**, conforme [ADR-0005](../adr/0005-feature-first-com-mvvm-interno.md) — decisão aprovada no gate da fase 1, registrada como divergência do MVVM por camadas do Ninho.

## 2. Goals

- Limites claros entre as camadas presentation, ViewModel e Model, dentro de cada feature (ADR-0005).
- Tipagem estrita em Dart e manutenibilidade.
- UI desacoplada das regras de negócio.
- Mobile-first, WCAG 2.2 AA e baixa estimulação (`DESIGN.md` §6, §7).
- Privacidade por padrão: nenhum dado clínico no núcleo do MVP; nada sai do aparelho no MVP (`AGENTS.md` §6).
- Offline-first: o core funciona sem conexão após a importação (D-02, RNF-01).
- Simplicidade de MVP, sem abstrações prematuras.

## 3. Stack atual

| Camada | Tecnologia |
| --- | --- |
| Framework | Flutter (`sdk: ^3.14.0`, a confirmar no setup) |
| Linguagem | Dart (strict) |
| UI | Material 3 com tokens próprios (`DESIGN.md` §3, `src/core/design/`) |
| Estado | `ChangeNotifier` + `ListenableBuilder` do SDK, um ViewModel por tela (MR-01, ADR-0006) |
| Persistência | local no MVP: `sqflite` para textos/blocos e `shared_preferences` para preferências, atrás de repositórios em `data/` (ADR-0002, ADR-0007) |
| Backend | nenhum no MVP; Firebase só depois do MVP (ADR-0003) |
| Testes | `flutter test` (unitários para `domain/`/ViewModel e de widget para `presentation/`) |
| Quality gates | `flutter analyze`, `flutter test`, builds disponíveis |

Nenhuma biblioteca de estado é adicionada sem aprovação explícita. Nenhuma dependência Firebase entra no MVP.

## 4. Estrutura feature-first com MVVM interno

```text
lib/
├── main.dart
└── src/
    ├── app/                 # casca da aplicação
    │   ├── app.dart
    │   ├── onboarding_screen.dart
    │   ├── onboarding_view_model.dart
    │   ├── pending_screen.dart
    │   └── theme/
    ├── core/                # primitivos compartilhados, sem regra de negócio
    │   ├── design/
    │   ├── storage/
    │   ├── text/            # contagem de palavras e estimativa de leitura
    │   ├── tts/
    │   └── platform/
    └── features/<feature>/  # library, import, reader, focus,
                              # comprehension, progress, support, settings
        ├── presentation/
        ├── viewmodels/
        ├── domain/
        └── data/
```

O fluxo é unidirecional, dentro da feature:

```text
View (evento) → ViewModel (ação) → Model (regra/repositório)
              → ViewModel (novo estado) → View (rebuild)
```

| Camada | Permissões | Proibições |
| --- | --- | --- |
| `presentation/` | renderizar estado, encaminhar eventos, usar tokens de design | chamar repositório, calcular regra de negócio |
| `viewmodels/` | manter estado, interpretar ações, chamar repositórios | importar widgets ou `BuildContext`, conhecer rotas |
| `domain/` | entidades, regras puras, contratos | importar `presentation/` ou `viewmodels/` |
| `data/` | datasources, implementação de repositórios | ser conhecida fora da feature |
| `core/` | primitivos reutilizados de fato | conter regra de negócio |
| `app/` | bootstrap, tema, rotas, wiring | conter regra de domínio |

Diretórios vazios não são criados antecipadamente. Detalhes por camada e o mapeamento das áreas do produto em [`layers.md`](layers.md).

## 5. Navegação e fluxo

Navegação linear, sem abas: a jornada fixa é **Home/Biblioteca → Importar → Configurar Leitura → Sessão → Compreensão → Pausa → Progresso/Relatório → Apoie** (`PRODUCT.md` §6), mais `Onboarding` (1 tela, pulável) na primeira abertura. Não há tela de login no MVP.

A rota inicial é o Onboarding; depois da primeira abertura, a Home/Biblioteca. As rotas ficam em `app/app.dart`; a View encaminha eventos e dispara a navegação com `Navigator`, sem regra de negócio. A Home/Biblioteca está implementada (MR-03); as telas ainda não entregues usam `PendingScreen`, que só declara o nome fixo e a MR responsável — não é regra de negócio nem placeholder de funcionalidade.

## 6. Dados e privacidade

- Entidades em `PRODUCT.md` §5.2; detalhes em [`data-model-mvp.md`](data-model-mvp.md).
- Persistência local atrás de repositórios em `data/`; a transição futura não reescreve `presentation/` nem o contrato dos ViewModels (ADR-0002). `sqflite` guarda textos e blocos; `shared_preferences` guarda preferências simples (ADR-0007).
- Nenhum dado médico, diagnóstico ou inferência clínica; LGPD desde o início; criança sempre com mediação de adulto (US-01).
- Progresso mede minutos lidos, textos terminados e contagem por resposta — nunca evolução clínica (`PRODUCT.md` §14, AC-05).
- "Apagar meus dados" sempre visível em Progresso/Relatório, confirmação em 2 passos, apaga os dados locais (UX-20).

## 7. Áreas funcionais

Biblioteca, Importação, Leitor, Modo foco, Sessão, Compreensão, Progresso, Apoie, Onboarding e Preferências são **features** (`PRODUCT.md` §5.1, F-01..F-09). Cada uma se distribui entre presentation, ViewModel e Model dentro da sua pasta — veja o mapeamento em [`layers.md`](layers.md).

## 8. Fora do MVP

Login obrigatório, sincronização em nuvem, conta para escolas, IA de resumo, flashcards avançados, assinatura/mensalidade/paywall, anúncios, venda de dados, jogos de alfabetização, rotina visual completa, notificação com cobrança, badge vermelho, ranking, validação clínica e qualquer promessa de eficácia, diagnóstico ou tratamento (`PRODUCT.md` §5.4). A arquitetura não cria placeholders para eles — exceto as pastas futuras `core/firebase/` e `features/sync/`, que **não existem** no MVP e só nascem na demanda futura do Firebase (ADR-0003).
