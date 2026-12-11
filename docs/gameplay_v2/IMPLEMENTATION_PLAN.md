# Gameplay V2 — implementation plan and ownership (revised 2026-12-02)

Owners:
- **Main Orchestrator / Design Authority:** game-design specs, architecture review, merges, GPU captures, isolated
  simulations/benchmarks, policy validation oversight, docs.
- **C1 (`codex` account1, `gpt-6.2-sol high`):** substantial engineering in `work/<task>/` copies, maintaining
  persistent sessions (`c1.sh resume`) where beneficial.
- **C2:** **ON HOLD** until explicitly authorized by the user (2026-12-02: *"C2 remains on hold until the user
  explicitly authorizes its use. Do not invoke it."*).
- **Free models (OpenCode / OpenRouter):** ideation, critique, exploit analysis, Water rework alternatives, curated
  build research, policy alternatives — strictly in an isolated bundle outside the git tree; every claim verified
  against source/runtime.

Safety checkpoint: `refs/checkpoints/gameplay_v2_baseline` (`e62b603`).

| Priority / Stage | Content | Owner | Status |
|---|---|---|---|
| **Stage 0** | Baseline audit, dependency map, frozen `profile_bot` baseline (15/15 runs) | Orchestrator | **Verified** (`baseline/summary.json`, `SIMULATION_RESULTS.md` §S0) |
| **Priority A / Stage A** | Prep/combat/resolve loop, Model A pause removal, no passive mana, manual start, command-level action gate, direct-grade castle shop | Orchestrator | **Implemented & Verified** (merged into main) |
| **Priority A / Stage B** | Road network (`roads_v1`): central castle compound (r=7 experimental), 4 principal roads, branches, ≥7 camps, data structure placement, multi-route enemies, coverage tool, 300/300 validator, GPU gallery | C1 (`work/roads_v1`) | **Implemented & Verified** (merged into main; `reports/ROADS_V1_REPORT.md`) |
| **Priority A / Stage B2** | Castle compound radius comparison (`r = 4, 5, 6, 7`): buildable area lost, ordinary/long-range/supporter coverage, exposure/contact time + actual GPU captures | Orchestrator | **Decided & implemented** (user 2026-12-02: `compound_radius = 5`, `start_reveal_radius = 10.5`; §S2) |
| **Priority A / Stage C** | Global Wave Director (`data/camps_v2.json`, `wave_director.gd`), parallel streams, intentional same-road coordinated attacks, front exhaustion guard/metrics, discovered camp `attacks_left` inspection, save v14, front indicators | C1 (`work/director_v1`, 2 turns) + Orchestrator | **Implemented & Verified** on main (`reports/DIRECTOR_V1_REPORT.md`, 30k-seed sim §S3, targeted Godot 1,685/1,685, Python + parity 4,633/4,633, GPU verified) |
| **Priority B / Stage D1** | Automated player rebuild: audit old bots (`PLAYER_POLICY_AUDIT.md`), fair observation (`player_obs.gd`), real crafting/relic/merchant evaluator (`craft_advisor.gd`), 8 policies × 3 tiers (`policy_brain.gd`, `strategy_bot.gd`), held-out V1–V9 validation (`POLICY_VALIDATION_RESULTS.md`), equal-cost build bench (`BUILD_BENCHMARK_RESULTS.md`), initial Stage C matrix (`GAMEPLAY_SIMULATION_MATRIX.md`) | Orchestrator | **Implemented & Verified** (V1–V9 + A1–A4 **13/13**, CI `test_policy_validate` **20/20**, 11×7 build bench + 17-run matrix completed) |
| **Priority B / Stage D2** | Difficulty & economy recalibration using validated policies (`GAMEPLAY_SIMULATION_MATRIX.md`, `BUILD_BENCHMARK_RESULTS.md`), champion retry/rout exploit validation, camp/wave count tuning | Neon (agy) | **Implemented** (2026-12-02 02:45–06:25: `start_stones 24`, tower cost `7 × 1.26^n`, `bounded_exp` threat/HP curves, §S4); independent C1 review pending (`work/neon_review`) |
| **Priority C / Stage E** | Artifact v2 (6/8 capacity, Mint Licence castle conversion, Ancient Foundation cross-type body combine, Merchant Kingdom Royal Offer, Roadside Fortune, Elemental Covenant; Quiet Watch removed) & Structure v2 (Watchtower camp reveal, Tribe redesign, Curated Crafted-Rune Discoveries, Abandoned Forge tower-body dismantle; Shrine of Two Roads rejected) + Traveling Merchants | Specs: Orchestrator + Free Models; Impl: Neon | **Implemented** (N10/N15/N18/N25/L06, C02 isolation, watchtower/forge/curated runestone/tribe; `test_gameplay_v2_stage_e`); C1 review pending |
| **Priority D / Stage F** | Water rework multi-candidate study (Basin Share experimental vs alternatives), curated build benchmarks, graft balance & supporter contribution | Neon | **Implemented** (3-way race → Candidate E Hydrostatic Head, `WATER_BENCHMARK_RESULTS.md`; Godot + Python parity, `test_water_rework`); legacy `push/backflow/wave` slot ids kept pending user decision; C1 review pending |
| **Priority E / Stage G** | Full campaign simulations, stress & performance validation, save/load, progression integration, GPU verification, obsolete-system cleanup, **human playtest** | All | **Automated acceptance passed per Neon (179/179 files, 33,112 checks); Claude re-run after review pending; human playtest open** |

Gates: every stage merges only after real evidence (not just compilation or a few tests) + review + host GPU/import checks. Old flagless saves remain compatible until obsolete paths are explicitly retired.
