#!/usr/bin/env bash
# Persist full diagnostics and propagate failures, even when Godot exits zero.
set -euo pipefail
repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
exp="$(realpath "${1:?Usage: tools/sandbox.sh EXP.json [OUT.json]}")"
out="${2:-$repo_dir/tests/artifacts/sandbox-smoke.json}"
out="$(realpath -m "$out")"
case "$out" in "$repo_dir"/*) ;; *) echo 'Output must stay in the project' >&2; exit 2 ;; esac
[[ "$exp" != "$out" ]] || { echo "Result must differ from experiment input" >&2; exit 2; }
cd "$repo_dir"
mkdir -p "$(dirname "$out")" tests/artifacts/xdg-data tests/artifacts/xdg-config tests/artifacts/xdg-cache
export XDG_DATA_HOME="$repo_dir/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$repo_dir/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$repo_dir/tests/artifacts/xdg-cache"
world=$(python3 -c "import json,sys; print(json.load(open(sys.argv[1])).get('world','classic'))" "$exp")
seed=$(python3 -c "import json,sys; print(json.load(open(sys.argv[1])).get('seed',3))" "$exp")
result="$(mktemp "$(dirname "$out")/.sandbox.XXXXXXXX.json")"
trap 'rm -f -- "$result"' EXIT
status=0
"${GODOT_BIN:-godot}" --headless --fixed-fps 60 --path . --script res://tools/sandbox.gd -- \
  --exp "$exp" --world "$world" --seed "$seed" --out "$result" > tests/artifacts/sandbox-engine.log 2>&1 || status=$?
cat tests/artifacts/sandbox-engine.log
if (( status )); then exit "$status"; fi
if rg -q 'SCRIPT ERROR:|Parse Error:|Failed to load|Cannot open|SANDBOX_ERROR' tests/artifacts/sandbox-engine.log; then exit 1; fi
python3 - "$result" "$exp" <<'PY_CHECK'
import json
import sys
from pathlib import Path

result, experiment = (json.loads(Path(path).read_text()) for path in sys.argv[1:])
if (
    result["experiment"] != experiment
    or result["measured_s"] <= 0
    or len(result["towers"]) != len(experiment.get("towers", []))
    or not all(key in result for key in ("enemies", "damage", "events"))
):
    raise SystemExit("Sandbox did not produce a complete measurement")
PY_CHECK
mv -- "$result" "$out"
printf 'SANDBOX_RESULT_OK: %s\n' "$out"
