# Structure Interaction Contracts (16-Point Standard, 2026-12-02)

Implements the §7.9 specification standard for the key revised/new V2 structures (`Watchtower Ruin`, `Abandoned Forge`, `Tribe`, `Runestone`, `Cave`, `Altar`, `Caravan`, `Smuggler's Den`). All interactions require `game.can_act("structure")` (`prep` phase only).

---

## 1. Watchtower Ruin (`watchtower`) — `[Proposed]`

1. **World placement:** `anchor: roadside`, `dist_min: 8`, `dist_max: 24`, `per_map: 1–2` (via D12 `data/structures_v1.json`).
2. **Discovery behavior:** Discovered when scout wisp (or `Wayfinder's Lantern` r=3) reveals its cell.
3. **Visual hints:** Tall stone watchtower geometry protrudes above the fog slab before discovery (D23); no tooltip/marker until discovered.
4. **State machine:** `unvisited` → `open` → (`activate` → `used` | `cancel` → `unvisited`).
5. **Available decisions:**
   - *Activate Recon* (pay `12` stones): reveals `2` undiscovered camps (or `1` if only 1 remains). Prefers undiscovered camps on the **same principal road**, then adjacent roads, then map-wide (deterministic seeded tie-break).
   - *Fallback (if 0 undiscovered camps remain):* *Salvage Supplies* (free → `+20` mana, consumes structure) so the POI never soft-locks.
   - *Leave* (cancel, free, keeps structure available).
6. **Costs & rewards:** `12` stones → `1–2` camps switch `discovered = true` (including defeated-but-undiscovered camps, which reveal as ruins).
7. **Availability & limits:** Strictly single-use per Watchtower (`used = true`); explicitly excluded from `N08` Living Map re-activation so camp recon stays bounded to 1 activation per Watchtower.
8. **Cancellation:** Leaving before paying changes nothing.
9. **Failure handling:** Insufficient stones disables *Activate Recon* with clear tooltip; atomic check before deducting stones.
10. **Artifact interactions:** Counts as first-time structure interaction for `N07` Surveyor's Purse; newly revealed **standing** camps count as first-time discoveries for `N24` Roadside Fortune (already `destroyed`/`routed` ruins grant `0` Fortune stacks).
11. **Merchant interactions:** None directly (Cartographer is an alternative exploration source).
12. **Progression dependencies:** Available from Run 1 (`roads_v1` maps).
13. **Save/load contract:** Persists `world.content.<id>.{used, revealed_camps[]}`; revealed camps persist `discovered = true` in camp state (separate from buildable fog cells!).
14. **Exploit cases & guards:**
    - **Instant camp-mouth build-camping:** Watchtower reveals the **camp inspection record & camp visual** (`camp.discovered = true`), **NOT** a large buildable fog disk around the camp! Players cannot build towers next to the camp until their scout physically explores the surrounding terrain.
    - **Schedule leak:** Revealed camp exposes `archetype`, `location`, `attacks_left`, `status`, and `seen_kinds` — NEVER exact future global waves.
15. **UI requirements:** Existing `ui/structure_decision.gd` modal; post-activation toast lists revealed camp directions/archetypes and pans/pings their icons on the minimap.
16. **Automated tests:** `test_watchtower_v2`: same-road preference; reveals 2 undiscovered camps with `attacks_left` visible; does NOT unlock buildable terrain around camp; handles 0 undiscovered camps cleanly; save/load preserves `discovered` without re-triggering `Roadside Fortune`.

---

## 2. Abandoned Forge (`forge`) — `[Proposed]`

1. **World placement:** `anchor: dead_end`, `dist_min: 10`, `dist_max: 28`, `per_map: 1`.
2. **Discovery behavior:** Standard fog discovery.
3. **Visual hints:** Anvil/chimney voxel geometry rises above fog slab (D23).
4. **State machine:** `unvisited` → `open` → (`choose_dismantle` → `select_tower` → `confirm_dismantle` → `used` | `choose_melt` → `select_armory_body` → `confirm_melt` → `used` | `cancel` → `unvisited`).
5. **Available decisions (mutually exclusive — choosing one consumes the Forge):**
   - **Option A — Dismantle Placed Tower:** Select any placed tower (attacker OR supporter), pay `4` stones *(exp)* → removes tower from map cell, places its complete body (`body_id`, `grade`, `rarity`, legitimate upgrades, preserved `paid`) into armory, returns its socketed rune tree (if any) intact to rune inventory. No construction stones refunded.
   - **Option B — Melt Armory Body:** Select 1 unplaced body from armory → destroys body and pays **`floor(0.65 × body.paid)` stones** *(exp; strictly `< paid`)*.
   - **Leave:** Cancel without consuming structure.
6. **Costs & rewards:** Option A costs `4` stones (rewards full recovered body + rune); Option B costs 1 armory body (rewards `65 %` of actual paid stones).
7. **Availability & limits:** Single-use per Forge (`used = true`). `Living Map` (`N08`) grants 1 extra use.
8. **Cancellation:** Backing out at any step before confirm leaves all towers, armory, runes, and stones untouched.
9. **Failure handling (Atomic Pre-Flight):**
   - Option A requires `armory_free_slots >= 1` AND (if tower has socketed rune) `inventory_free_slots >= 1` AND `stones >= 4`. If any check fails, transaction is rejected atomically with exact reason.
   - Option B requires `armory` has `>= 1` valid body.
10. **Artifact interactions:**
    - **Synergy:** Recovered body enters armory and can immediately participate in `N22` **Ancient Foundation** cross-type combining.
    - **Tower-bound stats:** Dismantling clears `tower.waves_lived` (`N19` Old Guard resets to `0` on re-placement) and `tower.banner_stacks` (`N04` War Banner resets to `0` — prevents moving stacked champion-kill buffs freely across fronts).
    - **Supporter towers:** Supporter towers qualify; dismantling triggers immediate coverage recomputation (`support_coverage.gd`).
11. **Merchant interactions:** None; melt uses actual `paid` value so discounted merchant bodies (`C02`/`N11`) never profit.
12. **Progression dependencies:** Available from Run 1.
13. **Save/load contract:** Persists `world.content.<id>.{used, uses_left}`; recovered body uses standard v2 armory item schema.
14. **Exploit cases & guards:**
    - **Free tower relocation spam:** Strictly single-use per Forge (`per_map: 1`) + small fee + resets `waves_lived`/`banner_stacks`.
    - **Buy → Melt arbitrage:** `0.65 × actual_paid` is strictly `< actual_paid` under all discounts (`-30 %` cap).
    - **Rune/body duplication or loss:** Single atomic transaction checks both armory and rune inventory capacity before mutating map or bags.
15. **UI requirements:** `ui/structure_decision.gd` two-mode tab (`Dismantle Tower` / `Melt Body`) with tower/body picker and explicit preview of returned body + socketed rune (or stone payout).
16. **Automated tests:** `test_abandoned_forge_v2`: attacker & supporter dismantle preserves body grade/rarity/rune atomically; capacity failure aborts cleanly; `waves_lived` & `banner_stacks` reset; melt pays `floor(0.65 * paid)` with zero arbitrage under `-30 %` discount; Option A consumes Option B; save/load preserves `used`.

---

## 3. Tribe (`tribe`, Redesigned Frontier Contract) — `[Proposed]`

1. **World placement:** `anchor: branch_end`, `dist_min: 10`, `dist_max: 26`, `per_map: 1`.
2. **State machine:** `unvisited` → `open` → (`accept_contract` → `contract_active` → `completed/failed` | `donate_supply` → `used` | `cancel` → `unvisited`).
3. **Available decisions:**
   - **Frontier Contract (free or small stone pledge `6` stones):** Choose 1 of 2 seeded map contracts:
     - *Clean Defense:* Clear the next 3 waves with `0` castle leaks → **Rare+ Relic choice**.
     - *Champion Hunt:* Destroy 2 standing camps (champions killed, not routed) → **Curated Crafted Rune** (`CURATED_BUILD_POOL`) + `12` stones.
     - *Vanguard Hold:* Clear 2 multi-front waves without selling a tower → **G2 Tower Body + 80 mana**.
   - **Frontier Tribute (`10` stones):** Instant 1-time supply roll (G2 rune or G1 body) if player doesn't want a contract.
4. **Save/load & exploits:** Persist `active_contract: {kind, progress, target, reward, status}` in `world.content.<id>`. Max 1 active contract per map; cannot re-accept after failure/completion.
5. **Automated tests:** `test_tribe_contract_v2`: progress increments only on valid wave/camp events; routed camp does NOT credit Champion Hunt; reward delivered cleanly in resolve queue; save/load preserves progress.

---

## 4. Runestone (`runestone`), Cave (`cave`), Altar (`altar`), Caravan (`caravan`), Smuggler's Den (`smuggler`) — Contract Deltas

| Structure | Key Guard / State Machine Addition | Save Fields | Priority Tests |
|---|---|---|---|
| **Runestone** (`per_map: 1`) | **Attune** (`G1–G3` free; `G4→G5` charges `50 %` combine fee): rune stored in `attuning_rune` during 1 combat wave; **cancellable any time in `prep` before pressing Start** (returns exact rune, keeps Runestone unused!). **Split:** returns base + all grafted donors atomically (checks `inventory_free_slots >= tree_size - 1`). `Living Map` cannot grant a 2nd free G4→G5 attune. | `world.content.<id>.{used, attuning_rune, return_wave}` | Cancel before Start (no soft-lock), atomic split capacity check, G4 fee check, save/load mid-attune. |
| **Cave** | Existing push-your-luck bag-at-risk state machine preserved. Deep floors (`F3+`) roll from `CURATED_BUILD_POOL` as rare high-impact find alongside relic tokens & `CURSES_V1` curses. Odds stay hidden. | Existing `depth, bag, sealed` | Trap burns bag, leave banks curated rune atomically, progression unlock filter respected. |
| **Altar** | Blessing + curse (`CURSES_V1`); sacrifice options require: `castle_max_hp > 10` (for `-5` max HP sacrifice), valid `G3+` rune, or held non-curse relic. Cleanse costs `30 + 15 × run_cleanses` stones (run-wide). | `run.altar_cleanses`, `world.content.<id>.used` | HP floor guard (`max_hp <= 10` disables option), run-wide cleanse scaling, `N16` once-per-map guard. |
| **Caravan** | Preserves gambling chests + adds 1 exotic barter option; stays `2` cleared waves after discovery (`depart_wave = discovery_wave + 2`); odds remain hidden. | `world.content.<id>.{discovered_wave, depart_wave, bought[]}` | Departs after 2 cleared waves (never in unlimited prep), exotic currency conservation. |
| **Smuggler's Den** (`per_map: <= 1`) | Buy/sell curses + 1/map relic upgrade swap (**requires 1 held relic + 1 curse OR `20` stones** → random relic of next rarity respecting Grace lock). Never free upside! | `world.content.<id>.{swap_used, trades_used}` | Swap requires real cost, Grace lock respected, cannot swap a curse as a relic. |
