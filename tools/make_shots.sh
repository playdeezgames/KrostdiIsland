#!/usr/bin/env bash
# Redraws assets/screenshots/ with the game's own code (needs Python's Pillow).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/shots assets/screenshots
odin build tools/shots -collection:krostdi=src -out:build/make_shots -vet
build/make_shots build/shots
python3 -I - <<'PY'
import glob, os
from PIL import Image
for path in sorted(glob.glob("build/shots/*.ppm")):
    name = os.path.basename(path)[:-4] + ".png"
    Image.open(path).save("assets/screenshots/" + name, optimize=True)
    print(name)
PY
