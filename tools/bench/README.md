# tools/bench — fixed-load benchmark (final polish 2026-11-27)

`fixed_load.gd` holds a CONSTANT crowd (dead / leaked enemies are replaced at seeded path points), places a fixed
tower + rune set, fixes the camera, and measures frame time (mean / p50 / p95 / p99 / max, hitches > 33 ms), process
and physics time, render CPU / GPU time (viewport measurement), draw calls, primitives, static memory, video memory and
node count. Scenarios: S25 (25 enemies / 5 towers), S50/15, S100/30, S200/50, S500/100, FOG (whole map revealed in one
frame), BUILD10 / BUILD30 (towers placed in one frame — voxel build), REWARD (four rewards fly to the HUD).

GPU (the real numbers; check `nvidia-smi` first — the user games on this PC):

    export XDG_DATA_HOME=$PWD/tests/artifacts/xdg-data XDG_CONFIG_HOME=$PWD/tests/artifacts/xdg-config XDG_CACHE_HOME=$PWD/tests/artifacts/xdg-cache
    flock work/locks/godot.lock timeout 1500 nice -n 10 gamescope --backend headless -w 1920 -h 1080 -- \
      godot --path . --resolution 1920x1080 --script res://tools/bench/fixed_load.gd -- --out tests/artifacts/bench/gpu_1080

CPU only: the same with `godot --headless` (GPU columns are 0).
Compare two trees (e.g. the committed HEAD): `git worktree add work/bench_base <commit>` (never checkout / reset the
main tree), copy `tools/bench/` into it, run the same command there, and diff the two `bench.md` tables. Scenarios a
tree cannot run (missing API) are skipped by passing `--scenarios`.
