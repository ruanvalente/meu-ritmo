# PRODUCT.md — Meu Ritmo

> **Produto:** Meu Ritmo — nome de trabalho, não marca registrada; decisão no gate humano.
> **Demanda:** MEU-RITMO-01
> **Data:** 2026-12-10
> **Estado:** documento de negócio do MVP — guia a implementação futura; não é código, não é protótipo, não é promessa de entrega. FASE 2 incluída: landing page e lançamento gratuito (seção 16).
> **Fontes:** `factory/TASK-BRIEF.md`, `factory/PO-SPEC.md` (Roberta, PO — PASS), `factory/UX-BRIEF.md` (Luna, UX/UI — PASS), `factory/ARCHITECT-PLAN.md` (Theo, Arquiteto — PASS), `factory/PO-PHASE2-SPEC.md` (Roberta, PO — PASS, correção ronda 1/2), `factory/UX-PHASE2-SPEC.md` (Luna, UX/UI), `factory/ARCHITECT-PHASE2-PLAN.md` (Theo, Arquiteto — PASS), `factory/UX-LANDING-WIREFRAME-SPEC.md` (Luna, UX/UI — PASS).
> **Regra de consistência:** os nomes de telas, funcionalidades, escopo, definição de bloco e modelo de contribuição são idênticos neste arquivo, em `DESIGN.md` e em `AGENTS.md`. A lista de fora do MVP está neste arquivo (§5.4) e em `AGENTS.md` (§2), idêntica nos dois; `DESIGN.md` não a repete e remete a este arquivo para o escopo. `DESIGN.md` é a fonte canônica dos valores de tokens (cores, hex, tipografia); este arquivo cita nomes de tokens, não repete valores. Em caso de divergência, vale o que está em `DESIGN.md` para design e o que está aqui para produto, e a divergência é falha a corrigir antes do gate — não se decide sozinho qual vale.

## 1. Visão e promessa

**Visão:** qualquer pessoa com dificuldade de leitura consegue abrir um texto e terminá-lo, no seu ritmo, sem se sentir errada por ler devagar, por se distrair ou por não entender de primeira.

**Promessa do MVP, em uma frase:** "Terminar um texto, no seu ritmo."

O app não promete ler mais rápido, ler mais livros, melhorar nota, tratar ou curar nada. Ele promete uma coisa verificável: uma sessão de leitura curta, guiada e calma, que a pessoa consegue começar, acompanhar e terminar — e saber se entendeu o que leu.

**Princípios do produto**

1. **Leitura antes de tudo.** O app existe para ler um texto até o fim. Tudo o que não ajuda a terminar um texto fica fora do MVP.
2. **Baixa estimulação.** Herança do padrão Serene Nest do Ninho: sem animação piscando, sem som alto, sem gamificação punitiva, sem linguagem clínica. Calma é requisito, não estética.
3. **Grátis no core, para sempre no MVP.** O uso central não depende de pagar, assinar, criar conta ou ver anúncio.
4. **Sem avaliação.** Não há nota, certo/errado, vermelho de erro ou punição por parar, pular ou não entender.
5. **Dados mínimos, no aparelho.** Offline-first, sem conta obrigatória, sem envio de texto, foto ou comportamento de leitura a servidor no MVP.

## 2. Problema

Pessoas com dificuldade de leitura, TDAH e outros transtornos de aprendizagem abandonam textos longos no meio. Não é falta de vontade: é a combinação de três coisas.

- **O texto é uma parede.** Parágrafos longos, linhas densas, sem guia visual para o olho acompanhar. Perder-se na linha, reler o mesmo trecho e cansar rápido fazem parte da experiência.
- **O tempo é invisível.** Sem ver o tempo passar, é difícil começar, saber quanto falta e decidir parar sem culpa. Uma tarefa sem fim visível vira uma tarefa adiada.
- **Não há confirmação de compreensão.** Terminar de passar os olhos pelo texto não é o mesmo que entender. Sem uma pausa curta para confirmar o que ficou, a pessoa segue em dúvida — ou desiste antes de confirmar.

O mercado pesquisado em 2026-12-10 é fragmentado: ou o produto lê em voz alta, ou gerencia foco e rotina — raramente os dois na mesma sessão, em pt-BR, para o texto que a pessoa realmente precisa ler. É esse o espaço do Meu Ritmo: leitor adaptativo + sessão de foco + compreensão leve, na mesma sessão.

## 3. Público

### 3.1 Público primário

- **Criança em alfabetização e nos anos iniciais, sempre com mediação de um adulto** (US-01). O app não é um substituto do adulto, do professor ou do acompanhamento pedagógico. A criança usa com mediação.
- **Adulto com dificuldade de leitura ou TDAH** — estudante, concurseiro, trabalhador (US-02, US-03). É quem importa o próprio texto, apostila ou PDF e precisa terminá-lo.

### 3.2 Público secundário

- **Acompanhante: responsável, professor ou psicopedagogo** (US-04). Acompanha o progresso por um relatório simples, sem precisar vigiar a sessão. O relatório não é um laudo, não usa linguagem clínica e não expõe mais que minutos lidos, textos terminados e contagem por resposta.

### 3.3 User stories (US-01..US-06, da PO)

- **US-01 — Criança (com mediação de adulto).** Como criança que está aprendendo a ler e se cansa rápido, quero ouvir o texto enquanto vejo cada palavra destacada, em blocos curtos, para conseguir terminar uma leitura sem me sentir errada. Critério: ela consegue completar uma sessão de 5 min e responder à pergunta de compreensão sem nota ou punição.
- **US-02 — Adulto com dificuldade de leitura / TDAH.** Como adulto que larga PDF no meio, quero colar ou importar meu próprio texto/apostila, escolher 10 min e ler com o resto da página escurecido, para terminar o que comecei sem me distrair. Critério: ele importa um PDF/texto, inicia uma sessão, vê o timer visual e chega ao fim do bloco.
- **US-03 — Adulto estudante / concurseiro.** Como estudante, quero ler meu material em pt-BR, com velocidade ajustável e resumo simples por bloco, para confirmar se entendi antes de seguir. Critério: após cada bloco, recebe resumo simples + 1 pergunta e pode marcar "entendi / mais ou menos / não entendi".
- **US-04 — Responsável / professor / psicopedagogo (acompanhante).** Como acompanhante, quero ver um relatório simples — minutos lidos, textos terminados, onde travou — para acompanhar sem precisar vigiar a sessão. Critério: o relatório é legível, simples, sem linguagem clínica e sem expor dados além do necessário. Não há promessa de que um acompanhante específico participará da validação.
- **US-05 — Apoiador voluntário.** Como pessoa que usa o app grátis, quero poder contribuir uma única vez, com valor livre, sem que nenhuma função seja bloqueada se eu não contribuir. Critério: o botão "Apoie o projeto" é visível, não intrusivo, e não condiciona uso.
- **US-06 — Usuário offline.** Como usuário sem internet no momento, quero ler textos já importados e usar o TTS do sistema, para não depender de conexão. Critério: funções core do MVP funcionam offline após a importação.

### 3.4 O que o app não é — exclusões explícitas

- Não diagnostica, não trata e não promete melhora clínica de dislexia, TDAH ou qualquer transtorno de aprendizagem.
- Não é ferramenta de avaliação, prova ou lição de casa com nota.
- Não substitui professor, psicopedagogo, fonoaudiólogo ou acompanhamento profissional.
- Não é um app de alfabetização com jogos (a Ideia 3 do contexto — alfabetização fonética com jogos de 3 min — ficou fora do MVP combinado; só leitor + foco entram).

Qualquer texto do app, do site ou da loja que sugira diagnóstico, tratamento, cura ou eficácia clínica é falha de produto e deve ser corrigido antes do gate.

## 4. Proposta de valor e diferenciação

**Proposta:** leitura guiada + foco + compreensão leve, na mesma sessão, em pt-BR, grátis no core, com baixa estimulação.

**Diferencial, em uma frase:** o Meu Ritmo não é só um leitor nem só um timer — é a sessão inteira de leitura, do abrir ao entender, para o texto que a pessoa precisa ler.

### 4.1 Concorrência pesquisada (só os dados do brief de 2026-12-10; sem dado novo)

- **Speechify** — TTS, destaque palavra a palavra, OCR, US$ 139/ano, foco em inglês. É ouvir, não focar + compreender na mesma sessão. Diferencial do Meu Ritmo: pt-BR, grátis no core, foco + compreensão integrados.
- **Leitura Neuro (Brasil)** — leitor de PDF para TDAH e concursos, palavra por palavra, régua de foco, flashcards, R$ 67/mês no PRO. Nichado em concurseiro adulto e pago no PRO. Diferencial do Meu Ritmo: grátis no core, criança e adulto, relatório simples para acompanhante, baixa estimulação.
- **NaturalReader, Voice Dream Reader, Speechly, Microsoft Immersive Reader** — leitura assistida (o Immersive Reader é gratuito e embutido no Word/Edge). Não têm sessão de foco nem compreensão leve integrada.
- **Nook (2026)** — ritmo guiado, divisão em blocos, fontes Lexend/Atkinson Hyperlegible/OpenDyslexic, TTS com destaque, web, em inglês. Diferencial do Meu Ritmo: app móvel em pt-BR, foco + compreensão + relatório.
- **Tiimo, Brili, Forest, Focus@Will, Goblin Tools, Inflow, EndeavorOTC** — ajudam a começar, planejar, focar, quebrar tarefa ou seguir rotina (Tiimo: timeline visual para TDAH; Brili: rotinas para criança; Goblin Tools: quebra de tarefa gratuita; EndeavorOTC: jogo aprovado pelo FDA americano para adulto com TDAH). Não ajudam a ler o texto em si.
- **EduEdu, Domlexia, Meu Amigo Diggo** — alfabetização e treino específico (EduEdu: gratuito, alinhado à BNCC, 5 a 9 anos; Domlexia: dislexia, disgrafia e TDAH; Meu Amigo Diggo: projeto acadêmico com fonoaudióloga, para dislexia). Não são leitor + foco para o texto próprio do usuário.

**Conclusão:** mercado fragmentado, não vazio. O espaço é a combinação — leitura guiada + foco + compreensão + relatório simples — em pt-BR, grátis no core e com baixa estimulação. O Leitura Neuro prova que há demanda no Brasil; o Speechify prova que há demanda por leitura assistida. Nenhum dos dois entrega a combinação acima no modelo proposto aqui.

## 5. Escopo do MVP

### 5.1 Funcionalidades (F-01..F-09)

| ID | Funcionalidade | Regra mínima |
|---|---|---|
| F-01 | Biblioteca | Textos importados + 10 textos prontos curtos em pt-BR, de níveis diferentes, organizados em prateleiras por situação (Continuar lendo / Meus textos / Textos prontos) com chips de filtro e busca local por título — só nos textos do aparelho, sem histórico, sem sugestões e sem rede (G-NI-03/G-NI-04). Sem categorias temáticas no MVP. |
| F-02 | Importação | Texto colado, PDF, foto da página com OCR básico do celular. |
| F-03 | Leitor adaptativo | TTS do sistema em pt-BR, destaque palavra a palavra, velocidade ajustável, fonte para dislexia, espaçamento maior, fundo creme e modo escuro suave. |
| F-04 | Modo foco | 1 parágrafo visível por vez, resto escurecido — esmaecido, nunca escondido por completo. |
| F-05 | Sessão de foco | Durações 5 / 10 / 15 min, timer visual (barra que some, não só número), pausa guiada de 1 min ao fim. |
| F-06 | Compreensão leve | Resumo simples por bloco curto + 1 pergunta por bloco; resposta "entendi / mais ou menos / não entendi" ou múltipla escolha curta; sem nota. |
| F-07 | Progresso sem culpa | Minutos lidos, textos terminados, sequência suave que não zera com bronca; relatório simples para acompanhante. Progresso de cada texto em trechos concluídos/total junto da porcentagem (ver §5.2), sem restante de trechos, sem meta e sem agregado semanal de trechos. |
| F-08 | Apoie o projeto | Botão fixo, não intrusivo; contribuição voluntária única, valor livre (Pix/Apoia.se); sem bloquear função; frase transparente de que a contribuição mantém o app grátis para outros. |
| F-09 | Offline-first | Core funciona offline após a importação; sem login obrigatório para usar. |

### 5.2 Definição de bloco (D-11)

**1 bloco = 1 parágrafo, limitado a ~120 palavras.** Parágrafo maior divide na frase mais próxima do limite, sem cortar frase. Parágrafo menor é 1 bloco. Título e cabeçalho não contam como bloco.

Esta é a unidade da compreensão leve (F-06): ao fim de cada bloco, aparece o resumo simples + 1 pergunta. A mesma definição vale, sem variação, em `DESIGN.md` e em `AGENTS.md`.

**Progresso absoluto em trechos (G-PA-01..10, aprovado pelo Ruan em 2026-12-12, protótipo PDF v3).** A unidade de progresso mostrada à pessoa é o **trecho** (o bloco D-11), nunca "capítulo": texto colado, PDF e foto/OCR não têm capítulos estruturados, e chamar trecho de capítulo afirmaria uma estrutura que o app não detecta. Capítulos detectados ficam **fora do MVP** (ver §5.4); só voltam em demanda pós-MVP se uma origem declarar a estrutura de forma confiável e houver navegação por ela. Também fora: progresso em páginas, meta de trechos e estimativa de trechos por sessão.

- **Concluídos/total + porcentagem, nesta ordem:** "18 de 40 trechos lidos · 45%". O numerador é trechos **concluídos** (sair do trecho para o próximo, inclusive responder ou pular a Compreensão — C-01); só abrir o trecho não conta, e voltar a reler nunca diminui o número (marca d'água persistida, ver `docs/architecture/data-model-mvp.md`). A **posição atual** ("Trecho 19 de 40") é outra pergunta ("onde estou?") e aparece só na Sessão futura; nos cartões vale "quanto já terminei?", por isso os dois números diferem de 1 enquanto o trecho atual não termina.
- **Porcentagem:** base é trechos concluídos ÷ total (não mais palavras, nem a palavra parcial do trecho atual), arredondada para inteiro e travada entre **1% e 99%** durante a leitura (1 de 200 = 1%; 199 de 200 = 99%; 1 de 6 = 17%). **100% só com a leitura terminada** — e aí a frase é "Leitura terminada · 40 de 40 trechos", sem %; **0% nunca é exibido**. A barra usa a fração exata concluídos/total, com preenchimento mínimo visível quando há trecho lido, e nunca parece cheia antes do fim. O tempo estimado continua sendo estimativa por palavras em minutos, rotulada como tempo.
- **Escrita:** sem zero à esquerda ("1 de 200", não "01 de 200"), singular/plural corretos ("1 trecho", "1 de 1 trecho lido") e milhar em pt-BR ("1.200 trechos"). Texto sem nenhum trecho é inválido e nunca mostra "0 de 0".
- **Nunca o restante, nunca meta:** proibido "faltam/restam X trechos", prazo, comparação ou cobrança a partir deste número. O número fala do que já foi lido.
- **Estados:** não iniciado (nunca aberto) sem % e sem barra — "Ainda não começou · 40 trechos" nos lugares largos, "Não começou / 40 trechos" no cartão vertical; aberto sem nenhum trecho concluído mostra a posição — "Você parou no trecho 1 de 40", sem % e sem barra; em andamento mostra concluídos/total + % + barra; terminado mostra "Leitura terminada" + total/total + barra cheia, sem troféu/selo, e reler não apaga o terminado.
- **Onde entra nesta branch (#19):** só nas telas existentes da Home/Biblioteca (Continuar lendo, Meus textos, Textos prontos) e na base de domínio/persistência. Continuar lendo só recebe texto aberto e não terminado, com tempo estimado só quando menor que 60 min; nos cartões verticais o tempo sai (exceto Textos prontos não iniciado, "6 trechos · ~5 min") e o estado é por texto, não por prateleira. **Pendências registradas das MRs futuras, sem implementação aqui:** cabeçalho de Configurar Leitura (progresso ou tamanho, sem estimativa de trechos por sessão), posição na Sessão, confirmação calma na Pausa/fim de sessão (trechos distintos concluídos na sessão + "No texto: …"), seção "Leituras em andamento" por texto no Progresso/Relatório (mais recente primeiro, sem ranking e sem total somado de trechos da semana — decisão G-PA-05) e "N palavras · M trechos" na prévia de Importar.

### 5.3 Padrões do MVP (D-10)

Padrões ao abrir o app pela primeira vez: duração 10 min, fonte Padrão, voz ligada, modo foco desligado. Registrar a mudança de qualquer padrão vai ao gate humano. O modo foco não é ligado por padrão: impor um modo a quem não o conhece contradiz a proposta de escolha no próprio ritmo.

### 5.4 Fora do MVP — explícito

A lista abaixo está também em `AGENTS.md` (§2), idêntica nos dois; `DESIGN.md` não a repete e remete a este arquivo para o escopo. Qualquer item dela que entrar no MVP sem decisão registrada no gate humano é crescimento de escopo e falha de produto.

- Login obrigatório; sincronização em nuvem; conta para escolas.
- IA de resumo (resumo por LLM); flashcards avançados.
- Assinatura, mensalidade, paywall; anúncios; venda de dados.
- Jogos de alfabetização (Ideia 3); rotina visual completa de manhã/noite (só a pausa guiada da sessão entra).
- Notificação ou lembrete com cobrança; badge vermelho; ranking.
- Validação clínica; qualquer promessa de eficácia, diagnóstico ou tratamento.
- Firebase como base do MVP (só depois do MVP, só plano gratuito Spark, só conta opcional/backup/sincronização — ver D-05).
- Capítulos detectados/inferidos do texto importado e navegação por capítulo (a unidade do MVP é o trecho, D-11 — G-PA-01/G-PA-06); progresso em páginas; meta diária/semanal de trechos; estimativa de trechos por sessão; total somado de trechos da semana no Progresso/Relatório (G-PA-05).

### 5.5 Requisitos não funcionais (RNF-01..RNF-07)

- **RNF-01 Offline-first.** O core funciona offline após a importação.
- **RNF-02 TTS do sistema, sem custo de servidor de voz no MVP.** Sem envio de texto a serviço de voz em nuvem.
- **RNF-03 Infraestrutura do MVP ~R$ 0.** Dado do brief, não meta inventada: TTS do sistema, armazenamento local, sem servidor de IA no MVP.
- **RNF-04 Sem ads, sem venda de dados.**
- **RNF-05 LGPD desde o início, atenção redobrada a dados de criança.** O nome/apelido opcional da saudação (D-06) é dado pessoal guardado só no aparelho, excluído de relatório, de backup do sistema e de sincronização futura; a privacidade da landing (seção 8) e das fichas das lojas menciona o nome opcional local.
- **RNF-06 Baixa estimulação.** Ver anti-padrões em `DESIGN.md`.
- **RNF-07 pt-BR em toda a interface.** Rótulos, mensagens de erro e relatório em português.

## 6. Jornada do usuário (resumo)

Jornada fixa, mesma grafia nos 3 arquivos:

**Home/Biblioteca → Importar → Configurar Leitura → Sessão → Compreensão → Pausa → Progresso/Relatório → Apoie**

A primeira abertura mostra ainda o **Onboarding** em 3 passos curtos, pulável em qualquer passo (G-NI-01 — ver `DESIGN.md`); o passo 3 convida, opcionalmente, a informar nome/apelido para a saudação da Home (exceção estreita de D-06, aprovada em 2026-12-12), com saída "Prefiro não dizer" sempre visível. A **Splash** é só abertura transitória, fora da jornada e da lista de telas fixas (G-NI-08); não é uma tela fixa do MVP. Não há tela de login no MVP, não há navegação inferior/abas (G-NI-02) e não há tela de visão geral do texto (G-NI-07) — tocar num cartão vai direto para Configurar Leitura.

- **Home/Biblioteca:** saudação em duas linhas — "Olá, <nome>." (ou "Olá." sem nome informado) e "Bom dia|Boa tarde|Boa noite. O que você quer ler hoje?" pelo horário local do aparelho —, busca local por título, chips Todos / Continuar lendo / Meus textos / Textos prontos e prateleiras por situação nessa ordem; a pessoa retoma pela prateleira "Continuar lendo", vê os textos que já tem ou escolhe um texto pronto. Cartões grandes com painel calmo igual para todos, sem capa comercial (G-NI-06), mostrando o progresso absoluto em trechos concluídos/total junto da porcentagem conforme §5.2 (Continuar lendo com tempo só se a estimativa for menor que 60 min; Meus textos sem tempo; Textos prontos não iniciado com tamanho + tempo e, depois de começado, igual a Meus textos). Sem navegação inferior: "Progresso" e "Apoie" discretos no topo e "+ Novo texto" fixo no rodapé (G-NI-02).
- **Importar:** cola um texto, abre um PDF ou fotografa uma página. A prévia mostra "128 palavras · 2 trechos" depois da divisão em trechos, sem % e sem número provisório durante a leitura do arquivo (G-PA-03, issue #22).
- **Configurar Leitura:** escolhe duração (5/10/15 min), fonte, tamanho, espaçamento, voz e modo foco — com prévia ao vivo. Pendência da MR da tela: cabeçalho com "18 de 40 trechos lidos · 45%" na retomada ou "40 trechos · ~20 min no total" em texto novo, sem estimativa de trechos por sessão (G-PA-03).
- **Sessão:** lê com destaque palavra a palavra e barra de tempo visível. Sair no meio salva a posição; voltar retoma no mesmo ponto. Pendência da MR da tela: rótulo de posição "Trecho 19 de 40", sem % do texto junto da barra de tempo (G-PA-02).
- **Compreensão:** ao fim de cada bloco, resumo simples + 1 pergunta, sempre pulável, sem nota.
- **Pausa:** pausa sugerida de 1 min ao fim da sessão, sem obrigatoriedade, sem som, sem contador. Pendência da MR da tela: confirmação calma "Você leu 3 trechos nesta sessão." (só se ≥ 1, contando trechos distintos concluídos na sessão) + "No texto: 18 de 40 trechos lidos · 45%." (G-PA-03).
- **Progresso/Relatório:** minutos da janela móvel de 7 dias, textos terminados, seção "Leituras em andamento" com o progresso absoluto por texto (mais recente primeiro, sem ranking, sem total somado de trechos da semana — G-PA-05), contagem por resposta desde sempre e dias com leitura sem marca negativa; só por toque explícito, compartilhar o relatório simples (sem nome, títulos nem conteúdo). Editar/apagar o nome mora aqui, na seção "Como posso te chamar" (MR-09 — ver D-06), e "Apagar meus dados" apaga textos importados, progresso, sessões, respostas, nome e ajustes, com os prontos resetados e sem re-onboarding.
- **Apoie:** acessível da Home/Biblioteca e do Progresso/Relatório, nunca como pop-up e nunca ao fim de sessão.

Fluxos alternativos: retorno com sessão salva (Home/Biblioteca → continuar → Configurar Leitura → Sessão); texto pronto (pula Importar); leitura sem voz (destaque desligado, avanço por parágrafo via botão); responsável consulta o Progresso/Relatório sem passar pela Sessão. O detalhe de cada tela, com wireframe textual, conteúdo, ações e estados, está em `DESIGN.md`.

**Decisões da nova interface (G-NI-01..09, issue #19, registradas antes da implementação — G-NI-09):** G-NI-01 Onboarding em 3 passos puláveis, sem cadastro nem coleta obrigatória (exceção estreita do nome opcional local, ver D-06); G-NI-02 sem navegação inferior, jornada linear mantida; G-NI-03 busca local por título como extensão declarada de F-01; G-NI-04 prateleiras e chips por situação, sem categorias temáticas; G-NI-05 ilustrações calmas simples, na paleta atual, decorativas para leitor de tela; G-NI-06 cartões com painel calmo, sem capa comercial; G-NI-07 sem tela de visão geral do texto; G-NI-08 Splash só como abertura transitória registrada, fora da jornada/lista de telas fixas; G-NI-09 estas decisões registradas em `PRODUCT.md`/`DESIGN.md`/`AGENTS.md` antes de implementar. Paleta creme/verde e Atkinson Hyperlegible mantidas.

## 7. Modelo free + contribuição voluntária

**Modelo do MVP:** core totalmente gratuito, sem mensalidade, sem assinatura, sem paywall, sem anúncio, sem venda de dados.

**Contribuição (F-08):** espaço fixo e não intrusivo — botão "Apoie o projeto" — com contribuição voluntária única, valor livre, fora do app (Pix/Apoia.se). Não há SDK de pagamento no app, não há desbloqueio, selo, troféu ou função condicionada a contribuir. Quem não contribui usa tudo. Quem contribui não ganha nada dentro do app além da confirmação calma de que apoiou.

A frase do app é: "Apoiar é opcional. Nada muda no app se você não apoiar." A contribuição mantém o app grátis para outros — e é só isso que ela promete.

**Monetização futura — só como hipótese H-05, sem preço definido, fora do MVP:** PRO opcional (IA de resumo, OCR ilimitado, sincronização entre aparelhos), B2B para escolas e clínicas (painel do professor/psicopedagogo com vários alunos) e contribuição recorrente voluntária. Nenhuma dessas hipóteses tem preço, prazo ou compromisso neste documento. Qualquer monetização futura que trave o core gratuito contradiz a promessa do produto e volta ao gate humano.

## 8. Limitações conhecidas do MVP

Limitações honestas, a comunicar no app onde se aplicam — não escondidas:

1. **PDF de 2 colunas: ordem de leitura não garantida no MVP** (ver C-02 na seção 11). O MVP suporta corretamente PDF de 1 coluna. Em PDF de 2 colunas, melhor esforço + mensagem honesta em Importar + alternativa de fotografar a página.
2. **OCR básico on-device.** Foto com pouca luz, página torta ou texto muito pequeno pode não ser lida. A mensagem de erro explica o que tentar, sem culpar a pessoa.
3. **Resumo por extração, sem IA** (D-07). O resumo é composto por 2 a 3 linhas das primeiras frases do bloco. Se não houver resumo pronto, aparece só a pergunta — nunca um resumo inventado.
4. **TTS dependente do aparelho** (D-03, T-01). O destaque palavra a palavra é karaokê sincronizado quando o motor do sistema expõe a fronteira de palavra; sem ela, o fallback é avanço por parágrafo, sem travar. Se a voz não estiver disponível, o app informa e mantém a leitura visual.
5. **Sem sincronização.** Sem conta e sem nuvem no MVP, o progresso vive no aparelho. Trocar de aparelho sem backup não carrega o progresso — e isso é consequência declarada da escolha offline-first, não um erro escondido.

## 9. Critérios de sucesso e validação

### 9.1 O que é sucesso no MVP

Sucesso não é número de downloads nem tempo total no app. Sucesso é: uma pessoa que antes largava textos no meio consegue completar sessões curtas, retomar de onde parou e responder — ou pular — a pergunta de compreensão sem se sentir avaliada.

Critérios qualitativos de referência (roteiro de 5 tarefas da Luna, em `DESIGN.md`): abrir e ler um texto pronto; importar PDF/foto; ligar modo foco e voz e pausar; responder 1 pergunta e pular a seguinte; fechar no meio e voltar. A pessoa completa as 5 sem ajuda, não se perde, entende a barra de tempo, não se sente avaliada e retoma a sessão. Se 2 ou mais pessoas travarem no mesmo ponto, volta para UX antes de implementar.

### 9.2 Metas numéricas

**Não há meta numérica inventada neste documento.** Nenhum número de usuários, retenção, sessões por semana ou arrecadação é afirmado aqui. Metas numéricas de validação vão ao gate humano — e só depois de definidos participantes reais e método.

A esposa do Ruan (graduada em Pedagogia, pós em Psicopedagogia) é disponibilidade para validação pedagógica, não compromisso de participação. O plano de validação não pode depender dela como garantido. Nenhum participante de teste é prometido neste documento.

### 9.3 Roadmap estimado (estimativa, não compromisso)

Estimativa dada a Ruan em 2026-12-10: **4 a 6 semanas para um MVP testável** — 2 semanas para o leitor, 1 semana para foco + compreensão, 1 semana para polimento e teste. É estimativa de esforço, não data de entrega, e não inclui tempo de validação com usuários reais nem revisão do gate humano.

## 10. Riscos de produto (1–6, da PO)

1. **Promessa clínica indevida.** Descrever o app como tratamento/cura ou prometer melhora de dislexia/TDAH. Mitigação: linguagem de apoio à leitura, sem diagnóstico, sem eficácia alegada; revisão de todo texto por esse filtro em QA.
2. **LGPD / crianças.** Coleta, armazenamento e compartilhamento de dados de criança sem base e cuidado adequados. Mitigação: offline-first, dados mínimos, sem login obrigatório, sem ads/venda de dados, privacidade como requisito desde o MVP.
3. **Crescimento de escopo.** IA, nuvem, escolas, flashcards e jogos entrarem no MVP e matarem a entrega de 4 a 6 semanas. Mitigação: escopo fechado na seção 5, fora do MVP explícito, qualquer adição volta ao gate humano.
4. **Cópia de concorrente.** Virar clone mais barato de Speechify ou Leitura Neuro. Mitigação: o diferencial é a combinação + pt-BR + grátis + relatório + baixa estimulação; QA verifica a diferenciação.
5. **Excesso de estímulo.** Design gamificado/barulhento incompatível com TDAH/dislexia. Mitigação: UX/UI FULL com regra de baixa estimulação e teste de reduced motion (ver `DESIGN.md`).
6. **Validação sem participante confirmado.** A esposa do Ruan é disponibilidade, não compromisso; não há usuário-teste confirmado. Mitigação: o plano de validação não pode depender dela como garantido; metas numéricas só após definição no gate.

Riscos técnicos (T-01..T-06) estão no plano do Arquiteto e resumidos em `AGENTS.md`.

## 11. Decisões técnicas registradas (D-01..D-11, do Arquiteto)

- **D-01 Flutter híbrido**, 1 código iOS+Android. Descartado: nativo Swift+Kotlin (dobro de código/manutenção); React Native (reconstruiria o cuidado de acessibilidade/baixa estimulação já existente em Flutter no Ninho); PWA/web primeiro (perde TTS/OCR offline).
- **D-02 Offline-first**, armazenamento local. Descartado: cloud-first/Firebase como base do MVP.
- **D-03 TTS do sistema**, pt-BR, sem servidor de voz. Destaque palavra a palavra é karaokê sincronizado quando o motor expõe fronteira de palavra; sem ela, fallback é avanço por parágrafo, sem travar.
- **D-04 Importação** de texto colado, PDF e foto com OCR básico on-device. Descartado: OCR em nuvem; OCR "perfeito" (não existe no MVP).
- **D-05 Firebase só depois do MVP**, só plano gratuito Spark, só conta opcional/backup/sincronização (Firestore; Firebase Auth opcional; Cloud Storage só se aplicável). Fora do MVP.
- **D-06 Sem login obrigatório**, sem cadastro e sem coleta obrigatória antes da primeira leitura. Onboarding em 3 passos curtos, pulável em qualquer passo, só na primeira abertura, sem idade/diagnóstico/e-mail e sem tutorial obrigatório (G-NI-01; reescrita na issue #19). **Exceção estreita aprovada pelo Ruan em 2026-12-12 (protótipo v2, "Pode implementar nessa branch"):** o único dado opcional antes da primeira leitura é o nome/apelido da saudação, pedido no passo 3 de 3 adaptado ("Como posso te chamar?"), com "Prefiro não dizer" sempre visível e campo vazio + "Começar" entrando sem nome, sem erro e sem pergunta repetida. O nome fica só neste aparelho (preferência local, fora de backup/transferência do sistema operacional), sem conta, sem envio, sem analytics; não aparece em outra tela, não vai no relatório compartilhado e não é herdado pela sincronização futura sem nova decisão de gate. Serve só para a saudação da Home ("Olá, <nome>." + período do dia pelo relógio local: Bom dia 05:00–11:59, Boa tarde 12:00–17:59, Boa noite 18:00–04:59). Editar/apagar o nome mora em Progresso/Relatório (seção "Como posso te chamar", acima de compartilhar/apagar; "Apagar meus dados" apaga o nome junto e diz isso na confirmação — MR-09).
- **D-07 Resumo por extração, sem IA no MVP** (2 a 3 linhas das primeiras frases do bloco; sem resumo pronto, só a pergunta, sem inventar texto).
- **D-08 Sem pagamento/assinatura no MVP.** Contribuição voluntária fora do app (Pix/Apoia.se, valor livre, pagamento único, sem SDK, sem paywall, sem desbloqueio).
- **D-09 Sem ads, sem venda de dados, sem analytics de terceiros no MVP.** Sem SDK de ads/analytics.
- **D-10 Padrões:** 5/10/15 min (padrão 10), fonte Padrão, voz ligada, modo foco desligado (ver seção 5.3).
- **D-11 Bloco:** 1 bloco = 1 parágrafo, limitado a ~120 palavras; parágrafo maior divide na frase mais próxima do limite, sem cortar frase; parágrafo menor é 1 bloco; título/cabeçalho não conta como bloco (ver seção 5.2).

O detalhamento técnico, a arquitetura de referência e os critérios de escolha de dependências estão em `AGENTS.md`.

### 11.1 Decisões do gate humano — decididas pelo Ruan em 2026-12-10

- **C-01 — Pergunta sempre pulável.** Decidido pelo Ruan no gate de 2026-12-10, conforme a recomendação do Arquiteto: sempre pulável, sem exceção. Compatível com AC-04 da PO, UX-08/UX-09 e US-01. Tornar a pergunta obrigatória transformaria a compreensão leve em avaliação, reintroduziria ansiedade e contradiria "sem nota, sem punição".
- **C-02 — PDF de 2 colunas.** Decidido pelo Ruan no gate de 2026-12-10, conforme a recomendação do Arquiteto: limitação conhecida do MVP, com mensagem honesta. A extração não garante a ordem de leitura em PDF de 2 colunas; prometer a ordem certa seria afirmação falsa e exigiria análise de layout fora do prazo de 4 a 6 semanas.
- **C-06 — Momento do Firebase.** Decidido pelo Ruan no gate de 2026-12-10, conforme a recomendação do Arquiteto: só depois do MVP (mesmo momento do fornecedor anterior).

Outras decisões pendentes do gate humano: nome final/marca; metas numéricas de validação e plano de teste com participantes reais; preços futuros de monetização (só hipótese H-05, sem preço); escolha final de biblioteca de estado e de cada dependência candidata, quando chegar a implementação.

## 12. Regras confirmadas (R-01..R-06, da PO)

- **R-01** Nome "Meu Ritmo" é nome de trabalho, não marca registrada; Ruan decide no gate.
- **R-02** Flutter híbrido decidido (Orquestrador + Ruan, 2026-12-10): 1 código iOS+Android.
- **R-03** Core gratuito, sem mensalidade/assinatura/paywall no MVP; contribuição voluntária única, valor livre.
- **R-04** Sem linguagem clínica/diagnóstica; sem promessa de eficácia.
- **R-05** Sem push/merge/PR sem aprovação explícita de Ruan no gate humano; esta demanda é só documentação.
- **R-06** Estimativa de 4 a 6 semanas para MVP testável (2 sem leitor, 1 sem foco+compreensão, 1 sem polimento/teste) — estimativa, não compromisso.

## 13. Hipóteses (H-01..H-06, da PO — marcadas como hipóteses, não fatos)

- **H-01** Usuários preferem sessão curta (5/10/15 min) a sessão longa — a validar.
- **H-02** Destaque palavra a palavra + modo foco reduzem abandono — a validar, sem alegação clínica.
- **H-03** Compreensão leve (1 pergunta/bloco) aumenta a sensação de entendimento sem gerar ansiedade — a validar.
- **H-04** Contribuição voluntária única sustenta parte dos custos sem paywall — a validar; não há meta de arrecadação definida.
- **H-05** Monetização futura: PRO opcional (IA de resumo, OCR ilimitado, sincronização), B2B para escolas/clínicas, contribuição recorrente voluntária — só hipótese futura, fora do MVP, sem preço definido.
- **H-06** Relatório simples é útil para acompanhante — a validar com acompanhantes reais, sem prometer participação.

## 14. Critérios de aceitação da PO (AC-01..AC-09, na íntegra)

- **AC-01 — Biblioteca e importação.** Positivo: usuário cola texto, importa PDF e fotografa página; os 3 aparecem na biblioteca. Negativo: PDF corrompido/ilegível não quebra o app — mostra erro claro e volta à biblioteca. Estado vazio: biblioteca vazia mostra os 10 textos prontos e o convite para importar.
- **AC-02 — Leitor adaptativo.** Positivo: TTS pt-BR lê com destaque palavra a palavra; mudar velocidade muda a leitura; trocar fonte/espaçamento/fundo aplica imediatamente. Negativo: sem TTS do sistema disponível, o app informa e mantém a leitura visual — não trava. Acessibilidade: contraste legível, fonte para dislexia selecionável, tamanho de toque adequado.
- **AC-03 — Modo foco e sessão.** Positivo: modo foco mostra 1 parágrafo e escurece o resto; sessão de 5/10/15 min mostra timer visual que diminui; ao fim, oferece pausa guiada de 1 min. Negativo: sair no meio não apaga o progresso nem exibe punição; retomar é possível. Acessibilidade: sem animação piscando, sem som alto, respeito a reduced motion.
- **AC-04 — Compreensão leve.** Positivo: ao fim de cada bloco curto, aparece resumo simples + 1 pergunta; responder "não entendi" não gera nota vermelha nem bloqueio. Negativo: nenhuma pergunta exige resposta certa para continuar a leitura.
- **AC-05 — Progresso sem culpa e relatório.** Positivo: minutos lidos e textos terminados são registrados; relatório simples pode ser visualizado/compartilhado pelo acompanhante. Negativo: falhar um dia não zera a sequência com mensagem de culpa; nenhum dado clínico é inferido ou exibido.
- **AC-06 — Apoie o projeto.** Positivo: botão visível, não intrusivo; contribuir não desbloqueia nem bloqueia função. Negativo: não contribuir não exibe cobrança, bloqueio ou limitação de uso.
- **AC-07 — Grátis, privacidade e LGPD.** Positivo: uso core sem login, sem assinatura, sem ads. Negativo: nenhum dado de criança é coletado além do necessário ao MVP; nenhum dado é vendido. A verificar em QA: texto de privacidade presente e linguagem sem promessa clínica.
- **AC-08 — Consistência dos 3 arquivos.** PRODUCT.md, DESIGN.md e AGENTS.md usam os mesmos nomes de telas/funcionalidades, o mesmo escopo e a mesma decisão Flutter + free core, sem contradição com este documento.
- **AC-09 — Sem invenção.** Nenhuma afirmação de pesquisa, métrica ou validação inventada; hipóteses marcadas como hipóteses; fontes citadas onde houver dado pesquisado (Speechify US$ 139/ano; Leitura Neuro R$ 67/mês PRO — dados do brief).

Os critérios AC-01..AC-05 do Task Brief correspondem a: AC-01 do brief = PRODUCT.md existe com o conteúdo da seção 14 e das seções 2 a 9; AC-02 = DESIGN.md existe (ver `DESIGN.md`); AC-03 = AGENTS.md existe (ver `AGENTS.md`); AC-04 = consistência entre os 3 arquivos (AC-08 da PO acima); AC-05 = nenhuma afirmação inventada (AC-09 da PO acima).

## 15. O que este documento não decide

- Nome final e marca.
- C-01, C-02 e C-06 — decididas pelo Ruan no gate de 2026-12-10 (ver seção 11.1); não são mais pendências deste documento.
- Metas numéricas de validação e participantes de teste.
- Preços futuros.
- Biblioteca de estado e dependências finais (candidatas em `AGENTS.md`, escolha no gate de implementação).
- Versões mínimas de iOS/Android ("a definir no primeiro setup do projeto" — ver `AGENTS.md`).

Qualquer mudança neste documento depois do gate humano invalida a aprovação e volta para revisão.

## 16. Landing page e lançamento gratuito (FASE 2)

### 16.1 Landing page

A landing page é a primeira impressão do app: um lugar calmo onde quem nunca ouviu falar do Meu Ritmo entende o que ele faz, para quem é, como funciona e como baixar — sem promessa clínica, sem urgência, sem pagar nada para usar. O texto completo da página, em pt-BR, está em `factory/PO-PHASE2-SPEC.md` §3.4 (fonte do texto; este arquivo não o duplica). O wireframe da página está em `factory/UX-LANDING-WIREFRAME-SPEC.md` (PDF de 15 páginas, critérios WF-L-01..WF-L-10).

**As 11 seções, na ordem:** 1. Hero ("Terminar um texto, no seu ritmo." + "[Ver como funciona]", âncora para a seção 4); 2. O que o app faz; 3. Para quem é (3 cartões de público, cada um com 1 linha de dor — ver adendo P-01 em `factory/PO-P01-ADDENDUM.md`); 4. Como funciona (4 passos, na ordem do app); 5. As telas (nomes fixos, no máximo 3 quadros do wireframe aprovado); 6. Grátis, sem pegadinha; 7. Apoie o projeto; 8. Privacidade; 9. Limitações honestas (as 5 da seção 8, na mesma ordem); 10. Baixar; 11. Rodapé.

**User stories da fase 2 (US-P2-01..US-P2-03, da PO):** US-P2-01 — pessoa que procura ajuda para ler entende em menos de 1 minuto o que o app faz e se é para ela, sem cadastro e sem promessa de cura; US-P2-02 — acompanhante vê na página como o app trata os dados e o que ele não faz, para recomendar com tranquilidade; US-P2-03 — apoiador voluntário sabe como apoiar com valor livre, uma única vez, sem que nada mude no app se não apoiar.

**Critérios de aceite da fase 2 (AC-P2-01..AC-P2-08, da PO):** AC-P2-01 inventário gratuito completo (L-01..L-11, cada item classificado); AC-P2-02 texto completo das 11 seções, na ordem, sem preenchimento nem dado inventado; AC-P2-03 tom e proibições (`DESIGN.md` §7); AC-P2-04 consistência com a fase 1 (nomes, jornada, D-11, D-10, F-08); AC-P2-05 contribuição voluntária (opcional, fora do app, valor livre, uma única vez, sem desbloqueio e sem selo); AC-P2-06 privacidade e LGPD (dados no aparelho, nada enviado, sem analytics de terceiros, "Apagar meus dados"); AC-P2-07 limitações honestas (as 5 da seção 8); AC-P2-08 sem invenção (o que falta decidir está marcado "[a definir]" ou "a verificar pelo Arquiteto").

**Regras da página (da PO e da Luna):** a seção 10 é a única chamada para baixar; até a publicação, os botões de loja e de apoio ficam em estado "em breve" — desabilitados, sem data, sem contador, sem formulário de "avise-me" (coletar e-mail está fora desta fase); a página não tem campo de valor (o campo "Valor (opcional)" vive na tela Apoie do app); a seção 9 fica entre Privacidade (8) e Baixar (10); a página é só em modo claro no lançamento (D-P2-06); contato, links de apoio e links das lojas são [a definir pelo Ruan no gate] — a página não mostra um contato que não existe.

### 16.2 Lançamento gratuito — inventário e custos verificados

**Inventário (L-01..L-11, da PO):** L-01 hospedagem da landing page; L-02 domínio; L-03 Google Play; L-04 Apple App Store; L-05 analytics; L-06 suporte/contato; L-07 infraestrutura do app no MVP; L-08 Firebase (futuro, só depois do MVP); L-09 CI/build do app; L-10 licenças das fontes (T-05); L-11 textos prontos do app. O detalhe de cada item está em `factory/PO-PHASE2-SPEC.md` §2.

**Custos verificados pelo Arquiteto em 2026-12-10 nas fontes oficiais** (`factory/ARCHITECT-PHASE2-PLAN.md` §7; preços mudam — confirmar cada valor no momento do pagamento): Google Play **US$ 25, uma única vez**; Apple App Store **US$ 99/ano**; total do primeiro lançamento, nas duas lojas, sem domínio próprio: **US$ 124**; anos seguintes: **US$ 99/ano (só Apple)**. Domínio próprio .com.br **R$ 40/ano** no Registro.br, só se o gate decidir — o lançamento é no subdomínio gratuito do host. **Nenhum valor em reais das lojas é afirmado aqui** — a conversão depende do câmbio e das taxas do cartão no dia do pagamento. Hospedagem da landing page, infraestrutura do app no MVP (RNF-03) e CI/build (repositório público) são R$ 0, com os limites a confirmar no setup.

**Decisões técnicas da fase 2 (D-P2-01..D-P2-09, do Arquiteto):** D-P2-01 host da landing page: **GitHub Pages** (repositório público, plano Free), fallback Cloudflare Pages; D-P2-02 página estática (HTML + CSS, sem JavaScript obrigatório, sem backend, sem banco de dados, sem formulário, sem scripts de terceiros, sem build); D-P2-03 medição padrão: **nenhuma na página** (sem analytics, sem cookies) — medida de lançamento: instalações nas lojas, via Play Console e App Store Connect; D-P2-04 botões "em breve" sem `href`, desabilitados, fora da ordem de foco, com explicação em texto real; D-P2-05 fonte Atkinson Hyperlegible auto-hospedada, nunca de CDN de fontes, licença verificada em 2026-12-10 (SIL OFL 1.1; ver AGENTS.md §4); D-P2-06 página só em modo claro no lançamento; D-P2-07 lançamento no subdomínio gratuito do host; D-P2-08 CI/build do app: GitHub Actions (plano gratuito, repositório público), cota a confirmar no setup; D-P2-09 lojas: Play US$ 25 uma vez, App Store US$ 99/ano — nenhuma conta criada nesta fase; publicação só quando o MVP existir.

**Riscos da fase 2 (RP2-01..RP2-04, da PO):** custo das lojas surpreender; hospedagem "grátis" com limite escondido; página prometer mais que o app; contato sem canal definido. Riscos técnicos (T-P2-01..T-P2-06, do Arquiteto): cláusula de uso do GitHub Pages (a verificar no setup, fallback Cloudflare Pages); Vercel Hobby e uso não comercial; anuidade da Apple e disponibilidade do app; teste fechado do Play (conta pessoal nova: 12 testadores por 14 dias — a confirmar no setup); sem medição de visitas no GitHub Pages; domínio próprio (expiração e WHOIS público). Hipóteses HP2-01..HP2-04 marcadas como hipóteses em `factory/PO-PHASE2-SPEC.md` §6.2.

### 16.3 Pendências do gate da fase 2 — a DEV não decidiu nenhuma

- **C-P2-01 — Hero com botão de baixar × seção 10 como única chamada.** Resolvido pela correção UX-P2-F02 (Hero virou "[Ver como funciona]"). Se o Ruan preferir o botão de baixar no Hero, ele vira o mesmo botão "em breve" da seção 10 — e a §3.5 da PO precisa ser reescrita. Decisão do gate.
- **C-P2-02 — 5ª limitação na página.** Resolvido pela correção UX-P2-F01 (5º item acrescentado à seção 9). Se o Ruan decidir que o resumo não é limitação a comunicar na página, registra-se como exceção explícita na seção 8 — e a Luna não assina sem teste. Decisão do gate.
- **C-P2-03 — Nomes fixos na página.** Resolvido pela correção UX-P2-F03 (nomes fixos `Home/Biblioteca` e `Progresso/Relatório` na seção 5). Decisão do gate.
- **C-P2-04 — Modo escuro na página.** Proposta: só modo claro no lançamento (D-P2-06). Se o Ruan quiser modo escuro na página, é adendo posterior com os tokens de `DESIGN.md` §3.2. Decisão do gate.
- **C-P2-05 — Onboarding e Splash fora da seção 5.** Proposta da Luna: omitir deliberadamente (telas transitórias) e acrescentar 1 linha na seção 5, sem quadro: "Ao abrir pela primeira vez, 3 passos curtos explicam o app — sem cadastro." A Splash não é citada na página (G-NI-08). Decisão do gate.
- **C-P2-06 — "Avise-me quando lançar" × sem coleta de dados.** Proposta: nenhum formulário, nenhum e-mail coletado; se o Ruan quiser um "avise-me", é nova demanda com base LGPD e tratamento definidos. Decisão do gate.
- **P-01 — 1 linha de dor por público na seção 3.** Decidida pelo Ruan no gate da fase 2 (2026-12-10 15:28 UTC) — aplicada por este adendo; as linhas estão em `factory/PO-P01-ADDENDUM.md` §1. Proposta da pesquisa da Luna (ex.: "Se você larga o PDF no meio, não é falta de esforço."); antes, anotada só na legenda do wireframe da página — agora as 3 linhas estão nos 3 cartões da seção 3.
- **Outras decisões do gate da fase 2** (`factory/ARCHITECT-PHASE2-PLAN.md` §9): confirmar o host (GitHub Pages ou Cloudflare Pages); subdomínio gratuito ou domínio próprio; publicar nas duas lojas, em uma só, ou em nenhuma neste primeiro lançamento; tipo de conta em cada loja (pessoal ou organização); canal e endereço de contato (L-06); links de apoio entram na página já ou só quando o app for publicado; manter nenhuma medição na página ou autorizar medição sem cookies; URL da política de privacidade das lojas (a própria landing page, seção 8, ou página separada).

### 16.4 Fora da fase 2 — explícito

Código do app, repositório, PR, deploy ou publicação nas lojas; implementação da landing page (código HTML/CSS); domínio próprio registrado, conta de desenvolvedor criada, links de loja ativos, chave Pix publicada — nenhum é criado nesta fase; analytics de qualquer tipo no app ou na página; coleta de e-mail ou formulário de contato na landing page; validação com usuários reais da landing page (nenhum participante é prometido; o plano de validação da fase 1 continua valendo — seção 9.2).
