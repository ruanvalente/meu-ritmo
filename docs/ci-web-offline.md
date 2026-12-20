# Teste Web offline na CI (#80)

O job **Web CI / Build and smoke test (Chromium offline)** usa o mesmo build
da publicação, sem enviar nada à Vercel. O script de build valida o precache
estático (incluindo CanvasKit local) e identifica os bytes de cada build
antes de abrir o navegador. O job também testa o worker contra duas
publicações simuladas, incluindo um precache rejeitado.

Para reproduzir, com Flutter 3.50.3, Node 24 e Google Chrome instalados, na raiz:

```sh
node --test tool/test_web_service_worker.mjs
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

## Atualizar a versão offline (#87)

O build integrado imprime a mesma versão do app, mas carimba a geração
pelo conteúdo da publicação. O navegador verifica a integridade dos
arquivos do precache antes de instalar o worker. Quando outro build é
publicado, as abas controladas continuam lendo o cache da sua própria
geração; para atualizar um leitor já controlado, feche todas as abas do
leitor e abra-o novamente após a instalação do novo worker. O cache
pertence ao escopo do leitor e não modifica o banco da biblioteca.

A versão antiga do worker não muda retroativamente: na primeira transição,
é preciso sair das abas ainda controladas pelo worker legado para o novo
comportamento tomar efeito. O teste de duas publicações usa fixtures da
camada de cache; a leitura real em Chromium usa o build integrado.

Se o navegador remover manualmente um arquivo essencial da geração ativa,
o pedido fica indisponível em vez de carregar bytes de outra publicação.
Uma instalação nova rejeitada não substitui a geração anterior.

Para exercitar a atualização no app Flutter no mesmo perfil do Chromium,
copie a saída da verificação acima e carimbe a cópia como outra geração.
O teste usa um texto fictício, compara o HTML da aba antiga antes de sair
do escopo e confere o mesmo título e o segundo trecho depois da troca
e de recarregar sem servidor. O smoke curto da CI não executa este modo.

```sh
release_b="$(mktemp -d)"
cp -R landing/dist/. "$release_b/"
cp web/sw.js "$release_b/web/sw.js"
python3 - "$release_b/web/index.html" <<'PY'
from pathlib import Path
import sys
page = Path(sys.argv[1])
html = page.read_text()
anchor = '<html lang="pt-BR">'
assert html.count(anchor) == 1
page.write_text(html.replace(anchor, '<html lang="pt-BR" data-qa-build="new">'))
PY
python3 tool/check_web_offline.py "$release_b/web" --stamp
WEB_SMOKE_UPDATE_DIST="$release_b" node tool/smoke_web_offline.mjs
```
