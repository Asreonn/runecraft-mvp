#!/usr/bin/env bash
# Run a lane: tasks one after another (one heavy job per lane; the PC crashed under load before).
#   tools/agents/orch/lane.sh LANE        (lane file work/orch/lanes/<LANE>.txt)
# Lane file lines: TASK IMPL REVIEWER MAX_ROUNDS MODE [after:TASK[,TASK]]   ('#' comments). The file is re-read after
# every task, so Claude can append tasks while the lane runs. A finished lane waits for new lines (checks every
# 10 min) until work/orch/STOP exists.
# Wrapped in a function so bash parses the whole file before running it: editing the script while a lane runs it
# can no longer make the running copy read shifted text (2026-11-22). Replace it with an atomic mv, not in place.
__orch_main() {
source "$(dirname "$0")/lib.sh"
lane="${1:?LANE}"; file="$ORCH/lanes/$lane.txt"; LOGFILE="$ORCH/lane_$lane.log"
exec 8>"$LOCKS/lane_$lane.lock"; flock -n 8 || { log "lane $lane already running"; exit 0; }
finished() { local d="$ROOT/work/$1"; [ -f "$d/MERGED" ] || [ -f "$d/DONE" ] || [ -f "$d/NEEDS_CLAUDE" ] || [ -f "$d/MERGE_CONFLICT" ] || [ -f "$d/FAILED" ]; }
while [ ! -f "$ORCH/STOP" ]; do
  next=""
  while read -r task impl rev max mode deps; do
    [[ -z "$task" || "$task" == \#* ]] && continue
    finished "$task" && continue
    ok=1
    if [[ "$deps" == after:* ]]; then
      IFS=, read -ra D <<< "${deps#after:}"
      for d in "${D[@]}"; do finished "$d" || ok=0; done
    fi
    [ "$ok" = 1 ] && { next="$task $impl $rev $max $mode"; break; }
  done < "$file"
  if [ -z "$next" ]; then sleep 600; continue; fi
  set -- $next
  log "lane $lane: start $1 ($2 → QA $3)"
  bash "$ROOT/tools/agents/orch/pipeline.sh" "$1" "$2" "$3" "$4" "$5" || { log "lane $lane: $1 failed"; touch "$ROOT/work/$1/FAILED"; }
  log "lane $lane: end $1 ($(cat "$ROOT/work/$1/STATUS" 2>/dev/null))"
done
log "lane $lane: STOP"
}
__orch_main "$@"
exit $?
