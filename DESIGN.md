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
- Em cada grupo/tela, no máximo 3 a 4 ações principais visíveis por vez; listas mostram até 3 cartões por lista na vista inicial (ver §4.2).
- No máximo 1 destaque visual por tela.
- No máximo 2 cores de destaque por tela.
- Linguagem simples, sem jargão e sem linguagem clínica.
- Calma antes de encanto: nenhuma animação, som ou recompensa que distraia de ler.

**O que o design precisa provar:** uma pessoa cansada, distraída ou com dificuldade de leitura consegue abrir o app, encontrar o texto, começar a ler e terminar a sessão sem se perder, sem se assustar e sem se sentir avaliada.

## 2. Jornada e telas fixas

Jornada fixa, mesma grafia nos 3 arquivos:

**Home/Biblioteca → Importar → Configurar Leitura → Sessão → Compreensão → Pausa → Progresso/Relatório → Apoie**

A primeira abertura mostra ainda a tela **Onboarding** (1 tela, pulável). Não há tela de login no MVP.

Nomes fixos de telas (mesma grafia em `PRODUCT.md` e `AGENTS.md`): `Home/Biblioteca`, `Importar`, `Configurar Leitura`, `Sessão`, `Compreensão`, `Pausa`, `Progresso/Relatório`, `Apoie`, `Onboarding`.

Funcionalidades (F-01..F-09, mesmas de `PRODUCT.md`): F-01 Biblioteca, F-02 Importação, F-03 Leitor adaptativo, F-04 Modo foco, F-05 Sessão de foco, F-06 Compreensão leve, F-07 Progresso sem culpa, F-08 Apoie o projeto, F-09 Offline-first.

### 2.1 Definição de bloco (D-11)

**1 bloco = 1 parágrafo, limitado a ~120 palavras.** Parágrafo maior divide na frase mais próxima do limite, sem cortar frase. Parágrafo menor é 1 bloco. Título e cabeçalho não contam como bloco.

## 3. Tokens canônicos

### 3.1 Cores — modo claro (padrão)

| Token | Valor | Uso |
|---|---|---|
| `bg` | #F7F1E3 | Fundo da tela — creme quente. Nunca branco puro #FFFFFF em leitura. |
| `surface` | #FFFDF6 | Fundo de cartões e painéis. |
| `surface-2` | #EFE7D3 | Fundo secundário; fundo da barra de tempo. |
| `text` | #26241F | Texto principal. Contraste com `bg` superior a 12:1. |
| `text-muted` | #5C564A | Texto secundário. Contraste mínimo 4,5:1 com o fundo onde aparece. |
| `primary` | #33665A | Verde-azulado sereno. Botão primário, preenchimento da barra de tempo. |
| `primary-text` | #FFFFFF | Texto sobre `primary`. Contraste mínimo 4,5:1. |
| `highlight` | #FFE9A8 | Fundo da palavra lida (karaokê), com texto `text` (#26241F). |
| `focus-ring` | #1F4D44 | Anel de foco, 3 px. |
| `success-bg` / `success-text` | #E6F0E8 / #2F6B4A | Confirmação calma. |
| `error-bg` / `error-text` | #F7E6E1 / #8A3D2E | Erro suave, terracota escuro. Nunca vermelho vivo. |
| `warning-bg` / `warning-text` | #FBF0D3 / #6B5518 | Aviso suave. |
| `border` | #E3DAC2 | Borda de 1 px em vez de sombra forte. |
| `shadow` | 0 1px 2px rgba(38,36,31,0.08) | Sombra máxima permitida. Elevação quase nenhuma. |

### 3.2 Cores — modo escuro suave

Nunca preto puro #000000 no escuro. Nunca branco puro #FFFFFF em leitura.

| Token | Valor | Uso |
|---|---|---|
| `bg-dark` | #1E1E1A | Fundo da tela no escuro. |
| `surface-dark` | #2A2A25 | Fundo de cartões no escuro. |
| `text-dark` | #F2EEE3 | Texto principal no escuro. |
| `text-muted-dark` | #C9C2B0 | Texto secundário no escuro. |
| `primary-dark` | #7FB5A6 | Primário no escuro. |
| `focus-ring-dark` | igual a `primary-dark` | Anel de foco no escuro; alias do primário, sem valor novo. |
| `highlight-dark` | #5A4D1F | Fundo da palavra lida no escuro, com texto `text-dark` (#F2EEE3). |
| `error-text-dark` | #E8AFA3 sobre #3A2320 | Texto de erro no escuro. |

O modo escuro segue o sistema ou é opção em Configurar Leitura — decisão de implementação, o desenho não muda. Os pares finais de contraste devem ser medidos com ferramenta em QA (R-UX-02).

### 3.3 Tipografia

Fonte padrão: **Atkinson Hyperlegible**. Fonte opcional para dislexia: **OpenDyslexic** — como escolha do usuário, sem promessa de eficácia (a literatura sobre a eficácia de fontes para dislexia não é conclusiva; a escolha existe porque a pessoa pode preferir ler com ela, não porque o app garanta resultado).

**Licenças de fonte (T-05): verificadas em 2026-12-10 (MR-01), nas fontes oficiais (OFL.txt nos repositórios oficiais); o registro completo está em `AGENTS.md` §4.** A Atkinson Hyperlegible e a OpenDyslexic estão sob SIL Open Font License 1.1; a distribuição é permitida nas condições da licença — o aviso de copyright e o texto da licença acompanham os arquivos distribuídos, e uma versão modificada da OpenDyslexic não usa o Reserved Font Name "OpenDyslexic". Nenhuma fonte é distribuída sem cumprir estas condições; o empacotamento acontece na MR que introduzir a fonte no app (MR-05) ou na página (MR-12).

Escala em sp no Flutter (respeita a fonte do sistema):

| Elemento | Tamanho / altura de linha |
|---|---|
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
- Raio: cartões 16 px, botões 12 px, campo 12 px, destaque da palavra 4 px.
- Barra de tempo: altura 12 px, raio 6 px, preenchimento `primary`, fundo `surface-2`.
- Elevação quase nenhuma: borda de 1 px `border` em vez de sombra forte; sombra máxima conforme a tabela da seção 3.1.

### 3.5 Toque

- Alvo mínimo: 48×48 dp.
- Botão primário: altura mínima 56 dp.
- Respostas da Compreensão e botões 5/10/15 min: altura mínima 56 dp, largura total.
- Ícones no topo: área de 48×48 dp.
- Espaço mínimo entre alvos: 8 px.

## 4. Telas do MVP

### 4.1 Onboarding

**Objetivo:** dizer em uma tela o que o app faz, sem coletar nada e sem obrigar tutorial.

Wireframe textual:

```
[ Pular ]
Leia no seu ritmo.

Escolha 5, 10 ou 15 minutos.
Tudo grátis. Apoiar é opcional.

[ Começar ]
```

- Conteúdo: título "Leia no seu ritmo", duas frases curtas ("Escolha 5, 10 ou 15 minutos." / "Tudo grátis. Apoiar é opcional."), botão primário "Começar" e "Pular" visível.
- Ações: "Começar" ou "Pular" — ambas levam à Home/Biblioteca. Não reaparece depois da primeira abertura.
- Estados: não há carregamento nem erro. Não pede nome, idade, diagnóstico ou e-mail — nada é coletado antes da primeira leitura.
- Anti-padrão aplicado: onboarding longo (mais de 1 tela), tutorial obrigatório e coleta de dados antes da primeira leitura são proibidos (anti-padrão 13).

### 4.2 Home/Biblioteca (F-01)

**Objetivo:** encontrar um texto e continuar — em no máximo 3 toques até a Sessão, para texto existente (UX-01).

Wireframe textual:

```text
[Progresso]                         [Apoie]
Olá

Continuar de onde parei
[ Título do texto........ 40% — ~8 min restantes ]

Meus textos
[ Título A............... 25% — ~4 min restantes ]
[ Título B..............................  Lido  ]
[ Título C......................... ~5 min     ]
[ Ver todos ]

Textos prontos
[ Texto pronto 1................... ~5 min ]
[ Texto pronto 2................... ~2 min ]
[ Texto pronto 3................... ~4 min ]
[ Ver os 10 textos ]

[ + Novo texto ]
```

- Conteúdo: saudação neutra "Olá" (sem nome); cartão "Continuar de onde parei" só se houver sessão salva; lista "Meus textos" (título e estado: `Lido`, ou `X% — ~N min restantes` quando em progresso, ou `~N min` quando não iniciado; nunca `0%`); lista "Textos prontos" (~10 textos curtos em pt-BR, tempo `~N min`); botão primário "+ Novo texto" no rodapé; ações Progresso e Apoie no topo, com ícone discreto e rótulo visível.
- Listas longas: cada lista mostra no máximo 3 cartões na vista inicial; acima disso, link "Ver todos" (Meus textos) ou "Ver os N textos" (Textos prontos) expande a lista na própria tela, sem nova rota. A tela rola; não há badge, contador punitivo nem paginação.
- Estado vazio de "Meus textos": mantém o cabeçalho "Meus textos" com a mensagem "Você ainda não tem textos. Que tal começar por um texto pronto?" e mantém a lista "Textos prontos" visível; a saída ("+ Novo texto" e textos prontos) nunca some.
- Ações: tocar um texto vai para Configurar Leitura; "+ Novo texto" vai para Importar; ícones do topo vão para Progresso/Relatório e Apoie.
- Estados:
  - Vazio: "Você ainda não tem textos. Que tal começar por um texto pronto?" + lista de textos prontos + convite para importar.
  - Carregando: skeleton estático com paddings, alturas e espaçamentos do layout final, sem pulsar.
  - Erro (só se o armazenamento local falhar): "Não consegui abrir sua biblioteca. Tente de novo." em `error-bg`/`error-text`, sem título vermelho e sem ícone de alerta + botão "Tentar de novo".
  - Offline: igual ao online — tudo é local.

### 4.3 Importar (F-02)

**Objetivo:** trazer um texto para dentro do app em 4 toques no primeiro uso.

Wireframe textual:

```
Importar

[ Colar texto ]
[ Abrir PDF ]
[ Foto da página ]
[ Texto pronto ]

— depois de escolher —

Título [ campo editável ]
Prévia das primeiras linhas...
128 palavras

[ Voltar ]  [ Continuar ]
```

- Conteúdo: 4 cartões grandes — Colar texto / Abrir PDF / Foto da página (OCR básico) / Texto pronto. Depois da escolha: título editável, prévia das primeiras linhas, contagem de palavras, botões "Continuar" e "Voltar".
- Ações: escolher o cartão, confirmar com "Continuar" (vai para Configurar Leitura). "Continuar" fica desabilitado em tom neutro enquanto nenhum cartão estiver selecionado.
- Estados:
  - Carregando: "Lendo seu arquivo…" com barra estática (sem pulsar).
  - Erro de OCR sem texto legível: "Não consegui ler essa foto. Tente com mais luz, com a página reta, ou cole o texto." + "Tentar outra foto" / "Colar texto".
  - PDF só-imagem: mesma mensagem, com opção de fotografar a página.
  - PDF corrompido ou ilegível: erro claro, sem quebrar o app, volta à Home/Biblioteca.
  - Sair antes de confirmar descarta o rascunho silenciosamente, sem mensagem de culpa.
  - Limitação honesta (C-02): em PDF de 2 colunas, a ordem de leitura não é garantida no MVP; a mensagem em Importar diz isso e oferece a alternativa de fotografar a página.

### 4.4 Configurar Leitura (F-03, F-04, F-05)

**Objetivo:** ajustar a leitura em 1 tela, sem rolagem longa, com prévia ao vivo (UX-12).

Wireframe textual:

```
Configurar Leitura

Duração
[ 5 min ] [ 10 min ] [ 15 min ]

Fonte
[ Padrão ] [ Para dislexia ]

Tamanho [ A- ]  [ prévia ao vivo ]  [ A+ ]

Espaçamento
[ Normal ] [ Largo ]

Voz [ ligada ]
Velocidade [ 0,75× ] [ 1× ] [ 1,25× ] [ 1,5× ]

Modo foco [ desligado ]
Mostrar só um parágrafo por vez.

[ Usar meus ajustes de sempre ]  (só se houver preferência salva)

[ Começar a ler ]
```

- Conteúdo: duração 5/10/15 min (padrão 10); fonte Padrão / Para dislexia; tamanho A-/A+ com prévia ao vivo; espaçamento Normal/Largo; voz liga/desliga + velocidade 0,75×/1×/1,25×/1,5×; modo foco liga/desliga ("Mostrar só um parágrafo por vez").
- Padrões (D-10): 10 min, fonte Padrão, voz ligada, modo foco desligado.
- Ações: "Começar a ler" (primário, no rodapé) vai para Sessão. "Usar meus ajustes de sempre" só aparece se houver preferência salva.
- Estados:
  - TTS indisponível: "A voz do aparelho não está disponível. Você pode ler sem voz." + voz desligada; o resto funciona.
  - Sem preferência salva: o botão de ajustes salvos não aparece — não há estado de erro.

### 4.5 Sessão (F-03, F-04, F-05) — tela central

**Objetivo:** ler até o fim do bloco, com o tempo visível e o olho guiado.

Wireframe textual:

```
[ barra de tempo — esvaziando ]  8 min restantes

O parágrafo atual aparece aqui, com a
palavra lida destacada. Os demais
parágrafos aparecem esmaecidos.

[ ◀ ]  [ Play / Pausa ]  [ ▶ ]
[ Pausar sessão ]
```

- Conteúdo: barra de tempo visual horizontal que esvazia + "X min restantes" em texto grande (UX-06); texto com a palavra destacada (karaokê) quando o TTS está ligado; modo foco: parágrafo atual nítido, demais esmaecidos — nunca invisíveis (UX-10, anti-padrão 15).
- Ações: Play/Pausa, parágrafo anterior/próximo, "Pausar sessão". "Pausar sessão" salva parágrafo, palavra e tempo, e volta à Home/Biblioteca.
- Estados:
  - Carregando: "Preparando sua leitura…" (1 frase).
  - Fim do tempo: a voz para e aparece "Tempo da sessão terminado. Você pode continuar ou parar por aqui." + "Continuar mais 5 min" / "Terminar sessão".
  - TTS falha no meio: a voz para, o texto continua, aparece "A voz parou. Você pode continuar lendo sem voz." + "Tentar a voz de novo" (não bloqueia a leitura).
  - Sair no meio: salva parágrafo, palavra e tempo; a volta é por "Continuar de onde parei", no mesmo ponto, sem recomeçar (UX-07).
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

Wireframe textual:

```
Respire. Você já leu bastante.

[ Voltar a ler ]
[ Terminar por hoje ]
```

- Conteúdo: quase vazia — "Respire. Você já leu bastante.", pausa sugerida de 1 min sem obrigatoriedade.
- Ações: "Voltar a ler" ou "Terminar por hoje". Sair da tela equivale a "Terminar por hoje".
- Estados: sem som, sem animação, sem contador. Não há erro nem carregamento.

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

- Conteúdo: minutos lidos na semana, textos terminados, contagem por resposta (Entendi / Mais ou menos / Não entendi / Sem resposta), dias com leitura sem marca negativa.
- Ações: "Compartilhar relatório simples" (só por toque explícito; nada é enviado sozinho) e "Apagar meus dados" (sempre visível, confirmação em 2 passos com o texto do que será apagado, apaga os dados locais — UX-20).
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
- Fonte do sistema respeitada até 200%, sem cortar ou sobrepor texto (UX-18).
- Nenhum gesto obrigatório: tudo tem botão equivalente; sem toque duplo nem pressionar-e-segurar.
- 1 tarefa por tela.
- Em cada grupo/tela, no máximo 3 a 4 ações principais visíveis por vez; listas (Home/Biblioteca) mostram no máximo 3 cartões por lista na vista inicial e expandem na própria tela (ver §4.2), sem competir com a ação primária.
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
13. Onboarding longo (mais de 1 tela), tutorial obrigatório, coleta de dados antes da primeira leitura.
14. Notificação ou lembrete com cobrança ("Você ainda não leu hoje!") ou badge vermelho — fora do MVP.
15. Esmaecimento que esconda por completo o resto do texto no modo foco.

## 8. Critérios UX (UX-01..UX-20, da Luna)

- **UX-01** Home/Biblioteca → Sessão em no máximo 3 toques (texto existente); novo importo em 4 toques, aceito só no primeiro uso.
- **UX-02** Contraste ≥ 4,5:1, medido por ferramenta.
- **UX-03** Alvos ≥ 48×48 dp; primários e respostas ≥ 56 dp.
- **UX-04** Reduced motion ligado = nenhuma animação.
- **UX-05** Nenhum som sem toque; TTS só por ação explícita.
- **UX-06** Barra de tempo visível do início ao fim + tempo restante em texto.
- **UX-07** Sair da Sessão salva posição e tempo; "Continuar de onde parei" reabre no mesmo ponto.
- **UX-08** Compreensão sempre com "Pular pergunta" visível, mesmo tamanho, sem alterar cor, contagem ou progresso.
- **UX-09** Compreensão nunca mostra "Certo/Errado", nota, vermelho ou som.
- **UX-10** Modo foco esmaece sem esconder.
- **UX-11** Texto nunca justificado, em caixa alta ou itálico total.
- **UX-12** Configurar Leitura mostra prévia ao vivo.
- **UX-13** Apoie nunca é pop-up nem aparece ao fim de sessão.
- **UX-14** Apoiar não desbloqueia função nem selo.
- **UX-15** Progresso sem vermelho, sem "falhou" e sem zerar por dia sem leitura.
- **UX-16** Nenhuma tela pede nome, idade, diagnóstico ou e-mail antes da primeira leitura.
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

A landing page é o app, em formato de página: usa os mesmos tokens, a mesma tipografia e as mesmas regras de baixa estimulação — 1 ideia por seção, 1 ação principal por seção, nenhum anti-padrão 1–15. O texto completo da página está em `factory/PO-PHASE2-SPEC.md` §3.4; o wireframe da página está em `factory/UX-LANDING-WIREFRAME-SPEC.md` (PDF de 15 páginas, critérios WF-L-01..WF-L-10). A página é uma superfície de design, não uma tela do app: o escopo do app continua em `PRODUCT.md` §5.4.

### 12.1 Tokens e tipografia da página

- **Só os tokens de §3.1.** Fundo da página `bg`; cartões e painéis `surface` com borda 1 px `border` e raio 16 px; fundo secundário `surface-2`; texto `text`; secundário `text-muted`; botão primário `primary` com texto `primary-text`; anel de foco `focus-ring`, 3 px. O único amarelo da página é o `highlight` — e só dentro do quadro da Sessão, na palavra lida. Nada de vermelho vivo, laranja de urgência ou verde neon (anti-padrão 1).
- **Modo claro só no lançamento (D-P2-06).** O modo escuro suave de §3.2 existe no app; na página, 1 versão, modo claro — a mesma decisão do wireframe PDF. Modo escuro na página é adendo posterior, por decisão do gate (C-P2-04).
- **Fonte: Atkinson Hyperlegible em toda a página.** A fonte opcional OpenDyslexic não se aplica à página — é escolha de leitura dentro do app. Licença verificada em 2026-12-10 (SIL OFL 1.1; ver §3.3 e `AGENTS.md` §4); a fonte só é distribuída cumprindo as condições da licença.
- **Escala da página (web, a partir de §3.3 — a página pode ser maior que o app, a hierarquia não muda):** título do Hero 32 px / peso 600; título de seção 24 px / peso 600; título de cartão 18 px / peso 600; corpo de interface 17 px / peso 400, altura de linha 1,5; texto secundário 15 px / peso 400. Linha com no máximo ~65 caracteres. Parágrafos nunca justificados, nunca itálico longo, nunca caixa alta em frase inteira (anti-padrão 6).

### 12.2 As 11 seções — regras de desenho

- **Ordem (a mesma de `PRODUCT.md` §16.1):** Hero → O que o app faz → Para quem é → Como funciona → As telas → Grátis, sem pegadinha → Apoie o projeto → Privacidade → Limitações honestas → Baixar → Rodapé. Sem reordenar e sem fundir.
- **Hero — só texto, sem mockup.** Título "Terminar um texto, no seu ritmo." (32 px, 600), 2 frases (17 px), 1 botão primário "[Ver como funciona]" (âncora para a seção 4) e, abaixo, a linha "O app é grátis. Sem assinatura, sem anúncio, sem conta obrigatória." (15 px, `text-muted`). Sem botão de baixar no Hero (a seção 10 é a única chamada para baixar).
- **Para quem é (seção 3) — 1 linha de dor por cartão:** cada cartão traz 1 linha de dor abaixo do nome do público, antes da descrição (P-01, aprovada no gate da fase 2) — mesmo peso tipográfico da descrição, sem destaque, sem cor de urgência. Nenhum token novo, nenhuma escala nova.
- **As telas (seção 5) — no máximo 3 quadros do wireframe aprovado** (Home/Biblioteca, Sessão, Compreensão), como imagens estáticas com `alt` em texto real — não capturas do app, porque o app ainda não existe. Os 3 quadros têm o mesmo tamanho e o mesmo peso, cada um com legenda de 1 frase. As demais telas são descritas em texto, com os nomes fixos. Sem carrossel, sem autoplay, sem animação entre quadros.
- **Limitações honestas (seção 9) — o mesmo formato visual das outras seções** (título 24 px, corpo 17 px, cartões `surface`) — não formato menor, não nota de rodapé, não caixa de erro. Os 5 itens de `PRODUCT.md` §8, na mesma ordem, entre Privacidade (8) e Baixar (10). A seção 4 passo 1 tem âncora para a seção 9 ("PDF de 2 colunas? Veja as limitações honestas.").
- **Botões "em breve" (seções 7 e 10) — desabilitados de verdade:** fundo `surface-2`, texto `text-muted`, sem `href`, sem navegação, `aria-disabled="true"` e `tabindex="-1"` (fora da ordem de foco), sem sombra, sem mudança ao passar o cursor, com 1 linha de explicação em texto real abaixo deles, sem data, sem contador, sem formulário de "avise-me". O botão não parece clicável. Quando o app for publicado, os botões passam a links reais e a linha de "em breve" sai — a troca é 1 estado, não redesenho (D-P2-04).
- **Apoie na página — sem campo de valor.** O campo "Valor (opcional)" / "R$ ______" existe na tela Apoie do app; na página, o valor é escolhido no Pix/Apoia.se, fora do app. A frase "Apoiar é opcional. Nada muda no app se você não apoiar." aparece com o mesmo peso visual do texto. Sem selo, troféu ou distintivo por apoiar (anti-padrão 5, UX-14). A seção nunca aparece como pop-up, banner ou interrupção (UX-13).
- **Sem menu, sem barra de navegação:** a página é 1 documento rolável com 11 seções. As únicas âncoras são internas (Hero → seção 4; seção 4 passo 1 → seção 9). Sem hambúrguer, sem abas — a mesma jornada linear do app (C-DOC-02).

### 12.3 Responsivo e acessibilidade da página

- **Mobile primeiro:** 1 coluna, margens laterais 20 px, seções com 24 px entre elas, cartões com 12 px entre si. Botões largura total, altura mínima 56 dp, alvos ≥ 48×48 dp. Nada abaixo de 15 sp na interface. **Desktop (≥ 768 px):** coluna de conteúdo com largura máxima ~720 px, centralizada; os 3 quadros da seção 5 passam a grelha de 3 colunas, cada um com no máximo 320 px de largura. As seções 2 e 9 mantêm 1 coluna.
- **HTML semântico:** 1 `h1` (Hero), 1 `h2` por seção, listas reais (`ul`/`ol`) nos passos e nas limitações. Ordem de foco = ordem visual. Anel de foco `focus-ring` 3 px em todo elemento interativo. Contraste ≥ 4,5:1 em todo o texto (só pares já medidos, todos ≥ 4,5:1: `text`/`bg`, `text-muted`/`bg`, `primary-text`/`primary`, `text`/`surface`, `text-muted`/`surface-2` = 5,91:1). `alt` nos quadros, `lang="pt-BR"`, título da página "Meu Ritmo — Terminar um texto, no seu ritmo.". Texto do sistema a 200% sem cortar ou sobrepor. Reduced motion respeitado (a página não tem animação — nada para desligar). Sem cookies, sem analytics, sem rastreador (D-P2-03).

### 12.4 Critérios de UX da fase 2 (UX-P2-01..UX-P2-10, da Luna)

UX-P2-01 ordem das seções; UX-P2-02 1 ideia por seção, 1 ação principal por seção; UX-P2-03 estado "em breve"; UX-P2-04 limitações visíveis antes da decisão; UX-P2-05 nomes fixos das telas; UX-P2-06 tokens, tipografia e anti-padrões; UX-P2-07 mobile primeiro; UX-P2-08 sem invenção; UX-P2-09 acessibilidade da página; UX-P2-10 Apoie na página. O detalhe de cada critério está em `factory/UX-PHASE2-SPEC.md` §6.

### 12.5 Pendências do gate da fase 2 — a DEV não decidiu nenhuma

C-P2-01..C-P2-06 ficam registradas como pendentes do Ruan, com o estado de cada uma em `PRODUCT.md` §16.3. A P-01 (1 linha de dor por público na seção 3) foi decidida pelo Ruan no gate da fase 2 (2026-12-10 15:28 UTC) e aplicada — ver §12.2. Até o gate decidir as demais, a página é desenhada como está na especificação da PO, já corrigida.
