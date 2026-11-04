#!/usr/bin/env bash
# One serialized headless process, isolated desktop state, hard wall-clock limit.
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
mkdir -p tests/artifacts/player-userdata/{data,config,cache}
export XDG_DATA_HOME="$PWD/tests/artifacts/player-userdata/data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/player-userdata/config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/player-userdata/cache"
set +e
flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 1200 nice -n 10 "${GODOT_BIN:-godot}" --headless --path . --log-file "$PWD/tests/artifacts/player-engine.log" --script res://tools/play_turn.gd -- "$@" > "$PWD/tests/artifacts/player-console.log" 2>&1
status=$?
rg "PLAY_TURN_(OK|ERROR)" tests/artifacts/player-console.log || true
if rg -q "SCRIPT ERROR:|Parse Error:|Failed to load script" tests/artifacts/player-console.log; then
  cat tests/artifacts/player-console.log >&2
  exit 1
fi
exit "$status"
