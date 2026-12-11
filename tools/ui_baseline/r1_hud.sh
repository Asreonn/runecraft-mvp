#!/usr/bin/env bash
# Capture matched R-1 before and after frames on a rendered host.
set -euo pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)"
before="$(cd -- "${1:?Pass the untouched before project directory}" && pwd -P)"
cd "$repo"
root="$repo"
while [[ "$root" != / && ! -f "$root/work/locks/godot.lock" ]]; do
  root="$(dirname -- "$root")"
done
lock="$root/work/locks/godot.lock"
if [[ ! -f "$lock" ]]; then
  echo 'Missing shared Godot lock' >&2
  exit 2
fi
if ! compgen -G '/dev/dri/renderD*' >/dev/null; then
  echo 'HOST_GATE: no DRM device for R-1 captures' >&2
  exit 77
fi
artifacts="$repo/tests/artifacts/r1"
export TMPDIR="$artifacts/tmp"
export XDG_DATA_HOME="$artifacts/xdg-data"
export XDG_CONFIG_HOME="$artifacts/xdg-config"
export XDG_CACHE_HOME="$artifacts/xdg-cache"
mkdir -p "$TMPDIR" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
review="$repo/docs/asset_factory/review/03_screens/hud"
for pair in 1920x1080:en 1920x1080:tr 1280x720:tr; do
  resolution="${pair%:*}"
  language="${pair#*:}"
  for phase in before after; do
    project="$repo"
    [[ "$phase" == after ]] || project="$before"
    log="$artifacts/capture-$phase-$resolution-$language.log"
    flock "$lock" timeout 1200 nice -n 10 gamescope --backend headless -w "${resolution%x*}" -h "${resolution#*x}" -- \
      "${GODOT_BIN:-godot}" --path "$project" --resolution "$resolution" --fixed-fps 60 \
      --script "$repo/tools/ui_baseline/r1_hud.gd" -- \
      --lang "$language" --seed 42 --capture-size "$resolution" --capture-dir "$review/$phase/$resolution/$language" \
      >"$log" 2>&1
    rg -q "^R1_HUD CAPTURES $language 4/4$" "$log"
    if rg -q 'SCRIPT ERROR:|Parse Error:' "$log"; then
      exit 1
    fi
  done
done
python3 -B "$repo/tools/ui_baseline/r1_contact_sheet.py" "$review"
