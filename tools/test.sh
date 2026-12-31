#!/usr/bin/env bash
# Native tests, type checks for the browser, and the frame-by-frame comparison with the original (needs node).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
odin test src/game -out:build/test -define:ODIN_TEST_THREADS=1 -vet -o:speed
odin check src/game -no-entry-point -vet -target:js_wasm32
odin check src/web -vet -target:js_wasm32 -collection:krostdi=src
tools/build.sh
# Eight runs at once, each with its own islands.
pids=()
for first in 1 101 201 301 401 501 601 701; do
	node tools/parity.mjs "${1:-18}" "${2:-2500}" "$first" &
	pids+=($!)
done
for pid in "${pids[@]}"; do wait "$pid"; done
echo "tests ok"
