#!/usr/bin/env bash
# Run one HEADLESS Godot job in one of N parallel slots (user, 2026-11-18: parallel GLM balance sessions, 3 slots).
#   tools/godot_sim_slot.sh CMD...          (run from the project / work-copy root; N = $GODOT_SIM_SLOTS, default 3)
# Holds work/locks/godot.lock SHARED, so exclusive holders (GPU suites, `flock work/locks/godot.lock …`) still run
# alone, plus one free work/locks/godot_simK.lock. Each copy gets its own XDG dirs under tests/artifacts/ so parallel
# runs never share user:// (saves/settings). Hard timeout $GODOT_SIM_TIMEOUT (default 1200 s), nice 10.
set -euo pipefail
LOCKS="$(cd "$(dirname "$0")/.." && pwd)/work/locks"
N="${GODOT_SIM_SLOTS:-3}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$PWD/tests/artifacts/xdg-data}"
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$PWD/tests/artifacts/xdg-config}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$PWD/tests/artifacts/xdg-cache}"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
exec 8>"$LOCKS/godot.lock"
flock -s 8
while :; do
  for i in $(seq 1 "$N"); do
    exec 9>"$LOCKS/godot_sim$i.lock"
    if flock -n 9; then
      exec timeout "${GODOT_SIM_TIMEOUT:-1200}" nice -n 10 "$@"
    fi
  done
  sleep 5
done
