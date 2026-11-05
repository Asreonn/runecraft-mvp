#!/usr/bin/env bash
# One serialized headless process, isolated desktop state, hard wall-clock limit.
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
for arg in "$@"; do
  case "$arg" in
    --serve|--send)
      exec timeout --kill-after=10 1250 nice -n 10 python3 tools/player_transport.py "$@"
      ;;
  esac
done
mkdir -p tests/artifacts/player-userdata/{data,config,cache}
export XDG_DATA_HOME="$PWD/tests/artifacts/player-userdata/data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/player-userdata/config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/player-userdata/cache"
# Each invocation owns its logs even when several callers queue on the same lock.
mkdir -p tests/artifacts/player-logs
console_log="$(mktemp "$PWD/tests/artifacts/player-logs/console.XXXXXXXX.log")"
engine_log="${console_log%.log}.engine.log"
set +e
timeout --kill-after=10 1210 flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 1200 nice -n 10 "${GODOT_BIN:-godot}" --headless --path . --log-file "$engine_log" --script res://tools/play_turn.gd -- "$@" > "$console_log" 2>&1
status=$?
rg "PLAY_TURN_(OK|ERROR)" "$console_log" || true
if rg -q "SCRIPT ERROR:|Parse Error:|Failed to load script" "$console_log"; then
  cat "$console_log" >&2
  exit 1
fi
exit "$status"
