# landing/

Landing page estática do Meu Ritmo (MR-12). A página em si ainda não foi implementada — este README registra o plano aprovado, sem inventar conteúdo.

## Plano aprovado (D-P2-01..D-P2-09)

| ID | Decisão |
|---|---|
| D-P2-01 | Host: **GitHub Pages** (repositório público, plano Free). Fallback: Cloudflare Pages. |
| D-P2-02 | Página estática: HTML + CSS, sem JavaScript obrigatório, sem backend, sem banco de dados, sem formulário, sem scripts de terceiros, sem build. |
| D-P2-03 | Medição padrão: **nenhuma na página** (sem analytics, sem cookies). Medida de lançamento: instalações nas lojas, via Play Console e App Store Connect. |
| D-P2-04 | Botões "em breve": sem `href`, desabilitados, fora da ordem de foco, com explicação em texto real. Quando o app for publicado, passam a links reais — a troca é 1 estado, não redesenho. |
| D-P2-05 | Fonte Atkinson Hyperlegible auto-hospedada, nunca de CDN de fontes. Licença verificada em 2026-12-10 (SIL OFL 1.1; ver `AGENTS.md` §4). |
| D-P2-06 | Página só em modo claro no lançamento. |
| D-P2-07 | Lançamento no subdomínio gratuito do host. Domínio próprio só por decisão do gate, depois do nome final. |
| D-P2-08 | CI/build do app: GitHub Actions (plano gratuito, repositório público), cota a confirmar no setup. |
| D-P2-09 | Lojas: Google Play US$ 25 uma vez; App Store US$ 99/ano. Nenhuma conta criada nesta fase. |

## Estrutura prevista (AGENTS.md §12.1)

```
landing/
├── index.html   # as 11 seções, HTML semântico (1 h1, 1 h2 por seção, listas reais)
├── styles.css   # só os tokens de DESIGN.md §3.1
├── fonts/       # Atkinson Hyperlegible auto-hospedada — licença verificada em 2026-12-10 (SIL OFL 1.1; AGENTS.md §4)
└── images/      # os 3 quadros do wireframe (Home/Biblioteca, Sessão, Compreensão), com alt
```

Nenhum outro arquivo no lançamento: sem `robots.txt` inventado, sem sitemap, sem manifesto.

## As 11 seções, na ordem (PRODUCT.md §16.1)

1. Hero ("Terminar um texto, no seu ritmo." + "[Ver como funciona]", âncora para a seção 4)
2. O que o app faz
3. Para quem é (3 cartões, cada um com 1 linha de dor — P-01, aprovada no gate da fase 2)
4. Como funciona (4 passos, na ordem do app)
5. As telas (nomes fixos, no máximo 3 quadros do wireframe aprovado)
6. Grátis, sem pegadinha
7. Apoie o projeto
8. Privacidade
9. Limitações honestas (as 5 de PRODUCT.md §8, na mesma ordem, entre Privacidade e Baixar)
10. Baixar
11. Rodapé

Texto completo da página: área de trabalho da factory, `factory/PO-PHASE2-SPEC.md` §3.4 (fonte do texto; não duplicado aqui). Wireframe aprovado: `factory/UX-LANDING-WIREFRAME-SPEC.md` (PDF de 15 páginas, WF-L-01..WF-L-10) — fora do repositório até decisão do gate.

## Regras que valem para a página

- A seção 10 é a única chamada para baixar; até a publicação, os botões de loja e de apoio ficam em estado "em breve" — sem data, sem contador, sem formulário de "avise-me".
- A página não tem campo de valor (o campo "Valor (opcional)" vive na tela Apoie do app).
- Contato, links de apoio e links das lojas são [a definir pelo Ruan no gate] — a página não mostra um contato que não existe.
- Sem analytics, cookie, pixel, script de terceiro ou formulário.
- Sem preço na página — nem os valores verificados das lojas são conteúdo da página.
- Sem data de lançamento, métrica, depoimento, endereço de contato ou link inventado.
- Sem favicon de marca até decisão de marca do Ruan.
- SEO mínimo, com texto existente: `<title>` e descrição com a frase do Hero.
- Publicação no GitHub Pages a partir da branch não precisa de workflow (AGENTS.md §12.2). Se houver workflow do Pages, ele vai pela interface web da GitHub (a GitHub App da Muse não tem permissão de workflows) e é tratado em MR-12, não em MR-02.
- Modo exato de publicação (branch source vs. Actions) a confirmar no setup — T-P2-01; a cláusula de uso do GitHub Pages também é verificada no setup, com fallback Cloudflare Pages sem redesenho.
