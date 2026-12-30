#!/usr/bin/env bash
# Builds the GitHub Pages copy of the game into docs/ (to be served from main /docs). Never commits or pushes.
set -euo pipefail
cd "$(dirname "$0")/.."
tools/build.sh
rm -rf docs
mkdir docs
cp -r build/web/. docs/
touch docs/.nojekyll
echo "docs/ ready"
