// Chromium DevTools protocol; no npm or Dart dependency.
// Run from the repository root after npm run build:vercel (in landing/).
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { createReadStream } from 'node:fs';
import { createServer } from 'node:http';
import { access, mkdir, mkdtemp, readFile, rm, stat, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { extname, join, resolve, sep } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';

const dist = resolve(process.env.WEB_SMOKE_DIST ?? 'landing/dist');
const updateDist = process.env.WEB_SMOKE_UPDATE_DIST && resolve(process.env.WEB_SMOKE_UPDATE_DIST);
let served = dist;
const output = process.env.WEB_SMOKE_OUTPUT ?? 'build/web-smoke';
await mkdir(output, { recursive: true });
await Promise.all(['index.html', 'web/index.html'].map(path => access(join(dist, path))));
const types = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript',
  '.json': 'application/json', '.css': 'text/css', '.svg': 'image/svg+xml',
  '.wasm': 'application/wasm', '.png': 'image/png',
};
const server = createServer(async (request, response) => {
  try {
    const url = new URL(request.url, 'http://127.0.0.1');
    const path = decodeURIComponent(url.pathname);
    const file = resolve(served, `.${path}${path.endsWith('/') ? 'index.html' : ''}`);
    if (!file.startsWith(served + sep)) throw new Error('Path outside dist');
    if (!(await stat(file)).isFile()) throw new Error('Not a file');
    response.writeHead(200, { 'Content-Type': types[extname(file)] ?? 'application/octet-stream' });
    const stream = createReadStream(file);
    stream.on('error', () => response.destroy());
    response.on('close', () => stream.destroy());
    stream.pipe(response);
  } catch {
    response.writeHead(404).end('Not found');
  }
});
await new Promise((resolve, reject) => server.once('error', reject).listen(0, '127.0.0.1', resolve));
const origin = new URL(`http://127.0.0.1:${server.address().port}`);
const web = new URL('/web/', origin);
async function stopServer() {
  if (!server.listening) return;
  const done = new Promise(resolve => server.close(resolve));
  server.closeAllConnections();
  await done;
}
const profile = await mkdtemp(join(tmpdir(), 'meu-ritmo-chrome-'));
const bin = process.env.CHROME_BIN ?? 'google-chrome';
const chrome = spawn(bin, [
  '--headless', '--use-gl=angle', '--use-angle=swiftshader',
  '--window-size=1440,1000', '--no-first-run',
  '--no-default-browser-check', '--disable-background-networking',
  '--remote-debugging-port=0', `--user-data-dir=${profile}`, 'about:blank',
], { stdio: ['ignore', 'ignore', 'pipe'] });
const closed = new Promise(resolve => chrome.once('close', resolve));
const diagnostics = [];
const log = entry => { if (diagnostics.length < 300) diagnostics.push(entry); };
chrome.stderr.on('data', chunk => log({ chrome: chunk.toString() }));
let startError;
chrome.on('error', error => { startError = error; });
let socket;
let send;
let phase = 'iniciar o Chromium';
async function until(label, probe, timeout = 30_000) {
  const deadline = Date.now() + timeout;
  while (Date.now() < deadline) {
    if (startError) throw startError;
    const found = await probe();
    if (found) return found;
    await delay(200);
  }
  throw new Error(`Tempo esgotado: ${label}`);
}

try {
  const portFile = join(profile, 'DevToolsActivePort');
  await until('porta DevTools', () => access(portFile).then(() => true, () => false));
  const [port] = (await readFile(portFile, 'utf8')).split('\n');
  const pages = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
  const target = pages.find(page => page.type === 'page');
  assert(target, 'Aba do Chromium não encontrada');
  socket = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((resolve, reject) => {
    socket.addEventListener('open', resolve, { once: true });
    socket.addEventListener('error', reject, { once: true });
  });

  let id = 0;
  const pending = new Map();
  socket.addEventListener('message', ({ data }) => {
    const event = JSON.parse(data);
    if (event.id && pending.has(event.id)) pending.get(event.id)(event);
    if (['Runtime.exceptionThrown', 'Runtime.consoleAPICalled', 'Network.loadingFailed'].includes(event.method)) {
      log(event);
    }
  });
  send = (method, params = {}) => new Promise((resolve, reject) => {
    const seq = ++id;
    const timer = setTimeout(() => {
      pending.delete(seq);
      reject(new Error(`DevTools sem resposta: ${method}`));
    }, 10_000);
    pending.set(seq, response => {
      clearTimeout(timer);
      pending.delete(seq);
      if (response.error) reject(new Error(`${method}: ${response.error.message}`));
      else resolve(response.result);
    });
    socket.send(JSON.stringify({ id: seq, method, params }));
  });

  const evaluate = async (expression, { tolerateNavigation = false } = {}) => {
    try {
      const response = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
      if (response.exceptionDetails) throw new Error(response.exceptionDetails.exception?.description ?? response.exceptionDetails.text);
      return response.result.value;
    } catch (error) {
      if (tolerateNavigation && /context|navigat/i.test(error.message)) return false;
      throw error;
    }
  };
  const findVisible = (name, doc = '[aria-label], flt-semantics', exact = false) =>
    `[...document.querySelectorAll(${JSON.stringify(doc)})].find(el => {
      const label = (el.getAttribute('aria-label') || el.textContent || '').trim();
      const matches = ${exact ? `label === ${JSON.stringify(name)}` : `label.startsWith(${JSON.stringify(name)})`};
      return matches && el.getClientRects().length > 0 && getComputedStyle(el).visibility === 'visible';
    })`;
  const click = async (name, selector = 'flt-semantics[role="button"], flt-semantics [role="button"]', { exact = false } = {}) => {
    await until(name, () => evaluate(`(() => {
      const el = ${findVisible(name, selector, exact)};
      if (!el) return false;
      el.click();
      return true;
    })()`, { tolerateNavigation: true }));
  };
  const enableSemantics = async () => {
    const enabledOrPlaceholder = await until('semântica do Flutter', () => evaluate(
      `!!document.querySelector('flt-semantics') ? 'enabled' :
        (document.querySelector('flt-semantics-placeholder') ? 'placeholder' : false)`,
      { tolerateNavigation: true },
    ));
    if (enabledOrPlaceholder === 'placeholder') {
      await evaluate(`document.querySelector('flt-semantics-placeholder').click()`);
      await until('árvore semântica ativa', () => evaluate(`!!document.querySelector('flt-semantics')`));
      // Flutter suppresses the follow-up click during its semantics activation gesture window.
      await delay(1100);
    }
  };
  await Promise.all([send('Page.enable'), send('Network.enable'), send('Runtime.enable')]);

  phase = 'abrir o leitor pelo CTA da landing';
  await send('Page.navigate', { url: origin.href });
  await click('Testar no navegador', 'main a[href="/web/"], a[href="/web/"]');
  await until('rota /web/', () => evaluate(`location.href === ${JSON.stringify(web.href)}`, { tolerateNavigation: true }));
  await enableSemantics();
  phase = 'sair do onboarding e abrir a biblioteca';
  // The splash has a different button labeled “Pular abertura”.
  await click('Pular', undefined, { exact: true });
  await until('biblioteca após onboarding', () => evaluate(`!!(${findVisible('O caminho da água')})`));

  phase = 'confirmar service worker ativo e arquivos no precache';
  await until('precache completo e página controlada', () => evaluate(`(async () => {
    const controller = navigator.serviceWorker.controller;
    if (!controller || controller.state !== 'activated' || new URL(controller.scriptURL).pathname !== '/web/sw.js') return false;
    const required = ['./', 'main.dart.js', 'assets/assets/texts/prontos.json'].map(path => new URL(path, location.href));
    for (const key of await caches.keys()) {
      const cache = await caches.open(key);
      if ((await Promise.all(required.map(url => cache.match(url)))).every(Boolean)) return true;
    }
    return false;
  })()`, { tolerateNavigation: true }));
  const persist = updateDist || process.env.WEB_SMOKE_PERSISTENCE === '1';
  const qaTitle = 'Biblioteca offline de QA';
  const qaFirst = 'A coruja abriu o livro para a primeira leitura.';
  const qaNext = 'O segundo parágrafo confirma a posição que foi salva.';
  const qaText = `# ${qaTitle}\n\n${qaFirst}\n\n${qaNext}\n\nUm último parágrafo encerra o exercício.`;
  const waitVisible = (label) => until(label, async () => {
    const tree = await send('Accessibility.getFullAXTree');
    return tree.nodes.some(n => !n.ignored && n.name?.value?.includes(label));
  });

  if (persist) {
    phase = 'importar texto fictício e gravar a posição';
    await send('Browser.grantPermissions', {
      origin: origin.origin, permissions: ['clipboardReadWrite', 'clipboardSanitizedWrite'],
    });
    await evaluate(`navigator.clipboard.writeText(${JSON.stringify(qaText)})`);
    await click('+ Novo texto', undefined, { exact: true });
    await click('Colar texto');
    await click('Continuar', undefined, { exact: true });
    await waitVisible(qaFirst);
    await click('Continuar', undefined, { exact: true });
    await click('Começar a ler');
    await waitVisible(qaFirst);
    await click('Próximo trecho');
    await click('Pular pergunta');
    await waitVisible(qaNext);
    await click('Sair da sessão');
    await waitVisible(qaTitle);
  }

  if (updateDist) {
    phase = 'instalar atualização sem trocar a versão da aba aberta';
    const marker = 'data-qa-build="new"';
    const pageBytes = () => evaluate(
      `fetch('/web/index.html').then(response => response.text())`,
    );
    assert(!String(await pageBytes()).includes(marker));
    served = updateDist;
    assert((await (await fetch(web)).text()).includes(marker));
    await evaluate('navigator.serviceWorker.getRegistration().then(r => r.update()).then(() => true)');
    await until('nova versão em espera', () => evaluate(
      'navigator.serviceWorker.getRegistration().then(r => Boolean(r?.waiting))',
    ));
    assert(!String(await pageBytes()).includes(marker), 'A aba antiga recebeu o HTML novo');

    phase = 'abrir a nova geração no mesmo perfil';
    await send('Page.navigate', { url: origin.href });
    await until('worker novo ativo após sair do escopo', () => evaluate(`
      location.href === ${JSON.stringify(origin.href)}
        && navigator.serviceWorker.getRegistration('/web/').then(r =>
          r?.active?.state === 'activated' && !r.waiting)
    `, { tolerateNavigation: true }));
    await send('Page.navigate', { url: web.href });
    await until('HTML da nova geração', () => evaluate(
      `location.href === ${JSON.stringify(web.href)} && document.documentElement?.dataset.qaBuild === 'new'`,
      { tolerateNavigation: true },
    ));
  }

  // Disable only HTTP cache, not Cache Storage managed by the service worker.
  phase = 'recarregar e abrir um texto sem internet';
  await stopServer(); // Also cuts the network path of the service worker itself.
  await assert.rejects(fetch(origin, { signal: AbortSignal.timeout(5000) }));
  await send('Network.setCacheDisabled', { cacheDisabled: true });
  await send('Network.emulateNetworkConditions', {
    offline: true, latency: 0, downloadThroughput: 0, uploadThroughput: 0,
  });
  assert.equal(await evaluate(`fetch('/__meu_ritmo_network_probe', { cache: 'no-store' })
    .then(() => false, () => true)`), true, 'O navegador ainda alcança a rede');
  await evaluate('window.__mrBeforeOfflineReload = true');
  await send('Page.reload');
  await until('rota offline controlada pelo service worker', () => evaluate(
    `location.href === ${JSON.stringify(web.href)} && document.readyState === 'complete'
      && !window.__mrBeforeOfflineReload && !!navigator.serviceWorker.controller
      && performance.getEntriesByType('navigation')[0]?.type === 'reload'`, { tolerateNavigation: true },
  ));
  await enableSemantics();
  if (persist) {
    phase = 'recuperar importação e posição após recarregar sem internet';
    await click(qaTitle);
    await click('Começar a ler');
    await waitVisible(qaNext);
    await click('Sair da sessão');
    await waitVisible(qaTitle);
    console.log('Web offline OK: texto importado e posição recuperados sem rede.');
  }
  phase = 'abrir O caminho da água na biblioteca offline';
  await click('O caminho da água');
  phase = 'iniciar sessão e conferir o trecho offline';
  await click('Começar a ler');
  await until('trecho exibido no leitor', () => evaluate(
    `!!(${findVisible('A água está sempre em movimento.')})`,
  ));
  console.log('Web offline OK: landing → /web/ → reload sem rede → O caminho da água.');
} catch (error) {
  log({ phase, error: String(error) });
  try {
    const tree = await send('Accessibility.getFullAXTree');
    await writeFile(join(output, 'ax.json'), JSON.stringify(tree.nodes.filter(n => n.name?.value).map(n => [n.role?.value,n.name.value]),null,2));
  } catch { /* Preserve the original failure. */ }
  if (socket?.readyState === WebSocket.OPEN) {
    try {
      const screenshot = await send('Page.captureScreenshot', { format: 'png' });
      await writeFile(join(output, 'screenshot.png'), Buffer.from(screenshot.data, 'base64'));
    } catch { /* Preserve the original failure. */ }
  }
  await writeFile(join(output, 'diagnostics.json'), JSON.stringify(diagnostics, null, 2));
  throw new Error(`${phase}: ${error.message}`, { cause: error });
} finally {
  socket?.close();
  await stopServer();
  chrome.kill();
  await closed;
  await rm(profile, { recursive: true, force: true });
}
