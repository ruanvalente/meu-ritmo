# landing/

Landing page do Meu Ritmo (MR-12, issue #11), implementada a partir do
protótipo v4 validado pelo Ruan em 2026-12-15: 11 seções na ordem aprovada
+ FAQ curta de 5 perguntas entre Limitações e Baixar.

## Stack (decisão do Ruan, 2026-12-15)

- **Astro + TypeScript** com build estático (`output: 'static'`). Esta
  decisão **supera** D-P2-01 (GitHub Pages) e D-P2-02 (HTML + CSS sem
  build) do plano original.
- **Hospedagem prevista: Vercel**, com Root Directory `landing/`, preview
  por PR e produção só com aprovação do Ruan. Nenhum deploy, conta ou
  domínio foi criado nesta demanda.
- TypeScript `strict` e `astro check` obrigatório (o build só transpila,
  não faz type-check).
- **Zero JavaScript** no cliente: sem islands, sem framework de UI, sem
  View Transitions, sem prefetch. FAQ em `<details>` nativo.
- Sem `@astrojs/vercel` (site estático não precisa de adapter) e sem
  analytics: Vercel Web Analytics e Speed Insights ficam desligados, sem
  pacotes instalados. Sem cookie, modal ou formulário.
- Dependências exatas e fechadas: `astro` 7.5.1; dev `@astrojs/check`
  0.9.12 e `typescript` 6.0.3. Node `engines >=22.23.4`. npm +
  `package-lock.json`. Nada além sem gate do Ruan.

## Como rodar

```sh
npm install
npm run check   # astro check (tipos)
npm run build   # gera dist/ estático
npm run dev     # desenvolvimento local
```

## Estrutura

```
landing/
├── astro.config.mjs
├── package.json / package-lock.json
├── tsconfig.json          # strict
└── src/
    ├── assets/mascote/    # coruja em SVG (texto), decorativa
    ├── components/        # uma seção por componente .astro
    ├── data/content.ts    # textos das seções, tipados
    ├── layouts/BaseLayout.astro
    ├── pages/index.astro  # monta as 11 seções + FAQ
    └── styles/global.css  # tokens da paleta v4 e base
```

## Conteúdo e regras da página

- Hero em degradê bege/creme com a coruja SVG, headline serifada
  "Terminar um texto, no seu ritmo." e barra branca flutuante
  (Importar · Configurar · Ler · Pausar + "Ver como funciona"). Sem
  botão de baixar no hero: a seção Baixar é o único chamado.
- Grátis no núcleo dito na cara, incluindo "Não é teste grátis: não
  vira assinatura depois."
- Apoie opcional, único, valor livre, fora do app: botões "em breve"
  inativos (sem `href`, fora da ordem de foco, com explicação em texto).
  Links Pix/Apoia.se [a definir].
- Limitações honestas: as 5 de `PRODUCT.md` §8, na mesma ordem, antes
  de Baixar.
- Baixar: botões das lojas brancos "Em breve na Google Play / App
  Store", sem data, sem `href`, fora do foco, com explicação em texto.
  **Gate:** os badges oficiais das lojas (Apple/Google, sem alterar)
  entram na publicação; até lá a página usa só texto com ícone genérico
  simples — nenhuma logo simplificada foi desenhada. Se o badge oficial
  for binário, o upload é via interface web do GitHub, pelo Ruan.
- Rodapé com nome de trabalho e contato [a definir]. Contato real antes
  de publicar.
- Sem linguagem clínica ("não diagnostica, não trata e não promete
  melhora"), sem preço, data, métrica ou depoimento inventados. Botões
  das lojas só na landing, nunca no app.

## Fontes (gate de binários)

Binários não viajam pelo snapshot-push do conector (só UTF-8), então
nenhum `.ttf`/`.woff2` é commitado aqui. A página usa pilha de fontes
do sistema: serifada display (Georgia, "Times New Roman", serif) nos
títulos e sans legível do sistema no corpo. **Gate:** Atkinson
Hyperlegible (corpo) e a serifada display auto-hospedadas entram depois,
via upload pela interface web do GitHub pelo Ruan (precedente MR-05),
com `@font-face` local — nunca CDN de fonte. As pilhas já nomeiam
"Atkinson Hyperlegible" e "Noto Serif Display" primeiro, então a troca
é só adicionar os arquivos e o `@font-face`.

## Motion (baixa estimulação, só CSS)

Decisão da review de motion da coruja (Luna, com PO Roberta, Arquiteto
Theo e QA Caio, 2026-12-15), a partir do pedido do Ruan: a coruja se
move onde a pessoa chega; onde ela lê ou escolhe, fica quieta. Zero
JavaScript — sem reveal ao rolar, sem parallax, sem contador animado.

- **Um único loop na página: o hero.** Respiro de escala de 1 a 1,02
  (no máximo 2%), com `transform-origin: 50% 100%` (origem na base),
  ciclo de 3,6 s, `ease-in-out`, ida e volta (`infinite alternate`).
  É a única animação infinita da página. Nunca piscando ou pulsando.
- **Todas as outras aparições são estáticas**: banner (Como funciona e
  Privacidade), split (Para quem e Apoie), Baixar e Rodapé não animam
  nem reagem a hover. O padrão do componente `Mascote` é
  `motion="nenhum"`; só o hero pede `motion="respiro"`.
- **Cards não interativos não sobem no hover** (não fingir
  clicabilidade): nos cards de O que o app faz e de Telas, só a coruja
  inclina −3° em `:hover` e em `:focus-within`, em 200 ms. Os cards de
  Limitações não têm movimento nenhum.
- **Botões e links sobem 2 px em hover e em foco** (`:focus-visible`,
  com o anel de foco instantâneo). Mudanças de cor e sombra são
  instantâneas.
- **Transições de 200 ms** (faixa aprovada: 120–240 ms), curva
  `cubic-bezier(0.22, 1, 0.36, 1)`, só `transform` e `opacity`. No
  FAQ, o sinal `+` gira e a resposta surge com fade curto, também em
  200 ms. Scroll suave nas âncoras (`scroll-behavior: smooth`).
- `prefers-reduced-motion: reduce` desliga **tudo**: o loop do hero, as
  transições, os deslocamentos de hover/foco e o scroll suave voltam
  ao comportamento instantâneo, com a coruja estática. Nenhuma
  informação depende do movimento.
- Qualquer motion que exija JavaScript não entra: vira gate para o
  Ruan decidir.

## Acessibilidade

`lang="pt-BR"`, 1 `h1`, 1 `h2` por seção, listas reais, marcos
`main`/`footer`, foco visível de 3 px, alvos de pelo menos 56 px,
reflow a 320 px sem rolagem horizontal, contraste ≥ 4,5:1 nos pares da
paleta v4 (bege `#E9DFD0`, papel `#FAF6EE`, tinta `#1A1815`, texto
`#2B2620`, secundário `#5C5246`, terracota `#92421C`, marigold
`#E89B1C` só em decoração), sem texto sobre o mascote (decorativo,
`aria-hidden`), títulos fantasma decorativos (`aria-hidden`), modo
claro no lançamento.

## Gates e follow-ups registrados

- **Fontes auto-hospedadas** (Atkinson Hyperlegible + serifada display):
  upload binário via interface web, pelo Ruan.
- **Badges oficiais das lojas**: entram na publicação, sem alterar;
  binário via interface web se necessário.
- **CI da landing**: o workflow existente é do Flutter e editar
  `.github/workflows/` exige a interface web (o conector retorna 403).
  Este PR não mexe na CI; a evidência é `astro check` + `astro build`
  locais. Job de CI da landing é follow-up via interface web, decisão
  do Ruan.
- **Vercel Hobby × contribuição voluntária**: os Termos da Vercel
  restringem o Hobby a uso pessoal/não comercial e não há garantia
  documental atual de que links Pix/Apoia.se sejam permitidos no
  Hobby. Os links ficam inativos; antes de ativar: confirmar com o
  suporte da Vercel, ou Pro pago, ou fallback GitHub/Cloudflare Pages.
  Ao conectar a conta, **ativar o opt-out** de treinamento de IA dos
  Termos §3 nas configurações (opt-out ligado = treinamento de IA
  desligado).
- **Contato, links de apoio e das lojas**: [a definir] até fato
  confirmado; contato real antes de publicar.
- Sem favicon de marca até decisão de marca do Ruan. SEO mínimo com o
  texto existente: `<title>` e descrição com a frase do hero.
