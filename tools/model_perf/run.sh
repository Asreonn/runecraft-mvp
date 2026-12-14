#!/usr/bin/env bash
# Model performance pipeline: ONE command, every stage in order (user 13 Dec 2026: "pre-rendered shadows, polygon
# reduction, delete what is never seen; when run it does everything automatically in order").
#   bash tools/model_perf/run.sh            # everything, including the GPU pixel check
#   bash tools/model_perf/run.sh --no-gpu   # skip the gamescope pixel check (host without a GPU)
# Stages: 1 snapshot originals (new Duet deliveries are picked up), 2 lossless face reduction (hidden faces + merge),
# 3 dump runtime caster geometry, 4 pre-render shadow footprints, 5 pixel check reduced vs original (game camera),
# 6 targeted Godot tests, 7 census report (docs/reports/model_perf/MODEL_PERF.md).
# Every Godot run takes the shared lock (the PC has crashed under load). Re-running is idempotent: the pipeline always
# reads the snapshot in production/model_perf/originals/, never its own output.
set -euo pipefail
cd "$(dirname -- "$0")/../.."
GPU=1
[[ "${1:-}" == "--no-gpu" ]] && GPU=0
OUT=tests/artifacts/model_perf
mkdir -p "$OUT"
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data" XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config" XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
LOCK=(flock work/locks/godot.lock timeout 1200 nice -n 10)
step() { printf '\n=== %s  %s\n' "$(date +%T)" "$*"; }

step "1/7 snapshot originals"
"${LOCK[@]}" python3 tools/model_perf/pipeline.py snapshot
step "2/7 lossless face reduction"
"${LOCK[@]}" python3 tools/model_perf/pipeline.py reduce
step "3/7 dump runtime caster geometry"
"${LOCK[@]}" godot --headless --path . --script res://tools/model_perf/dump_meshes.gd 2>&1 | grep -vE '^\s*$|^Godot Engine' | tail -n 5
step "4/7 pre-render shadow footprints"
"${LOCK[@]}" python3 tools/model_perf/pipeline.py shadows
if [[ $GPU == 1 ]]; then
  step "5/7 pixel check (reduced vs original, game camera)"
  "${LOCK[@]}" gamescope --backend headless -w 1280 -h 720 -- godot --path . --audio-driver Dummy \
    --script res://tools/model_perf/render_check.gd 2>&1 | grep -E 'render_check|ERROR|SCRIPT' | tail -n 20
else
  step "5/7 pixel check skipped (--no-gpu): host verification gate, not a pass"
fi
step "6/7 targeted Godot tests"
"${LOCK[@]}" bash tests/run.sh -- --only model_perf,terrain_gpu,duet_rigs,v3_models,baked_shadow,planar 2>&1 | tail -n 3
step "7/7 report"
"${LOCK[@]}" python3 tools/model_perf/pipeline.py report
