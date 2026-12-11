> ARCHIVED 2026-12-11: moved from `docs/reports/tileset/mv_automation/LIMITATION.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# MagicaVoxel render automation — status: frozen (not a blocker)

Worked: project-local MagicaVoxel runtime (`pipeline/renderers/mv_runtime/`, symlinks to the
untouched install + copied config with dir_snapshot -> previews/mv_snap); headless gamescope
isolation; Wine-side controller `mvctl` (SendInput) driving the console; `snap <name>` wrote a real
MagicaVoxel PNG into the project once (default scene).
Failed: loading our files via `open "<path>"` (console) and via command-line argument; after that,
snapshots stopped being written. GDI capture of the GL surface is black. Per user instruction the
work stopped after two further attempts. No MagicaVoxel render of a generated tile exists.
Files are verified with two independent parsers instead and render in Godot from exported GLBs.
