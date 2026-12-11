#!/usr/bin/env bash
# Reproduce C1 measurements from any project copy. Run via tools/bg.sh for process receipts.
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
ulimit -c 0
mode="${1:?status|combo|replay|fixed}"; tag="${2:?measurement tag}"; shift 2
[[ "$tag" =~ ^[A-Za-z0-9_-]+$ ]] || exit 2
out="tests/artifacts/combo_perf"
mkdir -p "$out" tests/artifacts/xdg-{data,config,cache}
export XDG_DATA_HOME="$root/tests/artifacts/xdg-data" XDG_CONFIG_HOME="$root/tests/artifacts/xdg-config" XDG_CACHE_HOME="$root/tests/artifacts/xdg-cache"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}"
export TMPDIR="$root/tests/artifacts"
lock="${RC_GODOT_LOCK:-$root/../../locks/godot.lock}"
if [[ ! -d "$(dirname "$lock")" ]]; then lock="$root/work/locks/godot.lock"; mkdir -p "$(dirname "$lock")"; fi
engine=("${GODOT_BIN:-godot}" --audio-driver Dummy --path .)
render=(gamescope --backend headless -w 1920 -h 1080 --)
case "$mode" in
 status) cmd=("${render[@]}" "${engine[@]}" --resolution 1920x1080 --script res://tools/vfx_bench.gd -- --scenarios statuses --presets high --frames 600 --repeats 3 --out "$out/status_$tag.json" --shots "$out/$tag" "$@");;
 combo) cmd=("${render[@]}" "${engine[@]}" --resolution 1920x1080 --script res://tools/sandbox.gd -- --exp "${RC_COMBO_FIXTURE:-tests/fixtures/combo_perf.json}" --world classic --seed 3 --out "$out/combo_$tag.json" --perf "$out/perf_$tag.json" "$@");;
 replay) cmd=("${render[@]}" "${engine[@]}" --fixed-fps 60 --resolution 1920x1080 --script res://tools/sandbox.gd -- --exp "${RC_COMBO_FIXTURE:-tests/fixtures/combo_perf.json}" --world classic --seed 3 --out "$out/replay_$tag.json" --perf "$out/perf_replay_$tag.json" "$@");;
 fixed) cmd=("${engine[@]}" --headless --fixed-fps 60 --script res://tools/sandbox.gd -- --exp "${RC_COMBO_FIXTURE:-tests/fixtures/combo_perf.json}" --world classic --seed 3 --out "$out/fixed_$tag.json" --perf "$out/cpu_$tag.json" "$@");;
 *) exit 2;;
esac
flock "$lock" timeout --kill-after=15 900 nice -n 10 "${cmd[@]}" > "$out/$mode-$tag.log" 2>&1
if rg -q 'SCRIPT ERROR:|Parse Error:|SANDBOX_ERROR|HOST_GATE:' "$out/$mode-$tag.log"; then tail -40 "$out/$mode-$tag.log"; exit 1; fi
printf 'COMBO_PERF_RESULT mode=%s tag=%s\n' "$mode" "$tag"
