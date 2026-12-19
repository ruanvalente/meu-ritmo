# ADR-0012: Dados da versão web — SQLite no navegador, PDF por seletor/arrastar e arquivo de biblioteca

## Status

Proposed — decisão técnica da issue #70 (WEB-06), com as dependências
`file_picker` e `sqflite_common_ffi_web` aprovadas pelo Ruan em
2026-12-19 (rota A do Arquiteto Theo). Aguarda o gate humano sobre o
diff; publicação/domínio continua gate próprio.

## Date

2026-12-19

## Context

A fundação web (#65) deixou a biblioteca em memória
(`MemoryTextRepository`), importação de arquivo indisponível honesta
e PWA com manifest/ícones. A #70 fecha o comportamento fora da tela:
PDF por seletor e arrastar/soltar, dados persistentes só no
navegador, exportar/importar biblioteca em arquivo e offline após a
primeira visita — sem conta, sem rede nova, foto/OCR fora da v1 web
(D-WEB-05).

## Decision

- **`sqflite_common_ffi_web` ^1.3.2** atrás da mesma camada de dados:
  a fábrica web injeta `databaseFactoryFfiWeb` no
  `SqfliteTextRepository` existente, mesmo esquema v4 e mesmas
  consultas do celular; SQLite WASM guardado em IndexedDB, com
  `navigator.storage.persist()` quando disponível (melhoria, nunca
  requisito). Os arquivos `web/sqlite3.wasm` e `web/sqflite_sw.js`
  são gerados por `dart run sqflite_common_ffi_web:setup` e sobem
  junto do site. `MemoryTextRepository` fica como contrato
  executável e reserva de plataforma desconhecida.
- **`file_picker` ^13.6.3** para o seletor de PDF e para
  escolher/baixar o arquivo de biblioteca. Arrastar e soltar no
  desktop usa eventos DOM via `dart:js_interop` atrás de um
  adaptador de apresentação, sem pacote extra; o seletor é o
  caminho completo, inclusive por teclado. PDF continua no
  `pdfrx`/PDFium já aprovado, extraído no aparelho com a mesma
  validação do celular (tamanho, assinatura, mensagens honestas).
  O tamanho é conferido antes de ler qualquer byte: nos
  seletores, a pré-carga padrão do `file_picker` web
  (`withData: true`, que lê o arquivo inteiro ao escolher) é
  desligada via `FilePickerWebOptions(withData: false)` atrás de
  import condicional em `core/platform/` — a opção só existe no
  pacote web do próprio `file_picker` aprovado, sem dependência
  nova; no arrastar e soltar, `file.size` é conferido antes do
  `arrayBuffer()`. Acima do limite (PDF 10 MiB, biblioteca
  64 MiB), a recusa é a mesma mensagem calma, sem o arquivo
  entrar na memória. O `file_picker` também entra no binário
  mobile sem uso nesta fatia (a interface de exportar/importar é
  só da web): é o custo aceito para o caminho futuro
  celular↔computador usar o mesmo seletor e o mesmo formato,
  sem trocar de pacote depois.
- **Arquivo de biblioteca JSON versionado próprio** (formato
  `meu-ritmo-biblioteca`, versão 1), não despejo do SQLite: textos
  com trechos e progresso, sessões e respostas; nome e preferências
  fora (decisão do gate). Importação valida o arquivo inteiro
  (tipos, limites, referências, duplicidades) antes de qualquer
  escrita, recusa versão futura sem perda, mostra a contagem para
  confirmação e aplica mescla transacional por id com
  mais-recente-vence — nunca apaga o que só existe no destino.
- **Aviso de limpeza onde a pessoa decide**: Importar e Progresso
  dizem que limpar os dados do navegador apaga a biblioteca e que
  exportar é a cópia de segurança. Limitações em
  `docs/web-limitacoes.md`.
- **PWA**: manifest/ícones da #65 mantidos. O Flutter 3.50 não gera
  mais cache offline (o `flutter_service_worker.js` gerado só se
  desregistra), então a casca é nossa: `web/sw.js`, registrado no
  `index.html`, com bootstrap próprio sem o service worker do
  Flutter. O precache é completo para abrir e ler offline após a
  primeira visita — casca, CanvasKit (js/wasm e variantes),
  fontes, `prontos.json`, mascotes SVG, banco e leitor de PDF —
  em duas listas: essencial atômica (`cache.addAll`, ou tudo ou
  nada) e variantes/apoio tolerante (um a um, falha não derruba a
  instalação). O nome do cache carrega a versão do
  `pubspec.yaml` (release nova, cache novo; o antigo é apagado no
  activate, sem misturar versões e sem tocar no IndexedDB), e a
  casca que decide a versão (`index.html`,
  `flutter_bootstrap.js`, `flutter.js`, `main.dart.js`,
  `version.json`) é rede-primeiro com reserva no cache, guardando
  só resposta `ok`; o restante é cache-primeiro com atualização
  por trás. Atualização de versão não apaga IndexedDB.
- **Build canônico da web** (publicação e qualquer prova de
  offline), sem CanvasKit de CDN — com o CDN padrão, a primeira
  visita depende de rede externa e o offline não se sustenta:

  ```sh
  flutter build web --release --no-web-resources-cdn
  python3 tool/check_web_offline.py
  ```

  `tool/check_web_offline.py` confronta `web/sw.js` com o
  `build/web` gerado e falha se faltar item essencial no
  precache, se o precache listar arquivo que não existe no build
  (um 404 derrubaria a instalação), se o
  `flutter_bootstrap.js` gerado não estiver com
  `useLocalCanvasKit: true` ou se a versão do cache divergir do
  `pubspec.yaml`. Ligar o script num job de CI é gate próprio
  (`.github/workflows` não entra nesta fatia); ele já está pronto
  e nomeado para isso. Domínio/hospedagem continua gate próprio.

## Alternatives Considered

### DOM/IndexedDB artesanal, sem dependência nova (rota B)

- Prós: nenhuma dependência nova.
- Contras: `localStorage` (~5 MB) pode estourar com biblioteca real;
  IndexedDB artesanal duplica esquema e consultas numa camada
  paralela frágil, com risco de perda silenciosa.
- Rejeitada pelo Arquiteto e pelo gate: cumpre uma demo, não o
  AC-02/03 com honestidade.

### Drift no lugar do sqflite

- Prós: suporte web maduro, mesmo SQLite.
- Contras: migração da camada de dados inteira, mexendo no celular
  já publicado, por um ganho que a rota A entrega sem tocar no
  mobile.
- Rejeitada nesta fatia.

### Exportar despejo do banco SQLite

- Prós: implementação menor.
- Contras: formato preso ao esquema interno, sem validação legível,
  sem mescla por id e sem caminho celular↔computador controlado.
- Rejeitada: o JSON versionado é o contrato; o esquema continua
  detalhe interno.
