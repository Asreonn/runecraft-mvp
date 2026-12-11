# RuneCraft — Run flow v3 (trail follow-up audit)

Scope: follows `trails/runecraft_run_flow_v3_audit.md` (run start → tiers/seals → waves →
double wave → boss → map/run end → saves). Every suspect search in the trail was re-opened
in the current `game/` copy and re-verified; claims cite a `file:line` actually opened.
This copy already contains several 10 Dec fixes listed in `existing/README.md`; where the
first report (`existing/run_flow__muse.md`) is outdated by those fixes, that is recorded
under **Disagreements**, not re-reported as new. New findings below are not in
`existing/run_flow__muse.md`; overlaps are one line each in **Overlap**.

## Summary table (new findings)

| id | type | severity | title | file:line |
|---|---|---|---|---|
| TF-01 | bug | P0 | `shield_escort` seal softlocks the champion wave when the camp composition caps shielded at 0 | game/scripts/enemy_camps.gd:334 |
| TF-02 | spec mismatch | P1 | `bazaar_closed` seal flag has no consumer; castle stall and travelling merchants stay open | game/data/run_v3.json:365 |
| TF-03 | bug | P1 | Castle-HP ledger deltas are write-only: whole-run event buff evaporates on reload/next map; curse delta never applies | game/scripts/events.gd:701 |
| TF-04 | spec mismatch | P1 | Paid event/pack ledger axes (`kill_mana`, `faith_gain`, `seal_preview`, most pack curses) have no consumer | game/data/events_v1.json:304 |
| TF-05 | bug | P1 | Quitting before the first save/autosave orphans `active_run`: faith tree locked with no playable save to settle | game/scripts/meta/progression.gd:129 |
| TF-06 | bug | P2 | 5× speed is unreachable in run v3: faith-tree unlocks never grant the `speed5` feature | game/scripts/game.gd:2935 |
| TF-07 | spec mismatch | P2 | `bestiary.hp_override` (fast 0.6) is never read; fast enemies keep the classic 0.55 HP ratio | game/data/run_v3.json:230 |
| TF-08 | test gap | P2 | No live test spawns a shield-escort wave, closes a bazaar, reloads a castle ledger buff, or builds a v3 speed5 profile | game/tests/test_v3_seals.gd:170 |

Severity key (task rubric): **P0** = crash / softlock / save loss; **P1** = wrong gameplay;
**P2** = minor.

---

## TF-01 — P0 bug: shield-escort seal can softlock a run

**Scenario.** Take the `shield_escort` seal for map 2 (camp + fortress,
`game/data/run_v3.json:17`) or any normal map whose first camp archetype's seeded
composition is `swarm` or `raiders`. On that camp's champion wave the two inserted
shielded escorts never spawn, the spawn stream head never advances, and the wave can
never finish. Loading the pre-wave autosave reproduces the same composition, so the run
must be abandoned.

**Evidence.**

- The seal inserts 2 `shielded` immediately before every champion without consulting
  spawn caps: `game/scripts/enemy_camps.gd:334`. Data: `game/data/run_v3.json:348`.
- Spawn admission caps `shielded` by the camp composition:
  `game/scripts/game.gd:2025` (`cap = compositions[profile].caps.get(kind, 0)`).
  `swarm` and `raiders` both set `"shielded": 0`
  (`game/data/camps_v2.json:83`, `game/data/camps_v2.json:108`); ordinary generation
  respects caps (`game/scripts/camp_threat.gd:209`), but the seal insert bypasses
  generation entirely.
- Compositions are seeded per camp from the archetype's profile list
  (`game/scripts/world/strip_net.gd:54`); `camp` includes `swarm`/`raiders`
  (`game/data/camps_v2.json:21`), `outpost` likewise (`game/data/camps_v2.json:7`).
- With room 0, `_spawn_rank` reduces the rank count to 0, spawns nothing, and retries
  next frame forever (`game/scripts/game.gd:1230`, `game/scripts/game.gd:1265`); the
  head troop is never popped, so everything queued behind it (including the champion)
  never spawns.
- Distinction: cap 1 (`distributed`, `game/data/camps_v2.json:162`) only delays the
  second escort until the first dies or leaks — playable. Cap 0 is permanent.
- The existing seal test only counts troops in the generated army and never spawns
  them (`game/tests/test_v3_seals.gd:170`).

Note: this is already recorded as enemies-audit E01 in `existing/README.md`; it is not
in `existing/run_flow__muse.md`, hence its inclusion here.

**Suggested fix.** Exempt seal escorts from the composition cap: in
`special_spawn_room` (`game/scripts/game.gd:2025`) return `lanes.COUNT` for `shielded`
when the active seal mods contain `shield_escort` (read via
`RunV3.seal_has`), or raise the cap to `escort_count` in the virtual composition used
by `_v3_armies`. Add a live spawn test (see TF-08).

## TF-02 — P1 spec mismatch: `bazaar_closed` seal does nothing

**Scenario.** Choose a seal containing `bazaar_closed` for the next map. The card
promises "castle stall and travelling merchants are closed"
(`game/scripts/locale/en.json:3731`; keyword text `game/ui/keyword_text.gd:151`).
The castle stall sells normally, visitors arrive and set up booths, and residents
keep trading — the player paid the difficulty (+reward) for a downside that never
happens.

**Evidence.**

- Data carries only a flag: `"bazaar_closed": {"reward": 0.2, "flag": "bazaar_closed"}`
  (`game/data/run_v3.json:365`). A grep of `bazaar_closed` across `game/scripts/` and
  `game/ui/` finds only the keyword text and the decision icon
  (`game/ui/structure_decision.gd:1056`) — no consumer.
- The bazaar gate checks only run-v3 activity and the tutorial/guide gate
  (`game/scripts/bazaar_v3.gd:514`, `game/scripts/bazaar_v3.gd:904`); neither reads
  `seal_mods`. Map start unconditionally arrives visitors
  (`game/scripts/bazaar_v3.gd:1058`) and castle-court booths are built from them
  (`game/scripts/castle_court.gd:171`).

**Suggested fix.** Gate on `RunV3.seal_has(seal_mods, "bazaar_closed")`: `on_map_start`
skips arrivals/restocks-or-closes residents per the text ("castle stall and travelling
merchants"), `catalogue()`/`visiting_merchants()` return empty on a closed map, and buy
functions refuse. Booths then vanish automatically via `v3_merchants()`.

## TF-03 — P1 bug: castle-HP ledger deltas evaporate (or never apply)

**Scenario A (paid buff lost).** Stonemasons card: pay 8 stones for
`castle_max_hp_run +3` (`game/data/events_v1.json:343` card, `:348` effect; outcome
text "Castle max HP +3 (whole run)", `game/scripts/locale/en.json:3427`). The +3
applies immediately (`game/scripts/events.gd:701`) and a ledger entry with
`maps_left = -1` is kept forever (`game/scripts/events.gd:365`). But every later
recompute of castle max ignores the ledger: `V3Artifacts.castle_max_hp` sums only
seal/Blood-Oath/faith bonus (`game/scripts/v3_artifacts.gd:159`),
`Artifacts._sync_castle` uses exactly that (`game/scripts/artifacts.gd:308`), save
load recomputes then clamps (`game/scripts/save_system.gd:562`,
`game/scripts/artifacts.gd:692` via restore), and map transition re-applies the seal
formula (`game/scripts/game.gd:1566`) before refilling
(`game/scripts/game.gd:1409`). Result: the +3 lasts only until the next reload or map
change; the ledger entry persists as dead weight.

**Scenario B (temp variant).** `castle_hp` with `temp_max` behaves the same way
(`game/scripts/events.gd:689`): lost on any mid-map reload, and the map-end "revert"
(`game/scripts/events.gd:384`) subtracts from a max that the seal recompute then
overwrites anyway.

**Scenario C (curse never applies).** The `fragile_throne` pack/event curse is a
ledger delta of −4 (`game/data/merchants_v3.json:266`; text
`game/scripts/locale/en.json:3231`). Nothing consumes delta entries:
`ledger_mult` only multiplies `mult` params (`game/scripts/events.gd:343`), and
`castle_max_hp` never reads the ledger — so the curse is free.

**Suggested fix.** Make `V3Artifacts.castle_max_hp` the single authority: base
(seal/Blood Oath) + faith bonus + Σ ledger `castle_max_hp_run` deltas + Σ active
`castle_max_temp` deltas + Σ `castle_max_hp` curse deltas; delete the manual
immediate-add/revert in `events.gd` to avoid double counting.

## TF-04 — P1 spec mismatch: paid ledger axes with no consumer

**Scenario.** Several castle-letter cards charge the player for ledger effects that
no system ever reads:

- Festival: pay 50 mana for `map_buff kill_mana ×1.3, maps 1`
  (`game/data/events_v1.json:298`); outcome line "kill mana +30%"
  (`game/scripts/locale/en.json:3451`). Kill mana is computed at
  `game/scripts/game.gd:2179` with no ledger term.
- Prophecy: pay 20 mana for `seal_preview +1 choice` plus
  `faith faith_gain ×1.25 starts_next_map` (`game/data/events_v1.json:1021`). Seal
  offers are always exactly the two from `roll_seals`
  (`game/scripts/run_v3.gd:286`, stored at `game/scripts/game.gd:1546`); faith is
  granted per kill at `game/scripts/enemy_camps.gd:366` with no ledger term.
- Pack curses: `heavy_magic graft_fee ×1.25`, `dry_spring wave_clear_mana ×0.8`,
  `hungry_crown champion_reward ×0.5`, `thin_stock catalogue_lines −2`,
  `night_blindness tower_range −0.5`, `bloody_road champion_leak_base +1`
  (`game/data/merchants_v3.json:255`; promised texts
  `game/scripts/locale/en.json:3229`). None of these axes is read anywhere in
  `scripts/` (grep per axis string). The only ledger consumers in the game are
  `shop_price` and `traveling_merchant_price` in the bazaar
  (`game/scripts/bazaar_v3.gd:448`, `game/scripts/bazaar_v3.gd:455`, via
  `game/scripts/bazaar_v3.gd:535`); greed therefore works, the other seven curses
  do not.
- The same applies to the remaining event axes in `game/data/events_v1.json`
  (`mana_gain`, `stones_gain`, `tower_price_growth`, `rune_power`, `burn_damage`,
  `next_champion_hp`, `champion_leak_base`, `alchemy_exchange`,
  `upgraded_rune_tower_speed`, `catalogue_lines`, `tower_range` — grep found no
  `ledger_mult`/axis reader outside `events.gd`'s own text generation at
  `game/scripts/events.gd:1610`).

The engine header acknowledges deferred systems
(`game/scripts/events.gd:15`, `LEDGER_ONLY_TYPES`), but the cards already charge
costs and promise outcomes, so this is wrong gameplay today, not a TODO.

**Suggested fix.** Wire each axis at its payout site (`kill_mana` →
`game.gd:2179`, `faith_gain` → `enemy_camps.gd:366`, `wave_clear_mana` →
`game.gd:1664`, `champion_reward` → `enemy_camps.gd:403`, `graft_fee` →
`game.gd:3452`, `tower_range` → `game/scripts/tower.gd:293`, `champion_leak_base` →
`game/scripts/game.gd:1106`, `seal_preview` → offer count in `v3_seal_offers`), or
remove the effects and their outcome lines until the systems exist.

## TF-05 — P1 bug: quitting before the first save orphans `active_run`

**Scenario.** Start a new run v3 run (new `run_id` minted at
`game/scripts/game.gd:370`), then quit before any save exists for it — e.g. menu
Quit during wave-1 preparation, or closing the window/app at the start-tier/start-
relic panel. `begin_run` has already persisted `active_run`
(`game/scripts/meta/progression.gd:129`; called at `game/scripts/game.gd:407`), but
the first autosave is only written after the first cleared wave
(`game/scripts/game.gd:1299`; `game/scripts/save_system.gd:224`) and a manual save
requires the pause menu (`game/ui/hud_pages.gd:111`). On relaunch no save blob
carries the new run id, Continue is disabled
(`game/ui/meta_menu.gd:320`, `_run_playable` at `game/ui/meta_menu.gd:545`), and the
faith tree stays read-only (`game/scripts/meta/faith_tree.gd:79`,
`game/scripts/meta/faith_tree.gd:95`) with no end-run control in the v3 tree view
(menu instantiates `faith_tree_view` at `game/ui/meta_menu.gd:198`). The only escape
is starting another run and losing/abandoning it to settle.

**Evidence.** Menu Quit quits directly with no save
(`game/ui/hud_pages.gd:138`); Main-menu exit does save first
(`game/scripts/game.gd:3077`), which is why only the quit/crash paths orphan.
`_saved_run` falls back to the newest manual blob even when not playable
(`game/ui/meta_menu.gd:517`), but that blob belongs to the previous (already final)
run, so it cannot settle the orphan.

**Suggested fix.** Two cheap guards: (a) write an initial autosave once the
start-tier/start-relic panels close (first build-phase entry), and (b) on menu
open, clear/`settle_saved_blob(..., "abandoned")` an `active_run` whose id has no
playable save blob.

## TF-06 — P2 bug: 5× speed unreachable in run v3

**Scenario.** In a fresh run v3 profile the HUD 5× key never appears and the
`speed5` hotkey does nothing, permanently — there is no faith-tree node to buy it
with, and a player who owned the old Grace node loses it when migrating to v3.

**Evidence.** `speed5_open()` requires the `speed5` feature
(`game/scripts/game.gd:2935`); `set_speed` silently refuses above 3× without it
(`game/scripts/game.gd:2927`); the HUD button is visible only when open
(`game/ui/hud_status.gd:165`). Fresh v3 runs take unlocks from
`FaithTree.build_unlocks` (`game/scripts/game.gd:398`), whose match has no
`feature` case (`game/scripts/meta/faith_tree.gd:164` handles rune_family/body/
body_group/cap/merchant/map_element/event_group only) over a starting snapshot with
no features (`game/data/unlocks_v1.json:5`). The only `speed5` grant in data is the
old Grace node `GF_speed5` (`game/data/meta/grace_v3.json:2943`), used only by
non-v3 runs (`game/scripts/game.gd:403`); faith migration only mirrors mechanic
unlocks (`game/scripts/meta/faith_tree.gd:211`). Tests mask this by injecting
`features["speed5"] = true` directly (`game/tests/test_spec_v3_effects.gd:245`).
Model A promises speeds 1×/2×/3×/5× (`game/docs/DECISIONS.md:2759`).

**Suggested fix.** Decide the v3 source: add a faith-tree feature/mechanic node for
5× (and a `feature` case in `build_unlocks` + migration mirror), or grant `speed5`
unconditionally in `build_unlocks`. Either way add a v3-profile test (TF-08).

## TF-07 — P2 spec mismatch: `hp_override` for fast enemies is unwired

**Scenario.** BALANCE specifies fast HP 0.6, raised from the classic 0.55 so runners
survive one hit (`game/docs/design/run_v3/BALANCE.md:56`), and `data/run_v3.json`
carries `"hp_override": {"fast": 0.6}` (`game/data/run_v3.json:230`). No code in
`scripts/` reads `hp_override` (grep: only the data key). Live HP comes from the
classic spec table (`game/data/rune_mechanics_v1.json:5761`, hp 0.55) merged over
defaults (`game/scripts/enemy.gd:112`) into `scaled_stats`
(`game/scripts/enemy.gd:350`), so every fast enemy in run v3 has ≈8% less HP than
spec — most visible exactly in the `fast_swarm` seal and the soft opening, which are
built from fast units.

**Suggested fix.** Apply the override at spawn for active v3 runs (in `_spawn` after
setup, scale `max_hp`/`hp` by `override / t.hp`), or fold 0.6 into the v3 threat/HP
path in `scaled_stats` when the run is v3. Add a spawn-HP assertion.

## TF-08 — P2 test gap: the new findings above have no live coverage

- Shield escort: `game/tests/test_v3_seals.gd:170` counts shielded in generated
  armies (incl. seed 31 composition luck) but never runs `_spawn_rank`; add a live
  spawn-to-completion test on a cap-0 composition (`swarm`/`raiders`).
- `bazaar_closed`: no test — grep of `game/tests/` finds the keyword only in
  `game/tests/test_playtest_1209_ui.gd:63` (text list). Add: seal with the flag →
  catalogue/visitors empty, booths absent.
- Castle ledger: no save/load or map-transition test for `castle_max_hp_run` /
  `castle_max_temp` / `fragile_throne` deltas.
- Speed5: tests inject the feature (`game/tests/test_spec_v3_effects.gd:245`,
  `game/tests/test_player_turn.gd:68`); add a fresh v3-profile assertion
  (`build_unlocks(account)` → `speed5_open()` matches the design decision in TF-06).
- Orphan `active_run`: add a menu test — account with `active_run` set and no save
  blob for that id → tree unlocked (after the TF-05 fix) or Continue offered.

---

## Overlap (already in existing/run_flow__muse.md — one line each)

- RUN-01: won run never settled — **fixed in this copy** (see Disagreements).
- RUN-02: pre-wave save reload replays wave for fresh Faith/bestiary — still present.
- RUN-03: `run_v3.json` wave-clear/kill-mana/stones numbers unwired — still present.
- RUN-04: tower price/sell refund from roads economy — partly superseded (see Disagreements).
- RUN-05: seal reward applied to Faith only — **partly fixed** (see Disagreements).
- RUN-06: seal panel tier adds previous map's seal tier (`game/scripts/structures.gd:281`) — still present.
- RUN-07: tier `armor_add` defined, never applied — still present.
- RUN-08: salvage bonus tier ignores seal/start tier (`game/scripts/game.gd:1610`) — still present.
- RUN-09: champion HP/escorts from `camps_v2.json`, warlord escort missing — still present.
- RUN-10: double-wave W1 spawns with W2 wave number — still present (`game/scripts/game.gd:2067`).
- RUN-11: strip saves regenerate from current template list — partly mitigated by `gen` (see Disagreements).
- RUN-12: mid-map Crystal/Heights patches vanish on reload — still present.
- RUN-13: Faith/bestiary persisted only incidentally — still present.
- RUN-14: `faith.record_bonus` has no reader — still present.
- RUN-15: soft opening lasts until first map win, not first run — still present.
- RUN-16: run-end screen record / Faith-level wording — still present.
- RUN-17: seal texts vs combos (`castle15`, `double_champion` under `two_entries`) — still present.
- RUN-18: tier keyword/start-tier text omissions — still present.
- RUN-19: legacy countdown assigned three ways under manual start — still present.
- RUN-20: v3 director-camp save validation unreachable — still present.
- RUN-21: events read shadow tier key `seal_tier_add` — still present.
- RUN-22: duplicated constants/formulas (double bonus, gate cost, castle-max ×3) — still present.
- RUN-23: economy/seal tests assert helpers/actual formulas — still present (extended by TF-08).

## Disagreements

The first report was written against an earlier copy; several of its findings are
wrong **as present-tense claims about this copy** (fixes landed 10 Dec, per
`existing/README.md`). Evidence below; residuals are noted so the fixes are not
over-credited.

1. **RUN-01 is fixed.** `complete_map` now calls `settle_run("won")`
   (`game/scripts/game.gd:1319`); `"won"` is in `settlement.final_reasons`
   (`game/data/meta/progression_v1.json:92`); settling marks the run final and
   clears `active_run` (`game/scripts/meta/progression.gd:112`,
   `game/scripts/meta/progression.gd:118`); `_run_playable` rejects final runs
   (`game/ui/meta_menu.gd:545`). Scenarios A (tree lock), B (Continue loop) and C
   (Replay drops kills — kills are settled before `show_end`,
   `game/scripts/game.gd:1319`) no longer reproduce.
2. **RUN-05 is half-fixed.** Kill mana **and** kill stones now multiply by
   `seal_mult` (`game/scripts/game.gd:2178`, applied at `:2179` and `:2182`), so
   "kill mana/stones never multiply" is false in this copy. Residuals: wave-clear
   reward still excludes it (`game/scripts/game.gd:1280` applies only the double
   mult; `wave_clear_reward` at `game/scripts/game.gd:1664` has no seal term),
   champion money excludes it (`game/scripts/enemy_camps.gd:405` is tier × spoils
   only), and the BALANCE §8 relic-rarity component (`game/docs/design/run_v3/BALANCE.md:242`)
   has no seal term in artifact rolls (`game/scripts/v3_artifacts.gd:741`).
3. **RUN-11 is partly mitigated, not solved.** A generator version now exists:
   `v3_map` carries `"gen": 2` for new maps (`game/scripts/game.gd:1429`) and the
   river builder branches on it (`game/scripts/world/strip_gen.gd:151`), so pre-fix
   saves (gen 1 default) keep straight rivers. But the resolved template is still
   not frozen in the save (`v3_map_modifier`, `game/scripts/game.gd:1422`, has no
   `template` key) and is re-derived from the current template list
   (`game/scripts/world/strip_gen.gd:395`); appending/reordering templates in
   `map_v3.json` still changes every regenerated saved map. The muse core claim
   stands; only "no generator version is frozen" is outdated.
4. **RUN-04 is partly superseded.** Castle-body purchases now charge the bazaar
   price (single source): `castle_body_price` delegates to
   `merchants.v3_castle_body_price` (`game/scripts/game.gd:2382`, decision at
   `game/docs/DECISIONS.md:3118`). What remains of RUN-04: the `try_build` placement
   path and the sell-refund rebuild price still come from the roads economy
   (`game/scripts/game.gd:2272`, `game/scripts/economy.gd:170` with the 0.5 default
   vs `sell_refund 0.6` at `game/data/run_v3.json:290`).

## Checked, no issue (trail suspects resolved)

- **Save during a modal (muse UNVERIFIED): unreachable.** Keyboard input is consumed
  while a structure decision is visible (`game/ui/hud.gd:1013`) and `open_menu`
  itself returns early in that state (`game/ui/hud.gd:1203`); seal/start-tier/
  start-relic decisions are uncancellable (`game/scripts/structures.gd:1252`).
- **`no_terrain` seal: enforced.** River, plateaus, crystal ridge, map elements and
  forest edge are all skipped under the flag
  (`game/scripts/world/strip_gen.gd:66`, `:144`, `:179`, `:280`, `:285`, `:334`).
- **Double-wave eligibility matches the binding decision**
  (`game/docs/DECISIONS.md:3019`): boss maps excluded, final attacks excluded,
  camp-disjoint plans required (`game/scripts/game.gd:1510`). (The comment at
  `game/scripts/game.gd:1496` still says "W4+W5" — stale text only.)
- **Intro accounting:** the intro kind is chosen once per map and stored
  (`game/scripts/enemy_camps.gd:237`), replaced into exactly one W2 troop
  (`game/scripts/enemy_camps.gd:279`), and `max_new_per_map = 1` is structural
  rather than read from data — no bug found there beyond RUN-15 (overlap).

REPORT COMPLETE
