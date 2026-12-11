# RuneCraft — POI structures audit, trail follow-up (Muse Ember)

Scope: follows `trails/runecraft_poi_structures_audit.md` (the investigator ran out of time before writing). Every claim below was re-verified against the current copy in `game/`; paths are relative to `game/`. Findings already in `existing/structures__muse.md` (S01–S24) are not repeated — overlaps are listed in one line each near the end.

| id | type | severity | title | file:line |
|---|---|---|---|---|
| T01 | bug | P1 | v3 event/pack curses write ledger axes that no payout site reads (7 of 8 axes dead; only Greed works) | `scripts/events.gd:334` |
| T02 | spec mismatch | P1 | `bazaar_closed` seal modifier has no consumer: bazaar stays open, seal reward still paid | `data/run_v3.json:365` |
| T03 | bug | P2 | Decision deferred behind a pack is memory-only: autosave/load (old loop) strands the queued artifact offer | `scripts/structures.gd:15` |
| T04 | tangled | P2 | Structure intro tags survive map travel and float over the next map | `scripts/intro_director.gd:217` |
| T05 | test gap | P2 | `Blocker._has_point` "hole" exists only in a test; the shipped blocker never implements it | `ui/relic_reward.gd:328` |
| T06 | tangled | P2 | `_apply_card` pays the cost, ignores effect failures, and resolves the card anyway (latent) | `scripts/events.gd:489` |

Disagreement (see §Disagreements): **D1** — S01's P0 all-curses softlock is not reachable through live curse-grant paths in current code; the mechanism is real but latent (P2 fragile), not a live P0.

---

## T01 — v3 curses are (mostly) text only: ledger axes have no live consumer

- **Type / severity:** bug / P1 (wrong gameplay: penalties and bonuses shown to the player do not happen; cursed pack cards are free upgrades).
- **Scenario:** In run v3, large/mega packs have a 20% chance to curse one shown card (`scripts/bazaar_v3.gd:159-166`), and castle-letter cards can apply the same 8 curses (`data/events_v1.json:59-116`). Applying either writes a ledger entry (`scripts/bazaar_v3.gd:103-128`, `scripts/events.gd:720-731`). The player-facing texts promise concrete effects (`scripts/locale/en.json:3227-3241`): Heavy Magic "Graft fee ×1.25", Fragile Throne "Castle max HP −4", Dry Spring "Wave clear mana ×0.8", Hungry Crown "Champion reward ×0.5", Thin Stock "Market lines −2", Night Blindness "Tower range −0.5", Bloody Road "Champion leak base +1".
  - `events.ledger_mult()` (`scripts/events.gd:334-345`) — the API the ledger header advertises (`scripts/events.gd:5`) — has **no caller in `scripts/` or `ui/`** (searched; only definition and tests). The bazaar's duplicate `_ledger_mult` (`scripts/bazaar_v3.gd:535-546`) is the only live reader, and it is consulted for exactly two axes: `shop_price` (`scripts/bazaar_v3.gd:448`) and `traveling_merchant_price` (`scripts/bazaar_v3.gd:455`). So **Greed (shop_price ×1.2) works; the other seven axes do not**:
  - `graft_fee` — the live graft price is `artifacts.graft_price(fee × structures.modifier("graft") × fee_mult × coupon)` (`scripts/game.gd:3452`); no ledger term. (The belt curse of the same name works through `modifier("graft")` — the v3 curse does not.)
  - `wave_clear_mana` — payout is `wave_clear_reward()` (`scripts/game.gd:1664-1672`): spec base + artifact multiplier + roads belt-curse multiplier. No `events` term. (`RunV3.wave_clear_mana`, `scripts/run_v3.gd:85-87`, itself has no caller in `scripts/`.)
  - `champion_reward` — champion money is `RunV3.champion(...) × money_mult(tier) × spoils_mult` (`scripts/enemy_camps.gd:403-407`); boss kill mana/stones use belt `modifier("boss_reward")`, `seal_mult`, `mods.kill_mana` (`scripts/game.gd:2167-2182`). No ledger term.
  - `castle_max_hp` (delta −4) — v3 castle max comes from base/seal/mods only (`scripts/v3_artifacts.gd:159-167`).
  - `tower_range` (delta −0.5) — `tower_range()` is spec + high-ground only (`scripts/game.gd:822-823`); the seal's `range_add` is a separate path (`scripts/v3_terrain.gd:79-82`).
  - `champion_leak_base` (+1) — leak damage is `champion_castle_damage()` from camp data (`scripts/enemy_camps.gd:354-360`); no ledger term.
  - `catalogue_lines` (−2) — castle capacity sums only ledger entries of type `resident_capacity` (`scripts/bazaar_v3.gd:691-700`, esp. 695-697). This resolves the "consumer UNVERIFIED" hedge in S20: there is none. The related event effect type `catalogue_capacity` is likewise write-only (`scripts/events.gd:732-735` writes it; `capacity()` never reads that type).
- **Test gap:** `tests/test_events_v3.gd` asserts the ledger arithmetic (`ledger_mult("wave_clear_mana") == 0.8`, `ledger_mult("graft_fee") == 1.25` after restore) but never asserts a payout. The tests pass while the gameplay effect is absent.
- **Suggested fix:** either (a) consume the ledger at the payout sites above — `wave_clear_reward`, graft fee, champion money/leak (`enemy_camps.gd:360`, `405-407`), `castle_max_hp`, `tower_range`, catalogue capacity — including delta axes, not just `mult`; or (b) delete the dead axes and rewrite the texts/cards so nothing promises them. Add payout-level tests (pay a wave-clear with Dry Spring active and assert the amount).
- **Overlap note:** extends S20 (two curse systems); this finding is the concrete dead-axis list for the v3 side.

## T02 — `bazaar_closed` seal: reward paid, bazaar never closes

- **Type / severity:** spec mismatch / P1 (wrong gameplay both ways: the player takes a seal whose stated downside does not occur, and still collects its reward).
- **Scenario:** `data/run_v3.json:365-368` defines `bazaar_closed` (`reward: 0.2`, `flag: "bazaar_closed"`); the description promises "castle stall and travelling merchants are closed" (`scripts/locale/en.json:3731`). Seal reward is summed by `seal_reward()` (`scripts/run_v3.gd:316-320`) and paid as `seal_mult` on kills (`scripts/game.gd:2178`). But no script reads the flag or the mod id: searching `game/` for `bazaar_closed` finds only the data row, the seal-panel icon (`ui/structure_decision.gd:1056`), the keyword entry (`ui/keyword_text.gd:151`), locales, and tests — no bazaar/court gate. For contrast, every other seal mod has a consumer: `hp30` via `hp_mult` (`scripts/game.gd:1964`), `castle15` via `castle_hp` (`scripts/v3_artifacts.gd:162`), `night` via `range_add` (`scripts/v3_terrain.gd:81`), `fast_swarm`/`shield_escort`/`double_champion` in `scripts/enemy_camps.gd:230-256`, and `two_entries`/`no_terrain` in `scripts/world/strip_gen.gd:63-66`.
- **Suggested fix:** gate castle-stall and visitor/resident offers in `scripts/bazaar_v3.gd` on `RunV3.seal_has(seal_mods, "bazaar_closed")` (with closed-panel text), or remove the modifier and its reward from `data/run_v3.json`. Add a seal-consumer test that fails when a `run_v3.json` seal mod has no reader.
- **Note:** also flagged as L-14 in the separate letters report; it is new relative to `existing/structures__muse.md`, whose seal coverage stops at the save-validator gap (S06).

## T03 — Pack-deferred decisions are not persisted: autosave strands a queued artifact offer

- **Type / severity:** bug / P2 (reward loss; narrow reachability chain below).
- **Scenario (old-loop/classic-layout runs):**
  1. Player opens a pack (pack panel is full-rect `MOUSE_FILTER_STOP`, `ui/pack_stage.gd:57-58`), then starts the wave with the rebindable **start-wave hotkey**: the pack branch of `hud._input` only swallows Esc and does not mark other keys handled (`ui/hud.gd:1034-1040`), and `game._unhandled_input` only guards `structures.is_open()` (`scripts/game.gd:2892`) — a *deferred* decision is not open — before dispatching `start_wave` (`scripts/game.gd:2904-2908`). `start_wave()` itself likewise only checks `structures.is_open()` (`scripts/game.gd:1685`); packs have no pause owner.
  2. The wave clears; `after_camp` opens the boss/camp artifact offer (`scripts/game.gd:1177`, `scripts/structures.gd:477-478`). Because the pack is visible, `_open` parks it in the instance var `_deferred_decision` (`scripts/structures.gd:15`, `186-189`) instead of `meta().decision`. The boss record is written first (`scripts/structures.gd:452-457`) with `artifact_done=false`.
  3. The same frame autosaves (`scripts/game.gd:1193`). The blob carries `meta()` content (`scripts/world/world_runtime.gd:265-269` serializes `content`, whose `_structures` shape is `bosses/shown/decision`, `scripts/structures.gd:145-149`) — the deferred decision is **not** in it, while the pack escrow (in the merchants blob) is.
  4. On load, the pack reopens; resolving it calls `flush_deferred()` (`ui/pack_stage.gd:185-187`), but on the fresh `structures` instance `_deferred_decision` is `{}` (`scripts/structures.gd:197-202`). The offer is gone, and nothing resumes it: `after_camp` early-returns once `meta().bosses[key]` exists (`scripts/structures.gd:463`), and it is only called at wave-clear.
  - In-session (no reload) the same deferral flushes correctly, and the roads flow does not autosave until the queue drains (`scripts/game.gd:1293-1299`), so the loss needs the reload step on old-loop runs. The same instance-var gap applies to map travel: `rebuild_map` recreates `structures` (`scripts/game.gd:1657-1658`) and discards any deferred decision.
- **Suggested fix:** persist the deferred decision inside `meta()` (e.g. `meta().deferred`) and validate/restore it like `decision`; and/or block `start_wave` while `merchants.pending` is non-empty, closing the hotkey bypass at the source. Add a save/load test: pack open → wave clear → autosave → restore → resolve pack → assert the artifact offer appears.

## T04 — Intro tags are never cleared on map travel

- **Type / severity:** tangled / P2 (stale UI; blocks the fresh tag for that kind on the next map).
- **Scenario:** Each structure kind's intro tag is created once and removed only by its X button (`scripts/intro_director.gd:106-126`, `ui/structure_tag.gd:40-42`); open tags live in `tags`/`_tag_layer` (`scripts/intro_director.gd:25`). Map rebuild calls `intros.cancel_all()` plus `observed_pois.clear()` (`scripts/game.gd:1623-1625`), but `cancel_all()` only clears the cinematic queue/active card (`scripts/intro_director.gd:217-219`) — never `tags`. A tag left open on map 1 therefore survives into map 2, projecting its old `world_pos` every frame (`ui/structure_tag.gd:67-78`), and `_tag()` early-returns for that kind while it exists (`scripts/intro_director.gd:107`).
- **Suggested fix:** free all tags in `cancel_all()` (or in `setup()`/`discover()` on rebuild) and clear `tags` there; add a rebuild test asserting no `StructureTag_*` nodes survive `_build_world`/`rebuild_map`.

## T05 — The blocker "hole" is dead code asserted by a test

- **Type / severity:** test gap / P2 (no player impact identified; false confidence in modal input routing).
- **Scenario:** `Blocker` is documented as a "full-screen click shield with a hole where the right panel is" (`ui/relic_reward.gd:328`), and the hole logic lives in `_has_point()` (`ui/relic_reward.gd:335-340`). But the class has no `_gui_input` and nothing in production calls `_has_point` — the only caller is `tests/test_boss_relic_reward.gd:80`. The shipped blocker is a plain full-rect `MOUSE_FILTER_STOP` control (`ui/relic_reward.gd:332-333`, instanced full-rect in `ui/structure_decision.gd:94-98`). Belt access during boss-relic screens works for other reasons (the structure panel hides its blocker on the `boss_relic` path, `ui/structure_decision.gd:501`, and shows it otherwise, `ui/structure_decision.gd:511`), so the hole helper is vestigial — yet the test pins the helper, not the actual blocking behaviour.
- **Suggested fix:** either implement the hole in `Blocker._gui_input` and test real gui input at a right-panel point and at a world point, or delete `_has_point`, fix the comment, and rewrite the test to assert the shipped (fully blocking) behaviour. Player impact of the current state: UNVERIFIED beyond the boss-path reasoning above.

## T06 — Event card application pays first, ignores effect failures, resolves anyway (latent)

- **Type / severity:** tangled / P2 (latent; no live failure path found — see below).
- **Scenario:** `_apply_card` pays the card cost (`scripts/events.gd:488-490`), then applies direct and gamble effects while discarding their boolean results (`scripts/events.gd:492-508`), and unconditionally marks the card resolved (`scripts/events.gd:523-536`). `_card_block_reason` pre-checks the common failure modes (slots, curse/artifact presence, `scripts/events.gd:560-590`), so today most `false` returns are unreachable from the panel; but any effect that newly fails at apply time (e.g. `rune_category` when a category is already set — `scripts/bazaar_v3.gd:633-635` returns `false`, reached via `scripts/events.gd:744-745`) would consume the letter and any cost with no effect and no signal. The structures event branch relies on `events.choose()` returning true to close (`scripts/structures.gd:938-941`), which it always does once costs pass.
- **Suggested fix:** make `_apply_card` collect effect results; on failure, roll back the cost (or refuse before paying) and keep the letter pending. Add a fixture test with a deliberately failing effect asserting cost returned + letter still pending.

---

## Overlap with `existing/structures__muse.md` (one line each, re-verified in current code)

- S01 mechanism (zero-option `curse_replace`): real if such a decision exists (`scripts/structures.gd:1584-1590`, `1291-1299`) — but see Disagreements; live reachability is disputed.
- S02 (cave bag lost on carry-out): still present — `_carry_out` grants then unconditionally clears (`scripts/structures.gd:765-769`).
- S03 (cave curse applied at descent, cache deferred): still present (`scripts/structures.gd:1212-1243`).
- S04 (watchtower fog disk / no road preference / terminal camps): still present (`scripts/structures.gd:1013-1033`, `581-588`).
- S05 (receipt `lines`/`story` discarded by UI auto-advance): still present (`ui/structure_decision.gd:2365-2376`).
- S06 (save validator rejects `start_*`/`seal`/`event`): still present — allowed modes list at `scripts/structures.gd:1635`.
- S07 (silent settle failure; deferred headless scheduling): settle failure path confirmed (`scripts/structures.gd:788`); T03 covers the deferred *persistence* side, S07's headless-scheduling half remains as stated.
- S08 (empty-pool rolls): still unguarded (`scripts/structures.gd:708`, `717`).
- S20 (two curse systems): T01 resolves its UNVERIFIED `thin_stock` consumer — none exists (`scripts/bazaar_v3.gd:691-700`).
- S21 (dead seraph/HRP legacy): confirmed in passing — roads seraph hard-coded `false` (`scripts/world/road_net.gd:362-364`), HRP option appended without a v3 guard (`scripts/structures.gd:1571-1578`).
- S22 (getter mutates `d.targets`): confirmed (`scripts/structures.gd:1440`, `1503`); in UI play the full-rect blocker (`ui/structure_decision.gd:94-98`, `511`) plus key consumption (`ui/hud.gd:1013-1022`) make concurrent mutation unreachable, so "works today" stands.

## Disagreements

### D1 — S01 is not a live P0: the all-curses belt cannot acquire a new curse in current code

S01 (`existing/structures__muse.md:114-117`, also marked "Doğru" in `existing/README.md:58`) claims: belt full of 6 curses / 0 relics → altar blessing rolls an unheld curse → `_settle_curses` opens a zero-option, no-cancel `curse_replace` → softlock. The panel mechanics are described correctly, but the grant cannot happen:

1. `_curse_candidates()` returns empty **when the belt is full and holds no relics** (`scripts/structures.gd:597-599`). The altar rolls through it (`scripts/structures.gd:1156`) and refuses to bless when the roll is empty, *before* committing anything (`scripts/structures.gd:1157`); the view likewise disables blessing options when candidates are empty (`scripts/structures.gd:1501-1510`), while Cleanse remains available to free a slot.
2. The only multi-curse grant (cave) caps queued curses at `free_slots + relic_count` (`scripts/structures.gd:1212`, applied at `1216`). Settling that many curses consumes exactly the free slots then one relic per remaining curse — the queue empties precisely when the relics do, so the zero-option state is never entered.
3. The only remaining `apply_curse` callers are the settle loop and the replace continuation themselves (`scripts/structures.gd:788`, `970-972`); direct calls exist only in tests/tools.

So no live path (altar, cave, save/load of a legitimately produced decision) reaches the softlock; it needs a tampered/crafted blob or a future grant path that bypasses `_curse_candidates`. Recommendation: downgrade S01 from P0 to P2-fragile, keep the cheap hardening (allow curse-for-curse replacement or an escape in the zero-relic view, `scripts/structures.gd:1291-1299`) as insurance, and add the regression test S01's own test-gap list proposes (`existing/structures__muse.md:198`) starting from the *actual* reachable state (full all-curse belt → altar options disabled, cleanse path works).

## UNVERIFIED

- Caravan chest-look keys (`supply`/`merchant`/`sealed`, `ui/structure_decision.gd:632`) vs `_chest_meta` keys from `assets/props/chests/chests_meta.json` (`ui/reward_fly.gd:131-132`): assets are not in this text copy, so whether the 3D chest spawns for all three looks is UNVERIFIED.
- Keeper offer/`offer_ids` alignment after `_open_artifact` filtering (`scripts/structures.gd:428-436` vs `scripts/merchants.gd:948-955`): the filter can only drop ids not already excluded at build time (`scripts/merchants.gd:953`), so misalignment reachability is UNVERIFIED/likely nil — not reported as a finding.
- T03's hotkey step and T05's player impact are verified statically (code paths above), not by running the game.

REPORT COMPLETE
