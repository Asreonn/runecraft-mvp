#!/usr/bin/env bash
# Persist full diagnostics and propagate failures, even when Godot exits zero.
set -euo pipefail
repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
exp="$(realpath "${1:?Usage: tools/sandbox.sh EXP.json [OUT.json]}")"
out="${2:-$repo_dir/tests/artifacts/sandbox-smoke.json}"
out="$(realpath -m "$out")"
case "$out" in "$repo_dir"/*) ;; *) echo 'Output must stay in the project' >&2; exit 2 ;; esac
cd "$repo_dir"
mkdir -p "$(dirname "$out")" tests/artifacts/xdg-data tests/artifacts/xdg-config tests/artifacts/xdg-cache
export XDG_DATA_HOME="$repo_dir/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$repo_dir/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$repo_dir/tests/artifacts/xdg-cache"
world=$(python3 -c "import json,sys; print(json.load(open(sys.argv[1])).get('world','classic'))" "$exp")
seed=$(python3 -c "import json,sys; print(json.load(open(sys.argv[1])).get('seed',3))" "$exp")
"${GODOT_BIN:-godot}" --headless --fixed-fps 60 --path . --script res://tools/sandbox.gd -- \
  --exp "$exp" --world "$world" --seed "$seed" --out "$out" > tests/artifacts/sandbox-engine.log 2>&1
cat tests/artifacts/sandbox-engine.log
if rg -q 'SCRIPT ERROR:|Parse Error:|Failed to load|Cannot open' tests/artifacts/sandbox-engine.log; then exit 1; fi
python3 - "$out" <<'PY'
import json,sys
from pathlib import Path
p=Path(sys.argv[1]); data=json.loads(p.read_text())
assert isinstance(data,dict) and data, 'Sandbox did not produce a result'
print('SANDBOX_RESULT_OK:',p)
PY
