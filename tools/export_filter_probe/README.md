# Raw include-filter probe

This nested Godot project intentionally has no export plugin. The validation
runner copies these sources and three existing runtime assets into
`tests/artifacts/export_ready/filter_project/`, adds `.gdignore` to assets/fonts,
and exports a PCK. With the include filter alone, all three paths are absent.
The main project's raw export plugin then supplies the complete asset set.

From the repository root, use the shared Godot lock and a hard timeout:

```bash
bash tools/bg.sh start export-validation 1500 -- flock -w 280 /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 1200 nice -n 10 bash tools/export_validation.sh
bash tools/bg.sh wait export-validation 55
```

Repeat the bounded wait until the recorded process exits. All Godot calls are
headless. Linux templates are optional: their absence is recorded separately;
PCK validation uses the installed editor binary and does not prove a standalone
Linux executable works. Do not run this nested source project directly: its
engine cache belongs in artifacts, not here.
