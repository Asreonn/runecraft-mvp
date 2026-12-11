#!/usr/bin/env bash
# Caller MUST hold COMMON.md's shared Godot lock, nice and hard timeout.
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
mkdir -p tests/artifacts/cpu_crowd tests/artifacts/xdg-data tests/artifacts/xdg-config tests/artifacts/xdg-cache
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data" XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config" XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
export RUNE_CROWD_OUT="${1:-tests/artifacts/cpu_crowd/before.json}"
godot --headless --fixed-fps 60 --path . --log-file tests/artifacts/cpu_crowd/engine.log --script res://tools/crowd_cpu_probe.gd -- --world large --seed 3 --roads 0
if rg -q 'SCRIPT ERROR:|Parse Error:|Failed to load' tests/artifacts/cpu_crowd/engine.log; then exit 1; fi
if [ -n "${RUNE_CROWD_EXPECT:-}" ]; then
  python3 tools/crowd_cpu_compare.py "$RUNE_CROWD_EXPECT" "$RUNE_CROWD_OUT" --out tests/artifacts/cpu_crowd/equality.json
fi
