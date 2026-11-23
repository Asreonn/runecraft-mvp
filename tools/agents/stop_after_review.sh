#!/usr/bin/env bash
# Stop a loop's unit as soon as round R's review has finished (the implementer is out of quota for good).
#   tools/agents/stop_after_review.sh TASK_DIR UNIT ROUND
cd "$(dirname "$0")/../.."
until grep -q "round $3: review exit" "$1/LOOP_STATUS" 2>/dev/null; do
  systemctl --user is-active --quiet "$2" || break
  sleep 3
done
systemctl --user stop "$2"
echo "$(date +%F_%T) stopped after round $3 review (implementer weekly quota)" >> "$1/LOOP_STATUS"
touch "$1/LOOP_DONE"
