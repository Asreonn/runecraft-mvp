#!/usr/bin/env bash
# Caller holds the shared Godot lock. Run this separately and serially after rendered.sh on the GPU host.
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
mkdir -p tests/artifacts/visual_v1
export TMPDIR="$PWD/tests/artifacts/visual_v1/tmp"
mkdir -p "$TMPDIR"
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
if ! compgen -G '/dev/dri/renderD*' > /dev/null; then
  echo 'HOST_GATE: no DRM render device; GPU frame timing was not measured.'
  exit 77
fi
log=tests/artifacts/visual_v1/render-perf.log
timeout 300 nice -n 10 gamescope --backend headless -w 1920 -h 1080 -- \
  "${GODOT_BIN:-godot}" --path . --resolution 1920x1080 --script res://tools/visual_v1_perf.gd -- \
  --seed 3 --shots "$PWD/tests/artifacts/visual_v1" > "$log" 2>&1
cat "$log"
if rg -q 'SCRIPT ERROR:|Parse Error:|^FAIL ' "$log"; then exit 1; fi
python3 - <<'PY'
import json
from pathlib import Path
data = json.loads(Path('tests/artifacts/visual_v1/render-perf.json').read_text())
assert data['checks'] == data['passed']
assert all(r['samples'] == 780 and r['alive_peak'] >= 20 and r['visible_peak'] >= 20 for r in data['rows'])
print('RENDER_PERF_OK: 2 variants, 780 frames each; compare GPU/iGPU budgets on host')
PY
