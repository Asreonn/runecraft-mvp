#!/usr/bin/env bash
# Pause an implement/review loop at the end of round R's review (the implementer's quota ran out) and resume it with
# round R+1 at RESUME_AT (local "HH:MM"), as a new systemd user unit.
#   tools/agents/pause_resume_loop.sh TASK_DIR OLD_UNIT ROUND MAX_ROUNDS RESUME_AT NEW_UNIT
cd "$(dirname "$0")/../.."
dir=$1; old=$2; r=$3; max=$4; at=$5; new=$6
S=$dir/LOOP_STATUS
until grep -q "round $r: review exit" "$S" 2>/dev/null; do
  systemctl --user is-active --quiet "$old" || break
  sleep 5
done
systemctl --user stop "$old"
echo "$(date +%F_%T) paused after round $r review (implementer quota); resume round $((r + 1)) at $at" >> "$S"
now=$(date +%s); target=$(date -d "$at" +%s); [ "$target" -le "$now" ] && target=$((target + 86400))
sleep $((target - now))
[ "$((r + 1))" -le "$max" ] || { echo "$(date +%F_%T) no rounds left (max $max)" >> "$S"; touch "$dir/LOOP_DONE"; exit 0; }
systemd-run --user --unit="$new" --collect --property=RuntimeMaxSec=86400 --working-directory="$PWD" \
  --setenv=START_ROUND=$((r + 1)) bash tools/agents/glm_ds_loop2.sh "$dir" "$max"
