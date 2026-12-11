#!/usr/bin/env bash
# Call ONLY under work/locks/godot.lock (see ../TASK.md and work/locks/COMMON.md).
set -euo pipefail
repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_dir"
out="$repo_dir/tests/artifacts/terrain_rebuild"
mkdir -p "$out" "$out/xdg-data" "$out/xdg-config" "$out/xdg-cache"
export XDG_DATA_HOME="$out/xdg-data"
export XDG_CONFIG_HOME="$out/xdg-config"
export XDG_CACHE_HOME="$out/xdg-cache"
export GODOT_SILENCE_ROOT_WARNING=1
bash tests/run.sh -- --only terrain_rebuild > "$out/equality.log" 2>&1
bash tests/run.sh -- --only terrain,fog,decor,world,visib > "$out/targeted.log" 2>&1
# tests/run.sh uses its own isolated XDG directories; the probes use the ones above.
for mode in before after; do
  extra=()
  if [[ "$mode" == before ]]; then extra+=(--legacy-terrain); fi
  "${GODOT_BIN:-/usr/bin/godot}" --headless --audio-driver Dummy --path "$repo_dir" \
    --log-file "$out/reveal-$mode.engine.log" --script res://tools/terrain_reveal_probe.gd \
    -- --seed 3 "${extra[@]}" > "$out/reveal-$mode.log" 2>&1
  if rg -q 'SCRIPT ERROR:|Parse Error:|^ERROR:' "$out/reveal-$mode.log"; then
    echo "probe $mode: engine errors; inspect $out/reveal-$mode.log" >&2
    exit 1
  fi
  rg '^REVEAL_SUMMARY|^DENSE_SUMMARY' "$out/reveal-$mode.log"
done
rg 'checks passed|SUITE_EXIT_CODE' "$out/equality.log" "$out/targeted.log"
