# RuneCraft

A Godot 4.7 voxel tower-defense game with nested rune crafting, tower bodies
(& supporters) and world exploration. **This directory is the game project.**

```bash
bash run.sh
bash run.sh -- --seed 42
bash run.sh -- --world classic
bash tests/run.sh
bash tests/python/run.sh
bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json
```

`run.sh` selects NVIDIA PRIME offload when available; `GODOT_BIN` overrides the
Godot executable. Desktop renderer is Forward+; mobile is GL Compatibility (`project.godot`).

WASD/arrows pan, wheel zooms, middle drag pans, Q/E rotates between diagonal
corners at a fixed 45° pitch. Left-click selects a tower, B opens the shop, C opens Craft, Tab toggles the panel, Home jumps the camera to the castle, N starts the
next wave (preparation is unlimited; waves start only on command), Esc opens the pause menu, 1/2/3/5 changes speed. Keys are rebindable in Settings → Controls. Drag runes to craft, graft or equip.
Right-click empty ground to send the scout wisp. UI language is a setting.

Screenshots were removed (LD-36): the `docs/images/readme/` captures do not exist in this tree; recapture them into that folder to restore this block.

Runtime code and resources live in `scripts/`, `ui/`, `shaders/`, `data/`,
`fonts/`, `assets/`. Production sources and tools live in `production/`; the
Python rule reference in `rules/python/` reads the game's single
`data/rune_mechanics_v1.json`. Design and measurements live in `docs/`.
Agent copies belong in the ignored `work/` folder. See [AGENTS.md](AGENTS.md)
for the full folder/ownership/verification contract.

- [Current decisions](docs/DECISIONS.md) override older reports and briefs.
- [Project overview, historical](docs/PROJECT_OVERVIEW.md), [mechanics](docs/RUNE_MECHANICS.md),
  [sandbox](docs/SANDBOX.md), [test commands](tests/README.md).
- [TODO.md](TODO.md) tracks requests and status in Turkish.
- [Documentation map](docs/README.md) describes every current doc and where history lives.
- [Asset workflow](docs/ASSET_WORKFLOW.md) explains sources, scale and the 2D Factory (Penpot retired).
- [Parity reports](docs/reports/parity/PARITY_REPORT.md): Godot runtime vs. the Python reference.

The public GitHub repository keeps its existing history and repository name
`runecraft-mvp`. It now uses this root directly. There is no `release/` copy or
`sync_from_mvp.sh`. Commit and push require the user's explicit request.

The display name is RuneCraft. Existing `user://` saves/settings retain the
`RuneCraft MVP` user-data directory and legacy save-format identifiers for
compatibility. Tests use isolated project-local XDG directories.

Audio: candidate sounds play by default in the test setting, but only user-approved audio ships (`DECISIONS.md`, Ses modeli section). Balance is provisional. Read the current
decisions and TODO rather than inferring implementation from a historical report.
