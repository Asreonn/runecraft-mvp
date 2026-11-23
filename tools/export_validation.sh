#!/usr/bin/env bash
# Run under the shared Godot lock; every artifact stays under this project.
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
out="$root/tests/artifacts/export_ready"
export XDG_DATA_HOME="$root/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$root/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$root/tests/artifacts/xdg-cache"
export GODOT_SILENCE_ROOT_WARNING=1
mkdir -p "$out/isolated_run" "$out/filter_project"
# Run the nested project only in artifacts: never export/cache the tool sources.
cp "$root"/tools/export_filter_probe/{project.godot,export_presets.cfg,probe.gd,probe.gd.uid,main.tscn} "$out/filter_project/"
mkdir -p "$out/filter_project/assets/ui/rune" "$out/filter_project/assets/units/bodies" "$out/filter_project/fonts"
cp "$root/assets/ui/rune/resource__icon__krp.png" "$out/filter_project/assets/ui/rune/"
cp "$root/assets/units/bodies/hunter_g1.glb" "$out/filter_project/assets/units/bodies/"
cp "$root/fonts/NotoSans-Regular.ttf" "$out/filter_project/fonts/"
touch "$out/filter_project/assets/.gdignore" "$out/filter_project/fonts/.gdignore"
godot --headless --path "$out/filter_project" --editor --export-pack Linux "$out/filter_only.pck" > "$out/filter_only_export.log" 2>&1
godot --headless --path "$out/isolated_run" --main-pack "$out/filter_only.pck" --script res://probe.gd > "$out/filter_only_probe.log" 2>&1
godot --headless --path "$root" --editor --export-pack Linux "$out/RuneCraft.pck" > "$out/export_pack.log" 2>&1
set +e
godot --headless --path "$root" --editor --export-debug Linux "$out/RuneCraft.x86_64" > "$out/export_linux.log" 2>&1
linux_rc=$?
set -e
printf '%s\n' "$linux_rc" > "$out/export_linux.rc"
godot --headless --path "$out/isolated_run" --main-pack "$out/RuneCraft.pck" --script res://scripts/dev/export_asset_probe.gd -- --out "$out/probe.json" > "$out/packed_probe.log" 2>&1
godot --headless --path "$root" --script res://scripts/dev/export_asset_probe.gd -- --out "$out/editor_probe.json" > "$out/editor_probe.log" 2>&1
godot --headless --path "$out/isolated_run" --main-pack "$out/RuneCraft.pck" --quit-after 60 > "$out/packed_menu_run.log" 2>&1
godot --headless --path "$out/isolated_run" --main-pack "$out/RuneCraft.pck" res://main.tscn -- --seed 3 --world classic --quit-after 2 > "$out/packed_game_run.log" 2>&1
python3 - "$out" <<'CHECK'
import json
import sys
from pathlib import Path
out = Path(sys.argv[1])
filter_lines = (out / 'filter_only_probe.log').read_text().splitlines()
observed = [line for line in filter_lines if line.startswith('FILTER_ONLY ')]
assert len(observed) == 3 and all(line.endswith('exists=false') for line in observed), observed
for name in ('probe.json', 'editor_probe.json'):
    report = json.loads((out / name).read_text())
    assert report['checks'] > 0 and report['passed'] == report['checks'] and not report['failures'], report
    print(name, str(report['passed']) + '/' + str(report['checks']))
for name in ('packed_probe.log', 'editor_probe.log', 'packed_menu_run.log', 'packed_game_run.log'):
    log = (out / name).read_text()
    assert 'missing UI texture' not in log and 'SCRIPT ERROR:' not in log and 'Parse Error:' not in log, name
    print(name, 'missing UI texture=0; SCRIPT ERROR=0; Parse Error=0')
print('FILTER_ONLY 0/3 files present (expected); Linux export rc=' + (out / 'export_linux.rc').read_text().strip())
CHECK
