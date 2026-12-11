# RuneCraft — Run flow (Run v3) audit

Scope: run start → maps/waves/double wave → countdown → seals → boss → map/run end →
campaign state → saves (seed + modifiers) → opt-in generator flags. Read-only audit of
`game/` (code, `data/run_v3.json`, `docs/DECISIONS.md` §Koşu v3 and the 9 Dec playtest
decisions, `docs/design/RUN_V3_MASTER_PLAN.md`, `docs/design/run_v3/BALANCE.md` /
`PLAYTEST_2026-12-09.md`). Every claim below cites a file:line actually opened; items I
could not verify end-to-end are marked **UNVERIFIED**.

## Summary table

| id | type | severity | title | file:line |
|---|---|---|---|---|
| RUN-01 | BUG | P0 | Won run (map 6) is never settled: faith tree stays locked, Continue stays playable, Replay drops the run's kills | game/scripts/game.gd:1315 |
| RUN-02 | BUG | P1 | Loading a pre-wave save replays the wave for fresh Faith/bestiary (account is never rolled back, no once-claim) | game/scripts/enemy_camps.gd:363 |
| RUN-03 | SPEC | P1 | `data/run_v3.json` wave-clear / kill-mana / stones-per-kill numbers are not wired into live payouts | game/scripts/game.gd:1662 |
| RUN-04 | SPEC | P2 | Tower price model and sell refund come from the roads economy, not the v3 tower table (sell = 50%, spec = 60%) | game/scripts/economy.gd:28 |
| RUN-05 | SPEC | P1 | Seal reward is applied to Faith only, but the seal card promises "+% mana, stones and Faith" | game/scripts/structures.gd:291 |
| RUN-06 | BUG | P1 | Seal panel "Enemy Tier" adds the *previous* map's seal tier; applying a seal replaces it | game/scripts/structures.gd:281 |
| RUN-07 | SPEC | P2 | Tier armor (`armor_add`) is defined and never applied to any enemy | game/scripts/run_v3.gd:53 |
| RUN-08 | BUG | P2 | Map-end salvage bonus is scaled by a tier that ignores seal tier and start tier | game/scripts/game.gd:1608 |
| RUN-09 | SPEC | P2 | Champion HP/escorts come from `camps_v2.json`, not `run_v3.json` champions (warlord has no escort) | game/scripts/game.gd:2074 |
| RUN-10 | BUG | P2 | In a double wave, W1 troops spawn with W2's wave number (HP, per-type scaling, elite quota, ledger) | game/scripts/game.gd:1688 |
| RUN-11 | BUG | P1 | Strip saves regenerate from the *current* template list/data — adding `proc` changed every existing v3 map; no generator version is frozen in the save | game/scripts/world/strip_gen.gd:395 |
| RUN-12 | BUG | P2 | Crystal-Heart / Heights patches made mid-map (runtime) are not in the saved map modifier and vanish on reload | game/scripts/v3_artifacts.gd:332 |
| RUN-13 | BUG | P2 | Faith/bestiary are persisted only incidentally (next unrelated `account.save()`); a crash/quit can lose a map's Faith | game/scripts/run_v3.gd:269 |
| RUN-14 | SPEC | P2 | "New record wave +20% Faith" (`faith.record_bonus`) has no reader | game/data/run_v3.json:306 |
| RUN-15 | SPEC | P2 | "Soft" opening applies until the account's first map *win*, not only on the first run | game/scripts/enemy_camps.gd:258 |
| RUN-16 | EXPL | P2 | Run-end screen shows no record, and its "Level" is the Faith level (a different level system from XP level) | game/ui/run_end.gd:342 |
| RUN-17 | EXPL | P2 | Seal texts state absolute effects that combos break (`castle15`, `double_champion` under `two_entries`) | game/scripts/locale/en.json:3730 |
| RUN-18 | EXPL | P2 | Tier keyword/start-tier text omits count/money/armor and claims mana growth the kill/wave-clear paths don't have | game/ui/keyword_text.gd:56 |
| RUN-19 | TANGLE | P2 | The legacy countdown is dead in v3 (manual start) but still assigned three different ways and serialized | game/scripts/game.gd:1403 |
| RUN-20 | TANGLE | P2 | v3 director-camp save validation is unreachable (caller gates on `roads_v1`, v3 saves don't carry it) | game/scripts/save_codec.gd:134 |
| RUN-21 | TANGLE | P2 | Events read tier from a `seal_tier_add` key nothing ever writes (live key is `seal_add`) | game/scripts/events.gd:1034 |
| RUN-22 | TANGLE | P2 | Duplicated constants/formulas: double-wave bonus, gate cost, castle-max (three formulas, order-dependent) | game/scripts/game.gd:1498 |
| RUN-23 | TEST | P2 | Economy/seal tests assert unused helpers or the actual (spec) formulas, masking RUN-03/05/06; no won-run or regen-fidelity integration test | game/tests/test_run_v3_flow.gd:18 |

Severity key (task rubric): **P0** = crash / softlock / save loss; **P1** = wrong gameplay;
**P2** = minor.

---

## 1. HOW IT WORKS NOW

**Activation.** Real-play new runs are v3 by default: `new_runs_v3 := not OS.get_cmdline_args().has("--script")`
(`game/scripts/game.gd:225`). In `_ready`, a fresh large-world run gets
`modifiers["run_v3"] = true`, three seeded biomes (`RunV3.pick_run_biomes`, seed-keyed,
`game/scripts/run_v3.gd:403`), and a `v3_map` modifier (`game/scripts/game.gd:346`);
the same `v3_map` is recomputed after the account exists (`game/scripts/game.gd:377`).
`WorldGen.generate` branches on `run_v3` before any layout flag and returns a strip map
plus a `road_net` adapter (`game/scripts/world/world_gen.gd:14`,
`game/scripts/world/strip_net.gd:14`). The strip is fully revealed at start and has no
scout wisp (`game/scripts/world/world_runtime.gd:68`); `pois` is empty
(`game/scripts/world/strip_gen.gd:388`).

**Run start.** Start wallet/castle are overwritten from `run_v3.json` by
`V3Artifacts.on_run_start` (150 mana / 20 stones / castle 20)
(`game/scripts/game.gd:426`, `game/scripts/v3_artifacts.gd:234`). Deferred panels then
open: start tier (if `max_tier > 0`) → start relic (3 offers + reroll)
(`game/scripts/game.gd:449`, `game/scripts/structures.gd:213`,
`game/scripts/structures.gd:891`). Castle letters are scheduled and the bazaar is
stocked for map 1 (`game/scripts/game.gd:442`, `game/scripts/game.gd:412`).

**Tier / seals.** `tier = biome_base[biome] + boss_add + seal_add + start_tier`
(`game/scripts/run_v3.gd:39`, data `game/data/run_v3.json:59`). `roll_seals` is seeded by
(run seed, next map): first seal always plain, second draws tier-add by weights and
0–3 mods (`game/scripts/run_v3.gd:286`). The pick is stored as an index
(`game/scripts/structures.gd:914`) and applied at transition by replacing `seal_add` /
`seal_mods` / `seal_mult` (`game/scripts/game.gd:1559`).

**Waves.** The schedule is fixed data: normal `A, B, A+B, A*, B*`, boss
`A, K, A+K, A*, K, K*` (`game/data/run_v3.json:76`), turned into camp ids by
`RunV3.plan_ids` (`game/scripts/run_v3.gd:159`) and consumed by the camps director
(`game/scripts/enemy_camps.gd:99`). Armies are budget × `count_mult(tier)`, split by
threat class, gated by the account bestiary, with one intro specimen on W2 and seeded
opening templates on W1–W2 (`game/scripts/enemy_camps.gd:224`). HP is
`hp_base × RunV3.hp_mult(tier, wave) × seal hp_mult` with the classic per-type map
exponent disabled for v3 (`game/scripts/game.gd:1943`, `game/scripts/game.gd:1937`).

**Countdown.** Production spec sets `manual_start: true`
(`game/data/rune_mechanics_v1.json:5370`), so in build phase `_waves` returns immediately
and only the Start button (`start_wave`) begins a wave (`game/scripts/game.gd:896`,
`game/scripts/game.gd:1134`). Early-call bonus is therefore always 0
(`game/scripts/game.gd:3164`) and the HUD hides the remaining-seconds label
(`game/ui/hud.gd:847`).

**Double wave.** `can_double_wave()` requires v3, build phase, non-boss map, both next
waves non-final and camp-disjoint (`game/scripts/game.gd:1508`). `start_wave` then
advances `wave` by 2 and launches both waves' streams together
(`game/scripts/game.gd:1688`, `game/scripts/enemy_camps.gd:187`). Resolution pays both
waves' clear rewards ×1.25 (`game/scripts/game.gd:1269`), kills pay ×1.25 mana/stones
(`game/scripts/game.gd:2175`), kills pay ×1.25 Faith (`game/scripts/enemy_camps.gd:366`).

**Boss / leak.** A leaked champion deals `ceil(leak_base × hp_left_frac)` (min 1) instead
of the roads castle damage (`game/scripts/game.gd:1104`, `game/scripts/run_v3.gd:99`).
Killing every expected champion destroys the camp: tier-scaled mana/stones + a 3-of
relic offer (`game/scripts/enemy_camps.gd:388`, `game/scripts/enemy_camps.gd:403`);
leaking any rout​es it with no reward (`game/scripts/world/wave_director.gd:31`).

**Map transition.** After the last camp resolves, if no seal was chosen for the next map
the (uncancellable) seal panel opens (`game/scripts/game.gd:1322`,
`game/scripts/structures.gd:261`). `_next_map` then: expires letters, unlocks
`max_tier+1` after map 2 (`game/scripts/game.gd:1339`), salvages 60% of tower/runes/body
value plus the map bonus (`game/scripts/game.gd:1343`, `game/scripts/game.gd:1589`),
applies the seal, freezes a new `v3_map` modifier carrying `seal_mods`
(`game/scripts/game.gd:1349`, `game/scripts/game.gd:1414`), generates the next strip on a
worker thread, rebuilds (`game/scripts/game.gd:1367`, `game/scripts/game.gd:1619`), and
`_clear_run` wipes towers/inventory/armory/craft/economy while artifacts, bazaar lines
and curses persist (`game/scripts/game.gd:3080`, `game/scripts/game.gd:1647`).

**Run end.** Map 6 completion sets `wave_state = "run_won"` and shows the end screen
(`game/scripts/game.gd:1315`); castle fall sets `"lost"`, writes the run record and
settles kills (`game/scripts/game.gd:1119`). The v3 end screen shows Faith gained this
run, Faith level and open mechanic rights, then Menu / New / Replay
(`game/ui/run_end.gd:111`, `game/ui/run_end.gd:342`, `game/ui/run_end.gd:289`).

**Saves.** A save stores the wallet, towers, `campaign.run` (seed, map_index, modifiers,
carry, plus the free-form `v3` sub-dict), camps state incl. reserved `wave_armies`, and
world exploration (`game/scripts/save_system.gd:36`, `game/scripts/save_system.gd:62`).
The map is **not** stored: on load it is regenerated from `seed + modifiers`
(`game/scripts/save_system.gd:153`, `game/scripts/world/world_gen.gd:13`). Manual saves
are build-phase only (`game/scripts/save_system.gd:263`); autosaves are written after
every cleared directed wave (`game/scripts/game.gd:1299`) and published only after
passing the loader's own `check()` (`game/scripts/save_system.gd:286`). Campaign
validation covers seed/map_index ranges, modifier types and carry
(`game/scripts/world/campaign.gd:59`) — but not the contents of `run.v3` or `v3_map`
beyond "is a Dictionary" (`game/scripts/world/campaign.gd:73`).

**Verified-consistent spots** (spec = code): six maps, 2 camps everywhere, boss 2-camp
schedule after the 9 Dec B2 change (`game/data/run_v3.json:94`), tier bases [1,3,6]+boss
(`game/data/run_v3.json:59`), budgets (`game/data/run_v3.json:116`), no-exploration strip
(`game/scripts/world/world_runtime.gd:68`), salvage share 0.6
(`game/data/run_v3.json:289`, `game/scripts/run_v3.gd:109`), champion money from
`run_v3.champions` × tier money_mult (`game/scripts/enemy_camps.gd:403`), first seal
always plain (`game/scripts/run_v3.gd:290`), `max_tier` unlock on beating map 2
(`game/scripts/game.gd:1339`), and the 10 Dec single-HP-scale fix
(`game/scripts/game.gd:1937`, DECISIONS:3108).

---

## 2. SPEC vs IMPLEMENTATION

### RUN-03 (P1) — v3 economy numbers exist but the live payouts ignore them

Decision (BALANCE §5.2, `game/docs/design/run_v3/BALANCE.md:132`): *"Öldürme 6 mana +
tür taşı … Mana × (1 + 0,15 × (k − 1))"* and *"Dalga temizleme 60 + 12 × dalga"*; the
9 Dec B1 revision (`game/docs/design/run_v3/PLAYTEST_2026-12-09.md:194`) cuts these to
`wave_clear.base 45`, `per_wave 10`, `kill_mana 5`. `data/run_v3.json:3` promises the
user tunes **only** that file. Reality:

- `RunV3.wave_clear_mana()` / `RunV3.kill_mana()` (`game/scripts/run_v3.gd:85`) have **no
  caller in `scripts/`** (grep: only the definitions and the helper test). Live
  `wave_clear_reward()` always uses the classic spec table
  (`game/scripts/game.gd:1662`): base 50 + 5·n + folded regen 2.0×50 s = **155 mana for
  W1 at tier 1**, vs the intended (45+10)·1.0 = 55.
- Kill mana is the enemy type's `mana_reward`, defaulting to spec `mana_per_kill = 6`
  flat for every kind/tier (`game/scripts/enemy.gd:404`,
  `game/data/rune_mechanics_v1.json:597`) vs intended `5 × money_mult(k)`
  (`game/data/run_v3.json:283`): tier 1 overpays 6 vs 5; at tier 6 it pays 6 vs 8.75.
- `economy.stones_per_kill_scale = 0.5` (`game/data/run_v3.json:284`) has no reader;
  kill stones are the full per-kind integers (`game/scripts/game.gd:2179`).
  The balance calculator already models both variants and labels this exact divergence
  (`game/tools/balance_calc/model.py:915`).

### RUN-04 (P2) — tower price / sell refund use the roads model

Spec: tower = 6 stones, ×1.18 per purchase in-map, counter resets per map; sell 60%
(`game/docs/design/run_v3/BALANCE.md:150`). `RunV3.tower_price()`
(`game/scripts/run_v3.gd:103`) is likewise caller-less. Live pricing goes through
`Economy._shop()`, which for any `roads_v1` map (strip maps included) merges
`camps_v2.economy`: base 7 × body-mult 0.85, split attacker/supporter counters, cap ×12
(`game/scripts/economy.gd:28`, `game/scripts/economy.gd:158`,
`game/data/camps_v2.json:300`). First price coincides (round(7×0.85) = 6) but counters,
cap and supporter pricing differ from the v3 table. Sell refund uses
`tower_sell_refund` = 0.5 from the classic spec (`game/scripts/economy.gd:170`,
`game/data/rune_mechanics_v1.json:634`), not `economy.sell_refund = 0.6`
(`game/data/run_v3.json:290`). (Map-end salvage *does* use 0.6:
`game/scripts/run_v3.gd:109`.)

### RUN-05 (P1) — seal reward reaches Faith only

Spec (BALANCE §8, `game/docs/design/run_v3/BALANCE.md:242`): seal reward grows
*"İnanç, mana, taş, eser nadirlik şansı"* (Faith, mana, stones, relic rarity chance);
the panel text (PLAYTEST D8, `game/docs/design/run_v3/PLAYTEST_2026-12-09.md:135`) reads
*"Ödül: +%55 mana, taş ve İnanç"*. `seal_mult` is written at seal application
(`game/scripts/game.gd:1563`) but read **only** in the Faith grant
(`game/scripts/enemy_camps.gd:366`). Kill mana/stones, wave-clear mana and champion
money never multiply by it (champion money uses tier `money_mult` only,
`game/scripts/enemy_camps.gd:405`). The displayed % (`game/scripts/structures.gd:291`,
from `RunV3.seal_reward`, `game/scripts/run_v3.gd:316`) therefore overpromises mana and
stones for every mod-bearing seal.

### RUN-06 (P1) — seal panel tier number adds the previous seal's tier

The panel computes `total_tier = RunV3.tier(next_idx, cur_add + t_add, start_tier)` where
`cur_add` is the *current* map's `seal_add` (`game/scripts/structures.gd:281`).
Application **replaces**: `v["seal_add"] = int(seal.get("tier_add", 0))`
(`game/scripts/game.gd:1561`). Example: map 2 taken with tier+2 → on the map-3 panel the
"Plain Seal" card (t_add 0) displays Tier 5 (base 3 + 2) while actually applying Tier 3 —
a ×1.55² ≈ ×2.4 HP understatement of the difference the player is judging. DECISIONS
defines the seal as the next map's own step (`game/scripts/run_v3.gd:38`), so the display
is the wrong side.

### RUN-07 (P2) — tier armor is never applied

`tier.armor_add = 0.02`, cap 0.5 (`game/data/run_v3.json:66`); BALANCE §3.3 lists armor
+0,02/tier (`game/docs/design/run_v3/BALANCE.md:90`). `RunV3.armor_add()`
(`game/scripts/run_v3.gd:53`) has no caller in `scripts/` (also noted in
`game/docs/research/BALANCE_CALC_V1.md:78`). Enemy armor comes only from per-type
scaling (`game/scripts/enemy.gd:357`). At tier 7 the spec's +0.12 armor simply absent.

### RUN-14 (P2) — record-wave Faith bonus has no reader

BALANCE §7: *"Yeni rekor dalga + % 20"* (`game/docs/design/run_v3/BALANCE.md:209`);
`faith.record_bonus = 0.2` (`game/data/run_v3.json:306`). No code in `scripts/` reads
`record_bonus` (grep found only the data key). There is also no max-map/wave record
stored anywhere in the run flow I opened — `v3_state` tracks `faith_run` but no record
(`game/scripts/enemy_camps.gd:370`).

### RUN-15 (P2) — soft opening lasts until the first map *win*

Spec: *"Yeni hesabın ilk koşusu hep karışık-yumuşak"* — the **first run** opens soft
(`game/docs/design/run_v3/BALANCE.md:111`; K7 in `game/docs/design/RUN_V3_MASTER_PLAN.md:36`
says the same). The caller passes `first_run = (maps_won == 0)`
(`game/scripts/enemy_camps.gd:258`), and `maps_won` only increments on salvage
(`game/scripts/game.gd:1613`). An account that loses map 1 five times gets the soft
template five runs running. (The helper's own comment documents this behaviour,
`game/scripts/run_v3.gd:234` — code and spec disagree.)

### RUN-09 (P2) — champion numbers come from the roads table

BALANCE §3.2 (`game/docs/design/run_v3/BALANCE.md:72`): champion HP = wave HP ×
6/9/10/16 with escorts —/—/2 brutes/2 elites. Live: HP multiplier is boss-type 12 ×
`camps_v2` factor 0.6/0.8/1.0/1.25 = **7.2 / 9.6 / 12 / 15**
(`game/scripts/game.gd:2074`, `game/scripts/enemy.gd:22`,
`game/data/camps_v2.json:260`). Escorts are `champion.get("escorts", [])` from the same
table (`game/scripts/camp_threat.gd:136`): escorted matches (2 brutes), but the warlord
entry has **no `escorts` key** (`game/data/camps_v2.json:289`), so the boss-map final
wave sends no escort at all vs the spec's +2 elites (`game/data/run_v3.json:265` lists
"elite" escorts that nothing consumes as kinds). Leak bases and money *do* come from
`run_v3.champions` (`game/scripts/enemy_camps.gd:404`, `game/scripts/game.gd:1104`) —
the table is half-authoritative.

### RUN-08 (P2) — salvage bonus ignores seal/start tier

`_v3_salvage` computes `k = RunV3.tier(map_index)` with default `seal_add=start_tier=0`
(`game/scripts/game.gd:1608`) and scales the 80/8 map bonus by `money_mult(k)`.
Champion money on the same map uses the full `game.v3_tier()`
(`game/scripts/enemy_camps.gd:405`). With seal+2 and start tier 3, the bonus is scaled
for tier `base` instead of `base+5` (money_mult 1.0 vs 1.75 at base tier 1).

---

## 3. BUGS / BROKEN / FRAGILE

### RUN-01 — P0: winning the run never settles it

- **Decision violated:** PLAYTEST D13 — *"Koşu bitince (kazanç/kayıp/terk) kilit kalkar"*
  (lock lifts when the run ends: win/loss/abandon)
  (`game/docs/design/run_v3/PLAYTEST_2026-12-09.md:156`); lock definition at
  `game/scripts/meta/faith_tree.gd:94`.
- **Scenario A (progression softlock):** win map 6 → run-end → Main menu → Faith Tree.
  `complete_map` shows the screen but never calls `settle_run`
  (`game/scripts/game.gd:1315`); the only settle call site in `game.gd` is the castle
  fall (`game/scripts/game.gd:1126`), and `"won"` is not in
  `settlement.final_reasons` (`game/data/meta/progression_v1.json:92`), so even a
  hypothetical call wouldn't clear `active_run` (`game/scripts/meta/progression.gd:118`).
  The tree stays read-only (`game/scripts/meta/faith_tree.gd:79`). The legacy view that
  had an "End Run" escape (`game/ui/meta_trees_view.gd:448`) is not shown in v3 — the
  menu instantiates `faith_tree_view` instead (`game/ui/meta_menu.gd:198`), which has no
  end-run control (grep found none). The player must start (and lose) another run to
  regain tree access.
- **Scenario B (Continue loop):** the final autosave is written before `complete_map`
  runs (`game/scripts/game.gd:1299`). After winning, `_run_playable` still returns true
  (it checks `wave_state == "lost"` — a field saves don't store — and progression
  `final`, which a won run never gets) (`game/ui/meta_menu.gd:545`), despite its own
  comment that a finished campaign *"can no longer be continued"*
  (`game/ui/meta_menu.gd:543`). Continue reloads the final-wave save, camps restore with
  an empty schedule, `complete_map` is deferred (`game/scripts/save_system.gd:635`) and
  the victory screen reappears.
- **Scenario C (Replay loses kills):** run-end "Replay" goes straight to a new scene
  (`game/scripts/game.gd:3061`) without settling (contrast the tutorial branch, which
  deliberately routes through `meta_menu._start(false)`,
  `game/scripts/game.gd:3052`). The new run's `begin_run` overwrites `active_run`
  (`game/scripts/meta/progression.gd:129`). Once the replay run autosaves, `_saved_run`
  picks the newest blob (`game/ui/meta_menu.gd:503`) and the won run's kill XP is never
  credited. (Menu → New Run *does* settle the replaced blob,
  `game/ui/meta_menu.gd:567` — which is why only the Replay/direct paths lose it.)
- A source-count test currently enshrines the single lost-only call site
  (`game/tests/test_trees_v3.gd:254`).

### RUN-02 — P1: pre-wave save reload farms Faith

- **Scenario:** manual-save before a wave (pause menu Save,
  `game/ui/hud_pages.gd:111`) → clear the wave (Faith paid per kill into the **account**,
  `game/scripts/enemy_camps.gd:366`; `earn_faith` has no once-guard and no save,
  `game/scripts/run_v3.gd:269`) → pause Load (`game/ui/hud_pages.gd:114`) reloads the
  pre-wave **run** save in place (`game/scripts/game.gd:3022`). The shared account object
  is cached in-process (`game/scripts/meta/account.gd:43`) and is never rolled back, so
  clearing the same wave again pays the same Faith (and bestiary kills,
  `game/scripts/enemy_camps.gd:365`) again, indefinitely. Run wallet correctly rolls
  back; account Faith/mechanic rights (derived from total Faith,
  `game/scripts/run_v3.gd:276`) do not. Contrast kill-XP, which is explicitly
  double-count-proof per run id (`game/scripts/meta/progression.gd:110`) — Faith has no
  equivalent ledger. The run summary even re-derives `faith_run` from the rolled-back
  save (`game/scripts/enemy_camps.gd:370`), so the end screen can disagree with the
  account total.

### RUN-11 — P1: strip saves are not frozen to the generator that made them

- **Scenario:** a v3 save from before the `proc` template existed now regenerates a
  different map. `v3_map_modifier` does not store the resolved template
  (`game/scripts/game.gd:1414`), and `_resolve_template` picks
  `posmod(seed + 2·(map−1), templates.size())` from the **current** data list
  (`game/scripts/world/strip_gen.gd:395`, `game/data/map_v3.json:20` — `proc` was
  appended, changing the modulus 4→5; TODO confirms the addition,
  `game/TODO.md:16`). Same exposure for every numeric in `map_v3.json` and every
  `StripGen` code change: `schema` is a name, not a consulted version
  (`game/data/map_v3.json:2`). On load, tower cells that are no longer buildable are
  silently relocated to the nearest buildable cell (`game/scripts/save_system.gd:392`)
  instead of the save being rejected — the map, castle and camp anchors change under a
  live strategy. This breaks the project's own contract that generator changes are
  opt-in flags frozen in the save (`game/CLAUDE.md:53`): large-world layouts obey it
  (`game/scripts/world/world_gen.gd:47`), the strip generator has no equivalent flag.

### RUN-06 — P1: seal panel tier (see §2)

Scenario in §2/RUN-06: previous seal tier+2 ⇒ plain card displays 2 tiers too high; the
player chooses difficulty on a wrong number (HP factor off by ×2.4).

### RUN-10 — P2: double-wave W1 spawns as W2

`start_wave` sets `wave += 2` before any spawn (`game/scripts/game.gd:1688`), and
`_spawn` computes HP from the global `wave` (`game/scripts/game.gd:2065`) and passes it
to `setup` (`game/scripts/game.gd:2080`). Both camps' troops therefore get W2's
`hp_curve` (×1.14 growth step, no ×1.09 first-wave factor — net ≈ +4.6% before per-type
scaling) and W2's within-camp scaling step in `scaled_stats`
(`game/scripts/enemy.gd:347`). Elite quota is keyed by the same global wave
(`game/scripts/game.gd:1484`), so two waves share one wave's elite quota instead of one
each; the damage ledger also only opens W2 (`game/scripts/game.gd:1691`). The per-camp
armies themselves are generated with correct wave numbers (`game/scripts/enemy_camps.gd:198`)
— only spawn-time state is wrong. Test coverage checks the flag and clear reward, not
spawned HP (`game/tests/test_run_v3_live.gd:76`).

### RUN-12 — P2: mid-map Crystal/Heights bonuses vanish on reload

`patch_map_modifier` (generator-side) only runs when a `v3_map` is minted
(`game/scripts/v3_artifacts.gd:225`, `game/scripts/game.gd:1414`). The start artifact is
chosen *after* map 1 is built (`game/scripts/game.gd:449` deferred, world built at
`game/scripts/game.gd:386`), so its bonus is applied at runtime by
`ensure_extra_crystal` / `ensure_extra_high_cells` (`game/scripts/v3_artifacts.gd:332`,
`game/scripts/v3_artifacts.gd:363`), which mark `map_state` flags. Those flags are saved
(`game/scripts/artifacts.gd:682`) but the modifier is not updated; on load the map
regenerates without the bonus and `artifacts.restore` does not re-run `on_map_start`
(`game/scripts/artifacts.gd:674`; the only callers are fresh-run and `_next_map` paths,
`game/scripts/artifacts.gd:485`). Net: Crystal Heart bought from a champion mid-map
works until the next reload, then the extra crystal is gone for that map (next map is
fine — the modifier patch catches up).

### RUN-13 — P2: Faith/bestiary persistence is incidental

`earn_faith` / `note_seen` / `note_kill` mutate `account.data` with no write
(`game/scripts/run_v3.gd:269`, `game/scripts/run_v3.gd:223`). The account file is only
updated when some other system happens to call `save()` — camp-boss resolution
(`game/scripts/meta/meta_rewards.gd:76`), salvage (`game/scripts/game.gd:1613`),
settlement (`game/scripts/meta/progression.gd:120`). A crash or app-quit after a wave
autosave (which writes only the *run* file, `game/scripts/save_system.gd:224`) can lose
up to a whole map's Faith and bestiary progress while the run save survives — the two
files disagree about what was earned. (Normal loss/settle paths do persist it.)

### RUN-08 — P2: salvage bonus tier (see §2)

Scenario in §2: seal/start tier raises champion pay but not the map bonus on the same
map.

---

## 4. EXPLANATIONS (player-facing text)

- **RUN-05 text:** `v3_seal_reward_full` = "Reward: +{n}% mana, stones and Faith"
  (`game/scripts/locale/en.json:3724`, TR identical at `game/scripts/locale/tr.json:3724`).
  Only Faith is multiplied (§2). This is the single most misleading number in the area.
- **RUN-06 text:** `v3_seal_enemy_tier` shows the inflated total (§2). The keyword behind
  "Tier/Kademe" itself is accurate for HP/count
  (`game/ui/keyword_text.gd:56`: ×1.55 HP, ×1.10 count) — but see next.
- **RUN-18:** the same keyword claims *"Mana and Faith rewards grow too"* — per tier,
  kill mana and wave-clear mana do not grow at all in live code (§2/RUN-03); only
  champion money and the salvage bonus use `money_mult`. The start-tier panel describes
  only HP% and Faith% (`game/scripts/structures.gd:226`,
  `game/scripts/locale/en.json:3201`), omitting count ×1.10/tier and money +15%/tier,
  and still labels options "Tier +0…+10" via `v3_seal_tier`
  (`game/scripts/structures.gd:228`) — the exact "+0" phrasing PLAYTEST D8 removed from
  the seal panel (`game/docs/design/run_v3/PLAYTEST_2026-12-09.md:130`).
- **RUN-17:** `v3_seal_desc_castle15` says the castle "starts this map with 15 HP"
  (`game/scripts/locale/en.json:3730`), but `castle_max_hp` replaces the seal base with
  Blood Oath's 12 when owned and then *adds* Faith-tree castle HP
  (`game/scripts/v3_artifacts.gd:159`). `v3_seal_desc_double_champion` says "2 champions
  march from every camp" (`game/scripts/locale/en.json:3728`); under `two_entries` the
  two entries are linked and each route sends **one** (2 total)
  (`game/scripts/enemy_camps.gd:307`).
- **Double-wave discoverability/rounding:** the button is a bare "»" whose only text is a
  tooltip (`game/ui/hud_status.gd:251`); the tooltip promises rewards +25%
  (`game/scripts/locale/en.json:3193`) but kill stones are `roundi(stones × 1.25)`
  (`game/scripts/game.gd:2179`), so the common 1-stone kill pays +0. Rounding is
  inherent to integer stones, but the text states a flat percent.
- **RUN-16 run-end:** the pill shows the *current* map/wave, not the account record the
  master plan promises (*"İnanç + rekor ('En uzak: Harita 4 · Dalga 3')"*,
  `game/docs/design/RUN_V3_MASTER_PLAN.md:129`) — no record is stored or shown anywhere
  in the flow. The v3 section's second number, `ft_level` = "Level {n}"
  (`game/scripts/locale/en.json:3161`), is the **Faith** level from total Faith
  (`game/ui/run_end.gd:351`, `game/scripts/run_v3.gd:119`) — a different system from the
  kill-XP player level shown in the menu plaque (`game/scripts/meta/progression.gd:89`);
  nothing on the screen distinguishes them.
- **Checked, no issue:** `hp30` (+30% matches `hp_mult 1.3`,
  `game/data/run_v3.json:339`, applied at `game/scripts/game.gd:1962`), `night`
  (−0.5 range, `game/scripts/v3_terrain.gd:81`), `fast_swarm` 2× opening weight
  (`game/data/run_v3.json:343`, `game/scripts/run_v3.gd:346`) — though the seal also
  doubles fast weight *after* wave 2 (`game/scripts/enemy_camps.gd:273`), which the
  text ("in opening waves", `game/scripts/locale/en.json:3726`) doesn't mention.
  EN/TR key parity for the seal/tier/end keys checked above: both files carry the same
  keys with the same numbers (wrong in both, identically).
- Salvage floaters are symbol-only ("+N", "+N ◆", `game/scripts/game.gd:1601`) — readable
  next to the wallet icons, but they never say "salvage"; minor.

---

## 5. TANGLED CODE

- **RUN-19 countdown afterlife.** With manual start the countdown is inert, yet it is
  assigned 20×modifier at map start (`game/scripts/game.gd:1403`), 15×modifier after a
  classic wave (`game/scripts/game.gd:1162`), 0 after a directed wave
  (`game/scripts/game.gd:1295`), written into saves (`game/scripts/save_system.gd:54`),
  validated as any finite number (`game/scripts/save_codec.gd:72`) and restored
  (`game/scripts/save_system.gd:627`). The test runner flips `manual_start` off for
  frozen fixtures (`game/tests/run_all.gd:112`), so tests exercise a loop production
  never runs — a standing trap for anyone touching wave timing.
- **RUN-20 dead v3 camp validation.** `_director_camps` has a v3 branch (1–2 camps,
  ≤6 attacks, `game/scripts/save_codec.gd:583`) but its only caller gates on
  `roads_save` = modifier `roads_v1` (`game/scripts/save_codec.gd:134`), which v3 saves
  never carry (v3 sets `run_v3` instead, `game/scripts/game.gd:346`). So the v3 branch
  is unreachable; corrupt v3 camp states pass the codec and rely on the later
  size/attacks check in `_decode` (`game/scripts/save_system.gd:170`). Bonus trap: the
  validator's `recent.size == min(2, completed_wave)` rule
  (`game/scripts/save_codec.gd:600`) would *reject* a legitimate post-double-wave save
  (completed jumps by 2, one `recent` entry, `game/scripts/enemy_camps.gd:423`) the
  moment someone "fixes" the gate.
- **RUN-21 shadow keys in events.** `events._current_tier` reads `seal_tier_add`
  (never written; the writer uses `seal_add`, `game/scripts/game.gd:1561`) and falls
  back to a `tier` key nothing sets (`game/scripts/events.gd:1030`). The only consumer
  is the `tier_at_least` condition (`game/scripts/events.gd:452`); no row in
  `game/data/events_v1.json` uses it (grep found none), so it is latent — but any future
  tier-gated event will silently ignore seal tier. `_current_biome`/`_current_map_kind`
  have the same shadow-key pattern (`game/scripts/events.gd:1014`).
- **RUN-22 duplicated constants/formulas.** Double-wave bonus: const 1.25 in game code
  (`game/scripts/game.gd:1498`) vs `wave.double_wave_bonus = 0.25` in data
  (`game/data/run_v3.json:161`) — tune the data and nothing changes. Gate cost: const 6
  (`game/scripts/v3_terrain.gd:21`) vs hard-coded `{"n": 6}` in the HUD button
  (`game/ui/hud_status.gd:242`). Castle max: three formulas — save-commit
  (`game/scripts/save_system.gd:562`), `Artifacts._sync_castle`
  (`game/scripts/artifacts.gd:306`), `V3Artifacts.castle_max_hp`
  (`game/scripts/v3_artifacts.gd:159`) — correctness after load depends on
  `artifacts.restore` running *after* the commit's own assignment and overwriting it
  (`game/scripts/save_system.gd:618` calls restore; `_sync_castle` is its last step,
  `game/scripts/artifacts.gd:692`). It works today; nothing structural guarantees it.
- **`v3_map` minted twice at run start**, first with `account == null` (elements_open =
  []), then overwritten (`game/scripts/game.gd:353` vs `game/scripts/game.gd:378`;
  `open_list(account…)` at `game/scripts/game.gd:1415`). Harmless because the second
  write precedes `_build_world`, but the first write is dead and confusing.
- **`_next_map` ordering accidents.** `artifacts.on_new_map()` runs *before* generation
  and therefore mutates the old map's `v3` block (then sets the flags that tell the
  ensure-functions the new map is already patched) — the new map is actually saved by
  the modifier patch instead (`game/scripts/game.gd:1363`,
  `game/scripts/v3_artifacts.gd:246`). `economy.tower_buys = 0` is set explicitly
  (`game/scripts/game.gd:1358`) and again implicitly by `_clear_run`'s fresh Economy
  (`game/scripts/game.gd:3118`) during rebuild — two places own the same reset, and
  save-load overwrites it a third way (`game/scripts/save_system.gd:544`).
- **Legacy structure engine carries v3 meta-flow.** Start-tier, start-relic, seal,
  events and champion relics are all modes of the POI decision system
  (`game/scripts/structures.gd:1280`), including its cancel rules
  (`game/scripts/structures.gd:1252`) and its `_close → complete_map` coupling
  (`game/scripts/structures.gd:204`). Reuse is economical but every v3 panel inherits
  POI-era assumptions (e.g. `meta().decision` persistence in world content).
- **`campaign.run` is a free-form bag.** v3 stuffs `v3` (seal, biomes, intro, ledger,
  faith_run, elites_*, gate_wave, relic_serial, offers…) into the roads-campaign dict
  (`game/scripts/game.gd:1439`); `campaign.check_blob` validates none of it
  (`game/scripts/world/campaign.gd:59`) and the codec carries unknown keys unchanged
  (`game/scripts/save_codec.gd:44`). Elite counters (`elites_<map>_<wave>`) accumulate
  dead keys in the save forever (`game/scripts/game.gd:1484`).
- **One data file, two masters (RUN-09 root cause).** `camps_v2.json` simultaneously
  serves the 4-road director (archetypes, champions, economy, compositions) and, via
  the strip adapter, v3 maps (`game/scripts/world/strip_net.gd:50`). Every v3 number
  that lives in both files (`run_v3.json` vs `camps_v2.json`) is a coin flip — see
  RUN-03/04/09. Legacy 1-camp boss saves additionally keep three live branches
  (`game/scripts/run_v3.gd:159`, `game/scripts/world/strip_gen.gd:65`,
  `game/scripts/world/strip_net.gd:52`) whose interactions are only covered by the
  seal tests' current-data paths.

---

## 6. REFACTOR OPTIONS

**F1 — Make `run_v3.json` the single economy source (fixes RUN-03/04).**
Route `wave_clear_reward`, kill mana/stones and tower price/refund through
`RunV3.wave_clear_mana/kill_mana/tower_price` (deleting the classic-spec branches under
`RunV3.active`), or delete the dead data/helpers and re-document `camps_v2`/spec as
v3's source. *Benefit:* the "tune one file" promise (data doc line 3) becomes true;
B1/B2 playtest numbers take effect. *Risk:* economy rebalance — early maps lose ~100
mana/wave of folded regen; needs a playtest pass (the 9 Dec measurements were taken
with the *actual* payouts). *Size:* M (3 call sites + tests + balance re-measure).

**F2 — Settle won runs (fixes RUN-01).**
Add `"won"` to `settlement.final_reasons`, call `settle_run("won")` in the map-6 branch
of `complete_map`, make `_run_playable` reject v3 saves with `map_index >= map_count`,
and route run-end Replay through the same settle (or settle in `end_run`). Replace the
source-count assertion (`game/tests/test_trees_v3.gd:254`) with behavioural checks.
*Benefit:* tree unlocks on victory as designed; kills can't be lost via Replay.
*Risk:* double-settle is already guarded (`game/scripts/meta/progression.gd:106`);
main risk is save-file expectations in menu tests. *Size:* S.

**F3 — Freeze the strip generator per map (fixes RUN-11).**
Store the resolved `template` (StripGen already accepts a requested one,
`game/scripts/world/strip_gen.gd:398`) plus a `gen` integer in `v3_map` at mint time;
future generator changes bump `gen` and branch. *Benefit:* existing saves regenerate
bit-identical maps; template/data tuning applies to new maps only. *Risk:* pre-freeze
saves (written without `template`) still regenerate with today's list — accept and
document, or one-time migrate by recording the template their towers/camps imply
(**UNVERIFIED** feasibility). *Size:* S–M.

**F4 — One tier accessor (fixes RUN-06/08/21).**
Replace the three hand-rolled tier computations with `game.v3_tier_for(index, seal)`
and store the *chosen seal dict* (not an index) in `v3_state` at choose time; the panel
displays `tier(next, candidate.tier_add, start)`. Events call the same accessor.
*Benefit:* display = application by construction. *Risk:* low; save compat needs the
old `seal_pick` honoured for one version. *Size:* S.

**F5 — Batch Faith per wave with a once-ledger (fixes RUN-02/13).**
Accumulate Faith in `v3_state` during the wave (already tracked as `faith_run`) and
commit to the account once per (run_id, map, wave) at wave resolution, recording the
commit key in the account; `account.save()` in the same step. Reloading a pre-wave
save then replays into an already-committed key and pays 0. *Benefit:* kills the farm
and the crash-loss window; mirrors the kill-XP pattern
(`game/scripts/meta/progression.gd:110`). *Risk:* migration of mid-flight `faith_run`
values; end-screen number must read the ledger. *Size:* M.

**F6 — Per-stream wave context for spawns (fixes RUN-10).**
Store `wn` on each stream at `begin_directed` (`game/scripts/enemy_camps.gd:206`
already has it) and thread it into `_spawn` for HP/elite/ledger. *Benefit:* double
wave becomes exactly the two waves it claims to be. *Risk:* touches the hottest spawn
path; fixtures that call `_spawn` directly need a default. *Size:* M.

**F7 — Save schema for `run.v3` + reachable camp validation (fixes RUN-20/21).**
Validate `seal_add ∈ 0..2`, `start_tier ∈ 0..10`, `introduced`, `biomes` (3 valid ids),
`seal_mods` (known ids) in `campaign.check_blob`, and enable `_director_camps` for v3
with the `recent` expectation expressed in *launches* (store a launch counter in the
camps blob instead of deriving from completed waves). *Benefit:* corrupt/hand-edited
saves fail cleanly instead of misbehaving; double-wave saves stay valid. *Risk:*
over-strict checks could reject live saves — needs a corpus of real saves as fixtures.
*Size:* M.

**F8 — Delete the v3 countdown residue (fixes RUN-19).**
Under `manual_start()`, stop assigning/serialising `countdown` (codec default already
exists, `game/scripts/save_codec.gd:640`); keep the legacy assignments behind
`not manual_start()`. *Benefit:* one less state variable with three values; tests stop
depending on the runner's spec flip. *Risk:* low (field is unread in production v3).
*Size:* S.

**F9 — Champion table unification (fixes RUN-09).**
Either consume `run_v3.champions` for factor + escorts (mapping the "elite" escort to
explicitly tagged regulars at spawn) or delete `hp`/`escort` from `run_v3.json` and
document `camps_v2` as the source. *Benefit:* one authoritative champion spec.
*Risk:* boss-fight tuning shifts (warlord gains escorts). *Size:* M.

Deferred (not recommended now): extracting a `RunFlow` service out of `game.gd`
(`_next_map`/`complete_map`/`rebuild_map` span ~700 lines with scene/thread/modal
coupling) — high risk, do only behind F2–F7.

---

## 7. TEST GAPS

Current coverage is strong on *generated data* (seal troop composition
`game/tests/test_v3_seals.gd:124`, schedules/armies `game/tests/test_run_v3_live.gd:31`,
save *validation* `game/tests/test_run_v3_live.gd:47`) and weak on *live wallet/state
integration*:

1. **Economy integration (RUN-03/04/05).** `test_run_v3_flow` asserts the unused helpers
   (`game/tests/test_run_v3_flow.gd:18`, `:22`) and `test_run_v3_live` derives expected
   clear pay from the *actual* `wave_clear_reward` (`game/tests/test_run_v3_live.gd:90`)
   — both pass regardless of which table is live. Add wallet-delta tests: kill mana at
   tiers 1/6, wave-clear at W1/W5, kill stones ×0.5, seal `seal_mult` on mana/stones,
   tower price sequence and sell refund under v3.
2. **Seal panel display (RUN-06).** The panel test runs after a plain seal was applied
   (`seal_add = 0`, `game/tests/test_run_v3_flow.gd:67`), masking the cumulative bug.
   Add: apply seal tier+2 for map N, open offers for N+1, assert displayed tier equals
   `tier(N+1, t_add, start)` for both cards.
3. **Won run (RUN-01).** No test drives map-6 completion; the settlement test asserts
   lost-only by source grep (`game/tests/test_trees_v3.gd:254`). Add: complete map 6 →
   `active_run` cleared, kills credited once, `_run_playable(final save) == false`,
   Replay settles, faith tree `can_buy` no longer returns `ft_run_active`.
4. **Faith replay (RUN-02).** Add: earn Faith on W1, `restore` the pre-W1 manual save,
   clear W1 again, assert account Faith/bestiary unchanged.
5. **Double-wave spawns (RUN-10).** `test_run_v3_live` checks flags/counts/reward only.
   Add: spawn both waves under double, assert per-camp HP equals single-wave HP for
   W1 and W2, elite quota per wave at tier ≥5, and save+load immediately after a
   double wave (completed=2, one `recent` entry) round-trips.
6. **Regeneration fidelity (RUN-11/12).** Add a golden test: for a spread of seeds,
   serialise at each map start, regenerate via `_target_map` in a fresh scene, and
   compare castle/camp cells/buildable/terrain-hash; plus a permutation test — reordering
   or extending `templates` in a fixture copy of `map_v3.json` must not change an
   already-minted map (requires F3). Add Crystal-Heart/Heights acquired mid-map →
   save → load → bonus still present.
7. **Castle-max composition (RUN-22).** Pin castle15 × Blood Oath × faith-bonus ×
   curse-mult through a full save/load cycle, so the order-dependent formula can't
   silently regress.
8. **Salvage tier (RUN-08).** The existing salvage test computes its expectation with
   the same tier-without-seal bug (`game/tests/test_run_v3_flow.gd:56`). Add a case
   with seal_add/start_tier > 0.
9. **Locale semantics.** Existing parity checks cover key presence, not numbers: add
   assertions tying `v3_seal_reward_full`, tier keyword multipliers and start-tier %
   to `data/run_v3.json` values, EN and TR.
10. **Python parity.** No run-flow twin exists in `rules/python/` (grep for
    `run_v3`/`double_wave` finds only unrelated graft-seal code); the balance calculator
    deliberately maintains "actual" vs "data" variants
    (`game/tools/balance_calc/model.py:917`). Until F1 lands, treat that divergence list
    as the parity test backlog — after F1, a single-variant parity check (Godot wallet
    deltas vs `tools/balance_calc`) would close RUN-03 permanently.

**UNVERIFIED items:** whether a save can be written while the start-tier/start-relic
modal is open (the pause menu appears unreachable during a structure decision —
`game/ui/hud.gd:1013` consumes input — but mouse paths to the menu button were not
exercised); thread-safety of the static config caches when the map worker generates
the *first* v3 map (warm-up ordering in `_ready` suggests caches are primed on the main
thread, `game/scripts/game.gd:386`); and whether `two_entries` was intended to double
the final-wave champion count across routes (the combined-seal test expects one per
route, `game/tests/test_v3_seals.gd:292`, which contradicts the locale text but may be
the design intent).

REPORT COMPLETE