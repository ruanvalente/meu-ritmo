// Leitor offline: cada worker controla uma única geração de arquivos.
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

// Metadado não necessário para abrir o leitor.
const PRECACHE_TOLERANTE = ['version.json'];


// O build integrado substitui este valor só em dist/web/sw.js.
const BUILD_INTEGRITY = null;
const BASE = new URL(self.registration.scope);
const CACHE_PREFIX = `meu-ritmo:web:${BASE.href}:`;
const SNAPSHOT = `${CACHE_PREFIX}${CACHE}:${BUILD_INTEGRITY?.id}`;
const ARQUIVOS = new Set([...PRECACHE_ESSENCIAL, ...PRECACHE_TOLERANTE]);

function pedidoDeInstalacao(item) {
  const integrity = BUILD_INTEGRITY.files[item];
  if (!integrity) throw new Error(`Precache sem integridade: ${item}`);
  return new Request(new URL(item, BASE), { cache: 'reload', integrity });
}

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    if (!BUILD_INTEGRITY) {
      // O Flutter dev server não serve a publicação offline.
      throw new Error('O leitor offline precisa do build integrado.');
    }
    const existing = await caches.has(SNAPSHOT);
    const cache = await caches.open(SNAPSHOT);
    try {
      if (existing && (await Promise.all(PRECACHE_ESSENCIAL.map((item) =>
        cache.match(new URL(item, BASE)),
      ))).every(Boolean)) return;
      await cache.addAll(PRECACHE_ESSENCIAL.map(pedidoDeInstalacao));
      await Promise.allSettled(
        PRECACHE_TOLERANTE.map(async (item) => cache.add(pedidoDeInstalacao(item))),
      );
    } catch (error) {
      if (!existing) await caches.delete(SNAPSHOT);
      throw error;
    }
  })());
  // Não tome controle de uma aba aberta pela geração anterior.
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter((key) =>
      key.startsWith(CACHE_PREFIX) && key !== SNAPSHOT,
    ).map((key) => caches.delete(key)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== BASE.origin || !url.pathname.startsWith(BASE.pathname)) return;

  const relativo = url.pathname.slice(BASE.pathname.length) || './';
  const item = request.mode === 'navigate' ? 'index.html' : relativo;
  if (!ARQUIVOS.has(item)) return;

  // O alias da publicação pode já apontar para outro build. Um item
  // gerenciado ausente não pode trazer bytes dessa outra publicação.
  event.respondWith((async () => {
    const cache = await caches.open(SNAPSHOT);
    return await cache.match(new URL(item, BASE)) ||
      new Response('Versão offline incompleta.', { status: 503 });
  })());
});
