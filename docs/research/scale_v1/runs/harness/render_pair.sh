#!/usr/bin/env bash
# Run on this machine with /dev/dri access. The stock game/probe code is unchanged.
set -euo pipefail
task_root="$(cd "$(dirname "$0")/../.." && pwd)"
capture_dir="$task_root/runs/render_rerun"
mkdir -p "$capture_dir"
export XDG_CONFIG_HOME="$task_root/runs/environment/config"
export XDG_DATA_HOME="$task_root/runs/environment/data"
export XDG_CACHE_HOME="$task_root/runs/environment/cache"
for repeat in 1 2 3; do
  for variant in pristine candidate; do
    project_copy="$task_root/runs/copies/$variant"
    gamescope --backend headless -w 1920 -h 1080 -- \
      godot --path "$project_copy" --resolution 1920x1080 \
      --script res://tools/stress_probe.gd -- \
      --world large --seed 3 --out "$capture_dir/${variant}_${repeat}.json" \
      > "$capture_dir/${variant}_${repeat}.log" 2>&1
  done
done
# Separate population / frustum / mover telemetry and rendered screenshots.
for variant in pristine candidate; do
  project_copy="$task_root/runs/copies/$variant"
  gamescope --backend headless -w 1920 -h 1080 -- \
    godot --path "$project_copy" --resolution 1920x1080 \
    --script "$task_root/runs/harness/stress_observer.gd" -- \
    --world large --seed 3 --out "$capture_dir/${variant}_telemetry.json" \
    --shot "$capture_dir/${variant}_shot" \
    > "$capture_dir/${variant}_telemetry.log" 2>&1
done
