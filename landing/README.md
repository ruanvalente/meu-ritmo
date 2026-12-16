# landing/

Landing page do Meu Ritmo (MR-12, issue #11), com a copy final v5 validada
pelo Ruan em 2026-12-16 (PDF final limpo): 11 seções na ordem aprovada
+ Perguntas frequentes (5 perguntas) entre Bom saber e Baixar. Desktop e
mobile com exatamente os mesmos textos, na mesma ordem, sem linguagem
interna na página renderizada.

## Stack (decisão do Ruan, 2026-12-15)

- **Astro + TypeScript** com build estático (`output: 'static'`). Esta
  decisão **supera** D-P2-01 (GitHub Pages) e D-P2-02 (HTML + CSS sem
  build) do plano original.
- **Hospedagem prevista: Vercel**, com Root Directory `landing/`, preview
  por PR e produção só com aprovação do Ruan. Nenhum deploy, conta ou
  domínio foi criado nesta demanda.
- TypeScript `strict` e `astro check` obrigatório (o build só transpila,
  não faz type-check).
- **JavaScript mínimo, só o menu mobile** (pedido do Ruan, 2026-12-16):
  um script inline pequeno no `Hero.astro` para `aria-expanded`, fechar ao
  escolher um item, `Esc` e reset ao voltar ao desktop — sem ele, o
  `<details>`/checkbox não fecha ao clicar num link nem expõe o estado
  corretamente. Sem islands, sem framework de UI, sem View Transitions,
  sem prefetch. Perguntas frequentes em `<details>` nativo. Sem
  JavaScript, o botão some e os links ficam visíveis em coluna.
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
├── public/                # favicon.svg (coruja) + apple-touch-icon.png
└── src/
    ├── assets/mascote/    # coruja em SVG (texto), decorativa
    ├── components/        # uma seção por componente .astro
    ├── data/content.ts    # textos das seções, tipados
    ├── layouts/BaseLayout.astro
    ├── pages/index.astro  # monta as 11 seções + Perguntas frequentes
    └── styles/global.css  # tokens da paleta v4 e base
```

## Conteúdo e regras da página

- Cabeçalho com símbolo da coruja + "Meu Ritmo" e navegação (Como
  funciona · Para quem é · Privacidade · Perguntas frequentes). No mobile
  (≤ 44rem), botão "Menu" (hambúrguer, alvo de 56 px, `aria-expanded`/
  `aria-controls`) abre os mesmos 4 links em coluna; fecha ao escolher um
  item ou com `Esc` (foco volta ao botão). Desktop inalterado. Hero em
  degradê bege/creme com a coruja SVG, eyebrow "Leitura guiada · Foco ·
  Compreensão", headline serifada "Terminar um texto, no seu ritmo." e
  barra branca flutuante (Importar · Ajustar · Ler · Confirmar e pausar
  + "Ver como funciona" + "Grátis · Sem assinatura · Sem conta
  obrigatória"). Sem botão de baixar no hero: a seção Baixar é o único
  chamado.
- Grátis dito na cara ("Grátis para ler. Sem pegadinha."), incluindo
  "Não é um teste gratuito: o uso principal não vira assinatura depois."
- Apoie opcional, único, valor livre, fora do app: botões "Apoiar com
  Pix" e "Apoiar no Apoia.se" inativos (sem `href`, fora da ordem de
  foco, `aria-disabled`, cursor `not-allowed`), sem destino inventado;
  os endereços são ligados na publicação.
- Bom saber: os 5 itens da copy final (PDF em uma coluna, Foto da
  página, Resumo de cada trecho, Voz de leitura, Seu progresso no
  aparelho), antes de Perguntas frequentes e Baixar.
- Baixar ("Leve o Meu Ritmo com você."): botões das lojas desabilitados
  com fundo cinza esmaecido, ícone sem cor, cursor `not-allowed`, sem
  `href` e fora do foco — "Em breve na Google Play" e "Em breve na App
  Store", com contraste do texto ≥ 4,5:1. Na publicação, viram botões
  brancos ativos ligados às páginas do app em cada loja. **Gate:** os
  badges oficiais das lojas (Apple/Google, sem alterar) entram na
  publicação; até lá a página usa só texto com ícone genérico simples —
  nenhuma logo simplificada foi desenhada. Se o badge oficial for
  binário, o upload é via interface web do GitHub, pelo Ruan.
- Rodapé: símbolo da coruja + "Meu Ritmo", tagline, percurso, os 4
  links, "Desenvolvido por Ruan Valente." com somente o nome linkado ao
  portfólio dele (sem URL visível) e "© 2026 Meu Ritmo. Todos os
  direitos reservados."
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
JavaScript — sem parallax, sem contador animado. O fade de entrada das
seções ao rolar é CSS puro (scroll-driven animations), pedido pelo Ruan
em 2026-12-16.

- **Um único loop na página: o hero.** Respiro de escala de 1 a 1,02
  (no máximo 2%), com `transform-origin: 50% 100%` (origem na base),
  ciclo de 3,6 s, `ease-in-out`, ida e volta (`infinite alternate`).
  É a única animação infinita da página. Nunca piscando ou pulsando.
- **Todas as outras aparições são estáticas**: banner (Como funciona e
  Privacidade), split (Para quem e Apoie), Baixar e Rodapé não animam
  nem reagem a hover. O padrão do componente `Mascote` é
  `motion="nenhum"`; só o hero pede `motion="respiro"`.
- **Fade suave por seção ao rolar** (pedido do Ruan, 2026-12-16):
  scroll-driven animations em CSS puro (`animation-timeline: view()`,
  `animation-range: entry 0% entry 35%`, só `opacity` de 0 a 1 em
  `section`/`footer`), dentro de `@supports (animation-timeline:
  view())` e de `@media (prefers-reduced-motion: no-preference)`. Sem
  suporte, sem JavaScript ou com reduced motion, nenhum estado escondido
  é aplicado: o conteúdo fica sempre visível no estado final. Scroll
  suave nas âncoras e transições de 200 ms completam o movimento entre
  seções; o loop calmo único da coruja no hero é mantido.
- **Cards não interativos não sobem no hover** (não fingir
  clicabilidade): nos cards de O que o app faz e de Telas, só a coruja
  inclina −3° em `:hover` e em `:focus-within`, em 200 ms. Os cards de
  Limitações não têm movimento nenhum.
- **Botões e links sobem 2 px em hover e em foco** (`:focus-visible`,
  com o anel de foco instantâneo). Mudanças de cor e sombra são
  instantâneas.
- **Transições de 200 ms** (faixa aprovada: 120–240 ms), curva
  `cubic-bezier(0.22, 1, 0.36, 1)`, só `transform` e `opacity`. Em
  Perguntas frequentes, o sinal `+` gira e a resposta surge com fade
  curto, também em 200 ms. Scroll suave nas âncoras (`scroll-behavior: smooth`).
- `prefers-reduced-motion: reduce` desliga **tudo**: o loop do hero, o
  fade de entrada das seções, as transições, os deslocamentos de
  hover/foco e o scroll suave voltam ao comportamento instantâneo, com
  a coruja estática e o conteúdo visível. Nenhuma informação depende do
  movimento.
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
- **Endereços de apoio e das lojas**: ligados na publicação; até lá,
  botões inativos com os rótulos finais, sem destino inventado.
- Favicon da coruja (decisão do Ruan, 2026-12-16): `public/favicon.svg`
  é o mascote principal idêntico sobre fundo papel (texto, viaja pelo
  snapshot-push) + `theme-color` bege. `public/apple-touch-icon.png`
  (180×180, gerado do mesmo SVG) é binário: **precisa de upload pela
  interface web do GitHub** para entrar no PR — sem ele, o iOS usa o
  fallback genérico e nada quebra. Sem manifesto/PWA (regra do projeto),
  então sem ícones 192/512. SEO mínimo com a copy final v5: `<title>`
  "Meu Ritmo — Terminar um texto, no seu ritmo" e a descrição da copy
  final.
