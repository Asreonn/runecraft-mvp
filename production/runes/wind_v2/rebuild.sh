#!/usr/bin/env bash
# Canonical pipeline prerequisite gate. QA-rejected fallback cannot rebuild assets.
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)"
cd "$root"
export PYTHONDONTWRITEBYTECODE=1
# Fail before mkdir, source writes, optimization, or runtime replacement.
python3 production/runes/wind_v2/build.py --check-toolchain
export XDG_DATA_HOME="$root/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$root/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$root/tests/artifacts/xdg-cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
python3 production/runes/wind_v2/build.py --revision 2
flock "${RUNECRAFT_GODOT_LOCK:-$root/../../locks/godot.lock}" timeout 1200 nice -n 10 \
  godot --headless --path . --log-file tests/artifacts/wind_rune/optimize-engine.log \
  --script res://tools/optimize_meshes.gd -- \
  --source-root res://production/exports/claude_runes_wind_v2/raw \
  --out-root res://production/exports/claude_runes_wind_v2/optimized --best-cover \
  >tests/artifacts/wind_rune/optimize.log 2>&1
if rg 'SCRIPT ERROR:|^ERROR:' tests/artifacts/wind_rune/optimize.log; then exit 1; fi
for grade in 1 2 3 4 5; do
  cp "production/exports/claude_runes_wind_v2/optimized/runes/wind_g${grade}.glb" "assets/runes/wind_g${grade}.glb"
done
python3 production/runes/wind_v2/verify.py
