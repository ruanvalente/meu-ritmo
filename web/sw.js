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

// Só arquivo de apoio no precache tolerante: se falhar, a
// instalação continua. Todas as variantes do CanvasKit são
// essenciais (acima): a que este navegador usa precisa estar
// no cache da release instalada, senão o offline quebraria
// sem chance de completar depois — resposta de rede não é
// gravada no cache durante o uso.
const PRECACHE_TOLERANTE = ['version.json'];

// Casca e motores que decidem a versão: rede primeiro, todos
// juntos — bootstrap, main, CanvasKit, banco e leitor de PDF
// vêm da mesma publicação, nunca main novo com CanvasKit do
// cache anterior. A resposta da rede NÃO entra neste cache:
// ele guarda só a release instalada pelo precache atômico, que
// é a reserva completa e consistente quando a rede falha.
const REDE_PRIMEIRO = new Set([
  'index.html',
  'flutter_bootstrap.js',
  'flutter.js',
  'main.dart.js',
  'version.json',
  'sqlite3.wasm',
  'sqflite_sw.js',
  'assets/AssetManifest.bin',
  'assets/AssetManifest.bin.json',
  'assets/FontManifest.json',
  'assets/packages/pdfrx/assets/pdfium.wasm',
  'assets/packages/pdfrx/assets/pdfium_client.js',
  'assets/packages/pdfrx/assets/pdfium_worker.js',
]);

function redePrimeiro(relativo) {
  return REDE_PRIMEIRO.has(relativo) || relativo.startsWith('canvaskit/');
}

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches
      .open(CACHE)
      .then(async (cache) => {
        await cache.addAll(PRECACHE_ESSENCIAL);
        await Promise.allSettled(
          PRECACHE_TOLERANTE.map((item) => cache.add(item)),
        );
      }),
  );
  // Sem skipWaiting: a release nova só ativa quando nenhuma aba
  // usa a anterior, para nunca apagar o cache antigo debaixo de
  // uma página aberta nem misturar arquivos de duas releases.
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

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  const base = new URL(self.registration.scope).pathname;
  const relativo = url.pathname.startsWith(base)
    ? url.pathname.slice(base.length)
    : url.pathname.slice(1);

  // Navegação e casca/motores: rede primeiro, sem gravar no
  // cache da release instalada. Online, a página inteira vem
  // da publicação atual; sem rede, a reserva é a release
  // completa do precache — nunca uma mistura das duas.
  if (request.mode === 'navigate' || redePrimeiro(relativo)) {
    const reserva = request.mode === 'navigate' ? 'index.html' : request;
    event.respondWith(
      fetch(request).catch(() => caches.match(reserva)),
    );
    return;
  }

  // Restante (fontes, mascotes, textos prontos): cache da
  // release instalada primeiro, rede só se faltar — também sem
  // gravar, para o cache continuar sendo uma release só.
  event.respondWith(
    caches.match(request).then((cached) => cached || fetch(request)),
  );
});
