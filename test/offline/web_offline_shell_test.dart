import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Issue #70 (WEB-06): a casca offline da web não pode regredir em
/// silêncio. Este teste trava o que dá para conferir sem build —
/// precache cobrindo fontes, mascotes e prontos que existem em
/// assets/, cache versionado pela release e rede-primeiro na
/// casca. A conferência completa contra o build/web (inclusive
/// CanvasKit local, sem CDN) é tool/check_web_offline.py, rodada
/// depois do build canônico registrado no ADR-0012.
void main() {
  final sw = File('web/sw.js').readAsStringSync();
  final precache = _precache(sw);

  test('precache cobre fontes, mascotes e textos prontos de assets/', () {
    final esperados = <String>{
      for (final fonte in Directory('assets/fonts').listSync())
        if (fonte is File) 'assets/assets/fonts/${fonte.uri.pathSegments.last}',
      for (final mascote in Directory('assets/mascote').listSync())
        if (mascote is File)
          'assets/assets/mascote/${mascote.uri.pathSegments.last}',
      'assets/assets/texts/prontos.json',
      'assets/fonts/MaterialIcons-Regular.otf',
      'assets/fonts/fallback/Roboto-Regular.ttf',
    };
    expect(esperados.difference(precache), isEmpty);
  });

  test('precache cobre CanvasKit e variantes, banco e leitor de PDF', () {
    const esperados = {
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
      'assets/packages/pdfrx/assets/pdfium.wasm',
      'assets/packages/pdfrx/assets/pdfium_client.js',
      'assets/packages/pdfrx/assets/pdfium_worker.js',
      'index.html',
      'main.dart.js',
      'flutter_bootstrap.js',
      'flutter.js',
      'manifest.json',
    };
    expect(esperados.difference(precache), isEmpty);
  });

  test('essencial é atômico e o restante é tolerante', () {
    expect(sw, contains('cache.addAll(PRECACHE_ESSENCIAL)'));
    expect(sw, contains('Promise.allSettled'));
    expect(sw, isNot(contains('addAll(PRECACHE_TOLERANTE)')));
    // Toda variante do CanvasKit é essencial: a que o navegador
    // usa não pode faltar no cache da release instalada, porque
    // resposta de rede não completa o cache durante o uso.
    final tolerante = RegExp(
      r'const PRECACHE_TOLERANTE = \[(.*?)\];',
      dotAll: true,
    ).firstMatch(sw)!.group(1)!;
    expect(tolerante, isNot(contains('canvaskit/')));
  });

  test('cache é versionado pela release do pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final versao = RegExp(
      r'^version:\s*(\S+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1);
    expect(sw, contains("const CACHE = 'meu-ritmo-$versao';"));
  });

  test('casca e motores são rede-primeiro, sem misturar releases', () {
    final redePrimeiro = RegExp(
      r'const REDE_PRIMEIRO = new Set\(\[(.*?)\]\);',
      dotAll: true,
    ).firstMatch(sw)!.group(1)!;
    for (final item in [
      'index.html',
      'flutter_bootstrap.js',
      'flutter.js',
      'main.dart.js',
      'sqlite3.wasm',
      'sqflite_sw.js',
      'assets/packages/pdfrx/assets/pdfium.wasm',
    ]) {
      expect(redePrimeiro, contains("'$item'"));
    }
    // CanvasKit inteiro acompanha a casca: main novo nunca roda
    // com o renderizador do cache anterior.
    expect(sw, contains("relativo.startsWith('canvaskit/')"));
    // O cache guarda só a release do precache atômico: nenhuma
    // resposta de rede é gravada nele durante o uso, e a release
    // nova não ativa debaixo de uma página aberta.
    expect(sw, isNot(contains('cache.put')));
    expect(sw, isNot(contains('self.skipWaiting')));
  });

  test('build canônico sem CDN está registrado e verificável', () {
    final adr = File('docs/adr/0012-dados-web-importacao-exportacao.md')
        .readAsStringSync();
    expect(adr, contains('flutter build web --release --no-web-resources-cdn'));
    expect(adr, contains('python3 tool/check_web_offline.py'));
    expect(File('tool/check_web_offline.py').existsSync(), isTrue);
  });
}

Set<String> _precache(String sw) {
  final itens = <String>{};
  for (final nome in ['PRECACHE_ESSENCIAL', 'PRECACHE_TOLERANTE']) {
    final bloco = RegExp(
      'const $nome = \\[(.*?)\\];',
      dotAll: true,
    ).firstMatch(sw);
    if (bloco == null) throw StateError('web/sw.js sem a lista $nome');
    itens.addAll(
      RegExp(r"'([^']+)'").allMatches(bloco.group(1)!).map((m) => m.group(1)!),
    );
  }
  return itens;
}
