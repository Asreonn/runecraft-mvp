# RuneCraft — structures & decisions audit (Muse Ember)

| id | type | severity | title | file:line |
|---|---|---|---|---|
| S01 | BUG | P0 | All-curses belt → `curse_replace` with zero options, no cancel: softlock | `scripts/structures.gd:781` |
| S02 | BUG | P1 | Cave bag granted on carry-out with no room re-check; failed `put` silently loses bag items | `scripts/structures.gd:749` |
| S03 | BUG | P1 | Cave curse applied at descent, cursed-cache relic deferred: trap keeps curse, burns relic | `scripts/structures.gd:1203` |
| S04 | BUG | P1 | Watchtower reveals buildable fog disk, ignores road preference, excludes terminal camps, no salvage fallback | `scripts/structures.gd:1013` |
| S05 | BUG | P1 | Receipt `lines`/`story` discarded by UI auto-advance: watchtower/guide/cleanse outcomes never shown | `ui/structure_decision.gd:2365` |
| S06 | BUG | P2 | Save validator rejects `start_relic`/`start_tier`/`seal`/`event` decisions it serializes | `scripts/structures.gd:1635` |
| S07 | FRAGILE | P2 | `_settle_curses` silent failure path; headless replacement default never scheduled if panel was deferred behind a pack | `scripts/structures.gd:781` |
| S08 | FRAGILE | P2 | `_roll_reward` has no empty-pool guards (rune crash / `{}` body item); reachability UNVERIFIED | `scripts/structures.gd:698` |
| S09 | SPEC | P2 | Placement `anchor`/`dist_min`/`dist_max` ignored by classic and layout-v5 generators; runestone/tribe anchors conflict with catalog | `scripts/world/world_spread.gd:120` |
| S10 | SPEC | P2 | Runestone Attune/Split (catalog) not implemented; only curated pick (roads) or legacy 3-pick | `scripts/structures.gd:1544` |
| S11 | SPEC | P2 | Altar sacrifice options and blessing amplification ×1.5→×2.0 (catalog) missing | `scripts/structures.gd:680` |
| S12 | SPEC | P2 | Cleanse escalation `30 + 15 × run_cleanses` (catalog) missing; cost scales by map/camp only | `scripts/structures.gd:52` |
| S13 | SPEC | P2 | Caravan: no 2-wave departure, no exotic barter; three named chests are cosmetic skins over one roll | `scripts/structures.gd:1233` |
| S14 | SPEC | P2 | Tribe multi-wave Frontier Contract (catalog) not implemented; instant supply/contract/guide shipped instead | `scripts/structures.gd:1447` |
| S15 | SPEC | P2 | Forge Melt pays 50% of *current* undiscounted price, not 65% of `paid` (contracts); free/cheap bodies can profit | `scripts/structures.gd:1048` |
| S16 | TANGLED | P2 | Forge recover duplicates `game.recover_tower` inline, in opposite order, ignoring `put_armory` result; no dismantle fee | `scripts/structures.gd:1058` |
| S17 | SPEC | P2 | Duplicate close: Cave X + CaveLeave both call `_cancel`; in sub-views the X means Back, not Close | `ui/structure_decision.gd:194` |
| S18 | EXPL | P2 | Watchtower uses runestone model, forge uses caravan model in world | `scripts/structure_dressing.gd:18` |
| S19 | EXPL | P2 | No story line for tribe/cave/caravan/watchtower/forge; story exists only for altar/runestone/seraph/artifact | `scripts/structures.gd:1372` |
| S20 | TANGLED | P2 | Two curse systems share ids with different numbers (belt curses vs v3 pack-curse ledger); v3 `thin_stock` axis consumer UNVERIFIED | `data/merchants_v3.json:281` |
| S21 | TANGLED | P2 | Dead/gated legacy still live: seraph + boss-reveal disabled, roads seraph hard-coded `false`, altar artifact source never rolled, HRP card unguarded for v3 | `scripts/structures.gd:1377` |
| S22 | TANGLED | P2 | `decision_view()` mutates the saved decision (`d.targets` for altar/forge) — getter with side effects | `scripts/structures.gd:1503` |
| S23 | EXPL | P2 | Fragile Throne text “−20%” overstates reduction when S04 bonus present (bonus added after multiplier) | `scripts/artifacts.gd:309` |
| S24 | SPEC | P2 | Tribe V2 supply converts 25 mana → 16 stones (≈1.6 mana/stone vs Mint 14/stone); provisional data, balance UNVERIFIED | `data/structures_v1.json:92` |

All paths below are relative to `game/`. Every claim cites a file:line that was opened during this audit. `docs/DECISIONS.md` is treated as binding over older documents, per its own precedence note (`docs/DECISIONS.md:5`).

---

## 1. HOW IT WORKS NOW

### 1.1 One decision bus for everything

`scripts/structures.gd` (1695 lines) is simultaneously: the POI transaction engine, the artifact-offer flow, the boss-reveal flow, the curse belt logic, and — bolted on later — the run-v3 start-tier (`open_run_start`, `scripts/structures.gd:213`), start-relic (`open_start_artifact`, `scripts/structures.gd:234`), seal (`open_seal`, `scripts/structures.gd:261`) and castle-letter event (`open_event`, `scripts/structures.gd:306`) panels. `ui/structure_decision.gd` only renders the plain dictionary returned by `decision_view()` (`scripts/structures.gd:1276`); the file header states this contract explicitly (`ui/structure_decision.gd:22`).

State lives in `world_rt.content`: a `_structures` metadata dict (`bosses`, `shown`, `decision`) created by `meta()` (`scripts/structures.gd:145`), and one entry per POI created by `state()` (`scripts/structures.gd:156`) with `used`, `vanished`, `seraph`, `seraph_result`, `rights` (starts at `normal_rights` = 1, `data/structures_v1.json:80`), `depth`, `paid`, `offers`, `pending`, `history`. Because the decision itself is saved in the world blob, an open panel survives save/load (`restore()` re-pauses, `scripts/structures.gd:369`). All rolls use per-POI seeded streams (`_rng`, `scripts/structures.gd:382`) so reopening a panel never rerolls.

Opening a decision pauses the sim via `set_menu_pause(true, "structure")` (`_open`, `scripts/structures.gd:186`). Centre-screen exclusivity (10 Dec): if a pack/chest panel is open, the decision is parked in `_deferred_decision` and flushed by `pack_stage` on close (`scripts/structures.gd:187`, `ui/pack_stage.gd:186`). `_deferred_decision` is an instance var — it is **not** in the save blob (see S07).

Interaction entry: `interact(id)` (`scripts/structures.gd:488`) requires the `structure` gate, a visible cell, no other open decision and no pending merchant pack; seraph POIs branch to the seraph risk panel first. `_enter()` (`scripts/structures.gd:590`) pre-rolls tribe offers / curated runestone ids, rolls the legacy HRP card once (`game.meta.poi_roll`), then opens `{"mode": "structure"}`.

### 1.2 World placement — three different generators, three different rules

POI kinds, footprints and placement rules come from `data/structures_v1.json:4` (7 kinds: tribe, altar, caravan, cave, runestone, watchtower, forge) plus `merchant` (`data/structures_v1.json:73`).

- **Roads, non-v5** (`scripts/world/road_net.gd:302`): candidates are road cells classified `roadside|junction|branch_end|dead_end` with distance along the road (`scripts/world/road_net.gd:370`); `_matches_anchor` (`scripts/world/road_net.gd:385`) enforces the data `anchor`+`dist_min`/`dist_max`. One structure is reserved on the “peaceful” road first (`scripts/world/road_net.gd:319`).
- **Layout v5** (`scripts/world/world_spread.gd:120`, opted into by new runs per `docs/DECISIONS.md:2983`): `anchor`/`dist_*` are **never read**. Jobs are built from `per_map` only (`scripts/world/world_spread.gd:142`); “wild” kinds (`cave, runestone, altar`, `scripts/world/world_spread.gd:15`) must sit ≥3 cells from any road, human kinds exactly 1–2 (`scripts/world/world_spread.gd:178`). This matches the DECISIONS layout-v5 rule (`docs/DECISIONS.md:2984`).
- **Classic** (`_replace_structures`, `scripts/world/world_gen.gd:1944`): kind chosen by `weight` per reserved POI slot (`scripts/world/world_gen.gd:1961`), placed at the nearest valid clearing ≥3 cells from the path (`scripts/world/world_gen.gd:1989`); anchors ignored; seraph weight rolled here only (`scripts/world/world_gen.gd:2021`).
- **Run v3 strips**: `StripGen` returns `"pois": []` (`scripts/world/strip_gen.gd:388`) — POI structures do not exist in v3 at all, per `docs/DECISIONS.md:3009` (“Yapılar … kalkar”). The structures decision bus in v3 therefore only serves start/seal/event/artifact panels.

Merchant POIs are added by the same placement passes (`scripts/world/road_net.gd:305`, `scripts/world/world_spread.gd:123`) in legacy modes; in v3 merchants arrive at the castle instead (bazaar visitors/residents, `scripts/bazaar_v3.gd:786`).

Models: `scripts/structure_dressing.gd:12` maps each kind to a GLB; watchtower reuses `v2/runestone2` and forge reuses `v2/caravan3` (`scripts/structure_dressing.gd:18`). Spent structures are desaturated via `structure_spent.gdshader` (`scripts/structure_dressing.gd:154`); vanished (seraph-loss) structures are hidden (`scripts/structure_dressing.gd:160`).

### 1.3 Per-structure flow (backend `choose` dispatch, `scripts/structures.gd:1012`)

Costs come from `costs()` (`scripts/structures.gd:47`): tribe = scaled stones (base 80, `data/structures_v1.json:89`, rule `scripts/structures.gd:296`), watchtower = flat 30 mana, cleanse = scaled stones, cave = per-depth mana+stones. Rewards scale through `reward_config()` (`scripts/structures.gd:60`) with rune grade capped by unlocks (`scripts/structures.gd:70`).

- **Tribe, legacy** (non-stage-E): offers are 3 hidden POIs (`_tribe_offers`, `scripts/structures.gd:509`); first reveal pays the quote, later reveals are free but each spends a right (`scripts/structures.gd:1124`). Revealing uses a 2.5-radius disk (`_reveal`, `scripts/structures.gd:481`).
- **Tribe, stage-E** (`scripts/structures.gd:1089`): three instant options priced in `data/structures_v1.json:91` — Supply (25 mana → +16 stones), Contract (12 stones → pre-rolled G2 body shown in the view, `_tribe_v2_body` `scripts/structures.gd:557`), Guide (10 stones → reveal one random hidden road site incl. merchants, `scripts/structures.gd:569`). One right = one use.
- **Watchtower** (`scripts/structures.gd:1013`): pays 30 mana, shuffles `_hidden_standing_camps()` (`scripts/structures.gd:581`), reveals 1–2 (data `reveal_count_min/max`, `data/structures_v1.json:100`) by setting `camp.discovered` **and** lifting fog in radius 2.0 (`scripts/structures.gd:1028`), with `count_roadside=false` so N18 grants no favours (`scripts/world/world_runtime.gd:120`). Receipt text exists but is discarded by the UI (S05).
- **Forge** (`scripts/structures.gd:1034`): two mutually exclusive single-use options. Recover: any placed tower → body to armory + rune to inventory (inline duplication of `game.recover_tower`, see S16). Melt: pick an unused armory body → `floor(0.5 × body_price(…, false))` stones (`scripts/structures.gd:1048`). Sub-views are flags on the decision dict (`forge_melt`, `scripts/structures.gd:1037`), backed out via `cancel()` (`scripts/structures.gd:1260`).
- **Altar** (`scripts/structures.gd:1137`): targets = every unblessed rune in inventory or on towers (`_altar_targets`, `scripts/structures.gd:680`). Choosing rolls a curse first (`_roll_curse`, `scripts/structures.gd:1156`), then blesses (×1.5, `data/structures_v1.json:105`, applied in the rune compiler, Python twin `rules/python/resolver.py:92`). The curse settles through `_settle_curses` (`scripts/structures.gd:781`): apply immediately, or open `curse_replace` if the belt is full. Cleanse is an extra option when curses are held (`scripts/structures.gd:1511`).
- **Cave** (`scripts/structures.gd:1203`): push-your-luck. Each descend pays the depth quote, rolls from `pools_by_depth` (`data/structures_v1.json:353`, weights always sum to 100 — asserted in `tests/test_curses.gd:162`), loot waits in `bag`. A `trap` roll burns the bag and seals the cave. Leaving (X/Esc → `cancel`, `scripts/structures.gd:1269`) carries the bag out. At max depth (10) it auto-carries-out. Curses rolled at depth ≥3 are applied **at descent** via the receipt, while `cursed_cache`/`artifact_token` stay in the bag and only queue a relic offer on carry-out (`_grant`, `scripts/structures.gd:761`) — see S03.
- **Caravan** (`scripts/structures.gd:1230`): one roll from the caravan pool (+ artifact token weight 5 when relics open, `scripts/structures.gd:84`, `data/artifacts_v1.json:1211`), granted immediately, structure used. The UI renders 3 chest cards (Supply/Merchant Case/Sealed Coffer) that all submit backend option 0 (`ui/structure_decision.gd:630`); the chosen look only changes the fly-in animation’s chest model (`ui/structure_decision.gd:2382`, `ui/reward_fly.gd:198`).
- **Runestone, stage-E** (`scripts/structures.gd:1170`): 3 curated recipes picked once per POI, distinct hosts first (`_curated_for_runestone`, `scripts/structures.gd:516`), filtered by `min_unlocked_grade` and `required_families` (`data/curated_builds_v1.json:5`), free, requires 1 inventory slot.
- **Runestone, legacy** (`scripts/structures.gd:1544`): pick mana / stones / a plain rune (the three string entries of `data().pools.runestone`, `data/structures_v1.json:233`), amounts from `reward_config`.
- **Seraph** (`scripts/structures.gd:997`): gated by `feature_enabled("seraph")` (default `false`, `data/structures_v1.json:82`). Win (50%) → 2 rights; loss → structure vanished. The result stream is per-POI and persisted before rewards (`scripts/structures.gd:1004`). In roads/v5 placement seraph is hard-coded `false` (`scripts/world/road_net.gd:363`, `scripts/world/world_spread.gd:181`), so seraph can only spawn on classic maps with the modifier set.
- **Artifact offers** (`_queue_artifact_offer`/`_open_artifact`, `scripts/structures.gd:421`): caravan token and cave cache/token queue a rolled offer (source = POI kind) that opens after the receipt is acknowledged (`scripts/structures.gd:951`). Full belt → replace phase (`scripts/structures.gd:978`); declining is allowed here (unlike curses).

### 1.4 Outcomes: receipts exist in the backend, the UI throws them away

Every transaction ends in `_receipt()` (`scripts/structures.gd:778`) carrying `lines` (outcome text), `story` (M03 flavour line, kept separate from `lines` by design, `scripts/structures.gd:776`), `rewards` and pending `curses`. The legacy receipt panel renders all of it (`scripts/structures.gd:1388`, `ui/structure_decision.gd:563`).

In real gameplay the UI **auto-advances synchronously**: `_confirm()` sets `_suppress_receipt`, calls `choose()`, harvests only the `rewards` array, immediately calls `choose(0)` again to acknowledge the receipt, refreshes, and plays `reward_fly` (`ui/structure_decision.gd:2353`, `ui/structure_decision.gd:2365`). `lines` and `story` are never passed to the fly or any toast. Test `test_structure_modal.gd:80` codifies “skips receipt modal”. Consequences are S05/S19.

### 1.5 Curses (old belt system, DECISIONS CURSES-V1)

`docs/DECISIONS.md:2723`: curses occupy belt slots from the right; a full belt forces a player-chosen replacement (headless: lowest rarity first); blessing always comes with a curse; cleanse removes a chosen curse for stones; cave depth ≥3 can give curses. Implementation matches this core: belt math in `scripts/artifacts.gd:43` (`belt_size` = relics + curses), curses appended after relics in `belt_slots()` (`scripts/artifacts.gd:52`), replacement panel + headless default (`scripts/structures.gd:792`), cleanse (`scripts/structures.gd:1144`, and test `tests/test_curses.gd:90` verifies price scaling, slot freeing and Fragile-Throne restore-caps-only-HP). Axis effects are data-driven (`data/structures_v1.json:239`) and applied at the one place each quantity is computed: merchant prices (`scripts/economy.gd:59`), graft fees (`scripts/game.gd:3447`), inventory limit (`scripts/game.gd:3186`), castle max (`scripts/artifacts.gd:309`), boss rewards (`scripts/game.gd:2169`), merchant stock offset (`scripts/merchants.gd:587`) — the last only in legacy merchant modes.

What works well and is verified by reading: sealed-bag candidate filtering (`scripts/structures.gd:603`, including the cave’s reserved-runes check `scripts/structures.gd:1213`), pending-reward room reservation before charging (`scripts/structures.gd:1194`), and save validation of an open curse-replacement (`tests/test_curses.gd:129`).

---

## 2. SPEC vs IMPLEMENTATION

Precedence used below: DECISIONS (binding) > named design docs. Where a catalog/contract is labelled `[Proposed]` (`docs/gameplay_v2/STRUCTURE_CATALOG_V2.md:3`) and DECISIONS later decided otherwise, the code following DECISIONS is noted as correct and the older document as superseded — not counted as a bug.

1. **Watchtower cost/identity.** DECISIONS: “`watchtower` (30 mana → 1–2 gizli kampı açar, N18 saymaz)” (`docs/DECISIONS.md:2772`). Code: 30 mana, 1–2 camps, N18 excluded (`scripts/structures.gd:51`, `scripts/structures.gd:1029`). ✔ matches DECISIONS. The older contract’s “pay 12 stones” (`docs/gameplay_v2/STRUCTURE_INTERACTION_CONTRACTS.md:14`) is superseded.
2. **Watchtower targeting/reveal.** Contract: “Prefers undiscovered camps on the same principal road, then adjacent roads, then map-wide” (`docs/gameplay_v2/STRUCTURE_INTERACTION_CONTRACTS.md:14`) and “NOT a large buildable fog disk” (`docs/gameplay_v2/STRUCTURE_INTERACTION_CONTRACTS.md:26`). Code shuffles all hidden standing camps uniformly (`scripts/structures.gd:1020`), excludes terminal camps (`scripts/structures.gd:586`, `scripts/world/wave_director.gd:26`), and lifts real fog (`scripts/structures.gd:1028`). DECISIONS explicitly leaves same-road priority as backlog (`docs/DECISIONS.md:2796`), but the fog-disk guard and the “0 camps → Salvage Supplies” fallback (`docs/gameplay_v2/STRUCTURE_INTERACTION_CONTRACTS.md:15`) were never adopted or rejected — code simply has neither (S04).
3. **Forge melt rate.** Contracts: “pays floor(0.65 × body.paid)” (`docs/gameplay_v2/STRUCTURE_INTERACTION_CONTRACTS.md:41`). V2B (later, accepted in `docs/DECISIONS.md:2844`): “receive 50 % of its current undiscounted body_price” (`docs/gameplay_v2/ARTIFACTS_STRUCTURES_V2B.md:60`). Code + both locales follow V2B (`scripts/structures.gd:1048`, `scripts/locale/en.json:2616`). The 65%-of-paid arbitrage guard was dropped with the contract; see S15 for the resulting exposure.
4. **Forge dismantle fee.** Contract: “pay 4 stones” (`docs/gameplay_v2/STRUCTURE_INTERACTION_CONTRACTS.md:40`). DECISIONS mentions no fee (`docs/DECISIONS.md:2772`); code charges none (`scripts/structures.gd:1058`). Player-facing line also promises no fee (`scripts/locale/en.json:2616`). Doc conflict, code internally consistent (S16).
5. **Tribe contract.** Catalog: multi-wave objectives (Clean Defense / Champion Hunt / Vanguard Hold) with completion rewards (`docs/gameplay_v2/STRUCTURE_CATALOG_V2.md:29`, `docs/gameplay_v2/STRUCTURE_INTERACTION_CONTRACTS.md:70`). Code: instant Supply/Contract/Guide purchases, no progress state anywhere (`scripts/structures.gd:1447`). DECISIONS acknowledges “tribe battle pact” as backlog (`docs/DECISIONS.md:2796`), so this is deferred scope, not a silent regression (S14).
6. **Runestone Attune/Split.** Catalog: “Attune … G4→G5 charges 50% combine fee … Split: break a grafted rune tree back” (`docs/gameplay_v2/STRUCTURE_CATALOG_V2.md:30`). Code has neither verb in either mode (`scripts/structures.gd:1544`); DECISIONS only records curated recipes (`docs/DECISIONS.md:2788`). Missing proposed feature (S10).
7. **Altar sacrifice.** Catalog: optional sacrifice (relic / 5 max HP if `max_hp > 10` / G3+ rune) “amplifies blessing (×1.5 → ×2.0)” (`docs/gameplay_v2/STRUCTURE_CATALOG_V2.md:27`). Code: flat ×1.5 for any unblessed rune, no sacrifice input (`scripts/structures.gd:680`, `data/structures_v1.json:105`). Missing proposed feature (S11).
8. **Cleanse escalation.** Catalog: “Cleanse costs 30 + 15 × run_cleanses stones (run-wide)” (`docs/gameplay_v2/STRUCTURE_CATALOG_V2.md:27`). Code: `30 × (1 + 0.75·(map−1) + 0.25·(camp−1))`, no per-run counter (`scripts/structures.gd:52`); test locks this in (`tests/test_curses.gd:98`). CURSES_V1’s own text (“scaled by the existing progression table”, `docs/design/CURSES_V1.md:50`) matches code; the catalog escalation is the outlier (S12).
9. **Caravan departure/barter.** Catalog: “Stays 2 cleared waves after discovery” + exotic barter (`docs/gameplay_v2/STRUCTURE_CATALOG_V2.md:28`). Code: instant single-use, no `depart_wave` state (`scripts/structures.gd:1233`). DECISIONS only says caravan keeps “kumar/sürpriz kimliğini” (`docs/DECISIONS.md:2763`) — departure was never adopted (S13).
10. **Cave deep curated finds.** Catalog: deep floors roll from the curated pool (`docs/gameplay_v2/STRUCTURE_CATALOG_V2.md:26`). Code: cave `rune` outcomes are plain random open-family runes (`scripts/structures.gd:707`); curated recipes exist only at the runestone. (In S13/S10 orbit.)
11. **Placement anchors.** Catalog anchors (runestone `junction`, tribe `branch_end`) contradict data (runestone `dead_end` `data/structures_v1.json:48`, tribe `roadside` `data/structures_v1.json:12`), and both are moot on v5/classic maps (S09). DECISIONS layout-v5 (`docs/DECISIONS.md:2984`) is the newest word for new runs and the code follows it.
12. **One close mechanism.** DECISIONS (9 Dec playtest): “her panel/sayfa yalnız sağ üst X + Esc ile kapanır; alt sırada yalnız birincil eylem kalır” (`docs/DECISIONS.md:3036`). Code: cave renders X **and** a bottom CaveLeave button with identical behaviour (S17, `ui/structure_decision.gd:194`, `ui/structure_decision.gd:601`); test asserts both (`tests/test_structure_modal.gd:90`). Binding-decision breach.
13. **Visible outcomes.** DECISIONS event-v2 rule “sonuç satırları veriden” (outcome lines from data, `docs/DECISIONS.md:3040`) was adopted for castle letters; structures kept receipt `lines` in data but the UI discards them (S05). The UI header’s own contract claims outcomes are shown via reward-fly (`ui/structure_decision.gd:17`) — true only when `rewards` is non-empty.
14. **Curse bundle (Cursed Cache).** CURSES_V1: “the existing artifact_token outcome at depth ≥ 3 becomes Cursed Cache: the relic choice plus a random curse” (`docs/design/CURSES_V1.md:40`). Code splits the bundle in time (S03).
15. **Full-belt curse.** CURSES_V1 §5: replace flow, “there is no ‘decline’”, headless defaults to lowest rarity (`docs/design/CURSES_V1.md:55`). Code implements exactly this (`scripts/structures.gd:785`, `scripts/structures.gd:797`) — including the undiscovered zero-relic edge (S01).
16. **Models.** DECISIONS records the gap openly: “the watchtower and the forge have no 3D models of their own — the world uses the runestone / caravan models” (`docs/DECISIONS.md:2866`). Code still does (S18). Acknowledged, not hidden.

---

## 3. BUGS / BROKEN / FRAGILE

### S01 — P0 softlock: belt full of curses only → replacement panel with no options and no cancel
- **Scenario:** Non-v3 run, belt limit 6. Player accumulates more curses than relics across maps (altars/caves persist curses run-wide; each altar blessing adds one unheld curse). Belt = 6 curses, 0 relics. At an altar, blessing rolls one of the 2 remaining unheld curses → `_settle_curses` sees `is_full()` and opens `curse_replace` (`scripts/structures.gd:784`). `_replacement_options` iterates relics only → zero options (`scripts/structures.gd:1584`). The view sets no `cancel` (`scripts/structures.gd:1291`), so the X is hidden (`ui/structure_decision.gd:598`); Esc is eaten by the panel (`ui/structure_decision.gd:833`); Enter/Space do nothing with no selection (`ui/structure_decision.gd:818`); the sim is paused by the structure pause (`scripts/structures.gd:192`). Headless default picks slot −1 and `apply_curse` refuses (`scripts/structures.gd:667`, `scripts/structures.gd:797`) — bots hang too.
- **File:** `scripts/structures.gd:781`
- **Severity:** P0 (softlock; a save made before entering this state reloads into the same panel — the decision itself validates, `tests/test_curses.gd:129`).

### S02 — P1: cave bag items can be lost on carry-out when inventory/armory filled since the roll
- **Scenario:** Descend, bag a rune/body. Fill inventory (buy runes, etc.). Re-enter cave, press X/Esc. `_carry_out` calls `_grant` then unconditionally clears the bag and marks used (`scripts/structures.gd:765`); `_grant` ignores `store.put`/`put_armory` failures (`scripts/structures.gd:755`, `scripts/rune_store.gd:99`). The UI even flies the “carried” items to the HUD as if delivered (`ui/structure_decision.gd:2417`). The depth-roll room check (`scripts/structures.gd:1194`) only protects the moment of rolling, and the player-facing promise is “Make room, then return for the reserved loot” (`scripts/locale/en.json:1360`).
- **File:** `scripts/structures.gd:749`
- **Severity:** P1 (silent item loss).

### S03 — P1: cave curse/cache bundle is split in time; trap keeps the curse, burns the relic
- **Scenario:** Depth 3 rolls `cursed_cache`. Descent receipt applies the curse immediately (`scripts/structures.gd:1214`, settle at `scripts/structures.gd:1243`), but the relic offer is only queued when the bag is carried out (`scripts/structures.gd:761`). Descend again, roll `trap`: bag (including the cache) is burned (`scripts/structures.gd:1206`). Result: curse kept, relic gone — the opposite of a risk/reward bundle. The same asymmetry applies to plain `curse` outcomes (applied before anything is banked), codified by `tests/test_curses.gd:182`.
- **File:** `scripts/structures.gd:1203`
- **Severity:** P1 (wrong gameplay vs CURSES_V1 bundle).

### S04 — P1: watchtower reveals buildable terrain, ignores road preference, dead-ends with no camps
- **Scenario:** (a) Pay 30 mana → camps revealed **and** a radius-2.0 fog disk lifted (`scripts/structures.gd:1028`), so the player can scout-build around a camp without ever sending the wisp — the exact exploit the contract forbids (`docs/gameplay_v2/STRUCTURE_INTERACTION_CONTRACTS.md:26`). (b) All remaining hidden camps are on other roads → still uniformly random (`scripts/structures.gd:1020`). (c) Only destroyed/routed undiscovered camps remain → excluded as terminal (`scripts/structures.gd:586`), option disabled (`scripts/structures.gd:1405`), no salvage fallback; the POI is inert forever (closable, so not a softlock).
- **File:** `scripts/structures.gd:1013`
- **Severity:** P1 (wrong gameplay; (c) alone would be P2).

### S05 — P1: receipt outcome text (and story) never reaches the player for empty-reward outcomes
- **Scenario:** Watchtower (`scripts/structures.gd:1033`), tribe Guide (`scripts/structures.gd:1121`) and altar Cleanse (`scripts/structures.gd:1152`) build receipts whose only payload is a `lines` sentence, with `rewards = []`. The UI auto-acknowledges the receipt in the same call stack and only plays the fly `if not rewards.is_empty()` (`ui/structure_decision.gd:2376`). Panel closes; nothing tells the player what happened (cleanse) or which camps/sites appeared (watchtower/guide) beyond noticing the map. Altar/runestone `story` lines are likewise dropped on every path that has rewards (harvested at `ui/structure_decision.gd:2366` — only `rewards` is read).
- **File:** `ui/structure_decision.gd:2365`
- **Severity:** P1 (missing visible outcome; backend data exists and is thrown away).

### S06 — P2: save validator does not know the newer decision modes
- **Scenario:** A tool/test (or any future autosave path) serializes while a `start_relic`/`start_tier`/`seal`/`event` decision is open. `check_blob` allows only six modes (`scripts/structures.gd:1635`) → `publish()` rejects the candidate (`scripts/save_system.gd:291`). Player impact today is small because `publish` preserves the previous file and writes `.rejected.json` (`scripts/save_system.gd:292`), and the mandatory panels block the save menu anyway — but the validator rejects states its own serializer produces, and the first save of a v3 run cannot be taken until the start relic is picked.
- **File:** `scripts/structures.gd:1635`
- **Severity:** P2 (fragile; no existing file is destroyed).

### S07 — P2: `_settle_curses` failure and deferred-panel scheduling gaps
- If `apply_curse` returns false mid-settle, the function silently `return`s leaving the *previous* decision open with the right already spent and blessing committed (`scripts/structures.gd:788`) — currently hard to reach, but the failure is invisible. Separately, when `_open` defers behind a pack panel (`scripts/structures.gd:187`), `_schedule_curse_replacement` checks the *current* meta decision, not the deferred one (`scripts/structures.gd:792`); after `flush_deferred` opens `curse_replace`, nobody schedules the headless default. Reachability (pack open while a curse settlement occurs) is UNVERIFIED.
- **File:** `scripts/structures.gd:781`
- **Severity:** P2 (fragile; UNVERIFIED reachability for the deferred half).

### S08 — P2: `_roll_reward` assumes non-empty pools
- Rune branch indexes `ids[rng.randi_range(0, ids.size() - 1)]` with no empty check (`scripts/structures.gd:708`); body branch stores `Packs.roll_body` result unchecked (`scripts/structures.gd:717`), which returns `{}` when no body is open (`scripts/packs.gd:55`) — an invalid item that `_grant` then silently drops and `check_blob` would reject if it reached a save via the cave bag (`scripts/structures.gd:1688`). Contrast the pack generator, which returns `[]` rather than promising an undeliverable option (`scripts/packs.gd:81`), and `_tribe_v2_body`, which has an explicit fallback (`scripts/structures.gd:563`). Live-pool reachability is UNVERIFIED (a common body/open family is normally always available).
- **File:** `scripts/structures.gd:698`
- **Severity:** P2 (fragile).

---

## 4. EXPLANATIONS (player-facing text)

- **S05/S19 — missing outcome/story text.** Covered in §3/S05. Additionally, story lines exist only for altar/runestone/seraph/artifact (`scripts/structures.gd:1372`); tribe, cave, caravan, watchtower and forge panels have no narrative line at all, only the one-line `structure_line_*` hint (`scripts/locale/en.json:1345`). DECISIONS says normal panels keep “title + decision” (`docs/DECISIONS.md:2831`), so this is a gap against the 9 Dec playtest direction rather than a hard breach — but the *receipt* stories that do exist (altar blessed, runestone outcome, seraph loss) are unreachable in normal play (S05).
- **S13 — caravan chest names imply different loot.** “Supply Chest / Merchant Case / Sealed Coffer” (`scripts/locale/en.json:1312`) all roll the identical backend option; only the animation model differs. The code comment admits they are “equal mystery picks” (`ui/structure_decision.gd:1546`) but the cards are presented as a choice of three distinct containers, with distinct keycap numbers.
- **S23 — Fragile Throne numbers.** Text computes −20% from the multiplier (`scripts/structures.gd:653`, `scripts/locale/en.json:1458`), but `castle_max = round(base × 0.8) + S04_bonus` (`scripts/artifacts.gd:309`), so with S04 owned the effective reduction is smaller than the stated −20%.
- **Thin Stock grammar (EN).** “Each merchant shows {n} fewer offer” with n=1 (`scripts/locale/en.json:1468`, value from `scripts/structures.gd:649`) — ungrammatical in EN; TR is fine (`scripts/locale/tr.json:1468`). EN/TR key parity for the structure block itself is otherwise exact (same keys/line positions in `scripts/locale/en.json:1312` and `scripts/locale/tr.json:1312`; watchtower/forge/tribe-v2 keys likewise at `scripts/locale/en.json:2609` / `scripts/locale/tr.json:2609`).
- **Forge texts agree with code** (50% undiscounted: `scripts/locale/en.json:2616`, `scripts/locale/en.json:2620`) — the confusion is between design docs (S15), not player-facing.

---

## 5. TANGLED CODE

- **God-object decision bus (S21).** One `decision` dict hosts 10 modes across two game eras (POI transactions; v3 start/seal/event; artifact/reveal/seraph/curse_replace legacy flows). `decision_view()` is ~300 lines with per-mode branches and side effects (S22). Gated-dead machinery remains live: seraph (`data/structures_v1.json:82` disabled; roads hard-code `false`), boss-reveal (`data/structures_v1.json:286`, flows at `scripts/structures.gd:446`), altar as an artifact source (listed in `data/artifacts_v1.json:110` but no altar flow ever rolls source `altar` since CURSES_V1 removed the token), and the HRP card appended to every structure view with no v3 guard (`scripts/structures.gd:1571`) even though DECISIONS says v3 has no KRP (`docs/DECISIONS.md:3054`) — unreachable in genuine v3 only because strips have no POIs.
- **Duplicated dismantle (S16).** `game.recover_tower` (`scripts/game.gd:3241`) is the careful implementation (capacity pre-check, armory first, atomic-ish failure, runlog). The forge re-implements it inline in the opposite order (rune first, armory result ignored, `scripts/structures.gd:1070`). The v3 blacksmith correctly reuses `recover_tower` (`scripts/bazaar_v3.gd:824`). Three entry points, two implementations, two prices (free vs 16 stones in `data/merchants_v4.json:99`).
- **Two curse systems (S20).** Old belt curses (`data/structures_v1.json:239`, permanent, slot-occupying) and v3 pack curses (`data/merchants_v3.json:248`, temporary ledger entries via `apply_pack_curse`, `scripts/bazaar_v3.gd:103`) reuse ids with different numbers (fragile_throne −20% vs −4 HP; thin_stock −1 offer vs −2 catalogue lines; dry_spring ×0.7 roads vs ×0.8). The v3 `thin_stock` axis `catalogue_lines` (`data/merchants_v3.json:282`) has no consumer anywhere else in the tree (searched `scripts/`, `ui/`, `data/` — only the two data files reference it), and `_ledger_mult` only consumes `mult` axes (`scripts/bazaar_v3.gd:535`); whether events’ generic ledger application covers it is UNVERIFIED from the files opened.
- **Three placement rule sets (S09)** for one data table: roads honours anchor/dist, v5 and classic silently ignore them. The data file therefore documents behaviour that does not occur on most new maps.
- **Getter side effects (S22).** `decision_view()` writes `d.targets` for altar (`scripts/structures.gd:1503`) and forge (`scripts/structures.gd:1440`) into the persisted decision dict; `_choose` then trusts `d.targets[index]` (`scripts/structures.gd:1154`). Works today because `_choose` rebuilds the view first (`scripts/structures.gd:959`), but any future caller of `choose` without a preceding view render breaks altar targeting silently.
- **Legacy reward plumbing.** `stones_quote` exists only to monetise the removed passive reward (`scripts/structures.gd:726`, comment admits duplication of `Packs.removed_value`); `expected_rewards` (`scripts/structures.gd:90`) is used only by bots/tests, never by the player UI — its caravan-trap expectation is therefore a bot-only oracle for hidden odds.

---

## 6. REFACTOR OPTIONS

| # | Proposal | Benefit | Risk | Size |
|---|---|---|---|---|
| R1 | Guard `curse_replace` for the zero-relic belt: allow curse-for-curse replacement (or block curse grants via `_curse_candidates` when `ids().is_empty() and is_full()`), and always offer an escape (replace a curse / decline blessing before commit). | Closes the only P0 found. | Touches curse economy; needs a design pick for the all-curses case. | S |
| R2 | Make carry-out room-safe: re-run `_room(bag)` in `_carry_out`; if it fails, keep `used=false`, keep the bag, notify `structure_full` (same pattern as pending claims, `scripts/structures.gd:1194`). | Kills silent item loss (S02); aligns with the existing “reserved loot” promise. | Cave cancel semantics change (panel must reopen or stay). | S |
| R3 | Bundle cave curses with the bag: store rolled curses in bag state, apply on carry-out (trap then burns curse+relic together) — or explicitly document/apply “curse now, cache later” in CURSES_V1 and the cave UI risk line. | Fixes S03 asymmetry; one timed transaction. | Changes test-codified behaviour (`tests/test_curses.gd:182`); bot policies reading curse state mid-cave. | M |
| R4 | Outcome bus: pass receipt `lines`+`story` into `reward_fly` options (caption/toast) and give empty-reward receipts (watchtower/guide/cleanse) a synthetic reward chip so the fly always fires. | Restores designed visible outcomes (S05) without reviving receipt modals. | UI layout churn in `reward_fly`; caption lifetime vs panel transitions. | M |
| R5 | Watchtower camp-layer reveal: set `camp.discovered` (+ `update_visibility`) without `vis.reveal_disk`; rank by same-road → adjacent → map-wide using camp `road`; include terminal camps as ruins; add the 0-candidate salvage option. | Implements the contract guards (S04); intel value stops leaking buildable terrain. | Camp discovery side effects (intros, front markers) must be audited. | M |
| R6 | Single dismantle path: forge recover calls `game.recover_tower(tid)`; move both forge fee and blacksmith fee into data with one policy decision. | Removes duplicated, order-flipped logic (S16); atomicity inherited. | Forge receipt text needs tid→item mapping; fee change is a balance decision. | S |
| R7 | Single mode registry: one const list of decision modes shared by `decision_view`, `cancel`, UI visibility and `check_blob`; validate `start_*`/`seal`/`event` payloads explicitly. | Kills S06-class drift permanently. | Save-compat: old saves with unknown modes must still reject cleanly. | S |
| R8 | Placement truth-in-data: either honour `anchor`/`dist_*` in v5+classic or replace the fields with the v5 wild/human distance rules actually used; delete the losing catalog anchors or align them. Add generator invariant tests per mode. | Data stops lying (S09); future tuning lands in one place. | Map-regeneration determinism for existing saves (flags already gate layout versions). | M |
| R9 | Split `structures.gd`: extract v3 start/seal/event adapters and the artifact/reveal flows behind the same `decision_view` facade; POI transactions keep the current dict shape. | Shrinks the god-object; enables per-mode tests (S21/S22). | Highest regression surface; save-blob shape must stay byte-compatible. | L |
| R10 | Caravan honesty: either roll per-chest pools (supply=t1, merchant=t2, sealed=t3 weights) or relabel the three cards as one chest with three skins; optionally implement `depart_wave` if the catalog identity is revived. | Player choice means something (S13) or stops pretending. | Per-chest pools change caravan EV; departure needs wave-hook state. | S–M |

---

## 7. TEST GAPS

Existing coverage is good for the happy paths: curses effects/cleanse/full-relic-belt/cave weights (`tests/test_curses.gd:14`, `tests/test_curses.gd:90`, `tests/test_curses.gd:113`, `tests/test_curses.gd:153`), forge melt + save-with-subscreen (`tests/test_artifacts_v2b.gd:473`), forge recover/tribe/runestone/watchtower-basic (`tests/test_gameplay_v2_stage_e.gd:145`, `tests/test_gameplay_v2_stage_e.gd:163`, `tests/test_gameplay_v2_stage_e.gd:76`), modal contracts (`tests/test_structure_modal.gd:61`), persistence (`tests/test_neon_stage_e_persistence.gd:31`). Missing, mapped to findings:

1. **All-curses belt** (S01): `tests/test_curses.gd:64` builds an 8-curse belt but never follows it with an altar/cave curse grant. Add: full-of-curses + altar blessing → assert an escape exists (option or cancelled grant), headless and UI paths.
2. **Cave carry-out with full inventory/armory** (S02): bag containing a rune and a body, fill both bags, cancel cave → assert bag retained and cave un-used (after R2) — today items vanish.
3. **Trap after cursed cache** (S03): seeded depth-3 `cursed_cache`, then a seeded trap descent → assert curse+relic bundle behaviour (whichever semantics R3 chooses).
4. **Watchtower guards** (S04): same-road preference order; fog `vis` unchanged around revealed camp (only `camp.discovered` flips); terminal-camp handling; zero-hidden-candidates salvage. Current test asserts only count 1–2 and N18 exclusion (`tests/test_gameplay_v2_stage_e.gd:90`).
5. **Receipt visibility through the UI** (S05): drive `structure_decision._confirm()` for watchtower/guide/cleanse and assert the outcome text reaches *some* player-visible surface (fly caption/toast), not only that the receipt modal is skipped (`tests/test_structure_modal.gd:80` asserts the skip, not the outcome).
6. **Save with each decision mode open** (S06): parameterized `saves.check(serialize())` for `start_tier`, `start_relic`, `seal`, `event`, `curse_replace` (the last exists, `tests/test_curses.gd:129`), plus deferred-behind-pack state.
7. **Deferred decision lifecycle** (S07): pack open → trigger curse settlement → close pack headless → assert replacement auto-picks; save/load while deferred.
8. **Empty-pool rolls** (S08): force `unlocks.filter("rune", …) == []` / no open bodies in a fixture and assert graceful outcome (no script error, no invalid pending item in a save blob).
9. **Placement invariants per generator** (S09): classic and v5 currently assert only spacing/distance (`tests/world/spread_invariants.gd:3`); add anchor/dist assertions for roads mode and an explicit “v5 ignores anchors by design” pin so the data/model drift is at least test-visible.
10. **Forge economics** (S15/S16): melt a `paid = 0` body and a discounted body after several purchases → assert payout ≤ intended bound; recover with armory-full-between-view-and-choose → assert tower+rune untouched (atomicity), mirroring `recover_tower` failure semantics.
11. **Close-mechanism conformance** (S17): UI test that every structure sub-view exposes exactly one close affordance and that X/Esc semantics are identical (close vs back distinguished explicitly).
12. **Caravan chest equivalence** (S13): assert the three looks currently roll identically (documents the cosmetic choice) or, after R10, assert distinct pools.

---

## Appendix: things verified as correct (no action)

- Seraph result is rolled once, persisted before rewards, and survives reload (`scripts/structures.gd:1004`; test `tests/test_structures.gd:116`).
- Pending rewards are rolled once per right/depth stream and are room-checked before money is charged (`scripts/structures.gd:1188`).
- Curse candidate filtering, including sealed-bag inventory safety (`scripts/structures.gd:603`) and cave reserved-runes (`scripts/structures.gd:1213`).
- Watchtower grants no N18 discoveries/favours (`scripts/structures.gd:1029`; test `tests/test_gameplay_v2_stage_e.gd:91`).
- Curated runestone eligibility filters by grade cap and family unlock (`scripts/structures.gd:520`) and persists picks per POI (`scripts/structures.gd:544`).
- Cave pool weights sum to 100 at every depth and shallow depths keep the legacy token (`tests/test_curses.gd:162`).

REPORT COMPLETE