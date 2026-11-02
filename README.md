# RuneCraft

A Godot 4.7 voxel tower-defense game with nested rune crafting, tower classes,
passive runes and world exploration. **This directory is the game project.**

```bash
bash run.sh
bash run.sh -- --seed 42
bash run.sh -- --world classic
bash tests/run.sh
bash tests/python/run.sh
bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json
```

`run.sh` selects NVIDIA PRIME offload when available; `GODOT_BIN` overrides the
Godot executable. The default renderer is GL Compatibility.

WASD/arrows pan, wheel zooms, middle drag pans, Q/E rotates between diagonal
corners at a fixed 45° pitch. Left-click selects a tower, B builds, N starts the
next wave, Space pauses, 1/2/3 changes speed. Drag runes to craft, graft or equip.
Right-click empty ground to send the scout wisp. UI language is a setting.

![Gameplay](docs/images/readme/gameplay.jpg)

| Rune inspector | Shop | Tower menu in the world |
|---|---|---|
| ![Inspector](docs/images/readme/inspector.jpg) | ![Shop](docs/images/readme/shop.jpg) | ![Tower menu](docs/images/readme/tower_menu.jpg) |

Runtime code and resources live in `scripts/`, `ui/`, `shaders/`, `data/`,
`fonts/`, `assets/`. Production sources and tools live in `production/`; the
Python rule reference in `rules/python/` reads the game's single
`data/rune_mechanics_v1.json`. Design and measurements live in `docs/`.
Agent copies belong in the ignored `work/` folder. See [AGENTS.md](AGENTS.md)
for the full folder/ownership/verification contract.

- [Current decisions](docs/DECISIONS.md) override older reports and briefs.
- [Project overview](docs/PROJECT_OVERVIEW.md), [mechanics](docs/RUNE_MECHANICS.md),
  [sandbox](docs/SANDBOX.md), [test commands](tests/README.md).
- [TODO.md](TODO.md) tracks requests and status in Turkish.
- [Asset workflow](docs/ASSET_WORKFLOW.md) explains sources, scale and Penpot.
- [Parity reports](docs/reports/parity/PARITY_REPORT.md): Godot runtime vs. the Python reference.

The public GitHub repository keeps its existing history and repository name
`runecraft-mvp`. It now uses this root directly. There is no `release/` copy or
`sync_from_mvp.sh`. Commit and push require the user's explicit request.

The display name is RuneCraft. Existing `user://` saves/settings retain the
`RuneCraft MVP` user-data directory and legacy save-format identifiers for
compatibility. Tests use isolated project-local XDG directories.

Current limits include no audio and provisional balance. Read the current
decisions and TODO rather than inferring implementation from a historical report.
