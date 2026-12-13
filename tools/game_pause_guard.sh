#!/usr/bin/env bash
# Pause the Duet integration loop while a Steam game runs (user plays on this PC; 12 Dec 2026 a game + the loop's
# Godot run pushed the CPU to 97 °C). SIGSTOP the loop's process tree, SIGCONT when no game process is left.
#   tools/bg.sh start game_guard 86400 -- bash tools/game_pause_guard.sh
game() { pgrep -f 'steamapps.common.*\.exe' >/dev/null; }
tree() {
  local lp; lp=$(pgrep -f "[d]uet_int_loop.py run" | head -1); [ -n "$lp" ] || return
  local all="$lp" kids="$lp"
  while [ -n "$kids" ]; do kids=$(for k in $kids; do pgrep -P "$k"; done); all="$all $kids"; done
  echo $all $(pgrep -f "[g]odot.*duet_int/repo") $(pgrep -f "[g]amescope.*duet_int")
}
paused=0
while true; do
  if game; then
    [ $paused = 0 ] && echo "$(date +%T) game running: pausing loop"
    t=$(tree); [ -n "$t" ] && kill -STOP $t 2>/dev/null; paused=1
  elif [ $paused = 1 ]; then
    t=$(tree); [ -n "$t" ] && kill -CONT $t 2>/dev/null; paused=0; echo "$(date +%T) game closed: loop resumed"
  fi
  sleep 10
done
