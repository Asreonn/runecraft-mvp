#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
mkdir -p tests/artifacts
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
mkdir -p tests/artifacts/visual_v1
export TMPDIR="$PWD/tests/artifacts/visual_v1/tmp"
mkdir -p "$TMPDIR"
# A dummy/headless renderer cannot provide visual acceptance. Fail explicitly before starting gamescope.
if ! compgen -G '/dev/dri/renderD*' > /dev/null; then
  echo 'HOST_GATE: no /dev/dri/renderD*; 0/20 rendered runs executed (5 sizes x EN/TR x UI/world).'
  printf '%s\n' '{"status":"HOST_GATE","reason":"no DRM render device","executed":0,"required_runs":20}' > tests/artifacts/visual_v1/rendered-status.json
  exit 77
fi
completed=0
printf '%s\n' '{"status":"RUNNING","executed":0,"required_runs":20}' > tests/artifacts/visual_v1/rendered-status.json
for size in 1920x1080 1280x720 1440x1080 2560x1080 1080x1920; do
  width="${size%x*}"
  height="${size#*x}"
  for lang in en tr; do
   for suite in ui world; do
    log="tests/artifacts/visual_v1/${suite}-${size}-${lang}.log"
    shots="$PWD/tests/artifacts/visual_v1/${suite}-${size}-${lang}"
    mkdir -p "$shots"
    timeout 360 nice -n 10 gamescope --backend headless -w "$width" -h "$height" -- \
      "${GODOT_BIN:-godot}" --audio-driver Dummy --path . --resolution "$size" --script "res://tests/$suite/run_$suite.gd" -- \
      --lang "$lang" --shots "$shots" > "$log" 2>&1
    cat "$log"
    if rg -q 'SCRIPT ERROR:|Parse Error:|^FAIL ' "$log"; then exit 1; fi
    rg -q 'checks passed' "$log"
    if [[ "$suite" == ui ]]; then
      required=(inspect_1_tower inspect_camp inspect_enemy_crowd inspect_enemy_damaged settings_camera_effects_off)
      for mode in cave altar caravan runestone tribe seraph receipt long_receipt reveal artifact_three artifact_single replace keeper; do
        required+=("decision_$mode")
      done
    else
      required=(castle_near_before castle_near_after castle_far_before castle_far_after camp_near_before camp_near_after camp_far_before camp_far_after castle_effects_before castle_effects_after camp_effects_before camp_effects_after camera_calm_before camera_impulse_after camera_settled_after scale_1.5 scale_1.6 scale_1.8)
    fi
    for frame in "${required[@]}"; do
      compgen -G "$shots/*_${frame}.png" > /dev/null || { echo "Missing required frame: $suite $size $lang $frame" >&2; exit 1; }
    done
    completed=$((completed + 1))
   done
  done
done
printf '{"status":"PASS","executed":%s,"required_runs":20}\n' "$completed" > tests/artifacts/visual_v1/rendered-status.json
