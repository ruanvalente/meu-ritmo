# DESIGN.md — Meu Ritmo

> **Produto:** Meu Ritmo — nome de trabalho, não marca registrada; decisão no gate humano.
> **Demanda:** MEU-RITMO-01
> **Data:** 2026-12-10
> **Estado:** documento de design do MVP — fonte canônica dos valores de tokens. FASE 2 incluída: landing page como superfície de design (seção 12).
> **Fontes:** `factory/UX-BRIEF.md` (Luna, UX/UI — PASS), `factory/PO-SPEC.md` (Roberta, PO — PASS), `factory/ARCHITECT-PLAN.md` (Theo, Arquiteto — PASS), `factory/TASK-BRIEF.md`, `factory/PO-PHASE2-SPEC.md` (Roberta, PO — PASS, correção ronda 1/2), `factory/UX-PHASE2-SPEC.md` (Luna, UX/UI), `factory/ARCHITECT-PHASE2-PLAN.md` (Theo, Arquiteto — PASS), `factory/UX-LANDING-WIREFRAME-SPEC.md` (Luna, UX/UI — PASS).
> **Regra de consistência:** este arquivo é a ÚNICA fonte dos valores de tokens (cores com hex, tipografia, espaçamento, raio). `PRODUCT.md` e `AGENTS.md` citam nomes de tokens, nunca repetem valores. Os nomes de telas, funcionalidades, escopo, definição de bloco e modelo de contribuição são idênticos nos 3 arquivos. A lista de fora do MVP está em `PRODUCT.md` §5.4 e em `AGENTS.md` §2, idêntica nos dois; este arquivo não a repete e remete a `PRODUCT.md` para o escopo. Em caso de divergência de valor, vale este arquivo; em caso de divergência de produto, vale `PRODUCT.md` — e a divergência é falha a corrigir antes do gate.

## 1. Princípio de design

**Baixa estimulação, herança Serene Nest do Ninho.** O design não compete com a leitura: ele some para que o texto apareça.

- 1 tarefa por tela.
- Em cada grupo/tela, no máximo 3 a 4 ações principais visíveis por vez; listas mostram até 3 cartões por lista na vista inicial (ver §4.2). **Exceção limitada e registrada só para a Home/Biblioteca** (G-NI-04, issue #19): busca + chips + prateleiras roláveis por situação, porque a tarefa única da tela é encontrar/continuar um texto e não há destaques concorrentes além da cor de ação `primary`. O limite continua valendo para as demais telas e a exceção não autoriza destaques concorrentes na Home.
- No máximo 1 destaque visual por tela.
- No máximo 2 cores de destaque por tela.
- Linguagem simples, sem jargão e sem linguagem clínica.
- Calma antes de encanto: nenhuma animação, som ou recompensa que distraia de ler.

**O que o design precisa provar:** uma pessoa cansada, distraída ou com dificuldade de leitura consegue abrir o app, encontrar o texto, começar a ler e terminar a sessão sem se perder, sem se assustar e sem se sentir avaliada.

## 2. Jornada e telas fixas

Jornada fixa, mesma grafia nos 3 arquivos:

**Home/Biblioteca → Importar → Configurar Leitura → Sessão → Compreensão → Pausa → Progresso/Relatório → Apoie**

A primeira abertura mostra ainda o **Onboarding** em 3 passos curtos, pulável em qualquer passo (G-NI-01). A **Splash** é abertura transitória fora da jornada e da lista de telas fixas (G-NI-08) — registro documental, não tela fixa. Não há tela de login no MVP, não há navegação inferior/abas (G-NI-02) e não há tela de visão geral do texto (G-NI-07).

Nomes fixos de telas (mesma grafia em `PRODUCT.md` e `AGENTS.md`): `Home/Biblioteca`, `Importar`, `Configurar Leitura`, `Sessão`, `Compreensão`, `Pausa`, `Progresso/Relatório`, `Apoie`, `Onboarding`.

Funcionalidades (F-01..F-09, mesmas de `PRODUCT.md`): F-01 Biblioteca, F-02 Importação, F-03 Leitor adaptativo, F-04 Modo foco, F-05 Sessão de foco, F-06 Compreensão leve, F-07 Progresso sem culpa, F-08 Apoie o projeto, F-09 Offline-first.

**Decisões da nova interface (G-NI-01..09, issue #19, registradas antes da implementação — G-NI-09):** G-NI-01 Onboarding em 3 passos; G-NI-02 sem navegação inferior; G-NI-03 busca local por título (extensão declarada de F-01); G-NI-04 prateleiras/chips por situação, sem categorias temáticas, com a exceção de densidade da §1 limitada à Home; G-NI-05 ilustrações calmas simples na paleta atual; G-NI-06 cartões com painel calmo `surface-2`; G-NI-07 sem tela de visão geral; G-NI-08 Splash transitória registrada; G-NI-09 decisões nos três documentos antes do código. Grade comum das telas refeitas: margem lateral única de 20 dp compartilhada por títulos, cartões, busca, chips e botões; rótulo de todo botão centrado na horizontal e na vertical; botão primário com altura mínima de 56 dp (exatamente 56 dp a 100% de fonte, cresce só o necessário a 200%); grade de 8 dp, 24 dp entre seções, 12 dp entre cartões, respiro interno de cartão 16 dp.

### 2.1 Definição de bloco (D-11)

**1 bloco = 1 parágrafo, limitado a ~120 palavras.** Parágrafo maior divide na frase mais próxima do limite, sem cortar frase. Parágrafo menor é 1 bloco. Título e cabeçalho não contam como bloco.

## 3. Tokens canônicos

### 3.1 Cores — modo claro (padrão)

Novo padrão visual validado em 2026-12-15 (redesign v2, G-RD-01/G-RD-04/G-RD-10; fundação na issue #27). O verde sereno sai do papel de primário e fica só na confirmação calma (`success-*`). Contrastes medidos por cálculo WCAG entre parênteses.

| Token | Valor | Uso |
|---|---|---|
| `bg` | #FAF6EE | Fundo da tela — bege papel. Nunca branco puro #FFFFFF em leitura. |
| `surface` | #FFFCF5 | Fundo de cartões e painéis (`text` sobre ele 14,63:1). |
| `surface-2` / `presentation` | #E9DFD0 | Fundo secundário e bege de apresentação do mascote (`text` 11,37:1; `text-muted` 5,79:1). |
| `text` | #2B2620 | Texto principal (13,91:1 sobre `bg`). |
| `text-muted` | #5C5246 | Texto secundário e vizinhos esmaecidos do modo foco (7,08:1 sobre `bg`). |
| `primary` | #1A1815 | Preto quente. Pílula primária de 56 dp e chip selecionado (seleção também dita em texto). |
| `primary-text` | #FFFFFF | Texto sobre `primary` (17,72:1). |
| `accent` | #92421C | Terracota: rótulos, barra de tempo e anel de foco (6,45:1 sobre `bg`). |
| `marigold` | #E89B1C | Só decoração (bico/marcador do mascote, progresso no escuro). Nunca em texto, botão ou estado. |
| `highlight` | #FFE9A8 | Fundo da palavra lida, com texto `text` (12,47:1). |
| `focus-ring` | igual a `accent` | Anel de foco, 3 px, redefinido sobre bege. |
| `floating-bar` | #FFFFFF | Barra branca flutuante, só Splash e Pausa (G-RD-09), com sombra suave própria. |
| `gradient` | #F3E9D7 → #E6D5B8 | Degradê calmo bege/creme + halo do mascote. Sem folha/floral; nunca atrás do texto da Sessão. |
| `success-bg` / `success-text` | #E6F0E8 / #2F6B4A | Confirmação calma (único verde que fica). |
| `error-bg` / `error-text` | #F7E6E1 / #8A3D2E | Erro suave, terracota escuro. Nunca vermelho vivo. |
| `warning-bg` / `warning-text` | #FBF0D3 / #6B5518 | Aviso suave. |
| `border` | #DED2C0 | Borda de 1 px em vez de sombra forte. |
| `shadow` | 0 1px 2px rgba(43,38,32,0.08) | Sombra máxima dos cartões. A barra flutuante tem sombra suave própria (G-RD-09). |

### 3.2 Cores — modo escuro quente

Marrom quente, nunca preto puro #000000; nunca branco puro #FFFFFF em leitura (G-RD-06). Valores do protótipo web validado (p. 11, issue #69, D-WEB-08), derivados da identidade papel/bege/tinta/terracota/marigold; contrastes medidos por cálculo WCAG entre parênteses.

| Token | Valor | Uso |
|---|---|---|
| `bg-dark` | #211D18 | Fundo da tela no escuro (`text-dark` 14,45:1). |
| `surface-dark` | #2C2721 | Cartões um tom acima do fundo (`text-dark` 12,76:1). |
| `surface-2-dark` / `presentation-dark` | #383027 | Painel calmo, chip não selecionado, trilha de progresso (`text-dark` 11,18:1; `text-muted-dark` 7,30:1). |
| `border-dark` | #4A4034 | Borda de 1 px no escuro. |
| `text-dark` | #F2EEE3 | Texto principal no escuro. |
| `text-muted-dark` | #C9C2B0 | Texto secundário e vizinhos esmaecidos (9,43:1 sobre `bg-dark`). |
| `primary-dark` | #F2EEE3 | Pílula creme no escuro (chip selecionado, botão primário). |
| `primary-text-dark` | #1A1815 | Preto quente sobre a pílula creme (15,28:1). |
| `accent-dark` | #E8A87C | Terracota clareada para rótulos/link/item atual no escuro (8,23:1 sobre `bg-dark`). |
| `marigold-dark` | igual a `marigold` | Barra de progresso no escuro; só decoração/progresso, nunca texto. |
| `focus-ring-dark` | igual a `primary-dark` | Anel de foco no escuro; alias do primário. |
| `highlight-dark` | #5A4D1F | Oliva escuro: fundo da palavra lida, com `text-dark` (7,20:1). |
| `error-text-dark` | #E8AFA3 sobre #3A2320 | Texto de erro no escuro (7,70:1). |

Na web, o tema é escolha da pessoa em "Aparência" (issue #69): Sistema é o padrão e segue o aparelho/navegador mudando junto; Claro/Escuro fixam naquele navegador, sem conta; o tema vale antes da primeira pintura, sem flash claro. "Aparência" fica na barra superior do desktop/tablet e no menu hambúrguer do celular; na Sessão não aparece. No app nativo, o tema segue o sistema, sem seletor nesta etapa.

### 3.3 Tipografia

Fonte padrão: **Atkinson Hyperlegible** (leitura e interface). Fonte opcional para dislexia: **OpenDyslexic** — como escolha do usuário, sem promessa de eficácia. **Serifada display (G-RD-02): só títulos de tela, saudação e marca — nunca na leitura nem em botões.** No protótipo e na fundação, **Noto Serif Display SemiBold 600** (gate da issue #27 aprovado pelo Ruan em 2026-12-16 conforme recomendação; SIL OFL 1.1, arquivo sem modificação em `assets/fonts/` com a licença em `assets/licenses/fonts/noto-serif-display/`; o binário sobe pela interface web do GitHub, pois o snapshot-push só transporta UTF-8). O token `displayTitle` (28 sp/34, peso 600) mantém fallback serifado do sistema (Georgia, serif).

**Licenças de fonte (T-05): verificadas em 2026-12-10 (MR-01) para Atkinson/OpenDyslexic (SIL OFL 1.1; registro em `AGENTS.md` §4), empacotadas na MR-05 com a licença em `assets/licenses/fonts/`.** A serifada display seguiu o mesmo rito na issue #27 (gate aprovado em 2026-12-16; registro em `AGENTS.md` §4).

Escala em sp no Flutter (respeita a fonte do sistema):

| Elemento | Tamanho / altura de linha |
|---|---|
| Título display serifado | 28 sp / 34 (só títulos/marca) |
| Marca serifada da Splash | 22 sp / 28 |
| Título serifado grande da Splash | 40 sp / 46 |
| Título de tela | 22 sp / 28 |
| Título de cartão | 18 sp / 26 |
| Corpo de leitura | 18 a 20 sp, padrão 18 sp, A-/A+ até 24 sp |
| Corpo de interface | 17 sp / 26 |
| Texto secundário | 15 sp / 22 — mínimo 15 sp na interface, 16 sp na leitura |
| Botão | 17 sp, peso 600 |

- Altura de linha na leitura: 1,6 a 1,8 (padrão 1,7; "Largo" 1,9). Na interface: 1,5.
- Espaçamento entre letras: +0,02 em (em "Largo", +0,05 em).
- Linha com no máximo ~65 caracteres; margem lateral mínima 20 px.
- Peso do corpo: 400; ênfase: 600.
- Parágrafos nunca justificados (alinhados à esquerda). Nunca itálico em texto longo. Nunca caixa alta em frase inteira. Nunca fonte decorativa ou condensada em leitura.

### 3.4 Espaçamento e raio

- Grade: 8 px.
- Margens: 20 px no celular, 24 px no tablet.
- Entre seções: 24 px. Entre cartões: 12 px.
- Raio (G-RD-09): cartões e painéis 20 dp, botões/chips/busca em pílula total, campo 20 dp, destaque da palavra 4 px.
- Barra de tempo: altura 12 px, raio 6 px, preenchimento `accent` (claro) / `marigold` (escuro), fundo `surface-2`.
- Elevação quase nenhuma: borda de 1 px `border` nos cartões; sombra suave só na barra branca flutuante (Splash/Pausa).

### 3.5 Toque

- Alvo mínimo: 48×48 dp (área invisível quando o desenho é menor).
- Botão primário em pílula: altura mínima 56 dp; secundário claro com borda, mesmo tamanho.
- Respostas da Compreensão e botões 5/10/15 min: altura mínima 56 dp, largura total.
- Ícones sempre com rótulo em pt-BR; área de 48×48 dp.
- Espaço mínimo entre alvos: 8 px.

### 3.6 Mascote e motion calmo

A coruja do Meu Ritmo (SVG original, lendo um livro) aparece na Splash, no Onboarding, na Pausa e na Apoie, e como coruja preta pequena nos cards da Home; nunca na Sessão e nunca atrás de texto (G-RD-03/G-RD-07). É decorativa para leitor de tela, ou "coruja lendo um livro" onde for a marca da tela; nunca é o único sinal de uma ação. **Gate da issue #27 aprovado pelo Ruan em 2026-12-16 conforme recomendação:** os 7 SVGs são renderizados com `flutter_svg ^2.6.0` (assets em `assets/mascote/`, widget `Mascot` em `src/core/design/mascot.dart`); as telas adotam o mascote nas issues #28–#31. Motion (G-RD-11): respiro de escala até 2% ou inclinação até 3°, ciclo de ~3 s, só Splash/Onboarding/Pausa; reduced motion para tudo; transições só de opacidade até 200 ms, nenhuma com reduced motion ligado; nenhuma animação na Sessão. Botões das lojas só na landing, nunca no app (G-RD-12). Progresso em trechos, sem zero à esquerda.

### 3.7 Ícone do app (issue #56)

O ícone de instalação é a coruja principal (`assets/mascote/mascote-coruja-principal.svg`) sobre fundo sólido `#E9DFD0`, gerado por `tool/generate_app_icons.py` (Android adaptive + legacy, iOS AppIcon sem alfa, sem camada monochrome). No adaptive, a caixa do desenho mede 58dp no canvas de 108dp (inset 25dp); iOS e legacy usam 86% do canvas. **Decisão do Ruan em 2026-12-18, no gate da #56:** manter os 58dp mesmo sabendo que as pontas do galho escapam do círculo seguro de 66dp e são cortadas pela máscara circular do Android — o sangramento do galho é aceito como decisão de design, em troca da coruja maior; squircle/quadrada e os tamanhos pequenos ficam íntegros. Não reduzir para ~51dp sem novo gate.

## 4. Telas do MVP

### Splash (abertura transitória, issue #28)

Redesign v2, pág. 4: marca serifada "Meu Ritmo", título serifado grande "Terminar um texto, no seu ritmo.", subtítulo "Importe o seu texto, escolha 5, 10 ou 15 minutos, ouça e acompanhe palavra por palavra.", coruja principal lendo sobre halo bege e barra branca flutuante (G-RD-09) com "Importar · Configurar · Ler · Pausar" e "Grátis · sem assinatura · sem conta". Breve (espera de 1,2 s), sem botão e sem som; tocar em qualquer lugar salta (rótulo acessível "Pular abertura"). A coruja respira durante a espera (G-RD-11) e a saída é fade de 180 ms sem esperar o ciclo terminar; reduced motion para o respiro e torna a troca instantânea. Depois da Splash, a primeira abertura vai ao Onboarding e as demais à Home/Biblioteca. Claro e escuro quente; nenhum texto sobre o desenho.

### 4.1 Onboarding

**Objetivo:** dizer em 3 passos curtos o que o app faz, sem cadastro, sem coleta obrigatória e sem obrigar tutorial (G-NI-01; exceção estreita do nome opcional local aprovada pelo Ruan em 2026-12-12 — D-06). Redesign v2, págs. 4–5 (issue #28): coruja em cartão bege arredondado sobre degradê calmo, título serifado centrado, subtítulo centrado de largura estreita e linha de controles fixa no rodapé ("Pular" à esquerda, indicadores de passo ao centro, pílula preta "Avançar" de 56 dp à direita). Passo 3 adaptado: cartão menor e convite opcional ao nome/apelido da saudação (anatomia abaixo). Sem loop de motion: troca de passo com crossfade de até 200 ms e troca de expressão da coruja; reduced motion torna a troca instantânea. Textos exatos:

| Passo | Coruja | Título | Subtítulo |
|---|---|---|---|
| 1 de 3 | Boas-vindas (asa levantada) | "Leia no seu ritmo." | "Escolha um texto e leia por 5, 10 ou 15 minutos, sem pressa." |
| 2 de 3 | Curiosa (lendo) | "Ouça e acompanhe." | "A voz lê em português e destaca cada palavra. Você pode pausar quando quiser." |
| 3 de 3 | Principal (menor) | "Como posso te chamar?" | "Se quiser, eu te chamo pelo nome aqui no app. É opcional." |

- "Pular" visível e funcional nos passos 1–2 (alvo ≥ 48×48 dp, contraste de interface), levando direto à Home/Biblioteca. "Avançar" é pílula primária de 56 dp com rótulo em texto nos passos 1–2. **Passo 3 adaptado (nome opcional):** abaixo do subtítulo, bloco de formulário alinhado à margem de 20 dp — rótulo "Nome ou apelido (opcional)" (15 sp, `text-muted`, nome acessível do campo), campo de 56 dp (fundo `surface`, borda `border`, raio 20 dp, placeholder "Ex.: Maria" em `text-muted`, texto digitado 17 sp `text` como foi escrito), linha de privacidade "Fica só neste aparelho, sem conta e sem envio. Você pode apagar quando quiser." (15 sp, `text-muted`, contraste ≥ 4,5:1) e espaço reservado da frase do limite. Saída "Prefiro não dizer" em fileira própria ≥ 48 dp acima do botão, com indicadores à direita; "Começar" em largura total, 56 dp, rótulo centrado nos dois eixos. Com o teclado aberto e a fonte a 200%, o conteúdo rola e saída/indicadores/"Começar" ficam fixos acima do teclado, sem cobrir nem sobrepor controles.
- Indicadores de passo discretos: passo atual em pílula alongada `primary`, demais pontos esmaecidos; sem pulsar/comemorar; só visuais (não são alvo de toque) e o passo também é dito em texto para leitor de tela ("Passo 1 de 3" etc.).
- Cartão da coruja: degradê calmo bege/creme (`gradient`, escuro quente no modo escuro), raio 20 dp, halo claro atrás da coruja, sem folha/floral e sem texto sobre o desenho; coruja decorativa para leitor de tela (fora da ordem de foco), nunca único sinal de ação.
- Só na primeira abertura: pular, "Prefiro não dizer" ou concluir marca a flag existente `onboarding_seen_v1` pelo mesmo caminho atual; falha de escrita da flag não bloqueia a entrada nem mostra erro. Sem idade, diagnóstico ou e-mail, sem cadastro e sem tutorial obrigatório. O nome/apelido é o único dado opcional antes da primeira leitura (D-06): campo vazio ou só espaços + "Começar" entra sem nome, sem erro, e o app nunca volta a pedir; limite de 30 caracteres percebidos (grafemas), ao atingir aparece em tom calmo, sem vermelho e sem contador, "Pode usar um nome mais curto, se quiser." (região viva); espaços das pontas ignorados e repetidos no meio viram um só; acentos, hífen, apóstrofo e capitalização preservados; sem quebra de linha/caractere de controle, sem autocorreção, sugestões, capitalização automática ou autofill (não importar nome da conta do aparelho); tecla de ação do teclado fecha sem avançar sozinha. O nome fica só no aparelho (chave local `greeting_name_v1`, ausência = sem nome, pular não grava vazio/sentinela), fora de backup/transferência do sistema operacional, sem conta/envio/analytics; falha de leitura = sem nome e o app abre; falha de gravação no "Começar" nunca bloqueia nem mostra erro; se a exclusão do backup não confirmar ao gravar/arrancar, o nome não é exibido nessa sessão e o app tenta remover/esvaziar o guardado (fail-closed), sem fingir sucesso se a remoção também falhar. Quebra/controle colado no campo vira espaço ("Maria\nClara" → "Maria Clara"), nunca junta as palavras. Editar/apagar o nome mora em Progresso/Relatório, seção "Como posso te chamar" (MR-09), com o mesmo campo e falha visível.
- Gesto de deslizar, se existir, é atalho extra — nunca o único caminho; os botões bastam. Transição entre passos só de opacidade, no máximo 200 ms, e nenhuma com reduced motion.
- Estados: não há carregamento nem erro. Fonte do sistema a 200% sem sobrepor a linha de controles (o conteúdo rola/empurra a zona visual).
- Anti-padrão aplicado: onboarding com mais de 3 passos, tutorial obrigatório e coleta de dados antes da primeira leitura são proibidos (anti-padrão 13), com a única exceção estreita do nome/apelido opcional local acima.

### 4.2 Home/Biblioteca (F-01)

**Objetivo:** encontrar um texto e continuar — em no máximo 3 toques até a Sessão, para texto existente (UX-01). Formato biblioteca (G-NI-03/G-NI-04) no novo padrão visual validado (redesign v2, página 6; escuro na página 12; issue #29 — substitui o desenho de cartões de G-NI-06 onde diverge), **sem navegação inferior** (G-NI-02/G-RD-08): marca serifada "Meu Ritmo" à esquerda e atalhos "Progresso"/"Apoie" no topo à direita, ícone sobre o rótulo, e botão primário "+ Novo texto" fixo no rodapé (56 dp, rótulo centrado nos dois eixos).

Wireframe textual:

```text
Meu Ritmo                 [Progresso] [Apoie]
Olá, Maria.  (serifada display)  (ou "Olá." sem nome)
Bom dia. O que você quer ler hoje?  (período pelo horário local)
[ Buscar nos meus textos                ]
(Todos) (Continuar lendo) (Meus textos) (Textos prontos)

Continuar lendo
[ coruja | Título do texto                              ]
[        | 18 de 40 trechos lidos · 45%                 ]
[        | ~11 min restantes        [barra]            ]

Meus textos
[ cartão ] [ cartão ] [ espiada
[ Ver todos ]

Textos prontos
[ cartão ] [ cartão ] [ espiada
                    [ Ver os 10 textos ]

[ + Novo texto ]
```

- Topo: marca "Meu Ritmo" em serifada display (22 sp/600) à esquerda; atalhos "Progresso"/"Apoie" à direita com ícone sobre o rótulo pt-BR em negrito, alvo ≥ 48 dp. O grupo Progresso + Apoie é indivisível — os dois atalhos nunca empilham nem se separam, rótulos em uma linha sem cortar, respiro horizontal fixo de 8 dp dentro de cada atalho e 8 dp entre eles (issue #55). Quem cede com fonte maior ou tela estreita é a marca, em 3 modos medidos pela largura real dos textos na escala atual, dentro das margens de 20 dp: 1) marca inteira à esquerda e grupo encostado à direita na mesma linha; 2) sem caber inteira, a marca ocupa o espaço restante e quebra no espaço ("Meu" / "Ritmo"), grupo à direita na mesma linha; 3) sem caber nem a palavra mais larga da marca ao lado do grupo, o grupo desce inteiro para baixo da marca, alinhado à direita com respiro de 8 dp. Semântica, ordem de foco e alvos ≥ 48 dp são os mesmos nos 3 modos. Saudação em duas linhas — linha 1 "Olá, <nome>." em serifada display (28 sp/600, `text`; G-RD-02) ou "Olá." sem nome informado, sem substituto genérico e sem foto/avatar/sino; linha 2 "{Bom dia|Boa tarde|Boa noite}. O que você quer ler hoje?" (15 sp, `text-muted`), período pelo relógio local do aparelho (Bom dia 05:00–11:59, Boa tarde 12:00–17:59, Boa noite 18:00–04:59; madrugada é "Boa noite", sem comentário). Nome inteiro como digitado, sem truncar nem reduzir a fonte: quebra em até 2 linhas na escala normal e quantas precisar a 200%, empurrando busca/prateleiras. Atualização silenciosa ao mostrar/retomar a Home — sem Timer/polling, som, animação ou escurecer a tela ("Boa noite" não muda o tema); saudação nunca falada em voz alta. O nome só aparece nesta saudação: nenhuma outra tela, nenhum relatório, nenhum toque/link escondido para editar. 
- Busca local por título (G-NI-03, extensão declarada de F-01): campo em pílula de 56 dp, placeholder e rótulo de acessibilidade "Buscar nos meus textos", só nos textos do aparelho (Meus textos + Textos prontos, e Continuar lendo quando o título corresponde), sem histórico, sem sugestões, sem rede. Filtra ao digitar, insensível a maiúsculas e acentos, combinando com o chip selecionado. Limpar restaura as prateleiras do chip atual; a busca não persiste entre aberturas.
- Chips de filtro por situação (G-NI-04): Todos / Continuar lendo / Meus textos / Textos prontos, altura 48 dp, rótulo centrado e nunca truncado (a fileira rola na horizontal se não couber, inclusive a 200% de fonte); selecionado em `primary`/`primary-text` (preto/branco no claro, creme/preto no escuro), não selecionado em `surface`/`text` no claro e `surface-2`/`text` no escuro, com borda `border`; estado selecionado dito em texto para leitor de tela, nunca só pela cor. "Todos" mostra as prateleiras aplicáveis; chip específico mostra só aquela prateleira (não rola até a seção).
- Prateleiras por situação, nesta ordem, sem categorias temáticas: 1) "Continuar lendo" só se houver texto aberto e não terminado (não iniciado e terminado não entram), em cartão largo de retomada em largura total: painel bege `presentation` com a coruja preta pequena à esquerda (o painel claro fica também no escuro, página 12), título até 2 linhas, frase de progresso absoluto e barra — número + barra, nunca só número. Com o chip "Continuar lendo" selecionado e sem retomada, mensagem calma "Quando você começar um texto, ele aparece aqui para continuar." 2) "Meus textos" e 3) "Textos prontos" em fileira horizontal de cartões verticais grandes (2 cartões inteiros + espiada do próximo sem texto cortado, em 360 dp), preservando a expansão existente ("Ver todos" / "Ver os N textos" alinhado à margem direita, alvo ≥ 48 dp; N é a quantidade real de textos prontos). Expandido ou com busca ativa, os cartões viram coluna vertical de cartões largos — nenhum texto fica inalcançável por depender de gesto horizontal; chips, expandir e ordem de foco (= ordem visual) alcançam tudo.
- Cartões no novo padrão (G-RD-07, substitui G-NI-06): o cartão vertical alterna pela posição na prateleira, só como decoração — a cor nunca carrega significado sozinha e quem diferencia é o título. Posição par: cartão preto (`primary` claro, o mesmo preto nos dois temas) com título em serifada display branca; posição ímpar: painel calmo com a coruja preta pequena (bege `presentation` em Meus textos, `highlight` em Textos prontos) sobre faixa preta sólida com o título em Atkinson 18 sp/600 branco. Título até 2 linhas à esquerda, sempre em faixa sólida legível (reticências só no título, exceção registrada — a frase de progresso nunca trunca); metadados 15 sp creme secundário sobre o preto; barra de 8 dp marigold sobre trilha `surface-2` escura. No cartão largo, título/metadados nos tokens da tela e barra terracota `accent` no claro / marigold no escuro sobre trilha `surface-2`. Cartão inteiro é o alvo de toque. Sem capa comercial, sem foto, sem autor/nota/download; a coruja é decorativa para leitor de tela. Tocar num cartão vai direto para Configurar Leitura, sem tela de visão geral intermediária (G-NI-07); "+ Novo texto" vai para Importar; atalhos do topo vão para Progresso/Relatório e Apoie.
- **Progresso absoluto em trechos (G-PA-01..10, aprovado em 2026-12-12; semântica em `PRODUCT.md` §5.2).** Unidade é o trecho (D-11), nunca "capítulo"; sem zero à esquerda; ordem única absoluto → porcentagem; nunca "faltam/restam X trechos", meta ou 0%; % travada em 1–99% durante a leitura e ausente no terminado ("Leitura terminada · 40 de 40 trechos"); barra na fração exata concluídos/total, com mínimo visível quando há trecho lido e nunca cheia antes do fim, sem animação (reduced motion: nenhuma transição). Estado é **por texto**, não por prateleira. Ordem de corte quando o espaço aperta: 1º sai o tempo, 2º a frase quebra no ponto desenhado, 3º o cartão cresce; absoluto e % nunca saem, nunca truncam e nunca descem de 15 sp.
  - **Continuar lendo (cartão largo):** título → "12 de 200 trechos lidos · 6%" → tempo → barra (12 dp). Tempo só quando a estimativa for menor que 60 min (G-PA-10): em andamento "~11 min restantes"; aberto sem trecho concluído "Você parou no trecho 1 de 40" sem %/barra, com "~20 min no total" se menor que 60 min.
  - **Meus textos (cartão vertical de 152 dp):** sem tempo; bloco de metadados desenhado em 2 linhas ancorado na base e barra de 8 dp abaixo, barras alinhadas e mesma altura na prateleira — em andamento "18 de 40 trechos" / "lidos · 45%"; aberto "Você parou no" / "trecho 1 de 40" sem barra; não iniciado "Não começou" / "40 trechos" sem barra; terminado "Leitura terminada" / "40 de 40 trechos" com barra cheia. Painel da coruja de 72 dp de altura no desenho com faixa; com os tokens reais do cartão (respiro e título atuais, condição C2 do protótipo v3) a altura fica em torno de 232 dp — não encolher respiro/fonte para perseguir os 220 dp do desenho. Total de 3 dígitos ou com milhar pode quebrar para 3 linhas e a prateleira inteira cresce, mantendo as barras alinhadas na base.
  - **Textos prontos:** não iniciado em uma linha ancorada na base, "6 trechos · ~5 min" (singular: "1 trecho · ~1 min"), sem barra; começado/aberto/terminado igual a Meus textos, sem tempo.
  - **Estreito e fonte grande:** em telas de 320–359 dp o cartão largo reduz o painel, a frase quebra em 2 linhas no ponto desenhado ("18 de 40 trechos" / "lidos · 45%") e o tempo sai; abaixo de 320 dp o cartão largo empilha (painel vira faixa no topo, metadados em largura total). A partir de escala de fonte ≥ 1,5 as prateleiras viram lista de 1 coluna em largura total, sem perder textos nem ordem; o Continuar lendo empilha, a frase quebra em 2 linhas e o tempo sai. A 200% nenhuma frase de progresso trunca nem sobrepõe a barra (UX-18).
  - **Leitor de tela:** um nó semântico por cartão, título → progresso → tempo, frase completa — em andamento "[Título]. 18 de 40 trechos lidos, 45 por cento. Cerca de 11 minutos restantes." (tempo só onde aparece); não iniciado "[Título]. Ainda não começou. 40 trechos." (frase completa mesmo onde o visual encurta); aberto "[Título]. Você parou no trecho 1 de 40."; terminado "[Título]. Leitura terminada. 40 de 40 trechos."; pronto não iniciado "[Título]. 6 trechos, cerca de 5 minutos." A barra e o painel são decorativos para o leitor de tela; estado nunca é dito só pela cor.
- Densidade: exceção limitada a esta tela registrada na §1 (prateleiras roláveis, 1 tarefa, sem destaques concorrentes além de `primary`).
- Estados:
  - Vazio (sem textos do usuário): cartão calmo com a coruja preta e a frase "Nenhum texto por aqui ainda. Que tal começar por um texto pronto?" + prateleira Textos prontos; sem culpa, sem contador e sem ilustração chamativa. A saída ("+ Novo texto" e textos prontos) nunca some.
  - Busca sem resultado: "Não encontrei esse texto. Tente outro nome ou veja os textos prontos." em cartão calmo, sem vermelho, com caminho de volta (limpar a busca / voltar a "Todos").
  - Carregando: skeleton estático no formato novo (busca, chips, prateleira, cartões), sem pulsar.
  - Erro (só se o armazenamento local falhar): "Não consegui abrir sua biblioteca. Tente de novo." em `error-bg`/`error-text`, sem título vermelho e sem ícone de alerta + botão "Tentar de novo".
  - Offline: igual ao online — tudo é local (F-09).

### 4.3 Importar (F-02)

**Objetivo:** trazer um texto para dentro do app em 4 toques no primeiro uso. Tela intermediária legível do redesign v2 (issue #30, PDF págs. 7–8): bege, título serifado, cartões claros e pílulas pretas, sem imagem atrás das escolhas e sem mascote inteiro.

Wireframe textual:

```text
Voltar (terracota)
Importar (serifada)
De onde vem o texto?

[ ícone  Colar texto            ]
[        Colar um texto copiado]
[ ícone  Abrir PDF      Escolhido ]  (escolhida: cartão preto)
[        Um arquivo do aparelho ]
[ ícone  Foto da página         ]
[        Fotografar uma página  ]
[ ícone  Texto pronto           ]
[        Um dos textos do app   ]

PDF de 2 colunas: a ordem de leitura não é garantida.
Fotografar a página costuma funcionar melhor.

[ Continuar ]  (pílula preta de 56 dp, fixa no rodapé)

— depois de continuar —

Voltar (terracota)
Confira o texto (serifada)
Título
[ campo editável ]
Prévia
[ cartão claro com as primeiras linhas ]
( 128 palavras · 2 trechos )  (pílula preta)
O texto é dividido em trechos curtos. Você lê um de
cada vez, no seu ritmo.

[ Voltar ]  [ Continuar ]
```

- Conteúdo: 4 cartões grandes com ícone e rótulo pt-BR — Colar texto ("Colar um texto copiado") / Abrir PDF ("Um arquivo do aparelho") / Foto da página ("Fotografar uma página", OCR básico) / Texto pronto ("Um dos textos do app"). Tocar num cartão só escolhe a origem: o cartão fica preto (`primary`/`primary-text`; no escuro, pílula creme) e diz "Escolhido" em texto, nunca só pela cor; "Continuar" (pílula de 56 dp no rodapé) executa a origem escolhida e fica desabilitado em tom neutro enquanto nenhum cartão estiver selecionado. A limitação do PDF de 2 colunas é dita já nas origens ("PDF de 2 colunas: a ordem de leitura não é garantida. Fotografar a página costuma funcionar melhor."). Texto pronto abre o catálogo nos mesmos cartões claros; tocar num texto do catálogo vai à prévia.
- Prévia ("Confira o texto"): "Voltar" terracota no topo e no rodapé (secundário claro) descarta o rascunho e volta à Home/Biblioteca; título editável com rótulo acima do campo (raio de campo, fundo `surface`); na colagem, campo "Texto" com o mesmo desenho; prévia das primeiras linhas em cartão claro com rótulo "Prévia"; **linha da prévia (G-PA-03, issue #22)** em pílula preta: "128 palavras · 2 trechos" (singular/plural e milhar pt-BR), só depois da divisão em trechos — durante "Lendo seu arquivo…" nenhuma contagem, nunca "0 trechos" nem número provisório; sem % e sem barra; frase calma "O texto é dividido em trechos curtos. Você lê um de cada vez, no seu ritmo."; "Continuar" primário ao lado do "Voltar" (empilham a fonte grande) leva a Configurar Leitura. No PDF importado, o aviso de 2 colunas e "Fotografar a página" continuam na prévia.
- Estados:
  - Carregando: "Lendo seu arquivo…" com barra estática (sem pulsar).
  - Erro de OCR sem texto legível: "Não consegui ler essa foto. Tente com mais luz, com a página reta, ou cole o texto." + "Tentar outra foto" / "Colar texto".
  - PDF só-imagem: mesma mensagem, com opção de fotografar a página.
  - PDF corrompido ou ilegível: erro claro, sem quebrar o app, volta à Home/Biblioteca.
  - Sair antes de confirmar descarta o rascunho silenciosamente, sem mensagem de culpa.
  - Limitação honesta (C-02): em PDF de 2 colunas, a ordem de leitura não é garantida no MVP; a mensagem em Importar diz isso e oferece a alternativa de fotografar a página.
- Arrastar e soltar na web (issue #70): ao arrastar um arquivo sobre Importar, um painel calmo cobre a tela com margem de grade (8 px), fundo `surface-2` com opacidade 0,94, borda `accent` de 2 dp, raio de cartão (20 dp) e o texto "Solte para importar" em título de cartão — sem piscar, sem animação e sem bloquear o seletor, que continua sendo o caminho completo. Os valores vivem nos tokens `ImportLayout.dropOverlayAlpha` e `ImportLayout.dropOverlayBorderWidth` (`src/core/design/import_layout.dart`), nunca literais no widget.

### 4.4 Configurar Leitura (F-03, F-04, F-05)

**Objetivo:** ajustar a leitura em 1 tela, sem rolagem longa, com prévia ao vivo (UX-12). Tela intermediária legível do redesign v2 (issue #30, PDF pág. 8): "Voltar" terracota acima do título serifado, cartão do texto com a coruja preta pequena sobre painel de apresentação, rótulos de grupo à esquerda em semibold, chips selecionados pretos e claros os demais (alvos de 52 dp), interruptores com rótulo em texto e "Começar a ler" em pílula preta de 56 dp fixa no rodapé.

Wireframe textual:

```
Voltar
Configurar Leitura (serifada)
[ coruja | Título do texto · tamanho em trechos ]

Duração
[ 5 min ] [ 10 min ] [ 15 min ]

Fonte de leitura
[ Padrão ] [ Para dislexia ]

Tamanho da letra (prévia ao vivo)
[ A− ]  [ prévia ao vivo ]  [ A+ ]

Espaçamento
[ Normal ] [ Largo ]

Voz [ ligada ]
Velocidade [ 0,75× ] [ 1× ] [ 1,25× ] [ 1,5× ]

Modo foco [ desligado ]
Mostrar só um parágrafo por vez.

[ Usar meus ajustes de sempre ]  (só se houver preferência salva)

[ Começar a ler ]
```

- Conteúdo: duração 5/10/15 min (padrão 10); Fonte de leitura Padrão / Para dislexia; Tamanho da letra A−/A+ em pílulas claras com prévia ao vivo em cartão claro; espaçamento Normal/Largo; voz liga/desliga + velocidade 0,75×/1×/1,25×/1,5×; modo foco liga/desliga ("Mostrar só um parágrafo por vez"). **Cabeçalho do texto (G-PA-03, implementado na MR-05):** título + frase de progresso absoluto (retomada: "18 de 40 trechos lidos · 45%"; aberto sem concluído: "Você parou no trecho 1 de 40"; texto novo: "40 trechos · ~20 min no total"; terminado: "Leitura terminada · 40 de 40 trechos") + barra larga quando houver progresso. Nenhuma estimativa de quantos trechos cabem numa sessão.
- Padrões (D-10): 10 min, fonte Padrão, voz ligada, modo foco desligado.
- Ações: "Começar a ler" (primário, no rodapé) vai para Sessão. "Usar meus ajustes de sempre" só aparece se houver preferência salva.
- Estados:
  - TTS indisponível: "A voz do aparelho não está disponível. Você pode ler sem voz." + voz desligada; o resto funciona.
  - Sem preferência salva: o botão de ajustes salvos não aparece — não há estado de erro.

### 4.5 Sessão (F-03, F-04, F-05) — tela central

**Objetivo:** ler até o fim do bloco, com o tempo visível e o olho guiado.

Novo padrão visual (redesign v2, página 9 e escuro na página 12; issue #31): fundo sólido bege papel (escuro: marrom-preto), cartão de leitura claro, **sem mascote e nenhuma imagem atrás do texto**. Topo: "Sair", título do texto e "8 min"; barra de tempo terracota (escuro: marigold) + "8 min restantes"; "Trecho 19 de 40" sem zero à esquerda e sem percentual. Controles circulares Anterior / Pausar voz (Ouvir) / Próximo com ícone e rótulo pt-BR visível abaixo (fonte grande empilha pílulas largas com ícone e rótulo dentro); "Pausar sessão" em pílula clara de 56 dp com borda.

```
Sair        A Cigarra e a Formiga        8 min
[ barra de tempo terracota ]
8 min restantes
Trecho 19 de 40
[ cartão: vizinho esmaecido / trecho atual com
  palavra destacada / vizinho esmaecido ]
( < )        ( || )        ( > )
Anterior   Pausar voz   Próximo
[ Pausar sessão ]
```

- Conteúdo: barra de tempo visual horizontal que esvazia + "X min restantes" em texto grande (UX-06); texto com a palavra destacada (karaokê) quando o TTS está ligado; modo foco: parágrafo atual nítido, demais esmaecidos só na cor, no mesmo tamanho — nunca invisíveis (UX-10, anti-padrão 15). **Rótulo de posição (G-PA-02, implementado na MR-05):** "Trecho 19 de 40" (15 sp, `text-muted`), sem % do texto e sem segunda barra — a Sessão diz onde a pessoa está; os cartões dizem quantos trechos já terminou, e os números diferem de 1 enquanto o trecho atual não termina. Sair de um trecho (avanço, resposta ou pular a Compreensão) conclui o trecho na marca d'água; voltar só move a posição. Tamanho de leitura segue a preferência (padrão 18 sp, A-/A+ até 24 sp, §3.3); os 21 sp da página 9 são o tamanho de renderização do protótipo.
- Ações: Play/Pausa, parágrafo anterior/próximo, "Pausar sessão". "Pausar sessão" salva parágrafo, palavra e tempo, e volta à Home/Biblioteca. Nenhuma animação nesta tela.
- Estados:
  - Carregando: "Preparando sua leitura…" (1 frase).
  - Fim do tempo: a voz para e aparece "Tempo da sessão terminado. Você pode continuar ou parar por aqui." + "Continuar mais 5 min" / "Terminar sessão".
  - TTS falha no meio: a voz para, o texto continua, aparece "A voz parou. Você pode continuar lendo sem voz." + "Tentar a voz de novo" (não bloqueia a leitura).
  - Sair no meio: salva parágrafo, palavra e tempo; a volta é pela prateleira "Continuar lendo", no mesmo ponto, sem recomeçar (UX-07).
  - Leitura sem voz: destaque desligado, avanço por parágrafo via botão.

### 4.6 Compreensão (F-06)

**Objetivo:** confirmar o que ficou do bloco, sem avaliar.

Wireframe textual:

```
Resumo do bloco
2 a 3 linhas com as primeiras
frases do bloco.

O que você achou deste trecho?

[ Entendi ]
[ Mais ou menos ]
[ Não entendi ]

[ Pular pergunta ]
```

- Conteúdo: ao fim de cada bloco (D-11), não só ao fim do texto. Resumo curto do bloco (2 a 3 linhas, por extração das primeiras frases — sem IA) + 1 pergunta. Respostas grandes: "Entendi" / "Mais ou menos" / "Não entendi" — ou múltipla escolha curta. "Pular pergunta" sempre visível, mesmo tamanho, sem penalidade (UX-08).
- Ações: tocar uma resposta ou "Pular pergunta". Depois de responder ou pular, volta sozinha à Sessão no próximo bloco, sem tela de "Certo/Errado" (UX-09).
- Estados:
  - Sem pergunta pronta: só o resumo + as 3 respostas + "Pular pergunta".
  - Sem resumo pronto: só a pergunta (fallback C-05 — nunca um resumo inventado).
  - Responder nunca falha (tudo local). Sair antes deixa o bloco "sem resposta"; a pergunta pode reaparecer depois, sem cobrança.
  - **Decidido no gate de 2026-12-10 (C-01):** a pergunta é sempre pulável, sem exceção.

### 4.7 Pausa (F-05)

**Objetivo:** respirar entre sessões, sem obrigação e sem contador.

Pausa imersiva (redesign v2, página 10; issue #31): degradê calmo bege/creme, título serifado display alinhado à esquerda, sugestão em texto, coruja de olhos fechados (`mascote-coruja-pausa.svg`) sobre halo claro com respiro calmo (reduced motion para tudo) e barra branca flutuante fixa embaixo com as frases de trechos, a barra de progresso e os dois botões.

```
Respire. Você já leu bastante.
Pausa sugerida de 1 minuto, sem obrigatoriedade.
        [ coruja de olhos fechados ]
[ barra branca flutuante:
  Você leu 3 trechos nesta sessão
  No texto: 19 de 40 trechos lidos · 48%
  [ barra de progresso ]
  [ Voltar a ler ]
  [ Terminar por hoje ] ]
```

- Conteúdo: "Respire. Você já leu bastante.", pausa sugerida de 1 minuto sem obrigatoriedade. Confirmação calma na barra flutuante — "Você leu 3 trechos nesta sessão" (trechos distintos concluídos na sessão, só se ≥ 1; omitida se zero, nunca "Você leu 0 trechos") + "No texto: 19 de 40 trechos lidos · 48%" (% travada em 1–99% durante a leitura, sem zero à esquerda, nunca "faltam/restam") + barra de progresso terracota (escuro: marigold) quando houver progresso; variantes de posição/terminado conforme `PRODUCT.md` §5.2. Sem pontos, som, confete ou Apoie nesta tela. A coruja é decorativa para o leitor de tela; título, frases e sugestão são um cabeçalho semântico só.
- Ações: "Voltar a ler" (pílula primária de 56 dp) ou "Terminar por hoje" (pílula clara de 56 dp com borda), sempre visíveis na barra flutuante, mesmo a 200% de fonte (o conteúdo acima rola). Sair da tela equivale a "Terminar por hoje".
- Estados: sem som, sem contador, sem obrigação. Não há erro nem carregamento.

### 4.8 Progresso/Relatório (F-07)

**Objetivo:** ver o que foi lido, sem culpa e sem número vermelho.

Wireframe textual:

```
Seu progresso

Minutos lidos nesta semana: 42
Textos terminados: 3

Respostas:
  Entendi: 5
  Mais ou menos: 2
  Não entendi: 1
  Sem resposta: 1

Dias com leitura: ● ● ○ ● ○ ○ ○

[ Compartilhar relatório simples ]
[ Apagar meus dados ]
```

- Conteúdo (MR-09, issue #8; gates G-MR09-01..05 aprovados pelo Ruan em 2026-12-17 como recomendado): título serifado "Seu progresso" + "Seu ritmo, sem cobrança."; cartões "Esta semana" (minutos da janela móvel de 7 dias incluindo hoje, sem barra da semana nem meta) e "Textos terminados" (desde sempre); seção "Leituras em andamento" só com texto em andamento (título + "19 de 40 trechos lidos · 48%" + barra, coruja preta pequena como na Home), leitura mais recente primeiro, sem numeração, sem ordenar por %, **sem total somado de trechos da semana** e card sem navegação; a seção some inteira quando nada está em andamento, sem frase de vazio. Aberto sem trecho concluído e não iniciado não entram; terminado conta em "Textos terminados". Depois "Como foi a compreensão" (contagem desde sempre, sem cor por resposta nem % de acerto; some até a primeira resposta exibível) e "Dias com leitura" (7 círculos da janela, inicial do dia e "hoje" em texto, sem vermelho nem sequência).
- Ações, nesta ordem: seção "Como posso te chamar" para editar/apagar o nome opcional (mesmo campo do Onboarding, "Salvar nome" só quando muda, "Apagar nome" com confirmação simples e frases calmas de sucesso/falha); "Compartilhar relatório simples" em pílula primária de 56 dp (só por toque explícito, some no estado vazio; o texto não leva nome, títulos, trechos nem conteúdo; cancelar é silêncio) e "Apagar meus dados" em pílula secundária clara de 56 dp, nunca vermelho (sempre visível, confirmação em 2 passos listando textos importados, progresso, sessões, respostas, nome e ajustes de leitura; prontos resetados e Onboarding sem reaparecer — UX-20).
- Estados:
  - Vazio: "Você ainda não terminou nenhuma sessão. Quando terminar a primeira, ela aparece aqui."
  - Falha no compartilhamento: "Não consegui abrir o compartilhamento. Tente de novo."
  - Sem vermelho, sem "falhou", sem zerar por dia sem leitura (UX-15).

### 4.9 Apoie (F-08)

**Objetivo:** deixar apoiar quem quer, sem interromper quem não quer.

Wireframe textual:

```
Apoie o projeto

O Meu Ritmo é grátis. Se ele te
ajuda, você pode apoiar com
qualquer valor, uma única vez.

Apoiar é opcional. Nada muda no
app se você não apoiar.

[ Apoiar com Pix ]
[ Apoiar no Apoia.se ]
```

- Conteúdo: explicação curta, botões "Apoiar com Pix" / "Apoiar no Apoia.se", valor livre, frase "Apoiar é opcional. Nada muda no app se você não apoiar."
- Ações: tocar um botão abre o link externo no navegador do sistema. Sem selo, troféu, distintivo ou desbloqueio ao voltar (anti-padrão 5; UX-14).
- Estados:
  - Link externo falha: "Não consegui abrir o link. Copie a chave Pix abaixo." + chave visível.
- Regras de colocação (UX-13): acessível da Home/Biblioteca e do Progresso/Relatório, nunca como pop-up, nunca ao fim de sessão, nunca como banner de upsell.

## 5. Estados — regra geral

Para cada tela onde se aplica, os estados são: vazio, carregando, erro, sucesso e offline. Carregamento usa skeleton estático, sem pulsar. Erros explicam o que fazer, sem culpar a pessoa, e oferecem um caminho (tentar de novo, colar o texto, fotografar a página). Offline é igual a online no MVP, porque tudo é local (F-09). Sucesso é confirmação calma, sem som, sem animação comemorativa, sem confete.

## 6. Acessibilidade — WCAG 2.2 AA

- Contraste: texto normal ≥ 4,5:1; texto grande ≥ 3:1; componentes e foco ≥ 3:1. QA deve medir os pares finais com ferramenta (UX-02; R-UX-02).
- Foco visível: anel `focus-ring` de 3 px, deslocamento de 2 px, em todo elemento interativo; no escuro, `focus-ring-dark` (alias de `primary-dark`); a ordem de foco segue a ordem visual.
- Reduced motion: respeitar o sistema (`MediaQuery.accessibleNavigation` / `disableAnimations`). Com reduced motion ligado: nenhuma transição animada, skeleton sem pulsar, barra de tempo muda por salto discreto. Com desligado: transições de no máximo 200 ms, só opacidade (UX-04).
- Sem piscar, cintilar ou pulsar. A palavra destacada muda de fundo 1 vez por palavra, sem transição de cor.
- Som: nenhum som automático. O TTS só começa com toque em Play (ou em "Começar a ler" com a voz ligada, por escolha explícita). Sem som de acerto, erro, conquista ou notificação (UX-05).
- Texto é texto real, nunca imagem de texto. Botões de ícone têm rótulo em pt-BR (UX-19).
- Fonte do sistema respeitada até 200%, sem cortar ou sobrepor texto (UX-18). A frase de progresso em trechos é um nó semântico completo ("18 de 40 trechos lidos, 45 por cento"), a barra é decorativa para o leitor de tela e a ordem de foco segue a ordem visual (ver §4.2).
- Nenhum gesto obrigatório: tudo tem botão equivalente; sem toque duplo nem pressionar-e-segurar.
- 1 tarefa por tela.
- Em cada grupo/tela, no máximo 3 a 4 ações principais visíveis por vez; listas mostram no máximo 3 cartões por lista na vista inicial e expandem na própria tela (ver §4.2), sem competir com a ação primária. Exceção de densidade limitada à Home/Biblioteca (busca + chips + prateleiras roláveis, 1 tarefa) registrada na §1 — não se estende às demais telas.
- Linguagem simples, sem jargão e sem linguagem clínica; ação destrutiva com confirmação em 2 passos.

## 7. Anti-padrões — proibição

Os 15 itens abaixo são proibição em `DESIGN.md`. Qualquer item presente em protótipo, tela ou texto reprova em QA de design.

1. Vermelho vivo, laranja de urgência ou verde neon.
2. Animação piscando, pulsando, girando, bounce ou comemorativa (confete etc.).
3. Contador regressivo com números grandes piscando ou som de "tempo acabando".
4. Gamificação punitiva (perder pontos/vida, zerar sequência, vermelho por dia sem leitura, ranking).
5. Selo, troféu, distintivo ou nível por apoiar.
6. Texto justificado, itálico longo, caixa alta em frase inteira, fonte decorativa ou condensada em leitura.
7. Fundo branco puro #FFFFFF em leitura, preto puro #000000 no escuro.
8. Mais de 1 destaque visual por tela.
9. Pop-up/modal de upsell, banner "Assine" ou interrupção ao fim da sessão para pedir apoio.
10. Linguagem clínica ("seu TDAH", "déficit", "sintoma", "tratamento", "terapia", "paciente") — usar "sua leitura", "seu ritmo", "seu foco".
11. Mais de 2 cores de destaque por tela, gradiente colorido em fundo de leitura.
12. Imagem de texto, contraste menor que 4,5:1, texto cinza-claro sobre creme.
13. Onboarding com mais de 3 passos, tutorial obrigatório, coleta de dados antes da primeira leitura — única exceção: o nome/apelido opcional local da saudação no passo 3 (D-06), pulável sem custo, só no aparelho, sem conta/envio; qualquer outro dado, ou nome obrigatório, continua proibido.
14. Notificação ou lembrete com cobrança ("Você ainda não leu hoje!") ou badge vermelho — fora do MVP.
15. Esmaecimento que esconda por completo o resto do texto no modo foco.

## 8. Critérios UX (UX-01..UX-20, da Luna)

- **UX-01** Home/Biblioteca → Sessão em no máximo 3 toques (texto existente); novo importo em 4 toques, aceito só no primeiro uso.
- **UX-02** Contraste ≥ 4,5:1, medido por ferramenta.
- **UX-03** Alvos ≥ 48×48 dp; primários e respostas ≥ 56 dp.
- **UX-04** Reduced motion ligado = nenhuma animação.
- **UX-05** Nenhum som sem toque; TTS só por ação explícita.
- **UX-06** Barra de tempo visível do início ao fim + tempo restante em texto.
- **UX-07** Sair da Sessão salva posição e tempo; "Continuar lendo" reabre no mesmo ponto.
- **UX-08** Compreensão sempre com "Pular pergunta" visível, mesmo tamanho, sem alterar cor, contagem ou progresso.
- **UX-09** Compreensão nunca mostra "Certo/Errado", nota, vermelho ou som.
- **UX-10** Modo foco esmaece sem esconder.
- **UX-11** Texto nunca justificado, em caixa alta ou itálico total.
- **UX-12** Configurar Leitura mostra prévia ao vivo.
- **UX-13** Apoie nunca é pop-up nem aparece ao fim de sessão.
- **UX-14** Apoiar não desbloqueia função nem selo.
- **UX-15** Progresso sem vermelho, sem "falhou" e sem zerar por dia sem leitura.
- **UX-16** Nenhuma tela pede idade, diagnóstico ou e-mail antes da primeira leitura; o único pedido permitido é o nome/apelido opcional local do passo 3 do Onboarding (D-06), com "Prefiro não dizer" sempre visível, vazio entrando sem nome e sem pergunta repetida.
- **UX-17** Os estados da seção 5 existem para cada tela onde se aplicam.
- **UX-18** Fonte do sistema a 200% sem cortar ou sobrepor.
- **UX-19** Botão de ícone com rótulo em pt-BR; texto real.
- **UX-20** "Apagar meus dados" em Progresso/Relatório, confirmação em 2 passos, apaga dados locais.

## 9. Conflitos com a PO (C-01..C-05) — estado

- **C-01 Pergunta por bloco × baixa pressão:** pergunta sempre pulável, sem nota (UX-08/UX-09). **Decidido pelo Ruan no gate de 2026-12-10, conforme a recomendação do Arquiteto.** Não reabrir.
- **C-02 PDF de 2 colunas na ordem certa × OCR básico:** MVP = PDF de 1 coluna primeiro; 2 colunas é limitação conhecida, com mensagem honesta em Importar se a ordem sair errada. **Decidido pelo Ruan no gate de 2026-12-10, conforme a recomendação do Arquiteto.** Registrado em `PRODUCT.md` como: "PDF de 2 colunas: ordem de leitura não garantida no MVP".
- **C-03 "Recompensa imediata" × sem gamificação punitiva:** recompensa = confirmação calma ao fim ("Você leu X min"), sem pontos, som ou animação. Não reabrir.
- **C-04 Relatório para acompanhante × LGPD/crianças:** só gerado e compartilhado por toque explícito, no aparelho, sem envio automático e sem conta; "Apagar meus dados" sempre visível. Não reabrir.
- **C-05 Resumo simples por bloco × IA fora do MVP:** resumo por extração (primeiras frases); fallback = só a pergunta, sem resumo inventado. Não reabrir.

## 10. Testes de usabilidade sugeridos (sem prometer participante)

Roteiro de 5 tarefas, observar sem ajudar, depois 3 perguntas abertas + 1 sobre cansaço: (1) abrir e ler um texto pronto; (2) importar PDF/foto; (3) ligar modo foco e voz e pausar; (4) responder 1 pergunta e pular a seguinte; (5) fechar no meio e voltar.

Pronto qualitativo: completa as 5 sem ajuda, não se perde, entende a barra de tempo, não se sente avaliada, retoma a sessão. Se 2 ou mais pessoas travarem no mesmo ponto, volta para UX antes da implementação.

Nenhum participante é prometido neste documento. A esposa do Ruan é disponibilidade, não compromisso. Casos sem participante: fonte a 200%, reduced motion, TTS indisponível, modo escuro, sem internet.

## 11. Riscos de design

- **R-UX-02** Tokens são proposta a medir: QA mede contraste e testa fonte a 200% antes do gate.
- **R-UX-03** OCR básico pode frustrar no primeiro uso: a mensagem de erro de Importar é parte do MVP.
- **R-UX-04** Resumo por extração pode sair truncado: fallback C-05.
- **R-UX-05** Validação pedagógica depende de terceiros: não prometer participação nem prazo.

## 12. Landing page — superfície de design (FASE 2)

**Estado validado (copy final v5, 2026-12-16):** a landing segue a copy final validada pelo Ruan em 2026-12-16 (PDF final limpo, 17 páginas; textos em `factory/PO-LANDING-V5-COPY.md`): 11 seções + Perguntas frequentes, com o mascote coruja em SVG. Esta seção é a **especificação canônica** da landing: paleta, tipografia, hero, seções, motion e acessibilidade da página valem daqui; os textos voltados ao usuário valem da copy final v5. O `landing/README.md` apenas resume a implementação e aponta para esta seção — não é fonte concorrente; em divergência entre o README e esta seção, vale esta seção e o README é corrigido. As regras de baixa estimulação continuam: 1 ideia por seção, 1 ação principal por seção, nenhum anti-padrão 1–15, nenhuma linguagem clínica (§7) e nenhuma linguagem interna na página renderizada (sem "[a definir]", "nome de trabalho", "MVP", "paywall", "premium", "analytics" ou "Exemplo:"). Desktop e mobile usam exatamente os mesmos textos, na mesma ordem. A página é uma superfície de design, não uma tela do app: o escopo do app continua em `PRODUCT.md` §5.4.

**Stack e hospedagem (decisão do Ruan, 2026-12-15; detalhe técnico em `AGENTS.md` §12):** Astro + TypeScript com build estático, JavaScript mínimo só para o menu mobile (pedido do Ruan, 2026-12-16), hospedagem prevista na Vercel — **sem deploy ainda**: nenhum deploy, conta ou domínio foi criado nesta demanda; produção só com aprovação do Ruan. Esta decisão supera o plano original de GitHub Pages com HTML + CSS sem build (D-P2-01/D-P2-02, ver `AGENTS.md` §12.2).

**Relação com os tokens do app:** a paleta v4 desta seção vale **só para a landing**. Os tokens do app (§3.1/§3.2) foram reescritos na fundação da issue #27 a partir desta paleta; as telas adotam o padrão nas issues #28–#31, com mascote (`flutter_svg`) e serifada display (Noto Serif Display SemiBold 600) pelo gate da #27 aprovado em 2026-12-16.

### 12.1 Paleta v4 e tipografia da página

- **Paleta v4 (valores canônicos; implementados como variáveis CSS em `landing/src/styles/global.css`):** bege `#E9DFD0`; papel `#FAF6EE` (fundo da página); tinta `#1A1815`; texto `#2B2620`; secundário `#5C5246`; terracota `#92421C` (ação, links, foco); verde Android `#1E7A46` (só o ícone Android da seção Baixar, token `--verde-android`); marigold `#E89B1C` **só em decoração** — nunca em texto, botão ou estado; cartão `#FFFCF5`; linha `#DED2C0`; fantasma `#E2D6C4` (títulos decorativos); branco `#FFFFFF` (barra flutuante e botões das lojas); creme escuro `#D8D0C2`; destaque claro `#FFE9A8` (só dentro do quadro da Sessão, na palavra lida). Degradês bege/creme no hero e nos banners: `linear-gradient(160deg, #F3E9D7 0%, #E6D5B8 100%)` e `linear-gradient(160deg, #F6E8CF 0%, #EFE0C2 100%)`. Nada de vermelho vivo, laranja de urgência ou verde neon (anti-padrão 1); sem folha/floral copiado de referência — o fundo é degradê, cor e o mascote.
- **Modo claro só no lançamento (D-P2-06).** O modo escuro suave de §3.2 existe no app; na página, 1 versão, modo claro. Modo escuro na página é adendo posterior, por decisão do gate (C-P2-04).
- **Tipografia: serifada display nos títulos + Atkinson Hyperlegible no corpo.** Títulos (`h1`–`h3`, títulos fantasma) em serifada display; corpo, botões e textos de interface em Atkinson Hyperlegible. A fonte opcional OpenDyslexic não se aplica à página — é escolha de leitura dentro do app. Licença da Atkinson verificada em 2026-12-10 (SIL OFL 1.1; ver §3.3 e `AGENTS.md` §4); nenhuma fonte é distribuída sem cumprir as condições da licença.
- **Fontes auto-hospedadas, com gate de upload.** As duas famílias serão auto-hospedadas com `@font-face` local — nunca CDN de fonte (carregar fonte de terceiro envia o IP do visitante a esse terceiro, incompatível com D-P2-03). Como binários não viajam pelo snapshot-push do conector, os arquivos entram depois, via upload pela interface web do GitHub pelo Ruan (precedente MR-05). **Até lá, a página usa pilha de fontes do sistema** (serifada do sistema nos títulos, sans legível do sistema no corpo), com os nomes das famílias finais já à frente das pilhas, de modo que a troca seja só adicionar os arquivos e o `@font-face`.
- **Escala da página (web; a página pode ser maior que o app, a hierarquia não muda; pisos fluidos da correção mobile da issue #63, 2026-12-18):** título do Hero `clamp(2,125rem, 9vw, 4,75rem)`; título de seção e do Apoie `clamp(1,75rem, 7vw, 3,5rem)`; título do Baixar `clamp(2rem, 8vw, 4rem)`; título do Rodapé `clamp(1,625rem, 6,5vw, 3rem)`; título fantasma decorativo `clamp(2,75rem, 16vw, 11rem)`; corpo 18 px (1,125rem), altura de linha 1,6; introdução de seção 19 px (1,1875rem); linha com no máximo ~65 caracteres. Os pisos dos `clamp()` são baixos o bastante para o tamanho acompanhar a largura já a 320 px, sem título cortado nem rolagem horizontal; `text-size-adjust: 100%` no `html` impede o navegador interno de inflar o texto. Em telas de até 32rem (512 px): corpo e introdução a 17 px (1,0625rem), respiro de seção `clamp(3rem, 12vw, 4,5rem)` e margem lateral fluida (coluna `min(70rem, 100% - clamp(2rem, 8vw, 2,5rem))`). A trava estática `npm run check:responsive` (`landing/scripts/check-responsive.mjs`) falha se voltar piso alto de `clamp()` ou sumir o `text-size-adjust`. Parágrafos nunca justificados, nunca itálico longo, nunca caixa alta em frase inteira (anti-padrão 6); caixa alta só em rótulos curtos (eyebrow), com espaçamento entre letras.

### 12.2 As 11 seções + Perguntas frequentes — regras de desenho

- **Ordem (copy final v5):** Hero → O que o Meu Ritmo faz → Para quem é → Como funciona → As telas → Grátis → Apoie o projeto → Privacidade → Bom saber → Perguntas frequentes (5 perguntas, em `<details>` nativo, sem JavaScript) → Baixar → Rodapé. Sem reordenar e sem fundir. Eyebrows sem numeração de seção (a numeração 01–04 é só o percurso Importar · Ajustar · Ler · Confirmar e pausar).
- **Cabeçalho e Hero — degradê + mascote.** Cabeçalho com símbolo da coruja + "Meu Ritmo" e navegação (Como funciona · Para quem é · Privacidade · Perguntas frequentes). Hero com fundo em degradê bege/creme, mascote coruja em SVG (decorativo, `aria-hidden`, sem texto sobre ele), eyebrow "Leitura guiada · Foco · Compreensão", headline serifada "Terminar um texto, no seu ritmo.", corpo da copy final, barra branca flutuante com os 4 passos (Importar · Ajustar · Ler · Confirmar e pausar), ação "Ver como funciona" (âncora para Como funciona) e linha de confiança "Grátis · Sem assinatura · Sem conta obrigatória". Sem botão de baixar no Hero: a seção Baixar é o único chamado para baixar.
- **Mascote coruja:** SVG em linha, decorativo (`aria-hidden`), presente onde a pessoa chega (hero) e em aparições estáticas nas demais seções (banner, split, cards, Baixar, Rodapé); onde a pessoa lê ou escolhe, fica quieto — ver motion em §12.3. Sem folha/floral de referência e sem texto sobre o mascote.
- **Para quem é (seção 3):** introdução e 3 cartões com os textos da copy final (criança sempre com um adulto por perto), etiquetas "Sem nota · Sem culpa · Com adulto por perto" e fecho "O Meu Ritmo não diagnostica, não trata e não promete melhora. Ele existe para uma coisa: ajudar você a terminar um texto, no seu ritmo."
- **As telas (seção 5) — no máximo 3 quadros** (Home/Biblioteca, Sessão, Compreensão), como representações estáticas com o texto alternativo da copy final (`role="img"` + `aria-label`) e legenda visível por quadro — não capturas do app. Botões dentro dos quadros: Continuar, Pausar e Pular pergunta. Os 3 quadros têm o mesmo tamanho e o mesmo peso. Sem carrossel, sem autoplay, sem animação entre quadros. Fecho com o percurso completo (Onboarding · Importar · Configurar Leitura · Pausa · Progresso/Relatório · Apoie) nos termos da copy final.
- **Bom saber (seção 9) — o mesmo formato visual das outras seções** — não formato menor, não nota de rodapé, não caixa de erro. Eyebrow "Bom saber", título "O que funciona melhor — e as alternativas." e os 5 itens da copy final (PDF em uma coluna, Foto da página, Resumo de cada trecho, Voz de leitura, Seu progresso no aparelho), entre Privacidade (8) e Perguntas frequentes/Baixar. Como funciona tem âncora para esta seção ("Veja as dicas de leitura mais abaixo."). Os cards de Bom saber não têm movimento nenhum além do fade da seção (§12.3).
- **Botões inativos (Apoie e Baixar) — inativos de verdade:** sem `href`, sem navegação, fora da ordem de foco (elemento não interativo com `aria-disabled="true"`, sem `tabindex`), cursor `not-allowed`, sem sombra de clicável, sem data, sem contador, sem formulário de "avise-me" e sem linguagem interna. O botão não parece clicável. Quando o app for publicado, os botões passam a links reais — a troca é 1 estado, não redesenho (D-P2-04).
- **Botões das lojas: só na landing, desabilitados até a publicação.** Na seção Baixar (título "Leve o Meu Ritmo com você." e corpo da copy final, que começa "Em breve, o Meu Ritmo estará disponível nas plataformas digitais…"), botões com fundo cinza esmaecido (`creme-escuro`), ícone sem cor (`secundário`), cursor `not-allowed`, sem `href` e fora da ordem de foco; linha pequena "Em breve na" + nome da loja (Google Play, App Store), com contraste do texto ≥ 4,5:1 mesmo desabilitado. Na publicação, passam a botões brancos ativos ligados às páginas do app em cada loja, com os badges oficiais (Apple/Google, sem alterar — gate; binário via interface web se necessário). Botões das lojas nunca aparecem no app.
- **Apoie na página — sem campo de valor.** O valor é escolhido no Pix/Apoia.se, fora do app; os botões usam os rótulos finais "Apoiar com Pix" e "Apoiar no Apoia.se", inativos e sem destino inventado até os endereços serem ligados na publicação. Linha de apoio: "Você escolhe se apoia e quanto. Nada fica bloqueado para quem não apoia." Sem selo, troféu ou distintivo por apoiar (anti-padrão 5, UX-14). A seção nunca aparece como pop-up, banner ou interrupção (UX-13). O grátis é dito na cara (seção Grátis: "Grátis para ler. Sem pegadinha."), incluindo "Não é um teste gratuito: o uso principal não vira assinatura depois." e o destaque "Apoiar é opcional. Nada muda no app se você não apoiar."
- **Navegação simples; menu hambúrguer só no mobile (pedido do Ruan, 2026-12-16):** cabeçalho com marca e 4 links de âncora (os mesmos no rodapé), sem abas. No desktop os links ficam visíveis como antes; no mobile (≤ 44rem) um botão "Menu" (alvo de 56 px, `aria-expanded`/`aria-controls`, foco visível) abre os mesmos links em coluna, fecha ao escolher um item ou com `Esc` (foco volta ao botão) — é o único JavaScript da página, inline e mínimo; sem JavaScript, o botão some e os links ficam visíveis. Âncoras internas: navegação do cabeçalho/rodapé, Hero → Como funciona e Como funciona → Bom saber. Títulos fantasma decorativos (`aria-hidden`) não entram na ordem de leitura. **Rodapé:** símbolo da coruja + "Meu Ritmo", tagline "Terminar um texto, no seu ritmo.", percurso "Importar · Ajustar · Ler · Confirmar e pausar", os 4 links, "Desenvolvido por Ruan Valente." com somente o nome "Ruan Valente" linkado para o portfólio dele (sem URL visível e sem texto adicional de contato) e "© 2026 Meu Ritmo. Todos os direitos reservados."

### 12.3 Motion, responsivo, budgets e acessibilidade da página

- **Motion (baixa estimulação, só CSS; review da coruja de 2026-12-15 + fade por seção pedido pelo Ruan em 2026-12-16):** um único loop calmo na página, no hero — respiro de escala de 1 a 1,02 (no máximo 2%), origem na base (`transform-origin: 50% 100%`), ciclo de 3,6 s, `ease-in-out`, ida e volta; é a única animação infinita da página, nunca piscando ou pulsando. **Entrada das seções com fade suave ao rolar:** scroll-driven animations em CSS puro (`animation-timeline: view()`, `animation-range: entry 0% entry 35%`, só `opacity` de 0 a 1, ligado à rolagem), dentro de `@supports (animation-timeline: view())` e de `@media (prefers-reduced-motion: no-preference)` — sem suporte, sem JavaScript ou com reduced motion, nenhum estado escondido é aplicado e o conteúdo fica sempre visível no estado final. Todas as outras aparições do mascote são estáticas e não reagem a hover; nos cards não interativos de O que o Meu Ritmo faz e de Telas, só a coruja inclina −3° em `:hover`/`:focus-within` (200 ms) — o card não sobe, para não fingir clicabilidade. Botões e links sobem 2 px em hover e em foco (`:focus-visible`, anel de foco instantâneo). Transições de 200 ms (faixa aprovada: 120–240 ms), só `transform` e `opacity`; em Perguntas frequentes, o sinal `+` gira e a resposta surge com fade curto; scroll suave nas âncoras. Sem parallax, sem contador animado. Qualquer motion que exija JavaScript não entra: vira gate para o Ruan decidir.
- **Reduced motion desliga tudo:** `prefers-reduced-motion: reduce` desliga o loop do hero, o fade de entrada das seções, as transições, os deslocamentos de hover/foco e o scroll suave — comportamento instantâneo, coruja estática, conteúdo visível. Nenhuma informação depende do movimento.
- **Mobile primeiro e budgets:** reflow a 320 px sem rolagem horizontal; alvos de pelo menos 56 px; coluna de conteúdo com largura máxima de 70rem, centralizada. Build estático, JavaScript mínimo só para o menu mobile, sem islands, sem framework de UI, sem View Transitions, sem prefetch, sem analytics/cookies/rastreador (D-P2-03), sem modal nem formulário. Favicon da coruja (decisão do Ruan, 2026-12-16): SVG do mascote principal sobre fundo papel + `apple-touch-icon.png` 180×180 via upload pela interface web (binário) + `theme-color` bege; sem manifesto/PWA; SEO mínimo com a copy final v5 (`<title>` "Meu Ritmo — Terminar um texto, no seu ritmo" e a descrição da copy final v5).
- **HTML semântico e acessibilidade:** `lang="pt-BR"`, 1 `h1` (Hero), 1 `h2` por seção, listas reais (`ul`/`ol`) nos passos, nas listas e nos itens de Bom saber, marcos `main`/`footer`. Ordem de foco = ordem visual. Anel de foco de 3 px em terracota em todo elemento interativo. Contraste ≥ 4,5:1 em todo o texto nos pares da paleta v4 (texto/secundário sobre papel e bege, terracota sobre papel); o marigold, por ser só decorativo, nunca carrega texto nem estado. Mascote e títulos fantasma decorativos com `aria-hidden`; `alt`/texto real nos quadros da seção 5; título da página "Meu Ritmo — Terminar um texto, no seu ritmo" e descrição da copy final v5. Texto do sistema a 200% sem cortar ou sobrepor.

### 12.4 Critérios de UX da fase 2 (UX-P2-01..UX-P2-10, da Luna)

UX-P2-01 ordem das seções; UX-P2-02 1 ideia por seção, 1 ação principal por seção; UX-P2-03 estado inativo dos botões; UX-P2-04 Bom saber visível antes da decisão; UX-P2-05 nomes fixos das telas; UX-P2-06 paleta/tipografia desta seção (§12.1) e anti-padrões; UX-P2-07 mobile primeiro; UX-P2-08 sem invenção; UX-P2-09 acessibilidade da página; UX-P2-10 Apoie na página. O detalhe de cada critério está em `factory/UX-PHASE2-SPEC.md` §6.

### 12.5 Pendências e gates registrados — a DEV não decidiu nenhuma

C-P2-01..C-P2-06 ficam registradas como pendentes do Ruan, com o estado de cada uma em `PRODUCT.md` §16.3. Em 2026-12-16 o Ruan validou a copy final v5 da landing (PDF final limpo) e pediu o fade suave por seção ao rolar, implementado em CSS puro sem JavaScript (§12.3). Gates abertos, todos do Ruan: upload das fontes auto-hospedadas (§12.1) e dos badges oficiais das lojas (§12.2) via interface web; job de CI da landing via interface web (o workflow existente é do Flutter e o conector não escreve em `.github/workflows/`); confirmação dos Termos da Vercel Hobby × links de contribuição voluntária antes de ativar Pix/Apoia.se; endereços de apoio e das lojas ligados na publicação (até lá, botões inativos com os rótulos finais).
