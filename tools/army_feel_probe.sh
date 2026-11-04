#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
tag=${1:?before|after}
case "$tag" in *[!A-Za-z0-9._-]*|'') exit 2;; esac
mkdir -p tests/artifacts/army_balance tests/artifacts/xdg-{data,config,cache}
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data" XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config" XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
export RUNE_AP_OUT="$PWD/tests/artifacts/army_balance/$tag-waves.json"
export RUNE_AP_WORLD=${RUNE_AP_WORLD:-classic}
flock "$(dirname "$PWD")/../locks/godot.lock" timeout 1200 nice -n 10 godot --headless --path . --script res://tools/army_feel_probe.gd -- --world "$RUNE_AP_WORLD" --seed 3 > "tests/artifacts/army_balance/$tag-waves.log" 2>&1
if rg -q 'SCRIPT ERROR:|Parse Error:|Failed to load' "tests/artifacts/army_balance/$tag-waves.log"; then tail -n 30 "tests/artifacts/army_balance/$tag-waves.log"; exit 1; fi
python3 - "$RUNE_AP_OUT" <<'PY'
import json,sys
r=json.load(open(sys.argv[1]));assert len(r['rows'])==24
assert all(x['complete'] and x['killed']+x['leaked']==x['total'] for x in r['rows'])
print('ARMY_FEEL_OK',len(r['rows']),sys.argv[1])
PY
