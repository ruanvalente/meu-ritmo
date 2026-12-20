#!/usr/bin/env python3
"""Confere o offline da versão web contra o build real (issue #70).

Build canônico da web (publicação e qualquer prova de offline):

    flutter build web --release --no-web-resources-cdn
    python3 tool/check_web_offline.py

Sem `--no-web-resources-cdn`, o CanvasKit vem do CDN do Google na
primeira visita e o offline não se sustenta; este script falha se
o `flutter_bootstrap.js` gerado não estiver com
`useLocalCanvasKit: true`.

Também falha se:
- algum arquivo do build/web necessário para abrir e ler offline
  não estiver no precache de web/sw.js (CanvasKit e variantes,
  fontes, prontos.json, mascotes, banco, leitor de PDF...);
- algum item do precache não existir no build (um 404 derruba o
  cache.addAll atômico e a instalação inteira do service worker);
- o nome do cache em web/sw.js divergir da versão do pubspec.yaml
  (release nova precisa de cache novo, sem misturar versões).

Fora do precache de propósito: símbolos/maps de depuração, o
flutter_service_worker.js gerado (só se desregistra), o próprio
sw.js e os textos de licença (assets/NOTICES e
assets/assets/licenses/) — nenhum deles é necessário para abrir
e ler; online, entram no cache pelo uso.

Uso (a partir da raiz do repositório, só biblioteca padrão):
    python3 tool/check_web_offline.py [build/web] [--stamp]

Use --stamp depois de copiar o build para o diretório de publicação.
Isso identifica os bytes da geração e prepara a validação de integridade
na instalação do worker, mesmo que a versão do pubspec seja a mesma.
"""

import argparse
import hashlib
import json
import re
from base64 import b64encode
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

EXCLUIDOS_EXATOS = {
    ".last_build_id",
    "flutter_service_worker.js",
    "sw.js",
    "assets/NOTICES",
}
EXCLUIDOS_SUFIXOS = (".symbols", ".map")
EXCLUIDOS_PREFIXOS = ("assets/assets/licenses/",)


def fail(problemas):
    for problema in problemas:
        print(f"check_web_offline: {problema}", file=sys.stderr)
    raise SystemExit(1)


def precache(sw):
    itens = {}
    for nome in ("PRECACHE_ESSENCIAL", "PRECACHE_TOLERANTE"):
        bloco = re.search(rf"const {nome} = \[(.*?)\];", sw, re.S)
        if bloco is None:
            fail([f"web/sw.js sem a lista {nome}"])
        itens[nome] = re.findall(r"'([^']+)'", bloco.group(1))
    return itens


def necessario(relativo):
    if relativo in EXCLUIDOS_EXATOS:
        return False
    if relativo.endswith(EXCLUIDOS_SUFIXOS):
        return False
    return not relativo.startswith(EXCLUIDOS_PREFIXOS)


def generation(build, items, source):
    files = {
        item: "sha256-" + b64encode(hashlib.sha256(
            (build / ("index.html" if item == "./" else item)).read_bytes()
        ).digest()).decode("ascii")
        for item in sorted(items)
    }
    manifest = json.dumps(files, ensure_ascii=True, separators=(",", ":"))
    fingerprint = hashlib.sha256(
        (source + "\0" + manifest).encode("utf-8")
    ).hexdigest()
    return json.dumps(
        {"id": fingerprint, "files": files},
        ensure_ascii=True,
        separators=(",", ":"),
    )


def stamp(build, items, source):
    placeholder = "const BUILD_INTEGRITY = null;"
    if source.count(placeholder) != 1:
        fail(["web/sw.js sem marcador de geração único"])
    worker = build / "sw.js"
    if not worker.is_file() or worker.read_text(encoding="utf-8") != source:
        fail(["sw.js de saída não corresponde ao template do repositório"])
    metadata = generation(build, items, source)
    worker.write_text(source.replace(
        placeholder, f"const BUILD_INTEGRITY = {metadata};"
    ), encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("build", type=Path, nargs="?", default=ROOT / "build/web")
    parser.add_argument("--stamp", action="store_true")
    args = parser.parse_args()
    build = args.build
    if not build.is_dir():
        fail([f"build não encontrado: {build} (rode o build canônico)"])

    problemas = []
    sw = (ROOT / "web/sw.js").read_text(encoding="utf-8")
    listas = precache(sw)
    no_precache = set(listas["PRECACHE_ESSENCIAL"]) | set(
        listas["PRECACHE_TOLERANTE"]
    )
    no_precache.discard("./")

    no_build = {
        str(caminho.relative_to(build))
        for caminho in build.rglob("*")
        if caminho.is_file()
    }

    for item in sorted(no_precache - no_build):
        problemas.append(
            f"precache lista {item}, que não existe no build "
            "(404 derrubaria a instalação do service worker)"
        )
    for item in sorted(
        caminho
        for caminho in no_build - no_precache
        if necessario(caminho)
    ):
        problemas.append(
            f"{item} está no build e fora do precache de web/sw.js "
            "(offline após a primeira visita ficaria incompleto)"
        )

    bootstrap = build / "flutter_bootstrap.js"
    texto = bootstrap.read_text(encoding="utf-8") if bootstrap.is_file() else ""
    if '"useLocalCanvasKit":true' not in texto:
        problemas.append(
            "flutter_bootstrap.js sem useLocalCanvasKit:true — build "
            "sem --no-web-resources-cdn depende do CDN na primeira visita"
        )

    pubspec = (ROOT / "pubspec.yaml").read_text(encoding="utf-8")
    versao = re.search(r"^version:\s*(\S+)", pubspec, re.M)
    cache = re.search(r"const CACHE = '([^']+)'", sw)
    esperado = f"meu-ritmo-{versao.group(1)}" if versao else None
    if cache is None or cache.group(1) != esperado:
        problemas.append(
            f"cache do sw.js é {cache.group(1) if cache else '?'}, "
            f"esperado {esperado} (versão do pubspec.yaml)"
        )

    if problemas:
        fail(problemas)
    if args.stamp:
        items = set(listas["PRECACHE_ESSENCIAL"] + listas["PRECACHE_TOLERANTE"])
        stamp(build, items, sw)
    print(
        "check_web_offline: precache completo "
        f"({len(listas['PRECACHE_ESSENCIAL'])} essenciais + "
        f"{len(listas['PRECACHE_TOLERANTE'])} tolerantes), "
        "CanvasKit local e cache na versão do pubspec."
    )


if __name__ == "__main__":
    main()
