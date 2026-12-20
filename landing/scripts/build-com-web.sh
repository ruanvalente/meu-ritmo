#!/usr/bin/env bash
# Build único da landing com a versão web em /web/ (mesma origem).
#
#   npm run build:vercel
#
# Compila o app Flutter web com base-href /web/ e CanvasKit local,
# compila a landing Astro e junta os dois em landing/dist/:
# dist/index.html (landing) + dist/web/ (app). Falha fechado se
# qualquer peça faltar — publicar landing apontando para /web/
# quebrado é pior do que não publicar.
#
# Flutter: usa o que estiver no PATH (ou $FLUTTER_BIN / $FLUTTER_HOME);
# sem ele, clona o canal stable em /tmp. Fixar uma versão é gate do
# Ruan: FLUTTER_REF=<tag> escolhe a referência do clone.
set -euo pipefail

LANDING_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_DIR="$(cd "$LANDING_DIR/.." && pwd)"

if [ ! -f "$REPO_DIR/pubspec.yaml" ] || [ ! -d "$REPO_DIR/web" ]; then
  echo "build-com-web: raiz do app não encontrada em $REPO_DIR" >&2
  echo "O build precisa do repositório inteiro, não só de landing/." >&2
  exit 1
fi

FLUTTER=""
if [ -n "${FLUTTER_BIN:-}" ] && [ -x "$FLUTTER_BIN" ]; then
  FLUTTER="$FLUTTER_BIN"
elif command -v flutter >/dev/null 2>&1; then
  FLUTTER="$(command -v flutter)"
elif [ -n "${FLUTTER_HOME:-}" ] && [ -x "$FLUTTER_HOME/bin/flutter" ]; then
  FLUTTER="$FLUTTER_HOME/bin/flutter"
elif [ -x "$HOME/flutter-sdk/bin/flutter" ]; then
  FLUTTER="$HOME/flutter-sdk/bin/flutter"
elif [ -x "$HOME/flutter/bin/flutter" ]; then
  FLUTTER="$HOME/flutter/bin/flutter"
else
  FLUTTER_SDK_DIR="${FLUTTER_SDK_DIR:-/tmp/flutter-sdk}"
  if [ ! -x "$FLUTTER_SDK_DIR/bin/flutter" ]; then
    git clone --depth 1 --branch "${FLUTTER_REF:-stable}" \
      https://github.com/flutter/flutter.git "$FLUTTER_SDK_DIR"
  fi
  FLUTTER="$FLUTTER_SDK_DIR/bin/flutter"
fi

echo "build-com-web: flutter em $FLUTTER"
"$FLUTTER" --version

cd "$REPO_DIR"
"$FLUTTER" build web --release --no-web-resources-cdn --base-href /web/

cd "$LANDING_DIR"
npm run build

rm -rf "$LANDING_DIR/dist/web"
cp -R "$REPO_DIR/build/web" "$LANDING_DIR/dist/web"

falhar() {
  echo "build-com-web: $1" >&2
  exit 1
}

[ -f "$LANDING_DIR/dist/index.html" ] || falhar "dist/index.html não existe"
grep -q 'href="/web/"' "$LANDING_DIR/dist/index.html" \
  || falhar "landing sem link para /web/"
for arquivo in index.html sw.js manifest.json sqlite3.wasm \
  flutter_bootstrap.js main.dart.js version.json; do
  [ -f "$LANDING_DIR/dist/web/$arquivo" ] \
    || falhar "dist/web/$arquivo não existe"
done
grep -q '<base href="/web/">' "$LANDING_DIR/dist/web/index.html" \
  || falhar "dist/web/index.html sem base href /web/"
grep -q '"useLocalCanvasKit":true' "$LANDING_DIR/dist/web/flutter_bootstrap.js" \
  || falhar "CanvasKit não é local (build sem --no-web-resources-cdn)"

python3 "$REPO_DIR/tool/check_web_offline.py" "$LANDING_DIR/dist/web" --stamp

echo "build-com-web: dist/ pronto — landing em / e app web em /web/"
