#!/usr/bin/env bash
# Duet models in the real game map: run tools/duet_render/duet_map_render.gd for every biome (and seed), then build
# contact sheets with tools/duet_render/sheet.py. Works on a GPU PC and on a machine without one (Xvfb + Mesa
# software Vulkan "lavapipe": slower, about 2 minutes per biome, and soft shadows/AA may differ from a real GPU).
#
#   bash tools/duet_render/run.sh [--out DIR] [--seeds "7 21"] [--biomes "meadow canyon"] [--compare] [--yaws] [--jobs 2]
#        [--seals "night,hp30"] [--v3-map 2]
#
# --seals starts the run with these difficulty seals (scripts/seal_looks.gd) and takes the seal shots only
# (castle court, camp gates, merge cell, stalls); --compare then renders the same map without seals into DIR/old/.
# --v3-map N uses run map N's layout (2, 4, 6 are boss maps: two_entries needs one).
#
# --clip also saves 48 animation frames per biome on the river (DIR/clip/), joined to DIR/clip/<biome>_<seed>.mp4 when
# ffmpeg is installed.
# --compare also renders every map with the old (pre-Duet) models (--no-duet) and makes side-by-side sheets.
# On a PC with a display, set DUET_RENDER_XVFB=0 to use the real screen instead of Xvfb.
# Output: DIR/<biome>_<seed>_<shot>.png (+ DIR/old/ with --compare), DIR/sheets/*.jpg, DIR/logs/*.log.
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root"
out="tests/artifacts/duet_render"
seeds="7"
biomes="meadow mountain glacier canyon volcanic"
compare=0; yaws=""; jobs=2; clip=""; seals=""; v3map=1
while [ $# -gt 0 ]; do
  case "$1" in
    --out) out="$2"; shift 2;;
    --seeds) seeds="$2"; shift 2;;
    --biomes) biomes="$2"; shift 2;;
    --compare) compare=1; shift;;
    --yaws) yaws="--yaws"; shift;;
    --clip) clip="--clip"; shift;;
    --jobs) jobs="$2"; shift 2;;
    --seals) seals="$2"; shift 2;;
    --v3-map) v3map="$2"; shift 2;;
    *) echo "run.sh: unknown argument $1" >&2; exit 2;;
  esac
done
godot_bin="${GODOT:-godot}"
mkdir -p "$out/logs" "$out/old"
export XDG_DATA_HOME="$root/tests/artifacts/xdg/data" XDG_CONFIG_HOME="$root/tests/artifacts/xdg/config" XDG_CACHE_HOME="$root/tests/artifacts/xdg/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"

one() {   # biome seed dir extra...
  local b="$1" s="$2" d="$3"; shift 3
  local log="$out/logs/${b}_${s}$( [ "$d" = "$out" ] || echo _old ).log"
  local cmd=("$godot_bin" --audio-driver Dummy --fixed-fps 30 --path . --resolution 1920x1080
    --script res://tools/duet_render/duet_map_render.gd -- --run_v3 --biome "$b" --seed "$s" --out "$d" --v3_map "$v3map" $yaws $clip "$@")
  if [ -n "$seals" ]; then
    cmd+=(--seal-shots --no-battle)
    [ "$d" = "$out" ] && cmd+=(--seals "$seals")
  fi
  if [ "${DUET_RENDER_XVFB:-1}" = "1" ]; then
    timeout --kill-after=30 1500 xvfb-run -a -s "-screen 0 1920x1080x24" "${cmd[@]}" >"$log" 2>&1 || true
  else
    timeout --kill-after=30 1500 "${cmd[@]}" >"$log" 2>&1 || true
  fi
  if grep -q "DUET_RENDER done" "$log"; then echo "ok   $b $s $d"; else echo "FAIL $b $s $d (see $log)"; grep -m5 "SCRIPT ERROR" "$log" || true; fi
}

pids=()
for s in $seeds; do
  for b in $biomes; do
    one "$b" "$s" "$out" &
    pids+=($!)
    if [ "$compare" = "1" ]; then
      if [ -n "$seals" ]; then one "$b" "$s" "$out/old" & else one "$b" "$s" "$out/old" --no-duet & fi
      pids+=($!)
    fi
    while [ "$(jobs -rp | wc -l)" -ge "$jobs" ]; do sleep 2; done
  done
done
wait
python3 tools/duet_render/sheet.py "$out"
if [ -n "$clip" ] && command -v ffmpeg >/dev/null; then
  for s in $seeds; do for b in $biomes; do
    [ -f "$out/clip/${b}_${s}_000.png" ] || continue
    ffmpeg -loglevel error -y -framerate 15 -i "$out/clip/${b}_${s}_%03d.png" -vf "scale=1280:-2" -c:v libx264 -pix_fmt yuv420p "$out/clip/${b}_${s}.mp4"
  done; done
fi
