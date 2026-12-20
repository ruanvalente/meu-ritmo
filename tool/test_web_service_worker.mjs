import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { runInNewContext } from 'node:vm';

const source = readFileSync(new URL('../web/sw.js', import.meta.url), 'utf8');
const base = new URL('https://meu-ritmo.test/web/');
const managed = [...source.matchAll(
  /const PRECACHE_(?:ESSENCIAL|TOLERANTE) = \[(.*?)\];/gs,
)].flatMap(([, list]) => [...list.matchAll(/'([^']+)'/g)].map(([, path]) => path));
const asset = 'assets/assets/texts/prontos.json';
const digest = (body) => `sha256-${createHash('sha256').update(body).digest('base64')}`;
const body = (generation, path) => `${generation}:${path === './' ? 'index.html' : path}`;

function fixture() {
  const snapshots = new Map();
  let publication = 'A';
  let changedFile;
  const resolved = (input) => new URL(input.url ?? input, base).href;
  const response = (request) => {
    const path = new URL(resolved(request)).pathname.slice(base.pathname.length) || './';
    const bytes = body(path === changedFile ? 'different' : publication, path);
    if (request.integrity && request.integrity !== digest(bytes)) {
      throw new Error(`Integridade inválida: ${path}`);
    }
    return bytes;
  };
  const caches = {
    async open(key) {
      if (!snapshots.has(key)) snapshots.set(key, new Map());
      const files = snapshots.get(key);
      return {
        async addAll(requests) {
          // Como Cache.addAll, coleta todas as respostas antes de alterar o cache.
          const entries = requests.map((request) => [resolved(request), response(request)]);
          for (const [url, bytes] of entries) files.set(url, bytes);
        },
        async add(request) { return this.addAll([request]); },
        async match(request) {
          const found = files.get(resolved(request));
          return found ? new Response(found) : undefined;
        },
      };
    },
    async match(request) {
      for (const key of snapshots.keys()) {
        const response = await (await this.open(key)).match(request);
        if (response) return response;
      }
    },
    async has(key) { return snapshots.has(key); },
    async keys() { return [...snapshots.keys()]; },
    async delete(key) { return snapshots.delete(key); },
  };

  function worker(generation) {
    const handlers = new Map();
    const calls = [];
    const metadata = {
      id: generation,
      files: Object.fromEntries(managed.map((item) => [item, digest(body(generation, item))])),
    };
    const script = source
      .replace('const BUILD_INTEGRITY = null;', `const BUILD_INTEGRITY = ${JSON.stringify(metadata)};`)
      // Permite rodar a mesma prova contra o worker anterior (sem manifesto).
      .replace(/const CACHE = '([^']+)';/, (_, name) =>
        source.includes('BUILD_INTEGRITY') ? `const CACHE = '${name}';` :
          `const CACHE = '${name}-${generation}';`);
    runInNewContext(script, {
      self: {
        location: base,
        registration: { scope: base.href },
        clients: { claim: async () => calls.push('claimed') },
        addEventListener: (type, fn) => handlers.set(type, fn),
      },
      caches,
      fetch: async (request) => new Response(response(request)),
      URL, Request, Response,
    });
    const lifecycle = (type) => {
      let task;
      handlers.get(type)({ waitUntil: (value) => { task = value; } });
      return task;
    };
    const get = async (path, mode = 'cors', method = 'GET') => {
      let result;
      handlers.get('fetch')({
        request: { url: new URL(path, base).href, method, mode },
        respondWith(value) { result = value; },
      });
      return result;
    };
    return { lifecycle, get, calls };
  }

  return {
    worker, caches,
    publish(generation, unexpectedPath) {
      publication = generation;
      changedFile = unexpectedPath;
    },
  };
}

async function expectGeneration(worker, generation) {
  for (const [path, mode, expectedPath] of [
    ['./', 'navigate', 'index.html'],
    ['main.dart.js?v=app-request', 'cors', 'main.dart.js'],
    [asset, 'cors', asset],
    ['sqlite3.wasm', 'cors', 'sqlite3.wasm'],
  ]) {
    assert.equal(await (await worker.get(path, mode)).text(), body(generation, expectedPath));
  }
}

test('a aba controlada fica na geração instalada mesmo após publicação nova', async () => {
  const f = fixture();
  const a = f.worker('A');
  await a.lifecycle('install');
  await a.lifecycle('activate');
  await expectGeneration(a, 'A');

  f.publish('B');
  const b = f.worker('B');
  await b.lifecycle('install');
  assert.deepEqual(b.calls, []);
  await expectGeneration(a, 'A');
  await b.lifecycle('activate');
  await expectGeneration(b, 'B');
});

test('precache inconsistente não substitui a geração ativa', async () => {
  const f = fixture();
  const a = f.worker('A');
  await a.lifecycle('install');
  await a.lifecycle('activate');
  const held = await f.caches.keys();

  f.publish('B', asset);
  await assert.rejects(f.worker('B').lifecycle('install'), /Integridade inválida/);
  assert.deepEqual(await f.caches.keys(), held);
  await expectGeneration(a, 'A');
});

test('a ativação preserva caches de outra aplicação ou escopo', async () => {
  const f = fixture();
  const a = f.worker('A');
  await a.lifecycle('install');
  await f.caches.open('outra-aplicacao');
  await f.caches.open('meu-ritmo:web:https://meu-ritmo.test/outro/:versao');
  await a.lifecycle('activate');
  assert.ok((await f.caches.keys()).includes('outra-aplicacao'));
  assert.ok((await f.caches.keys()).includes('meu-ritmo:web:https://meu-ritmo.test/outro/:versao'));
  assert.equal(await a.get('/landing.css'), undefined);
  assert.equal(await a.get(asset, 'cors', 'POST'), undefined);
});

test('um metadado ausente não troca a versão dos arquivos essenciais', async () => {
  const f = fixture();
  f.publish('A', 'version.json');
  const a = f.worker('A');
  await a.lifecycle('install');
  await a.lifecycle('activate');
  const missing = await a.get('version.json');
  assert.equal(missing.status, 503);
  await expectGeneration(a, 'A');
});

test('reinstalar a geração que já está completa preserva seu cache', async () => {
  const f = fixture();
  const a = f.worker('A');
  await a.lifecycle('install');
  await a.lifecycle('activate');
  f.publish('B');
  await f.worker('A').lifecycle('install');
  await expectGeneration(a, 'A');
});
