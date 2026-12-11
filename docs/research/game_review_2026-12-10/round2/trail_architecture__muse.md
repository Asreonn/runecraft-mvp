# RuneCraft — Architecture Refactor Audit (trail follow-up)

Scope: follows `trails/runecraft_architecture_refactor_audit.md` (session `ses_d9f7e33f5ffeAfgTZ1XeAPSvRn`, no report written).
Every line below was re-opened in `game/` for this report; paths are relative to `game/`.
No execution was run (read-only audit); run-dependent claims are marked UNVERIFIED.
Findings already in `existing/architecture__muse.md` are listed only in the Overlap section.

## Summary table

| id | type | severity | title | file:line |
|---|---|---|---|---|
| N-01 | bug | P1 | Salvage victory bonus uses base-map tier, ignoring seal tier step and chosen start tier | scripts/game.gd:1610 |
| N-02 | spec mismatch | P1 | Salvage mana is re-priced at the current shop counter and modifiers, not 60% of what was paid | scripts/run_v3.gd:146 |
| N-03 | bug | P1 | Salvage ignores craft-table, craft-output and unplaced runes; they vanish at map transition | scripts/game.gd:1591 |
| N-04 | tangled | P2 | `wave_plan_count` classic formula disagrees with `campaign.schedule` for unmultiplied kinds; "without building the list" is false | scripts/game.gd:2018 |
| N-05 | tangled | P2 | Meta cluster dependency mesh: account↔slots inline-preload cycle plus scattered dynamic `load()` edges defeat the "0-cycle DAG" claim | scripts/meta/slots.gd:101 |
| N-06 | tangled | P2 | Dead/test-only surface survived two audits: empty per-frame `set_zoom`, test-only wrapper, declared-null HUD members, dead `randf` binding, callerless reset hooks | scripts/world/terrain_view.gd:580 |
| N-07 | bug | P2 | Perf trace tool serializes `enemy.stun_icd`, a member that no longer exists | tools/perf_v2_sandbox_trace.gd:50 |

Severity key (per brief): P0 = crash/softlock/save loss; P1 = wrong gameplay; P2 = minor.

---

## N-01 — Salvage victory bonus ignores seal/step and start tier (P1, bug)

`_v3_salvage` computes the map-victory bonus multiplier from the base map tier only:

- `scripts/game.gd:1610`: `var k := RunV3.tier(int(campaign.run.map_index))` — the two extra
  arguments default to 0 (`scripts/run_v3.gd:39`).
- The canonical predicate in the same file is `v3_tier()` (`scripts/game.gd:1451-1453`), which
  passes `seal_add` and `start_tier`. Every other tier-money payout uses it:
  champion money (`scripts/enemy_camps.gd:405`), structure rewards
  (`scripts/structures.gd:348`), event money (`scripts/events.gd:1453`).
- Spec: the victory bonus pays at "the same scale" as the other tier money
  (`docs/design/run_v3/BALANCE.md:136`); `money_mult(k) = 1 + 0.15·(k−1)`
  (`scripts/run_v3.gd:63-64`, `data/run_v3.json:69`).

**Concrete scenario.** Map 6 (base tier 7), seal with `tier_add = 1`, account start tier chosen
as 2: true tier is 10, `money_mult` should be 2.35; the code pays 1.9. The player loses
80 mana × 0.45 = 36 mana and 8 × 0.45 ≈ 4 stones of the victory bonus on that map, silently,
on every map cleared with a non-zero seal or start tier. Maximum case (seal +2, start tier up
to the data cap `max_start_tier: 10`, `data/run_v3.json:56`) is roughly half the bonus.

**Why tests did not catch it.** The salvage test builds its expectation with the same wrong
formula (`tests/test_run_v3_flow.gd:57`: `RunV3.tier(int(game.campaign.run.map_index))`), and
at that point in the test `seal_add` and `start_tier` are still 0 (the seal is applied at
`tests/test_run_v3_flow.gd:68`, after the salvage call at `:56`), so both formulas agree.
The Python balance model replicates the code rather than the spec and says so:
`tools/balance_calc/model.py:500-502` ("scripts/game.gd:1608 uses base map tier here, unlike
champion bonus"), so balance conclusions inherit the shortfall.

**Suggested fix.** `var k := v3_tier()` in `_v3_salvage`; mirror in
`tools/balance_calc/model.py:502` (`tier_of(index, tier_add)` with the run's seal+start step);
add a test that applies a seal and a start tier *before* calling `_v3_salvage` and asserts the
bonus at the full tier.

## N-02 — Salvage mana is re-priced at today's shop counter, not refunded at 60% of paid (P1, spec mismatch)

Design: "60% of the mana and stones **paid** for towers returns"
(`docs/design/run_v3/BALANCE.md:135`); the Godot header says the same
(`scripts/game.gd:1589-1590`, "a share of what it cost").

The stones half honours this: bodies carry a `paid` stamp
(`scripts/game.gd:1598`, `:1608`). The mana half does not. Each rune node is valued at its
*current* castle-shop assembly price (`scripts/run_v3.gd:145-152`,
`economy.rune_grade_cost`), and that price is a moving target:

- `rune_grade_cost` simulates buying from the live purchase counter
  (`scripts/economy.gd:70-81`), so it includes shop inflation `base × 1.09^k` capped at ×2.5
  (`data/rune_mechanics_v1.json:628-629`) over the 40-mana G1 base (`:561-564`).
- In run v3 the counter never decays within a map (`scripts/economy.gd:92-94`) and is cleared
  only at map start (`scripts/bazaar_v3.gd:1051`), so by map end it sits at its highest.
- It also applies *current* modifiers: artifact merchant price and the structures merchant
  modifier (`scripts/economy.gd:59`) — a road curse or discount active at map end changes the
  payout for runes bought months earlier under different terms.

**Concrete scenario.** Buy a G1 fire rune for 40 mana (counter 0). Buy eleven more fire runes
over the map (counter reaches the ×2.5 cap, price 100). At map end the first rune — paid
40 — salvages for 60, i.e. 150% back, while a rune bought from a pack for 0 mana also pays
out 60. Conversely, runes bought at a discount salvage at the undiscounted end-of-map price
only if the discount has lapsed. The payout is a function of shopping history and end-of-map
state, not of money spent, and the Python model mirrors it (`tools/balance_calc/model.py:503-504`
sums `rune_build_cost(..., buys)` at the final counter), so the wallet simulation bakes the
same windfall in.

**Suggested fix.** Either record paid mana on items the way stones record `paid`
(at buy/socket/combine, `scripts/game.gd:1598` precedent) and salvage 60% of that, or amend
`docs/design/run_v3/BALANCE.md:135` and the `_v3_salvage` header to state the assembly-price
rule deliberately and cap the payout at the recorded price where one exists. Update
`tools/balance_calc/model.py:503` to match whichever rule is chosen.

## N-03 — Salvage misses craft-table, craft-output and unplaced runes; they vanish (P1, bug)

`_v3_salvage` (`scripts/game.gd:1591-1618`) iterates exactly three pockets: towers (`:1595`),
inventory (`:1605-1606`) and armory bodies (`:1607-1608`). Three further pockets hold real,
paid-for runes and are cleared without compensation by `_clear_run`
(`scripts/game.gd:3120-3121`), which runs inside `rebuild_map` after the salvage has already
happened (`scripts/game.gd:1344`):

1. **Craft table.** `set_base` removes the rune from inventory (`scripts/rune_store.gd:400`)
   into `game.craft.base`; `add_pending` does the same for donors (`:523-524`).
   `_table_items()` enumerates base + root replacement + pending donors
   (`scripts/rune_store.gd:373-382`). None are salvaged.
2. **Craft output.** A finished craft waits in `game.craft.output` until taken
   (`scripts/rune_store.gd:707-713`); graft/combine fees already paid. Not salvaged, and not
   part of `_table_items()` either.
3. **Unplaced runes.** Load overflow is parked in `game.unplaced_runes`
   (`scripts/save_system.gd:548-553`); save restore also parks tower runes that fit nowhere
   into craft output/base/unplaced (`scripts/save_system.gd:587-594`) under the explicit rule
   "owned items must never disappear". At a v3 map transition they disappear anyway.

**Concrete scenario.** Final wave cleared while a G3 rune sits on the craft table as base
with two donors pending (a normal mid-craft state during the build phase;
`complete_map` only refuses while a *structures* panel is open, `scripts/game.gd:1309`).
`_next_map` salvages towers/inventory/armory, then `_clear_run` nulls the craft dict and the
unplaced list. The G3 rune and both donors — easily several hundred mana of shop value —
return nothing, while the same runes one pocket over (inventory) would have paid 60%.

A fourth pocket, a paid-but-unopened merchant pack (`merchants.pending`,
`scripts/merchants.gd:23`, set at `:909`/`:942`, cleared at `scripts/game.gd:3087`), is
cleared the same way; whether the pack stage can be open at `complete_map` is **UNVERIFIED**
(no execution), so it is not counted as proven here.

**Suggested fix.** In `_v3_salvage`, add `RunV3.rune_value` over
`store._table_items()`, `game.craft.output` (if non-null) and `game.unplaced_runes` before
the clear. Extend `tests/test_run_v3_flow.gd`'s salvage section (`:36-62`, which covers only
tower + inventory + armory) with table/output/unplaced fixtures.

## N-04 — `wave_plan_count` disagrees with the classic schedule; its header claim is false (P2, tangled)

`wave_plan_count` (`scripts/game.gd:2017-2021`) promises "Same count as wave_plan(n).size(),
without building the list." Both halves fail outside the shipped spec mode:

- For roads/camp-template/v2 waves it *does* build the list: `wave_schedule(n)[0].size()`
  (`:2020`).
- For the classic branch it uses the closed form
  `roundi(army_base_count(n) * campaign.multiplier(n, "count")) + boss`,
  but the classic schedule (`scripts/game.gd:1895-1933`) feeds its kinds through
  `campaign.schedule`, which treats `boss/mage/shielded/support` as unmultiplied
  pass-through kinds (`scripts/world/campaign.gd:43-54`, `UNMULT_KINDS` at `:44`).
  The shipped spec's own army sequences contain `support`
  (`data/rune_mechanics_v1.json:5312`, `:5330`, `:5345`, `:5362`), so for any wave where
  `multiplier(n, "count")` ≠ 1 the closed form overcounts by roughly
  `support_count × (mult − 1)`.

The shipped spec enables both template flags (`data/rune_mechanics_v1.json:5374-5375`), so
the divergence is currently latent — but it is exactly the branch a fixture spec or tool
spec copy would hit, and army probes use this function as ground truth for wave completion
(`tools/army_cpu_probe.gd:73-85`: `complete` requires `killed + leaked == wave_plan_count(n)`,
else the probe quits with code 3). A count that cannot match the spawned total makes such
probes fail (or, worse, be "fixed" by tuning the planner to the wrong number).

**Suggested fix.** Make `wave_plan_count` share the schedule's arithmetic: count multiplied
kinds and pass-through kinds separately in the classic branch (or simply return
`wave_schedule(n)[0].size()` in all branches and delete the misleading comment). Add a parity
check `wave_plan_count(n) == wave_plan(n).size()` across modes and waves to the army tests.

## N-05 — Meta cluster dependency mesh breaks the documented zero-cycle DAG (P2, tangled)

`docs/REFACTORING_AUDIT.md:28` claims all 130 runtime files form a strict DAG with 0 circular
SCCs, "verified by Tarjan SCC analysis", and its table (`:32-36`) lists the account/unlocks
cycle as resolved. The successor meta cluster (post-dates that audit) reintroduces cycles
through *inline* `preload()` calls inside function bodies and dynamic `load()` calls, neither
of which a const-preload-only scan sees:

- `scripts/meta/account.gd:47` and `:62` inline-preload `slots.gd`;
  `scripts/meta/slots.gd:101`, `:137`, `:145`, `:151` inline-preload `account.gd`.
  account ↔ slots is a mutual preload SCC.
- `scripts/meta/tree_engine.gd:17-18` preloads account + progression;
  `scripts/unlocks.gd:100` reaches tree_engine only via `load()`, and
  `scripts/meta/faith_tree.gd:201`, `:208` uses `load()` for progression/tree_engine while
  the same file preloads progression inline at `:96` — two styles for one edge.
- `scripts/unlocks.gd:59`, `:66` (and `:341`) instantiate *themselves* via
  `load("res://scripts/unlocks.gd").new()` instead of `new()`.

**Concrete scenario.** Any future const-preload added along these edges (e.g. slots needing
an account static at class level) turns a working dynamic edge into a cyclic-preload error
in Godot, discoverable only at boot. Load order is currently saved by Godot tolerating the
cycle for static calls — **UNVERIFIED** by execution in this audit; the edge set itself is
verified above. This upgrades the existing report's "0 cycles UNVERIFIED" (its TG4) to a
concrete counterexample for the full edge set (const + inline preload + `load()`).

**Suggested fix.** Break account↔slots by extracting the pure path-resolution helpers
(`at()`, `root()`) into a leaf both can preload, leaving profile switching (which calls
account) in slots only. Replace self-`load()` with `new()`, and pick one style
(preload-at-top) for the tree_engine/progression edges. Add the SCC check over *all*
preload/load edges to acceptance so the DAG claim is continuously true.

## N-06 — Dead/test-only surface survived two audits (P2, tangled)

The November audit's deletions mostly held (`structures.reset_data`,
`fog_view._level_of`, `vfx.DISC_SHADER`, `combat.dot_threshold_at` are gone, as claimed in
`docs/reports/2026-11-25_27/04_kod_denetimi_ve_performans.md:15`; whole-`*.gd` grep finds no
definitions). The following did not get deleted and are still live surface:

- `terrain_view.set_zoom` is an empty compatibility hook (`scripts/world/terrain_view.gd:580-581`)
  called **every frame** from `world_runtime.process`
  (`scripts/world/world_runtime.gd:110`) — flagged as D6 in November, still present.
- `world_builder.prop_position` (`scripts/world_builder.gd:59-60`) is a one-line forwarder
  with no runtime caller; its only callers are tests (`tests/test_decor.gd:120-121`, grep).
- HUD declares `panel_handle`, `craft_scroll` (guarded dead branch at `ui/hud.gd:934-937`)
  and `rune_shop_scroll` (`ui/hud.gd:60-63`); grep of `ui/` finds no assignment anywhere,
  and the tests asserting their nullness (`tests/test_qol.gd:128`, `tests/ui/run_ui.gd:274`)
  exist because the members do. The test verifies the absence of the thing by keeping the thing.
- `var unused_roll := randf()` (`scripts/vfx.gd:433`) is a dead binding; the comment
  (`:428-433`) correctly says the *draw* must stay for seeded replay — only the binding is dead.
- Three reset hooks have no caller in any `*.gd` (whole-game grep: definitions only):
  `events.reset_data` (`scripts/events.gd:54-55`), `artifacts.reset_catalog`
  (`scripts/artifacts.gd:34-35`), `unlocks.cap_item` (`scripts/unlocks.gd:249-253`).
  They advertise a cache-reset capability that tooling cannot rely on being wired.

**Suggested fix.** Delete the dead binding (keep `randf()` bare), the empty `set_zoom` and
its per-frame call, and the `prop_position` wrapper (tests call `GridCoords` directly);
remove the three HUD members and update the three null-asserting tests to assert the
*absence of scroll containers* structurally instead. Either wire the reset hooks into the
data-override/test path or delete them; do not keep a third category of "public API nobody
calls" (the November audit already removed `packs.reset_data` for this reason).

## N-07 — Perf trace tool reads a removed enemy member (P2, bug)

`tools/perf_v2_sandbox_trace.gd:48-50` serializes each enemy including `enemy.stun_icd`.
No such member exists on the enemy script: `scripts/enemy.gd` has `stun_until`
(`scripts/enemy.gd:186`, grep) and grep finds no `stun_icd` anywhere in `scripts/`.
The stun-ICD concept was removed with the E02 rework (artifact echo now gates on
`ctx.gen`/`budget`, `scripts/artifact_effects.gd:131-133`), but the trace tool — whose whole
job is byte-stable state hashing across trees (`tools/perf_v2_sandbox_trace.gd:1-3`) — was
not updated. With any enemy alive, the `_process` serialization (`:43-61`) hits an invalid
member access; whether that surface as a parse error (loop variable is typed `Node`, `:48`)
or a runtime error is **UNVERIFIED** without execution. The November cleanup already removed
this tool's other stale read (`tower.blood_oath`, `docs/reports/2026-11-25_27/…:15`), so
this is the same class of rot, missed once.

**Suggested fix.** Drop `enemy.stun_icd` from the hashed row (statuses are already hashed via
`enemy.st` at `:50`), and add a compile check of `tools/` scripts to the acceptance run so
tools cannot silently rot against the runtime API.

---

## Overlap (already in existing/architecture__muse.md; trail re-suspected, verified consistent, not re-reported)

- A-01/A-04 — menu keyed on process-static `new_runs_v3` (8 reads in `ui/meta_menu.gd`, incl. `:1396`); trail's `RunV3.active|roads_v1` grep lands on the same sites.
- A-02/A-03 — ledger-only event effects and dead curses (`scripts/events.gd` tail, `data/events_v1.json`); trail's merchants/bazaar grep covers the same consumers.
- A-11/S5 — crit twin hash/algebra divergence (`rules/python/crit.py:26-38` vs `scripts/crit.gd`); re-verified, unchanged.
- A-12/A-13 — `game.gd` god object and untyped `game.` duck-typing; trail's `game\.` greps over `structures.gd`/`ui/` and the 100 `preload` hits in `game.gd` are the same evidence.
- A-14 — static flag soup; trail's `chosen_class`/`test_legacy_rebuild`/`legacy_body_hit` greps are instances (tools set `game.chosen_class` directly; `scripts/world/terrain_view.gd:18` test static; `scripts/bodies.gd:28` measurement static).
- A-15/A-16 — legacy world/merchants/passive generations (`buy_base_tower` compat at `scripts/game.gd:2422-2429`, `try_build` bot path at `:2438-2454`); trail's passive greps match.
- A-17 — asymmetric Godot↔Python twin split; trail's twin greps in `scripts/` and `rules/python/` produced the same pair list.
- A-21 — i18n→artifacts dynamic `load()` (`ui/i18n.gd:54`, `:60`) against artifacts' preload (`scripts/artifacts.gd:8`); see Disagreements on its cost framing.
- A-22 — dead compat API (`ledger_mult`/`ledger_take`, bazaar `_ledger_mult`, Godot `no_spread_gen`); N-06 extends the verified-no-caller set, and Disagreements extends `no_spread_gen` to Python.
- A-23/A-10/S8 — save v1–v14 vs v11 header, DECISIONS date, CODEMAP drift; trail's save-codec reads match.
- A-24 — REFACTORING_AUDIT regrowth (`game.gd`/`vfx.gd` out-of-scope pair); `packs.reset_data` absence re-verified (grep: no `reset` in `scripts/packs.gd`).
- A-28 — world-gen `{}` failure return (`scripts/world/world_gen.gd:28`); note a second early return at `:34` for undersized spans, same exposure class.
- TG4 — no dependency-graph regression test; N-05 supplies the concrete cycle the test should catch.

## Disagreements

**D1 — A-22 understates `no_spread_gen`: the Python copy is equally dead.**
Existing A-22 lists "Godot `combat.no_spread_gen` (no Godot callers found)" as dead compat,
implying the Python twin is the live parity consumer that `docs/REFACTORING_AUDIT.md:77`
cites as its keep-reason ("Python parity"). Verified: `no_spread_gen` has exactly one match
in `rules/python/` — its definition (`rules/python/sim.py:3472-3473`) — and none in
`tests/`; both engines' tests assert `gen_limit` instead
(`tests/python/test_mechanics_v3.py:216`, `tests/test_mechanics_v2.gd:45`).
Both functions return `UNLIMITED` (`scripts/combat.gd:392-397`, `rules/python/sim.py:3468-3473`).
The parity-keep rationale is therefore hollow in both engines; delete both copies (keep
`gen_limit`, which is the tested API), or record a real caller. The dead-code conclusion of
A-22 is right; its scope is half the actual surface.

**D2 — A-21's per-call cost framing is overstated; the direction problem stands.**
Existing A-21/R6 describe i18n `load("res://scripts/artifacts.gd")` "per artifact-string
call" as triggering catalog merges as a side effect. The code shows the merge is guarded:
`artifacts.data()` only loads/merges when `_data.is_empty()`
(`scripts/artifacts.gd:22-28`), after which `i18n.t()` (`ui/i18n.gd:54`) is a cached-resource
lookup plus a dictionary read. (Godot's resource cache making repeat `load()` cheap is engine
behaviour — UNVERIFIED by execution here, but the in-code cache guard is verified.)
So the repeated-call cost is minor; the real defect is dependency direction (i18n → artifacts
→ i18n preload at `scripts/artifacts.gd:8`), which R6's fix still addresses. Severity P2 either way.

No other finding in `existing/architecture__muse.md` was contradicted: spot re-verification
of A-01 line sites, A-14's runner reset list (`tests/run_all.gd:79-90`, twelve statics, no
`new_runs_v3` reset), A-24's `packs.reset_data` absence, and the S5 crit lines all matched
the current copy.

REPORT COMPLETE
