#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
mkdir -p tests/artifacts
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
"${GODOT_BIN:-godot}" --headless --path . --editor --import --quit > tests/artifacts/import.log 2>&1
cat tests/artifacts/import.log
if rg -q 'ERROR:|Parse Error:' tests/artifacts/import.log; then exit 1; fi
