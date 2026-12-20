# Teste Web offline na CI (#80)

O job **Web CI / Build and smoke test (Chromium offline)** usa o mesmo build
da publicação, sem enviar nada à Vercel. O script de build valida o precache
estático (incluindo CanvasKit local) antes de abrir o navegador.

Para reproduzir, com Flutter 3.50.3, Node 24 e Google Chrome instalados, na raiz:

```sh
(cd landing && npm ci && npm run build:vercel)
node tool/smoke_web_offline.mjs
```

Se o executável do Chromium tiver outro nome, use `CHROME_BIN=/caminho/chromium`.
O teste serve o `landing/dist` apenas no loopback com uma porta efêmera,
usa perfil novo e aciona o CTA da landing e a camada de acessibilidade do
Flutter. Depois de confirmar que o worker controla a página e já armazenou
os arquivos, o teste encerra o servidor, desliga a rede no navegador,
recarrega `/web/`, abre **O caminho da água** e verifica o primeiro trecho.
Isso não testa voz offline, instalação da PWA nem Android/iOS.

Em falhas, consulte `build/web-smoke/` (diagnóstico e captura, se
disponível). No GitHub Actions, o artefato tem retenção de 7 dias. Os dados
do cenário vêm do próprio texto pronto da aplicação, sem conta ou arquivos
do usuário.
