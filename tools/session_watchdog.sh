#!/usr/bin/env bash
# Shared Claude session watchdog (final polish 2026-11-27; replaces the one-shot work/quality_pass_*/claude_watchdog.sh).
#
#   tools/session_watchdog.sh work/<pass>          # run by the systemd user timer rc-session-watchdog@<pass>.timer
#
# The pass folder holds:
#   watchdog.conf   SESSION=<id to resume>  STALE_S=5400  MAX_TRIES=4  MAX_QUOTA_WAITS=12  (shell assignments)
#   RESUME_PROMPT   the prompt for the resumed session
#   HEARTBEAT       touched by the working session after every step;  DONE = the pass is finished (watchdog idles)
# Behaviour (the old one fired once, hit the quota, and then believed it was done):
#   - nothing happens while HEARTBEAT is fresh, DONE exists, or a resume it started is still running (pid lock);
#   - a resume that prints the usage-limit line ("You've hit your … limit · resets 7am (Europe/Istanbul)") is NOT a
#     success: the reset time is parsed into QUOTA_RESET_AT and no new try is made before it (+2 min);
#   - a resume counts as successful only if it exits 0 without the limit line AND touched HEARTBEAT; the session id it
#     reports becomes the next SESSION, so later resumes continue the newest session, not the old fork point;
#   - at most MAX_TRIES failed (non-quota) tries and MAX_QUOTA_WAITS quota waits, then it writes GAVE_UP and idles.
set -u
PROJ="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
P="$PROJ/${1:?usage: tools/session_watchdog.sh work/<pass>}"
LOG="$P/watchdog.log"
STATE="$P/watchdog.state"
cd "$PROJ" || exit 1
log() { echo "[$(date -Is)] $*" >> "$LOG"; }
[ -f "$P/DONE" ] && exit 0
[ -f "$P/GAVE_UP" ] && exit 0
SESSION=""; STALE_S=5400; MAX_TRIES=4; MAX_QUOTA_WAITS=12; CLAUDE_BIN="${CLAUDE_BIN:-$HOME/.local/bin/c3}"
# shellcheck disable=SC1091
. "$P/watchdog.conf"
FAILS=0; QUOTA_WAITS=0
[ -f "$STATE" ] && . "$STATE"
save_state() { printf 'FAILS=%s\nQUOTA_WAITS=%s\nSESSION=%s\n' "$FAILS" "$QUOTA_WAITS" "$SESSION" > "$STATE"; }

if [ -f "$P/watchdog.pid" ] && kill -0 "$(cat "$P/watchdog.pid")" 2>/dev/null; then
  log "resume still running (pid $(cat "$P/watchdog.pid"))"; exit 0
fi
now=$(date +%s)
if [ -f "$P/QUOTA_RESET_AT" ] && [ "$now" -lt "$(cat "$P/QUOTA_RESET_AT")" ]; then
  log "waiting for quota reset at $(date -d @"$(cat "$P/QUOTA_RESET_AT")" -Is)"; exit 0
fi
hb=$(stat -c %Y "$P/HEARTBEAT" 2>/dev/null || echo 0)
age=$(( now - hb ))
log "heartbeat age ${age}s (fails $FAILS/$MAX_TRIES, quota waits $QUOTA_WAITS/$MAX_QUOTA_WAITS)"
[ "$age" -lt "$STALE_S" ] && exit 0
if [ "$FAILS" -ge "$MAX_TRIES" ] || [ "$QUOTA_WAITS" -ge "$MAX_QUOTA_WAITS" ]; then
  log "giving up (limits reached)"; date -Is > "$P/GAVE_UP"; exit 0
fi

echo $$ > "$P/watchdog.pid"
out="$P/watchdog.last.json"
log "stale heartbeat -> resuming session $SESSION"
"$CLAUDE_BIN" --resume "$SESSION" --fork-session -p "$(cat "$P/RESUME_PROMPT")" --output-format json > "$out" 2>&1
rc=$?
rm -f "$P/watchdog.pid"
txt=$(cat "$out")
if printf '%s' "$txt" | grep -qiE "hit your .*limit|usage limit|rate limit"; then
  when=$(printf '%s' "$txt" | grep -oiE 'resets [0-9]{1,2}(:[0-9]{2})?[ap]m' | head -1 | awk '{print $2}')
  tz=$(printf '%s' "$txt" | grep -oE 'resets [0-9:apm]+ \([^)]+\)' | head -1 | sed -E 's/.*\((.*)\)/\1/')
  reset=""
  [ -n "$when" ] && reset=$(TZ="${tz:-Europe/Istanbul}" date -d "today $when" +%s 2>/dev/null)
  [ -n "$reset" ] && [ "$reset" -le "$now" ] && reset=$(( reset + 86400 ))
  [ -z "$reset" ] && reset=$(( now + 3600 ))
  echo $(( reset + 120 )) > "$P/QUOTA_RESET_AT"
  QUOTA_WAITS=$(( QUOTA_WAITS + 1 )); save_state
  log "quota hit (rc $rc) -> next try after $(date -d @$(( reset + 120 )) -Is); not counted as a success"
  exit 0
fi
new_hb=$(stat -c %Y "$P/HEARTBEAT" 2>/dev/null || echo 0)
sid=$(printf '%s' "$txt" | python3 -c 'import json,sys
try: print(json.loads(sys.stdin.read()).get("session_id",""))
except Exception: print("")' 2>/dev/null)
if [ "$rc" -eq 0 ] && [ "$new_hb" -gt "$hb" ]; then
  [ -n "$sid" ] && SESSION="$sid"
  FAILS=0; rm -f "$P/QUOTA_RESET_AT"; save_state
  log "resume finished ok (session ${sid:-?}); heartbeat advanced"
else
  FAILS=$(( FAILS + 1 )); save_state
  log "resume failed (rc $rc, heartbeat advanced: $([ "$new_hb" -gt "$hb" ] && echo yes || echo no)) -> try $FAILS/$MAX_TRIES"
fi
