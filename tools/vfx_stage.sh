#!/usr/bin/env bash
# Capture only the permitted VFX stage, one renderer under the orchestration lock.
# Outputs and persistent XDG state are project-local. Keep the session runtime
# directory: gamescope's Wayland socket must fit the UNIX socket path limit.
# Missing GPU/display is a failed capture.
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
name="${1:?usage: tools/vfx_stage.sh NAME GROUP...}"
shift
case "$name" in *[!A-Za-z0-9._-]*|"") exit 2;; esac
# No list means the complete acceptance inventory, including tick and enemy.
if [ "$#" -eq 0 ]; then
  set -- area burst status death projectile chain beam tower summon field tick enemy
fi
out="$PWD/tests/artifacts/vfx_stage/$name"
mkdir -p "$out" tests/artifacts/xdg-data tests/artifacts/xdg-config tests/artifacts/xdg-cache
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
lock=/home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock
for group in "$@"; do
  case "$group" in area|burst|projectile|status|death|tower|summon|chain|beam|field|tick|enemy) ;; *) exit 2;; esac
  mkdir -p "$out/$group"
  # Exact group selection is independent of optional free-text search.
  flock -w 120 "$lock" timeout 1200 nice -n 10 gamescope --backend headless -w 1920 -h 1080 -- \
    "${GODOT_BIN:-godot}" --fixed-fps 60 --path . --resolution 1920x1080 res://tests/visual/vfx_stage.tscn -- \
    --shots "$out/$group" --group "$group" --camera both > "$out/$group/capture.log" 2>&1
  test -s "$out/$group/index.json"
done
python3 -I tools/agents/vfx_critic/validate_capture.py "$out" "$@"
python3 -I tools/agents/vfx_critic/make_sheets.py "$out" "$out/sheets"
