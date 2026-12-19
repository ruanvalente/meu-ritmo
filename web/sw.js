// Service worker do Meu Ritmo (issue #70): depois da primeira
// visita completa, o app abre e lê a biblioteca sem rede. O
// Flutter não gera mais cache offline, então a casca é nossa.
// Dados da biblioteca vivem em IndexedDB e nunca passam por aqui.
//
// O nome do cache carrega a versão do pubspec.yaml: release nova
// instala cache novo e o activate apaga o antigo, sem misturar
// arquivos de versões diferentes (e sem tocar no IndexedDB).
// tool/check_web_offline.py confere este arquivo contra o
// build/web e falha se faltar item essencial, se sobrar item que
// não existe no build (um 404 derrubaria o precache atômico) ou
// se a versão aqui divergir do pubspec.yaml.
const CACHE = 'meu-ritmo-0.1.1+2';

// Essencial para abrir e ler offline: entra de uma vez
// (cache.addAll é atômico — ou tudo, ou nada). A existência de
// cada item no build é garantida por tool/check_web_offline.py.
const PRECACHE_ESSENCIAL = [
  './',
  'index.html',
  'main.dart.js',
  'flutter_bootstrap.js',
  'flutter.js',
  'manifest.json',
  'favicon.png',
  'icons/Icon-192.png',
  'icons/Icon-512.png',
  'icons/Icon-maskable-192.png',
  'icons/Icon-maskable-512.png',
  'canvaskit/canvaskit.js',
  'canvaskit/canvaskit.wasm',
  'sqlite3.wasm',
  'sqflite_sw.js',
  'assets/AssetManifest.bin',
  'assets/AssetManifest.bin.json',
  'assets/FontManifest.json',
  'assets/assets/fonts/AtkinsonHyperlegible-Regular.ttf',
  'assets/assets/fonts/AtkinsonHyperlegible-Bold.ttf',
  'assets/assets/fonts/NotoSerifDisplay-SemiBold.ttf',
  'assets/assets/fonts/OpenDyslexic-Regular.otf',
  'assets/assets/fonts/OpenDyslexic-Bold.otf',
  'assets/fonts/MaterialIcons-Regular.otf',
  'assets/fonts/fallback/Roboto-Regular.ttf',
  'assets/assets/texts/prontos.json',
  'assets/assets/mascote/mascote-coruja-boas-vindas.svg',
  'assets/assets/mascote/mascote-coruja-contorno.svg',
  'assets/assets/mascote/mascote-coruja-curiosa.svg',
  'assets/assets/mascote/mascote-coruja-pausa.svg',
  'assets/assets/mascote/mascote-coruja-preta-cards.svg',
  'assets/assets/mascote/mascote-coruja-principal.svg',
  'assets/assets/mascote/mascote-coruja-sobre-escuro.svg',
  'assets/shaders/ink_sparkle.frag',
  'assets/shaders/stretch_effect.frag',
  'assets/packages/material_ui/shaders/ink_sparkle.frag',
  'assets/packages/pdfrx/assets/pdfium.wasm',
  'assets/packages/pdfrx/assets/pdfium_client.js',
  'assets/packages/pdfrx/assets/pdfium_worker.js',
];

// Variantes do CanvasKit que outro navegador pode pedir e
// arquivos de apoio: precache tolerante, um a um — se um falhar,
// a instalação continua (a variante que este navegador usa já
// entra no cache pelo uso na primeira visita).
const PRECACHE_TOLERANTE = [
  'version.json',
  'canvaskit/chromium/canvaskit.js',
  'canvaskit/chromium/canvaskit.wasm',
  'canvaskit/skwasm.js',
  'canvaskit/skwasm.wasm',
  'canvaskit/skwasm_heavy.js',
  'canvaskit/skwasm_heavy.wasm',
  'canvaskit/webparagraph/canvaskit.js',
  'canvaskit/webparagraph/canvaskit.wasm',
  'canvaskit/wimp.js',
  'canvaskit/wimp.wasm',
];

// Casca que decide a versão: rede primeiro (com reserva no
// cache) para uma publicação nova não ficar presa atrás de
// bootstrap/main antigos dentro da mesma versão.
const REDE_PRIMEIRO = new Set([
  'index.html',
  'flutter_bootstrap.js',
  'flutter.js',
  'main.dart.js',
  'version.json',
]);

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches
      .open(CACHE)
      .then(async (cache) => {
        await cache.addAll(PRECACHE_ESSENCIAL);
        await Promise.allSettled(
          PRECACHE_TOLERANTE.map((item) => cache.add(item)),
        );
      })
      .then(() => self.skipWaiting()),
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) =>
        Promise.all(
          keys.filter((key) => key !== CACHE).map((key) => caches.delete(key)),
        ),
      )
      .then(() => self.clients.claim()),
  );
});

function guardarSeOk(request, response) {
  if (!response.ok) return response;
  const copy = response.clone();
  caches.open(CACHE).then((cache) => cache.put(request, copy));
  return response;
}

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  if (request.mode === 'navigate') {
    event.respondWith(
      fetch(request)
        .then((response) => guardarSeOk('index.html', response))
        .catch(() => caches.match('index.html')),
    );
    return;
  }

  const base = new URL(self.registration.scope).pathname;
  const relativo = url.pathname.startsWith(base)
    ? url.pathname.slice(base.length)
    : url.pathname.slice(1);
  if (REDE_PRIMEIRO.has(relativo)) {
    event.respondWith(
      fetch(request)
        .then((response) => guardarSeOk(request, response))
        .catch(() => caches.match(request)),
    );
    return;
  }

  // Cache primeiro, rede atualiza por trás: abrir offline é
  // imediato e a versão nova chega na visita seguinte, sem apagar
  // dado nenhum.
  event.respondWith(
    caches.match(request).then((cached) => {
      const network = fetch(request)
        .then((response) => guardarSeOk(request, response))
        .catch(() => cached);
      return cached || network;
    }),
  );
});
