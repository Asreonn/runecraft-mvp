#!/usr/bin/env bash
# Watchdog (systemd user timer, every 20 min): keeps the lanes alive and restarts Claude when its session has stopped
# (usage limit, closed terminal). User 2026-11-22: "if your usage runs out, set up automation so you restart yourself".
#   tools/agents/orch/watchdog.sh
# Claude is considered alive while work/orch/heartbeat is younger than 45 min (every Claude session touches it).
# A headless Claude run is started with work/orch/CLAUDE_RESUME.md as its prompt, one at a time (flock), 4 h cap.
# Wrapped in a function so bash parses the whole file before running it: editing the script while a lane runs it
# can no longer make the running copy read shifted text (2026-11-22). Replace it with an atomic mv, not in place.
__orch_main() {
source "$(dirname "$0")/lib.sh"
LOGFILE="$ORCH/watchdog.log"
[ -f "$ORCH/STOP" ] && exit 0
for f in "$ORCH"/lanes/*.txt; do
  lane="$(basename "$f" .txt)"
  if ! systemctl --user is-active --quiet "rc-lane-$lane"; then
    log "watchdog: (re)starting lane $lane"
    systemd-run --user --unit="rc-lane-$lane" --collect -p WorkingDirectory="$ROOT" -E HOME="$HOME" -E PATH="$PATH" \
      -E XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}" bash "$ROOT/tools/agents/orch/lane.sh" "$lane" >/dev/null 2>&1
  fi
done
[ -f "$ORCH/CLAUDE_DONE" ] && exit 0
hb="$ORCH/heartbeat"
age=999999; [ -f "$hb" ] && age=$(( $(date +%s) - $(stat -c %Y "$hb") ))
if [ "$age" -gt 2700 ] && ! systemctl --user is-active --quiet rc-claude; then
  log "watchdog: heartbeat ${age}s old → starting headless Claude"
  systemd-run --user --unit=rc-claude --collect -p WorkingDirectory="$ROOT" \
    -E CLAUDE_CONFIG_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude-account4}" -E HOME="$HOME" -E PATH="$PATH" \
    bash -c "cd '$ROOT' && touch '$hb' && timeout 14400 claude -p \"\$(cat '$ORCH/CLAUDE_RESUME.md')\" --model claude-opus-5-5 --dangerously-skip-permissions >> '$ORCH/claude_headless.log' 2>&1" \
    >/dev/null 2>&1
fi
}
__orch_main "$@"
exit $?
