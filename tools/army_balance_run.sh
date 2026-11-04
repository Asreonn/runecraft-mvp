#!/usr/bin/env bash
# One bounded CPU process at a time, same shared Godot lock as all other jobs.
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
main() {
mode="${1:?pre_an9|an9|ranks|final}"
case "$mode" in pre_an9|pre_an9_fixed|an9|ranks|final) ;; *) exit 2 ;; esac
tag="${2:-$mode}"
case "$tag" in *[!A-Za-z0-9._-]*|'') exit 2 ;; esac
mkdir -p tests/artifacts/army_balance tests/artifacts/xdg-{data,config,cache}
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
export RUNE_BALANCE_MODE="$mode"
export RUNE_BALANCE_OUT="$PWD/tests/artifacts/army_balance/$tag-damage.json"
if [ "${3:-all}" != bots ]; then
flock "$(dirname "$PWD")/../locks/godot.lock" timeout 1200 nice -n 10 godot --headless --path . \
  --script res://tools/army_damage_measure.gd -- --world classic --seed 3 > "tests/artifacts/army_balance/$tag-damage.log" 2>&1
if rg -q 'SCRIPT ERROR:|Parse Error:|Failed to load' "tests/artifacts/army_balance/$tag-damage.log"; then exit 1; fi
python3 - "$RUNE_BALANCE_OUT" <<'PY'
import json,sys
r=json.load(open(sys.argv[1]));assert len(r)==60 and all(x['complete'] and x['killed']+x['leaked']==x['total'] for x in r)
print('ARMY_DAMAGE_OK',sys.argv[1],len(r))
PY
fi
if [ "${3:-all}" = damage ]; then exit 0; fi
flock "$(dirname "$PWD")/../locks/godot.lock" timeout 1200 nice -n 10 godot --headless --path . \
  --script res://tools/army_econ_bot.gd -- --world classic --seed 3 --investments 0 --waves 25 \
  --out "$PWD/tests/artifacts/army_balance/$tag-econ.json" > "tests/artifacts/army_balance/$tag-econ.log" 2>&1
if rg -q 'SCRIPT ERROR:|Parse Error:|Failed to load|BOT_INVALID' "tests/artifacts/army_balance/$tag-econ.log"; then exit 1; fi
python3 - "$PWD/tests/artifacts/army_balance/$tag-econ.json" <<'PY'
import json,sys
r=json.load(open(sys.argv[1]));assert r['waves'] and r['start_hp']==20 and r['start_mana']==80
print('ARMY_ECON_OK',sys.argv[1],len(r['waves']),r['lost_wave'])
PY
flock "$(dirname "$PWD")/../locks/godot.lock" timeout 1200 nice -n 10 godot --headless --path . \
  --script res://tools/army_persona_bot.gd -- --world classic --seed 3 --persona simple --waves 25 \
  --out "$PWD/tests/artifacts/army_balance/$tag-persona.json" > "tests/artifacts/army_balance/$tag-persona.log" 2>&1
if rg -q 'SCRIPT ERROR:|Parse Error:|Failed to load|BOT_INVALID' "tests/artifacts/army_balance/$tag-persona.log"; then exit 1; fi
python3 - "$PWD/tests/artifacts/army_balance/$tag-persona.json" <<'PY'
import json,sys
r=json.load(open(sys.argv[1]));assert r['waves'] and r['persona']=='simple'
print('ARMY_PERSONA_OK',sys.argv[1],len(r['waves']),r['lost_wave'])
PY
}
main "$@"
