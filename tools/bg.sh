#!/usr/bin/env bash
# Long-running commands with a hard timeout and concrete process tracking (never `pgrep -f` patterns, which can
# match the waiting shell itself — the 2026-11-02 two-hour stall).
#
#   tools/bg.sh start NAME SECONDS -- CMD [ARGS...]   run CMD in the background under `timeout SECONDS`
#   tools/bg.sh wait NAME [MAX_SECONDS]                block until NAME finished (or MAX_SECONDS passed: exit 124)
#   tools/bg.sh status NAME                            running / done rc=N / unknown
#
# State lives in tests/artifacts/bg/: NAME.pid, NAME.log (stdout + stderr), NAME.rc (written when CMD ends).
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
dir="$root/tests/artifacts/bg"
mkdir -p "$dir"

usage() { sed -n '2,10p' "$0" >&2; exit 2; }
[ $# -ge 2 ] || usage
cmd="$1"; name="$2"; shift 2
case "$name" in *[!A-Za-z0-9._-]*|"") echo "bg.sh: bad name '$name'" >&2; exit 2;; esac
pidf="$dir/$name.pid"; logf="$dir/$name.log"; rcf="$dir/$name.rc"

running() { [ -f "$pidf" ] && kill -0 "$(cat "$pidf")" 2>/dev/null; }

case "$cmd" in
  start)
    [ $# -ge 3 ] && [ "$2" = "--" ] || usage
    secs="$1"; shift 2
    if running; then echo "bg.sh: $name is already running (pid $(cat "$pidf"))" >&2; exit 1; fi
    rm -f "$rcf"
    ( set +e; timeout --kill-after=30 "$secs" "$@" >"$logf" 2>&1; echo $? >"$rcf" ) &
    echo $! >"$pidf"
    echo "bg.sh: $name started (pid $!, timeout ${secs}s, log $logf)"
    ;;
  wait)
    max="${1:-86400}"
    end=$((SECONDS + max))
    while [ ! -f "$rcf" ]; do
      if ! running; then
        sleep 1                                   # the rc file is written just before the subshell exits
        [ -f "$rcf" ] || { echo "bg.sh: $name is not running and left no exit code" >&2; exit 1; }
        break
      fi
      if [ $SECONDS -ge $end ]; then echo "bg.sh: gave up waiting for $name after ${max}s" >&2; exit 124; fi
      sleep 2
    done
    rc="$(cat "$rcf")"
    echo "bg.sh: $name done rc=$rc"
    [ "$rc" = 124 ] && echo "bg.sh: $name hit its timeout" >&2
    exit "$rc"
    ;;
  status)
    if [ -f "$rcf" ]; then echo "done rc=$(cat "$rcf")"; elif running; then echo running; else echo unknown; fi
    ;;
  *) usage;;
esac
