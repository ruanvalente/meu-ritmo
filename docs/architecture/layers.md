# Meu Ritmo — MVVM Layers (feature-first)

Organização de `lib/` por feature, com MVVM interno em cada feature, conforme [ADR-0005](../adr/0005-feature-first-com-mvvm-interno.md). As features (`PRODUCT.md` §5.1, F-01..F-09) **são** pastas: cada uma se distribui entre presentation, ViewModel e Model dentro dela.

## 1. Visão geral

| Camada | Pasta | Papel | Pode depender de |
| --- | --- | --- | --- |
| View | `features/<feature>/presentation/` | renderizar estado e encaminhar eventos | ViewModel, `core/`, Flutter |
| ViewModel | `features/<feature>/viewmodels/` | estado da tela, ações do usuário, chamadas a repositórios | `domain/`, `core/`, SDK |
| Model | `features/<feature>/domain/` + `data/` | entidades, regras, repositórios, persistência | `core/` e pacotes puros |
| App | `lib/src/app/` | bootstrap, tema, rotas, wiring | todas as camadas |
| Core | `lib/src/core/` | primitivos compartilhados sem regra de negócio | SDK e pacotes |

Dependências apontam para dentro: `presentation/ → viewmodels/ → domain/ → core/`. `domain/` nunca importa `presentation/` ou `viewmodels/`.

## 2. View (`presentation/`)

- `screens/`: uma tela por fluxo da feature; `widgets/`: componentes de apresentação reutilizáveis da feature.
- A View recebe o estado pronto e callbacks do ViewModel. Não acessa repositório, não formata regra de negócio e não decide cálculo de progresso.
- Estados de loading, empty e error são renderizados aqui, com mensagens humanas em pt-BR (`DESIGN.md` §5).
- Respeita `DESIGN.md`: tokens de `core/design/`, alvos de toque ≥ 48×48 dp, baixa estimulação e WCAG 2.2 AA.

## 3. ViewModel (`viewmodels/`)

- Um ViewModel por tela ou fluxo, com nome que termina em `ViewModel` — por exemplo `LibraryViewModel`, `ReaderViewModel`, `FocusSessionViewModel`.
- Expõe estado observável e ações (`load`, `startSession`, `pause`, `answer`). A View apenas chama essas ações e reconstrói a partir do estado.
- Converte erro de repositório em estado de erro legível; nunca vaza stack trace ou detalhe técnico.
- Não importa widgets, não usa `BuildContext` e não conhece rotas. Navegação fica em `app/`, disparada por evento/estado da View.
- Testável sem Flutter: basta injetar repositórios falsos.

## 4. Model (`domain/` + `data/`)

- `domain/`: entidades (`Texto`, `Bloco`, `Sessão`, `Progresso` — ver `data-model-mvp.md`), contratos de repositório e regras puras (ex.: divisão em blocos D-11). Dart sem dependência de Flutter sempre que possível.
- `data/`: datasources e implementações de repositório. É a única camada que sabe onde os dados são persistidos (ADR-0002).
- Regras puras (divisão em blocos, resumo por extração, contagem de progresso) vivem aqui, ou em entidades/serviços do `domain/`, e não dependem de Flutter.

## 5. App e Core

- `app/`: `app.dart`, `theme/` e a tela de Onboarding. Faz o wiring dos ViewModels com os repositórios, configura tema e rotas.
- `core/`: `design/` (tokens — única fonte de valores no código), `storage/`, `text/` (contagem de palavras e estimativa de leitura), `tts/` (adaptador do TTS do sistema), `platform/` (reduced motion, fonte do sistema, partilha). Só entra aqui código genuinamente compartilhado e sem regra de negócio.
- Um primitivo só sobe para `core/` quando há segundo caso de uso real.

## 6. Features nas camadas

| Feature | View (`presentation/screens/`) | ViewModel (`viewmodels/`) | Model (`domain/` / `data/`) |
| --- | --- | --- | --- |
| Biblioteca (F-01, MR-03) | `library_screen.dart` | `LibraryViewModel` | `LibraryText`, `LibrarySnapshot`, `TextRepository`; `SqfliteTextRepository` em `data/` |
| Importação (F-02, MR-04) | `import_screen.dart` | `ImportViewModel` | divisão em blocos (D-11), validação de tipo/tamanho |
| Leitor (F-03, MR-05) | `reader_screen.dart`, `reading_setup_screen.dart` | `ReaderViewModel` | TTS via `core/tts`, preferências de leitura |
| Modo foco (F-04, MR-06) | parte da Sessão | parte do `ReaderViewModel` | — |
| Sessão de foco (F-05, MR-07) | `focus_session_screen.dart`, `pause_screen.dart` | `FocusSessionViewModel` | `Sessão`, timer (fonte única de tempo) |
| Compreensão (F-06, MR-08) | `comprehension_screen.dart` | `ComprehensionViewModel` | `Bloco`, resumo por extração (D-07) |
| Progresso (F-07, MR-09) | `progress_screen.dart` | `ProgressViewModel` | `Progresso`, agregação de sessões |
| Apoie (F-08, MR-10) | `support_screen.dart` | — (só abre link externo) | — |
| Preferências (MR-01/MR-05) | `settings_screen.dart` | `SettingsViewModel` | preferências de leitura salvas |
| Onboarding | `app/onboarding_screen.dart` | — | flag de conclusão (MR-01/MR-03) |

Regras por área:

- **Biblioteca:** Home/Biblioteca → Sessão em no máximo 3 toques para texto existente (UX-01); estados vazio, carregando, erro e offline (`DESIGN.md` §4.2).
- **Importação:** validação de tipo e tamanho do arquivo antes de processar; erro de OCR ou PDF é mensagem de Importar, não crash; limitação honesta C-02 em PDF de 2 colunas.
- **Leitor:** o adaptador de TTS isola o motor do sistema; a tela nunca chama o motor diretamente. Destaque palavra a palavra muda de fundo 1 vez por palavra, sem transição de cor.
- **Sessão:** o timer em `features/focus` é a fonte única de tempo da sessão; a barra visual só reflete esse estado, sem animação própria. Com reduced motion ligado, a barra muda por salto discreto.
- **Compreensão:** resumo por extração puro, sem rede; pergunta sempre pulável (C-01), sem "Certo/Errado", sem nota.
- **Progresso:** agrega minutos e textos a partir das sessões salvas; o relatório é gerado localmente e só partilhado por toque explícito. Linguagem de participação, nunca clínica.
- **Apoie:** só abre link externo no navegador do sistema; nenhuma lógica de pagamento dentro do app.
- **Onboarding:** 1 tela, pulável, sem coleta; não reaparece depois da primeira abertura.

## 7. Limites

- Código de domínio fica em `domain/`/`data/`; estado e ações em `viewmodels/`; apresentação em `presentation/`.
- Não duplicar regras entre `domain/` e `viewmodels/`, nem entre ViewModel e widget.
- Não criar diretórios vazios antecipadamente: as subpastas acima são previstas, não necessariamente implementadas — cada uma nasce com a issue que a implementa (MR-01..MR-11).
- Entidades principais em `PRODUCT.md` §5.2; detalhes em [`data-model-mvp.md`](data-model-mvp.md).
- [ADR-0005](../adr/0005-feature-first-com-mvvm-interno.md) define a estrutura; ADR-0004 define o que fica de fora do escopo de IA.
