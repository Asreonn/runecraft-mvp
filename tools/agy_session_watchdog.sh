#!/usr/bin/env bash
# Quota-aware Antigravity (agy) session auto-resume watchdog for RuneCraft Gameplay V2.
# Runs via systemd user timer `rc-agy-watchdog@<pass>.timer` every 15 minutes.
# Stops and disables itself cleanly as soon as `work/<pass>/DONE` exists.
set -u
PROJ="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
P="$PROJ/${1:?usage: tools/agy_session_watchdog.sh work/<pass>}"
LOG="$P/watchdog.log"
STATE="$P/watchdog.state"
cd "$PROJ" || exit 1

log() { echo "[$(date -Is)] $*" >> "$LOG"; }

if [ -f "$P/DONE" ]; then
  log "DONE marker present -> disabling timer"
  systemctl --user disable --now "rc-agy-watchdog@$(basename "$P").timer" 2>/dev/null || true
  exit 0
fi
[ -f "$P/GAVE_UP" ] && exit 0

SESSION=""
STALE_S=1200
MAX_TRIES=6
MAX_QUOTA_WAITS=48
QUOTA_BACKOFF_S=1200
AGY_BIN="${AGY_BIN:-$HOME/.local/bin/agy}"
# shellcheck disable=SC1091
[ -f "$P/watchdog.conf" ] && . "$P/watchdog.conf"

FAILS=0
QUOTA_WAITS=0
[ -f "$STATE" ] && . "$STATE"
save_state() { printf 'FAILS=%s\nQUOTA_WAITS=%s\nSESSION=%s\n' "$FAILS" "$QUOTA_WAITS" "$SESSION" > "$STATE"; }

if [ -f "$P/watchdog.pid" ] && kill -0 "$(cat "$P/watchdog.pid")" 2>/dev/null; then
  log "resume still running (pid $(cat "$P/watchdog.pid"))"
  exit 0
fi

now=$(date +%s)
if [ -f "$P/QUOTA_RESET_AT" ] && [ "$now" -lt "$(cat "$P/QUOTA_RESET_AT")" ]; then
  log "waiting for quota reset at $(date -d @"$(cat "$P/QUOTA_RESET_AT")" -Is)"
  exit 0
fi

hb=$(stat -c %Y "$P/HEARTBEAT" 2>/dev/null || echo 0)
age=$(( now - hb ))
log "heartbeat age ${age}s (fails $FAILS/$MAX_TRIES, quota_waits $QUOTA_WAITS/$MAX_QUOTA_WAITS)"
[ "$age" -lt "$STALE_S" ] && exit 0

if [ "$FAILS" -ge "$MAX_TRIES" ] || [ "$QUOTA_WAITS" -ge "$MAX_QUOTA_WAITS" ]; then
  log "giving up (limits reached)"
  date -Is > "$P/GAVE_UP"
  exit 0
fi

echo $$ > "$P/watchdog.pid"
out="$P/watchdog.last.log"
log "stale heartbeat (${age}s >= ${STALE_S}s) -> resuming agy conversation $SESSION"
"$AGY_BIN" --resume "$SESSION" --dangerously-skip-permissions -p "$(cat "$P/RESUME_PROMPT")" > "$out" 2>&1
rc=$?
rm -f "$P/watchdog.pid"

hb_after=$(stat -c %Y "$P/HEARTBEAT" 2>/dev/null || echo 0)
if grep -qiE "quota|rate.?limit|resource_exhausted|429|usage limit|capacity|try again later|reset" "$out"; then
  QUOTA_WAITS=$(( QUOTA_WAITS + 1 ))
  next_at=$(( $(date +%s) + QUOTA_BACKOFF_S ))
  echo "$next_at" > "$P/QUOTA_RESET_AT"
  save_state
  log "quota/rate limit hit (rc=$rc); wait #$QUOTA_WAITS until $(date -d @"$next_at" -Is)"
  exit 0
fi

if [ "$rc" -eq 0 ] && [ "$hb_after" -gt "$hb" ]; then
  FAILS=0
  rm -f "$P/QUOTA_RESET_AT"
  save_state
  log "resume succeeded and advanced HEARTBEAT"
  exit 0
fi

FAILS=$(( FAILS + 1 ))
save_state
log "resume did not advance HEARTBEAT (rc=$rc, fail $FAILS/$MAX_TRIES)"
exit 0
