#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
mkdir -p tests/artifacts
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
for size in 1920x1080 1280x720 1440x1080 2560x1080 1080x1920; do
  width="${size%x*}"
  height="${size#*x}"
  for suite in ui world; do
    log="tests/artifacts/${suite}-${size}.log"
    mkdir -p "tests/artifacts/${suite}-${size}"
    timeout 240 gamescope --backend headless -w "$width" -h "$height" -- \
      "${GODOT_BIN:-godot}" --path . --resolution "$size" --script "res://tests/$suite/run_$suite.gd" -- \
      --shots "$PWD/tests/artifacts/${suite}-${size}" > "$log" 2>&1
    cat "$log"
    if rg -q 'SCRIPT ERROR:|Parse Error:|^FAIL ' "$log"; then exit 1; fi
    rg -q 'checks passed' "$log"
  done
done
