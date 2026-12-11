# Automated Player Policy Audit (`PLAYER_POLICY_AUDIT.md`, 2026-12-02)

Code-level audit of `tools/profile_bot.gd` (1,212 lines), `tools/persona_bot.gd` (485 lines), and `tools/econ_bot.gd`, investigating why the Stage 0 frozen baseline (`docs/gameplay_v2/baseline/summary.json`, 15 runs across `novice / average / expert`) produced **0/15 Map 1 clears** and nearly identical progression (`median wave 21 / 20 / 21`) despite `expert` earning `+35 %` more mana and `+41 %` more stones than `novice`.

**Core Conclusion (`[Verified]`):** The Stage 0 baseline **cannot** be used to conclude that RuneCraft is too difficult or to set V2 difficulty curves. The existing `expert` policy is structurally broken against the current game systems, ignores major mechanics (supporters, artifacts, Mana economy, multi-front topology, v2 bodies), wastes resources on an obsolete hardcoded 3-layer recipe, and simultaneously cheats with privileged future-wave and structure-EV data.

---

## 1. Capability Matrix (Verified from Source)

| Game System | `novice` (`profile_bot.gd`) | `average` (`profile_bot.gd`) | `expert` (`profile_bot.gd`) | Source Evidence |
|---|---|---|---|---|
| **Rune families used** | 6 (`fire, stone, electric, ice, water, poison`) | 8 (`electric, ice, water, poison, fire, hive, volcano, light`) | Hardcoded `electric/fire/ice/water` + 4 counters (`stone/poison/ice/electric`) | `profile_bot.gd:344-345, 526, 563-569` — **never uses `mana`, `wind`, `blood`, `meteor`, `golem`!** |
| **Graft intelligence** | None (0 grafts) | 18 % chance shallow `ice3`/`electric3` on ability 0 | Hardcoded `SYNERGY_4X3` on first 4 towers, then 6 static recipes from `intent_combos.json` | `profile_bot.gd:526, 582-586`; `persona_bot.gd:262-266` |
| **Tower body specialization (v2)** | Uses legacy `class_cycle` (`try_build`) | Uses legacy `class_cycle`, blind pack buy | Hardcoded 4 `sharpshooter` + `volley`/`focus`/`trapper` | `profile_bot.gd:271, 289, 563-566`; `persona_bot.gd:24` |
| **Supporter towers** | **0 % (none)** | **0 % (none)** | **0 % (none)** | Zero references to `supporter` or `support_coverage` anywhere in `profile_bot.gd` or `persona_bot.gd` |
| **Artifact selection** | **Blind `enabled[0]`** | **Blind `enabled[0]`** | **Blind `enabled[0]`** | `profile_bot.gd:811-815, 1053` — picks first non-disabled relic regardless of synergy or curses |
| **Mana-rune economy** | **0 % (none)** | **0 % (none)** | **0 % (none)** | `"mana"` absent from `elements` and `_expert_shop()` |
| **Multi-front awareness** | **0 % (`game.map.path` only)** | **0 % (`game.map.path` only)** | **0 % (`game.map.path` only)** | `profile_bot.gd:672, 776` — blind to 4 principal roads, gates, and next-wave front directions |
| **Combat adaptation** | None | None | Only checks total `leaks > 0` or `castle_hp < 15`; never reads per-tower DPS, overkill, shield soak, or healer survival | `profile_bot.gd:68-93` |
| **Exploration intelligence** | 25 % random once on wave 3 | Fixed 1 route + 2 side legs, capped at 4 orders / 60 mana | Same fixed pattern, blocked while saving for `_opening_reserve()` | `profile_bot.gd:883-936` |
| **Privileged info / cheating** | Reads `game.wave_plan(n)` | Reads `game.wave_plan(n)` | Reads **`game.wave_plan(n..n+4)`** (5 waves ahead!), `boss_wave(n)`, and hidden **`structures.expected_rewards()`** / `reward_pool()` | `profile_bot.gd:59-66, 552-569, 952-956, 1064-1067` |

---

## 2. Eight Concrete Root Causes of `expert ≈ novice` Failure

1. **Obsolete Hardcoded 3-Layer Opening (`SYNERGY_4X3`, `profile_bot.gd:526`):**
   - `expert` forces its first **four** towers to be `sharpshooter` carrying the exact same recipe:
     `electric2{chain:[fire3:fire_trail{fire_trail:[ice3:freeze{freeze:[water3:push]}]}]}`.
   - Under Mechanics v2/v3, depth-3 suffers `0.72^3 = 0.373` power falloff AND `water3:push` grafted on `freeze` runs off-carrier (`×0.5` power, 2 s ICD).
   - Building 4 identical `electric + fire + ice + water` trees inflates `economy.rune_buys` on the same 4 families simultaneously (`1.08^k` multiplicative price spike), destroying mana efficiency.
2. **Bank Starvation via `_opening_reserve()` (`profile_bot.gd:576-580`):**
   - `expert` withholds merchant buys, scouting, and expansion while saving `1,200–1,800+` mana for each complete 3-layer tree. Combined with an **unreachable dead-code branch** at `profile_bot.gd:245, 254` (`if opening_count >= 3:` enclosing `if opening_count == 2:`), its early tempo stalls during Waves 4–12.
3. **Complete Blindness to Supporter Towers & v2 Bodies:**
   - The game has a full v2 tower-body & supporter architecture (`scripts/support/`), yet `profile_bot.gd` never builds a single supporter tower, never leverages supporter buffs/auras, and still relies on legacy `game.chosen_class` + `try_build()` plus obsolete v1 passive-pack checks (`t.passives.is_empty()` at line 474, even though `persona_bot.gd:174` confirms passives were removed in VN3-2b!).
4. **Zero Artifact Intelligence (`profile_bot.gd:811-815, 1053`):**
   - Whenever a boss or structure opens an artifact choice, all three profiles blindly select `enabled[0]` — never scoring synergies with their towers, rune families, economy, or belt curses.
5. **Zero Economic Specialization:**
   - None of the three profiles ever buy a Mana rune (`mana`), craft a Mana siphon/mark donor, or exploit merchant price arbitrage/conversion.
6. **Zero Per-Tower / Per-Enemy Telemetry Feedback:**
   - Despite `scripts/run_log.gd` and `dmg_log` providing exact per-tower real damage, overkill, shield absorption, and kill counts, `expert` never inspects which tower is carrying or failing, and never responds to observed enemy kinds (instead cheating via `game.wave_plan(n..n+4)`).
7. **Broken Under V2 Multi-Front Roads & Model A Loop:**
   - `_coverage()` and `_role_spot()` iterate only `game.map.path` (single legacy path), ignoring `map.road_net`, gates, and upcoming wave fronts.
   - `_run()` still calls `_shop()` inside the combat tick loop (`profile_bot.gd:1156`), which is a permanent no-op under Model A's command-level combat lock (`game.can_act`).
   - `_make()` still buys G1 runes recursively and combines them instead of evaluating V2 castle direct-grade purchases (`D21`) and inventory slot savings.
8. **Cheating Contaminates Balance Conclusions:**
   - `_counter_pick()` peeks 5 future waves ahead (`game.wave_plan(n..n+4)`), and `_structure_evaluation()` reads `game.structures.expected_rewards()` (exact gamble EVs hidden from human players). A bot that cheats on information yet still loses on Wave 21 proves the policy itself is fundamentally misaligned with actual game mechanics.

---

## 3. Audit Recommendations (Feeds `PLAYER_POLICY_SPEC.md`)

1. **Retire `profile_bot.gd` from Gameplay V2 balance decisions** (keep it untouched only for frozen legacy regression tests / baseline reproducibility).
2. **Build a new fair, modular strategy-oriented automated player framework** (`tools/strategy_bot.gd`) that:
   - Operates strictly through a **Player Observation Facade** (zero access to hidden camps, future schedules, unrevealed wave compositions, hidden merchant stocks, or hidden gamble EVs).
   - Implements **8 genuinely distinct strategic policies** with competence tiers (`novice / competent / advanced`) plus a clearly separated `omniscient_upper_bound` diagnostic mode.
   - Uses **real crafting intelligence** (trigger compatibility, carrier matching, depth/width falloff awareness, element inheritance, body & supporter synergy, and the validated curated pool — never hardcoding Electric+Poison).
   - Passes **9 isolated held-out policy validation scenarios** (`POLICY_VALIDATION_RESULTS.md`) *before* being used to calibrate V2 difficulty or economy curves.
