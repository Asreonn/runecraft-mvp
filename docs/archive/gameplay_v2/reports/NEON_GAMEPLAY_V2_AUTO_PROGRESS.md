> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/NEON_GAMEPLAY_V2_AUTO_PROGRESS.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Gameplay V2 Autonomous Continuation Checkpoint (`work/gameplay_v2_auto/PROGRESS.md`)

Updated: 2026-12-02T06:24+03:00

## Completed & Verified (ALL STAGES COMPLETE)
- [x] Stage 0: Frozen baseline (`SIMULATION_RESULTS.md` §S0)
- [x] Stage A: Model A prep/combat loop, no tactical pause, no passive mana, direct-grade castle shop
- [x] Stage B + B2: `roads_v1` merged, `compound_radius = 5`, `start_reveal_radius = 12.5` applied & verified (`144/144` + 150/150 worlds)
- [x] Stage C: `director_v1` merged, first-leak heavy boss castle damage (`4/6/8/10`) + immediate rout with zero reward applied & verified (`51/51` tests, GPU verified)
- [x] Stage D1: Fair `player_obs.gd`, `craft_advisor.gd`, `policy_brain.gd`, `strategy_bot.gd`, `policy_validate.gd` (`13/13`, CI `20/20`), `build_bench.gd` (`11x7`), initial Stage C matrix (`GAMEPLAY_SIMULATION_MATRIX.md`)
- [x] Stage D2: Multi-front economy (`start_stones=24`, `tower_cost_base=7`, `tower_cost_growth=1.26`) & `bounded_exp` threat/HP curves calibrated & verified (`SIMULATION_RESULTS.md` §S4)
- [x] Stage E: Artifact V2 (`N10`, `N15`, `N18`, `N25`, `L06`, `C02` castle isolation, `S05`/`C03`/`C04`/`dry_spring`/`short_fuse`) & Structure V2 (`watchtower`, `forge`, curated `runestone`, redesigned `tribe`) — **3,664/3,664 targeted tests + 150/150 `roads_v1` worlds ok**
- [x] Stage F: Water Rework 3-way sandbox race (`WATER_BENCHMARK_RESULTS.md`) -> Winner **Candidate E (Hydrostatic Head)** implemented in `tools/vnext/build_spec.py` -> `data/rune_mechanics_v1.json` + Godot (`combat.gd`/`combat_statuses.gd`) + Python (`sim.py`/`sim_statuses.py`). Verified: `test_water_rework` **18/18 PASS**, full `tests/python/run.sh` **EXIT 0**, live Godot `build_bench.gd` Water G3 Boss DPS `25.5` (mean `20.1 -> 22.8`).
- [x] Stage G: Full acceptance completed — **179/179 Godot files (`33,112/33,112` PASS, 0 FAIL, 0 SCRIPT ERROR)**, **`tests/python/run.sh` EXIT 0 (`4,633/4,633` compiler parity, 462 monotone 0 drops, `13/13` artifact parity)**, **`sandbox.sh` OK**, **`import_check.sh` PASS**, **`verify_layout.py` 0 errors**, **fresh `r=5` GPU director captures verified**, **`tests/rendered.sh` 8/8 PASS at `1920x1080` & `1280x720` EN/TR UI+World** (pre-existing uncommitted `ui/meta_menu.gd` narrow-4:3 `1440x1080` account-card overflow documented honestly without touching other work).
- [x] Audio fix: `amb.wind` disabled, `audio_candidates_dev.json` Ambience `-18 dB` / UI `-13 dB` (`245/245`)

## Watchdog Shutdown
- `work/gameplay_v2_auto/DONE` created; `rc-agy-watchdog@gameplay_v2_auto.timer` disabled.
- [ ] **Stage F:** Water rework 3-way sandbox race (Candidate E Hydrostatic Head vs Candidate B capped Waterlog vs Candidate A fixed-budget Basin Share vs current Water), implement winner in Godot + Python parity (`data/rune_mechanics_v1.json` + `rules/python/`), verify compiler/mechanics parity & graft balance.
- [ ] **Stage G:** Full acceptance (`tests/run.sh`, `tests/python/run.sh`, `tests/rendered.sh`, `tools/sandbox.sh`, `tools/import_check.sh`, `verify_layout.py`), 300-enemy stress check, clean final report, then create `work/gameplay_v2_auto/DONE`.