#!/usr/bin/env bash
# AP5: a single bounded headless process, shared lock, low priority.
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
tag="${1:-final}"
case "$tag" in *[!A-Za-z0-9._-]*|'') exit 2 ;; esac
mkdir -p tests/artifacts/army_balance tests/artifacts/xdg-{data,config,cache}
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
export RUNE_COMBO_OUT="$PWD/tests/artifacts/army_balance/combo-$tag.json"
timeout 30 nice -n 10 python3 tools/army_combo_recipes.py
flock "$(dirname "$PWD")/../locks/godot.lock" timeout 1200 nice -n 10 "${GODOT_BIN:-godot}" --headless --path . \
  --script res://tools/army_combo_probe.gd -- --world classic --seed 3 > "tests/artifacts/army_balance/combo-$tag.log" 2>&1
if rg -q 'SCRIPT ERROR:|Parse Error:|Failed to load|COMBO_PROBE placement failed|COMBO_PROBE paired tower cells differ' "tests/artifacts/army_balance/combo-$tag.log"; then
  tail -n 35 "tests/artifacts/army_balance/combo-$tag.log" >&2
  exit 1
fi
timeout 10 python3 - "$RUNE_COMBO_OUT" <<'PY'
import json,sys
r=json.load(open(sys.argv[1]));assert r['metadata']['complete'] and len(r['rows'])==r['metadata']['selected_cases']
assert all(x['alone']['frames'] and x['combo']['frames'] for x in r['rows'])
assert all(x['alone']['tower_cells']==x['combo']['tower_cells'] for x in r['rows']), 'paired placement mismatch'
assert r['metadata']['spec_source_unchanged'] and r['metadata']['runtime_source_unchanged'], 'measurement source changed during run'
from pathlib import Path
out=Path(sys.argv[1]).with_suffix('.md')
lines=['# Kombo ölçümü', '', 'Klasik harita, seed 3; gerçek Godot savaş kodu, 50 ms sabit adım. Her satır aynı yerleşim ve HP ile bağımsız ana rün / aşılı rün karşılaştırmasıdır. Kontrol payı yürüme hızından engellenen hareketin düşman-saniye payıdır; menzil içi ve bütün ordu ayrı tutulur.', '', '| Tarifler | Hasar tek → kombo | Öldürme / kaçak tek → kombo | Kontrol farkı (ordu / menzil içi) | Mana farkı | Kristal taşı farkı | Anlamlı | Neden |', '|---|---:|---|---:|---:|---:|:---:|---|']
for x in r['rows']:
 a,b=x['alone'],x['combo']
 recipes='; '.join('`'+z+'`' for z in x['recipes'])
 lines.append(f"| {recipes} | {a['damage_real']:.2f} → {b['damage_real']:.2f} (%{x['damage_delta_pct']:.1f}) | {a['killed']}/{a['leaked']} → {b['killed']}/{b['leaked']} | {x['control_delta_pp']:.2f} / {x['engaged_control_delta_pp']:.2f} puan | {x['rune_mana_delta']:.2f} | {x['rune_stones_delta']} | {'evet' if x['meaningful'] else 'hayır'} | {x['reason']} |")
lines += ['', 'Geçersiz girdiler kaynak ve ret nedeni ile JSON dosyasında korunur. Aşısız kontroller katkı başarısı olarak sayılmaz.', '', 'Spec SHA-256: `'+r['metadata']['spec_sha256']+'`.', '']
out.write_text('\n'.join(lines))
print('COMBO_RESULT_OK',sys.argv[1],r['summary'],'table',out)
PY
