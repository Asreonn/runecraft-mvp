# Economy v2 — stopped partial work (2026-11-02)

The user stopped this job ("ekonomiyi durdur") during the restructure. Nothing here is merged into the game.
- `game_changes.patch`: the agent's unmerged game changes against its base copy (old paths: `scripts/`, `data/`,
  `tests/`, `tools/econ_bot.gd` purchase bot, `tests/test_economy_v2.gd`).
- `rules_changes.patch`: matching Python rule changes (old paths `mechanics/`, `spec/`; now `rules/python/`, `data/`).
- `../runs/`: bot runs (initial2, chain, iter3, iter4, spec_iter5).
- `codex_run.log`: the agent transcript.
Restart economy v2 (TODO R1–R4) from these, re-applied on the new layout.
