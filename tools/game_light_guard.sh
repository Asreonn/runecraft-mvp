#!/usr/bin/env bash
# Light test mode while the user plays a Steam game (user 13 Dec 2026: "can't the tests run with low resource use?").
# Instead of blocking the shared Godot lock, every Godot job keeps running but:
#   * headless Godot / test runs are pinned to 4 E-cores (CPUS), nice 19, idle I/O class;
#   * GPU jobs (gamescope captures) waiting on work/locks/godot.lock are SIGSTOPped before they take the lock, so the
#     game keeps the GPU and its VRAM; they get SIGCONT (and run) when the game closes.
# The guard exits by itself once the game is gone.
#   tools/bg.sh start game_light 86400 -- bash tools/game_light_guard.sh
CPUS=${CPUS:-24-27}
game() { pgrep -f '[s]teamapps.common.*\.exe' >/dev/null; }
stopped=""
release() { [ -n "$stopped" ] && kill -CONT $stopped 2>/dev/null; }
trap 'release; exit 0' TERM INT
echo "$(date +%T) light mode: Godot on CPUs $CPUS, GPU jobs held"
while game; do
  for p in $(pgrep -x godot) $(pgrep -x flock); do
    taskset -apc "$CPUS" "$p" >/dev/null 2>&1
    renice -n 19 -p "$p" >/dev/null 2>&1
    ionice -c 3 -p "$p" >/dev/null 2>&1
  done
  # GPU waiters: flock processes on the Godot lock whose command runs gamescope. Only a flock still BLOCKED on the lock
  # (lslocks marks the pending request with "*") may be stopped: stopping one that already holds it deadlocks every
  # other Godot job (13 Dec 2026, 1.5 h stall). If it took the lock in the race, let it run.
  waiting=" $(lslocks -n -o PID,MODE,PATH 2>/dev/null | awk '/godot\.lock/ && $2 ~ /\*$/ {print $1}' | tr '\n' ' ') "
  for p in $(pgrep -x flock); do
    [[ $waiting == *" $p "* ]] || continue
    args=$(tr '\0' ' ' < /proc/$p/cmdline 2>/dev/null)
    [[ $args == *godot.lock*gamescope* ]] || continue
    case " $stopped " in *" $p "*) continue ;; esac
    kill -STOP "$p" 2>/dev/null || continue
    if lslocks -n -o PID,MODE,PATH 2>/dev/null | awk -v p="$p" '$1 == p && /godot\.lock/ && $2 !~ /\*$/ {f=1} END {exit !f}'; then
      kill -CONT "$p"; echo "$(date +%T) GPU job $p already holds the lock: left running"; continue
    fi
    stopped="$stopped $p"; echo "$(date +%T) held GPU job $p"
  done
  sleep 2
done
release
echo "$(date +%T) game closed: released GPU jobs:$stopped"
