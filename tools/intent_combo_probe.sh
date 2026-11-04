#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
mkdir -p tests/artifacts/army_balance tests/artifacts/xdg-data tests/artifacts/xdg-config tests/artifacts/xdg-cache
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data" XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config" XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
export GODOT_SILENCE_ROOT_WARNING=1
exec "${GODOT_BIN:-godot}" --headless --path . --script res://tools/intent_combo_probe.gd -- --world classic --seed 3
