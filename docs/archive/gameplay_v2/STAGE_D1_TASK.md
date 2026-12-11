> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/STAGE_D1_TASK.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# STAGE-D1 — Strategy-Oriented Automated Player Framework & Policy Validation

Status: `[Implemented & Validated — Stage D1 core foundation on main (2026-12-02)]`
Binding specs:
- `docs/gameplay_v2/PLAYER_POLICY_AUDIT.md` (why legacy `profile_bot.gd` is retired from V2 balance)
- `docs/gameplay_v2/PLAYER_POLICY_SPEC.md` (fair `PlayerObservation` facade, 8 strategy policies, 3 competence tiers + separate `omniscient_upper_bound`, `craft_advisor.gd`, 9 held-out validation scenarios V1–V9)
- `docs/gameplay_v2/CURATED_BUILD_POOL.md` & `data/curated_builds_v1.json` (19 compiler-verified diverse starter builds)
- `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md` (Model A prep-only actions, `roads_v1` + `wave_director.gd`, discovered camp `attacks_left`)

## Goal

Build the reusable, non-cheating Godot-native automated player & benchmark infrastructure so V2 difficulty curves, economy, artifacts, structures, enemy profiles, and Water rework candidates are evaluated with trustworthy player policies rather than the broken legacy `profile_bot.gd`.

## Deliverables (inside `work/policy_v2/repo/`)

1. **Fair Player Observation Facade (`tools/player_obs.gd`)**
   - Builds a strictly read-only `PlayerObservation` dictionary from live `game` state exposing ONLY human-visible data (wallet, castle HP, `next_wave_fronts` gate directions only, discovered terrain/POIs/merchants, discovered camps with `{archetype, attacks_left, status, seen_kinds}`, own towers/inventory/armory/artifacts/curses/unlocks, and post-wave telemetry from `run_log`/`dmg_log`).
   - Hard-tested invariant: ordinary policies NEVER read `game.wave_plan()`, future director schedules, undiscovered camps/POIs, `expected_rewards()`, or unpaid pack options.
   - Separate explicitly labeled `omniscient_upper_bound` flag (excluded from ordinary player summaries).

2. **Real Crafting Intelligence (`tools/craft_advisor.gd`)**
   - Scores candidate `(host, ability_slot, donor, pick)` grafts and direct-grade castle purchases (`D21`) using `scripts/rune_lib.gd` + `data/rune_mechanics_v1.json` (native-carrier match vs off-carrier penalty, `0.72^depth` & `0.75^width_rank` falloff, `rune_buys` inflation, element inheritance, body & supporter synergy, and unlock-filtered `data/curated_builds_v1.json` templates).
   - Never hardcodes Electric+Poison across policies.

3. **Strategy-Oriented Multi-Competence Bot Runner (`tools/strategy_bot.gd`)**
   - Implements all **8 distinct policies** from `PLAYER_POLICY_SPEC.md §2`:
     `concentrated_builder`, `multi_front_defender`, `mechanic_crafter`, `economy_specialist`, `explorer`, `artifact_adapter`, `support_architect`, `adaptive_generalist`.
   - Competence tiers: `novice`, `competent`, `advanced` (plus separate `omniscient_upper_bound`).
   - Operates strictly in `prep` through `game.can_act()` (Model A compliant); supports `roads_v1` multi-front maps, supporter towers (`scripts/support/`), v2 bodies, direct-grade castle shop, Mana economy, artifact scoring, and human-readable JSONL decision traces.

4. **Held-Out Policy Validation Suite (`tools/policy_validate.gd` + `tests/test_policy_validate.gd`)**
   - Implements all **9 isolated scenarios (V1–V9)** from `PLAYER_POLICY_SPEC.md §4` (two-front split, discovered `attacks_left == 1` boss prep, artifact synergy choice, poor merchant opportunity cost, native vs off-carrier graft, preserve profitable Mana tower, leak adaptation vs raiders/healers, supporter placement covering 2–3 attackers, meaningful exploration / Watchtower).
   - Generates `docs/gameplay_v2/POLICY_VALIDATION_RESULTS.md` + machine-readable JSON in `tests/artifacts/policy_validation/`.
   - Hard acceptance gate: `advanced` passes ≥ 8/9 (target 9/9) held-out scenarios AND consistently outperforms `novice` on held-out campaign seeds without cheating.

5. **Equal-Cost Build Benchmark Harness (`tools/build_bench.gd`)**
   - Isolated equal-cost comparison of builds (including `data/curated_builds_v1.json` entries and supporter networks) across all 6 enemy camp profiles (`swarm`, `raiders`, `armored`, `distributed`, `shielded`, `healers`) + single boss, measuring effective damage, overkill, shield damage, CC uptime, mana income, and investment efficiency (`BUILD_BENCHMARK_RESULTS.md`).

## Acceptance

- All Godot commands run headless under `flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock`.
- `tests/test_policy_validate.gd` green (V1–V9 + fair-observation anti-cheat assertions).
- Full `bash tests/run.sh` + `bash tests/python/run.sh` + `tools/sandbox.sh` green; legacy `profile_bot.gd` untouched for historical reproducibility.
- Deliver `REPORT.md` (Turkish), `policy_v2.diff`, `POLICY_VALIDATION_RESULTS.md`, and `BUILD_BENCHMARK_RESULTS.md`.
