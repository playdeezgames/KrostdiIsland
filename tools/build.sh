#!/usr/bin/env bash
# Builds the browser game into build/web. Serve it with: python3 -m http.server -d build/web 8000
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/web
odin build src/web -collection:krostdi=src -target:js_wasm32 -out:build/web/game.wasm -o:size -vet
cp "$(odin root)/core/sys/wasm/js/odin.js" web/lootlocker.js build/web/
# A build id on every file the page loads, so a cached old wasm never meets a new page.
ID="$(cat build/web/game.wasm build/web/odin.js web/* | sha256sum | cut -c1-12)"
sed "s/__BUILD__/$ID/g" web/index.html > build/web/index.html
ls -l build/web
