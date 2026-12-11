#!/usr/bin/env bash
# Neon keep-alive (user, 7 Dec 2026: "monitor kur, Neon'un devamlı çalışmasını sağla"). Run by the user timer
# rc-neon-keepalive@<task>.timer every 10 min. Keeps one Neon (agy) task in work/<task>/ alive without Claude:
#  - work/<task>/CHANGES.md exists          -> task finished: write DONE, disable the timer.
#  - bg job running                         -> nothing to do.
#  - died on agy quota (429, "Resets in …") -> wait until the reset time (+3 min), then relaunch.
#  - died otherwise (OOM, crash, timeout)   -> relaunch (max 6 times), only if ≥ 4 GB memory is available.
# Each relaunch runs in a memory-capped scope (5G + 1G swap) and archives the previous log.
# Config: work/<task>/neon.conf with NAME=<bg name> and PROMPT=<agy prompt>.
set -u
PROJ="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TASK="${1:?usage: tools/neon_keepalive.sh <task dir name under work/>}"
P="$PROJ/work/$TASK"
LOG="$P/keepalive.log"
cd "$PROJ" || exit 1
log() { echo "[$(date -Is)] $*" >> "$LOG"; }
NAME=""; PROMPT=""; TRIES=0; RESET_AT=0; MAX_TRIES=6
# shellcheck disable=SC1091
. "$P/neon.conf"
[ -f "$P/keepalive.state" ] && . "$P/keepalive.state"
save() { printf 'TRIES=%s\nRESET_AT=%s\n' "$TRIES" "$RESET_AT" > "$P/keepalive.state"; }
BGLOG="$PROJ/tests/artifacts/bg/$NAME.log"

if [ -f "$P/CHANGES.md" ]; then
  log "CHANGES.md present -> done, disabling timer"
  date -Is > "$P/DONE"
  systemctl --user disable --now "rc-neon-keepalive@$TASK.timer" 2>/dev/null || true
  exit 0
fi
st="$(tools/bg.sh status "$NAME" 2>/dev/null)"
if [ "$st" = "running" ]; then log "running"; exit 0; fi
now=$(date +%s)
if [ "$RESET_AT" -gt 0 ] && [ "$now" -lt "$RESET_AT" ]; then log "waiting for quota reset $(date -d @"$RESET_AT" +%H:%M)"; exit 0; fi
# a fresh death: did it hit the quota?
if [ "$RESET_AT" -eq 0 ] && grep -qE "RESOURCE_EXHAUSTED|quota reached|code 429" "$BGLOG" 2>/dev/null; then
  r="$(grep -oE "Resets in ([0-9]+h)?([0-9]+m)?([0-9]+s)?" "$BGLOG" | tail -1 | sed 's/Resets in //')"
  h=$(echo "$r" | grep -oE "[0-9]+h" | tr -d h); m=$(echo "$r" | grep -oE "[0-9]+m" | tr -d m); s=$(echo "$r" | grep -oE "[0-9]+s" | tr -d s)
  secs=$(( ${h:-0}*3600 + ${m:-0}*60 + ${s:-0} )); [ "$secs" -gt 0 ] || secs=1800
  RESET_AT=$(( now + secs + 180 )); save
  log "quota hit ($st) -> relaunch after $(date -d @"$RESET_AT" +%H:%M)"
  exit 0
fi
if [ "$TRIES" -ge "$MAX_TRIES" ]; then log "gave up after $TRIES relaunches"; date -Is > "$P/GAVE_UP"
  systemctl --user disable --now "rc-neon-keepalive@$TASK.timer" 2>/dev/null || true; exit 0; fi
avail_kb=$(awk '/MemAvailable/{print $2}' /proc/meminfo)
if [ "$avail_kb" -lt 4000000 ]; then log "died ($st) but only $((avail_kb/1024)) MB free -> waiting"; exit 0; fi
[ -f "$BGLOG" ] && cp "$BGLOG" "$P/neon_run_$(date +%H%M%S).log"
TRIES=$(( TRIES + 1 )); RESET_AT=0; save
log "relaunch #$TRIES (previous: $st)"
tools/bg.sh start "$NAME" 7300 -- systemd-run --user --scope -q -p MemoryMax=5G -p MemorySwapMax=1G \
  tools/agy_run.sh --model gemini-4-neon-high --timeout 7200 -- \
  "$PROMPT A previous attempt was interrupted: check git diff and your earlier notes for partial edits first." >> "$LOG" 2>&1
