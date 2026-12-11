#!/usr/bin/env bash
# Run from any directory. Use run.sh --plan to inspect the bounded matrix.
set -euo pipefail
project="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)"
cd "$project"
builder=tools/ui_baseline/contact_sheets.py
godot_bin="${GODOT_BIN:-godot}"

if [[ "${1:-}" == --plan && $# == 1 ]]; then
  python3 "$builder" stats
  python3 "$builder" plan
  exit
fi
if (( $# != 0 )); then
  echo "Usage: $0 [--plan]" >&2
  exit 2
fi

artifact_dir="$project/tests/artifacts/factory2d"
baseline="$artifact_dir/baseline"
runtime="$artifact_dir/baseline-run"
root="$project"
while [[ "$root" != / && ! -f "$root/work/locks/godot.lock" ]]; do
  root="$(dirname -- "$root")"
done
if [[ ! -f "$root/work/locks/godot.lock" ]]; then
  echo "Cannot locate RuneCraft's shared work/locks/godot.lock" >&2
  exit 2
fi
lock="$root/work/locks/godot.lock"
mkdir -p "$runtime"
exec 9>"$runtime/driver.lock"
if ! flock -n 9; then
  echo "A baseline driver already owns this output" >&2
  exit 2
fi
if [[ -e "$baseline/manifest.json" ]]; then
  if [[ -w "$baseline" ]]; then
    echo "A finalized baseline exists but is still writable. Inspect the manifest before resuming." >&2
    exit 2
  fi
  echo "Immutable baseline already exists at $baseline"
  exit
fi

for program in "$godot_bin" gamescope; do
  command -v "$program" >/dev/null || { echo "Missing executable: $program" >&2; exit 2; }
done
plan="$(python3 "$builder" plan)"
mkdir -p "$baseline/runs" "$runtime/tmp"
touch "$baseline/.gdignore" "$runtime/.gdignore"
export TMPDIR="$runtime/tmp"
version="$("$godot_bin" --version)"
python3 "$builder" provenance "$version"
python3 "$builder" stats

# A host checkout can start with no import cache. Import on CPU under the same lock.
# Leave XDG_RUNTIME_DIR inherited for gamescope and its child.
if compgen -G '/dev/dri/renderD*' >/dev/null && [[ ! -f .godot/global_script_class_cache.cfg || ! -d .godot/imported ]]; then
  import_home="$runtime/import"
  mkdir -p "$import_home"/{data,config,cache}
  XDG_DATA_HOME="$import_home/data" XDG_CONFIG_HOME="$import_home/config" XDG_CACHE_HOME="$import_home/cache" \
    flock "$lock" timeout 900 nice -n 10 "$godot_bin" --headless --path . --editor --import \
    >"$baseline/runs/import.log" 2>&1
fi

while IFS=$'\t' read -r size scale lang mode; do
  dest="$baseline/$size/$scale/$lang"
  if [[ -d "$dest" ]]; then
    python3 "$builder" check "$dest" "$size" "$scale" "$lang" "$mode"
    continue
  fi
  attempt="$(mktemp -d "$runtime/${size}_${scale}_${lang}.XXXXXXXX")"
  mkdir -p "$attempt"/{data,config,cache}
  staging="$attempt/captures"
  log="runs/${attempt##*/}.log"
  command=(flock "$lock" timeout 900 nice -n 10 gamescope --backend headless -w "${size%x*}" -h "${size#*x}" --
    "$godot_bin" --path . --resolution "$size" --fixed-fps 60 --script res://tools/ui_baseline/capture.gd --
    --out "$staging" --size "$size" --scale "$scale" --lang "$lang" --mode "$mode" --seed 42)
  begin="$EPOCHREALTIME"
  rc=0
  XDG_DATA_HOME="$attempt/data" XDG_CONFIG_HOME="$attempt/config" XDG_CACHE_HOME="$attempt/cache" \
    "${command[@]}" >"$baseline/$log" 2>&1 || rc=$?
  elapsed="$(awk -v begin="$begin" -v end="$EPOCHREALTIME" 'BEGIN {printf "%.3f",end-begin}')"
  python3 "$builder" record "$size" "$scale" "$lang" "$mode" "$rc" "$elapsed" "$log" "$attempt" "${command[@]}"

  if (( rc != 0 )) || ! rg -q '^BASELINE_CAPTURED [1-9][0-9]* failures=0$' "$baseline/$log" ||
      rg -q 'SCRIPT ERROR:|Parse Error:|BASELINE_ERROR' "$baseline/$log"; then
    python3 "$builder" coverage
    tail -n 20 "$baseline/$log" >&2
    if ! compgen -G '/dev/dri/renderD*' > /dev/null && rg -q 'failed to find physical device|Failed to create backend' "$baseline/$log"; then
      echo "HOST_GATE: no /dev/dri/renderD* and gamescope could not initialize its backend. See $baseline/$log" >&2
      exit 77
    fi
    echo "Capture failed for $size $scale $lang ($mode), process exit $rc. See $baseline/$log" >&2
    exit 1
  fi
  python3 "$builder" check "$staging" "$size" "$scale" "$lang" "$mode"
  mkdir -p "$(dirname -- "$dest")"
  mv -- "$staging" "$dest"
  printf 'Accepted %s %s %s %s in %s s\n' "$size" "$scale" "$lang" "$mode" "$elapsed"
done <<< "$plan"

python3 "$builder" finalize
chmod -R a-w -- "$baseline"
printf 'Finalized immutable baseline at %s\n' "$baseline"
