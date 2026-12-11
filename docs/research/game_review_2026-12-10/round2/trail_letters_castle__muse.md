# RuneCraft audit — castle letters and court (trail follow-up)

| id | type | severity | title | file:line |
|---|---|---|---|---|
| TLC-01 | bug / spec mismatch | P1 | Run-start rune-category letter is never offered on the real fresh-run path (offer runs before `events` exists) | scripts/game.gd:412 |
| TLC-02 | spec mismatch | P2 | `pr_pilgrim` "heal at next map start" card is unobservable: the next map resets castle HP to full after the heal | data/events_v1.json:2397 |
| TLC-03 | bug | P2 | Visitor money-changer: `exchange_bought` is never set, so the "buy once" exchange repeats every wave | scripts/bazaar_v3.gd:815 |
| TLC-04 | bug | P2 | Cursed pack option is invisible in the pack fan: neither `CardV8` nor `pack_stage` renders the curse | scripts/bazaar_v3.gd:404 |
| TLC-05 | bug | P2 | Court water guard is dead: `_ok()` checks `game.is_water()`, which does not exist | scripts/castle_court.gd:79 |
| TLC-06 | bug | P2 | `choose_category` restocks visitor rune merchants mid-map (sold stock resurrects) and leaves a resident's pool stale (latent behind TLC-01) | scripts/bazaar_v3.gd:639 |
| TLC-07 | bug | P2 | Profession-letter conditions are checked only at draw time; replacing the resident before answering makes paid cards no-ops | scripts/bazaar_v3.gd:1127 |
| TLC-08 | spec mismatch | P2 | Seal reward residual: `seal_mult` reaches kill rewards but not champion camp rewards or wave-clear mana | scripts/enemy_camps.gd:405 |
| TG-N1 | test gap | P2 | No fresh-setup test asserts the category letter is pending after `Game._ready`; tests call map-start manually and mask TLC-01 | tests/test_bazaar_v3.gd:158 |

Scope and method: followed `trails/runecraft_castle_letters_and_court.md`, re-opening the files it cited
(`scripts/events.gd`, `scripts/castle_court.gd`, `scripts/bazaar_v3.gd`, letter/seal parts of
`scripts/structures.gd` and `scripts/game.gd`, `data/events_v1.json`, `data/merchants_v4.json`,
`data/run_v3.json`, the letter/pack UI, and the named tests) against binding `docs/DECISIONS.md` and
`docs/design/MERCHANTS_V4.md`. Only findings **not** in `existing/letters_castle__muse.md` are
developed below; overlaps are one line each at the end. No code was run; anything not readable from
the text copy is marked UNVERIFIED. No crash, softlock, or save-loss (P0) was verified in this area.

## New findings

### TLC-01 — Category letter never offered on the real path (P1, bug / spec mismatch)

Scenario: an account with more than 8 open rune families starts a new run v3. `DECISIONS.md:3086`
requires the castle-rune category to be picked by letter ("8'den fazla rün açıksa mektupla kategori
seçilir"), and `MERCHANTS_V4.md:29-30` calls it a run-start decision. No letter ever appears; the
castle shelf is the seeded random 8 (`bazaar_v3.gd:678` via `_pick_castle_runes("")`) for the whole
run. Saving and reloading on map 1, or continuing to map 2, does not offer it either.

Evidence (initialization order in `Game._ready`):

- `scripts/game.gd:228` — `var events = null`.
- `scripts/game.gd:412` — `merchants.v3_on_map_start(map_index)` runs for a fresh run **before**
  the events engine exists.
- `scripts/bazaar_v3.gd:1073-1075` — the only caller of `game.events.offer("castle_rune_category")`
  is inside `on_map_start`, gated on `game.get("events") != null`; at the line-412 call that guard
  is false, so the offer is silently skipped.
- `scripts/game.gd:442-446` — `events` is created and scheduled only afterwards; nothing re-offers.
  The only other `v3_on_map_start` call is in `rebuild_map` (`scripts/game.gd:1655`, map ≥ 2 during
  `_next_map`, plus the save-restore rebuild in `save_system.gd:522`, which also runs before line
  443) — both fail the `map_index == 1` gate or the still-null `events`. A repo-wide search finds no
  other `offer("castle_rune_category")` caller in `scripts/`.
- Tests mask this: `tests/test_bazaar_v3.gd:68,87` call `m.v3_on_map_start(1)` manually *after*
  setup (when `events` exists), and `:158` calls `v3_choose_category` directly.

Suggested fix: create the events engine before the first `v3_on_map_start` call (move
`game.gd:442-446` above line 412), or re-check the offer after scheduling at line 446; add a
seen/resolved guard to `events.offer()` (`scripts/events.gd:116-122` currently checks only data
existence and pending) so a reload cannot re-offer a consumed letter. Better, per
`MERCHANTS_V4.md:29`, make it a blocking run-start decision like the start-relic pick.

### TLC-02 — Next-map priest heal grants nothing observable (P2, spec mismatch)

Scenario: priest resident, play **pr_pilgrim** card 0: pay 30 mana for `priest_heal 6,
starts_next_map: true` (`data/events_v1.json:2393-2401`). The line generated for it promises
"Castle +{n} HP at the next map start" (`scripts/events.gd:1590-1591`). The heal does arrive —
`bazaar_v3.gd:1069-1071` applies `_next_heal` in `on_map_start` — but map start also resets castle
HP to full afterwards: `rebuild_map` calls `v3_on_map_start` (`scripts/game.gd:1653-1655`) and
`_next_map` then sets `castle_hp = castle_max` on return (`scripts/game.gd:1409`). The +6 is
clamped at max and overwritten; the player paid 30 mana for the normal between-map repair. On map 6
there is no next map at all, so the effect is also stranded in `_next_heal`.

Suggested fix: make the card immediate (drop `starts_next_map`), or apply the heal after the full
reset as a temporary-max bonus; update the card text/data to match whichever is chosen.

### TLC-03 — Visitor exchange repeats every wave (P2, bug)

Scenario: a *visitor* money-changer (not resident) on a map. Buy the exchange once (1 stone).
After the wave clears, the exchange is buyable again, once per wave for the whole map — contrary to
"visitor sells once" (`data/merchants_v4.json:56` merchant behaviour, implemented for every other
product via `sold`).

Evidence:

- `scripts/bazaar_v3.gd:840-844` — visitor availability requires `exchange_used < 1` **and**
  `not exchange_bought`.
- `scripts/bazaar_v3.gd:815-817` — buying only increments `exchange_used`; a search of `scripts/`
  shows `exchange_bought` is only ever assigned `false` (`:988`), never `true`.
- `scripts/bazaar_v3.gd:1089-1091` — `on_wave_cleared` resets `exchange_used` for visitors and
  residents (reached via `merchants.gd:312-314` from `game.gd:1278`), re-enabling the visitor.

Suggested fix: set `m["exchange_bought"] = true` in the exchange branch of `buy_once` (residents
keep the `max_per_wave` path at `data/merchants_v4.json:65`).

### TLC-04 — Cursed pack card is indistinguishable in the fan UI (P2, bug)

Scenario: open a large/mega pack (20% cursed card, `scripts/bazaar_v3.gd:159-166`). One option is
upgraded (+1 grade or +1 rarity, `:371-405`) and carries a `curse` dict, but the fan shows only the
upgraded item: `ui/pack_stage.gd:232-238` builds each face with the generic `CardV8.setup`, whose
kind branches (`ui/card_v8.gd:80-125`) know tower/pack/rune/exchange/artifact only, and the fits
line prints rune name/grade or rarity (`ui/pack_stage.gd:675-682`). Picking the card silently
applies the curse (`scripts/merchants.gd:1006-1010`). `BALANCE.md:185-186` requires the cursed card
to be shown so that taking it is the player's choice. Severity is P2 today because most curses are
inert (overlap L-08), but the live `greed` curse raises shop prices unannounced.

Suggested fix: render a curse badge/name/effect line on the pack card front (a `curse` branch in
`CardV8` or an overlay in `pack_stage`), using the existing `ev3_curse_<id>_name/effect` keys.

### TLC-05 — Court water check calls a method that does not exist (P2, bug)

`scripts/castle_court.gd:76-80`: `_ok()` rejects off-map, road, and wrong-level cells, then
`if game.has_method("is_water") and game.is_water(cell): return false`. `Game` defines `in_map`
(`scripts/game.gd:800-801`) but no `is_water` — a search of `scripts/` finds the string only at
`castle_court.gd:79`, so the guard is permanently false. The header spec (`castle_court.gd:13`,
"a slot on a cliff, water or another level stays empty") and `DECISIONS.md:3065` (unsuitable slot —
slope, water, other level — stays empty) therefore fail for water on **every** `_ok()`-gated piece
(wing, street, house, booth lots), not only on the lamps of overlap L-20. Whether a current strip
map can actually put water on a court slot is UNVERIFIED from the text copy (castle surroundings are
likely flattened), so the trigger is latent; the dead guard itself is certain.

Suggested fix: implement `Game.is_water(cell)` from the strip terrain water set, and add a court
placement test with a forced water cell.

### TLC-06 — Category choice restocks visitors and strands a resident pool (P2, bug, latent)

`scripts/bazaar_v3.gd:633-644`: `choose_category` re-picks the castle runes, then restocks every
**visitor** rune merchant, on the comment's assumption that "the run-start preview roll has not been
offered for sale yet" (`:638`). `_restock` rebuilds the product list with `sold=false`
(`:1019-1022`), so if the player bought a rune from the visitor before opening the letter (the
letter is closable/postponable in build phase), choosing a category silently grants a fresh visitor
stock mid-map. Conversely a rune merchant made **resident** before choosing keeps the pool rolled
at creation (`:961-964` excludes the then-current castle runes); after the re-pick its pool can
duplicate castle-shelf runes. This is currently latent behind TLC-01 (no live path reaches
`choose_category`); fixing TLC-01 by merely reordering would activate it. Making the category a
blocking run-start decision before any merchant instance is created (`MERCHANTS_V4.md:29`) removes
both halves and makes the restock loop unnecessary.

### TLC-07 — Profession conditions are not rechecked when the letter is answered (P2, bug)

Profession events are gated by `resident` conditions (`data/events_v1.json:1935-1937` and peers),
evaluated in `pick()` (`scripts/events.gd:231`). `_card_block_reason` rechecks only *card*
conditions and costs (`scripts/events.gd:542-546`), never the event conditions. The player can
close the letter (X postpones), replace the resident in the merchant panel
(`ui/merchant_panel.gd:1405-1415`; base capacity is 1, `data/merchants_v4.json:38`), and reopen the
letter. `exchange_rate` and `free_dismantle` then loop over residents of a profession that no
longer exists and still return success (`scripts/bazaar_v3.gd:1127-1141`): e.g. **mc_market_day**
card 0 pays 30 mana (`data/events_v1.json:2118-2126`) and changes no rate; **bs_spare_parts**
card 0 grants no dismantle (`:2479-2488`). The letter resolves either way.

Suggested fix: recheck event-level conditions in `_card_block_reason` (disable with a reason when
unmet), and have `apply_event` return false when no resident of the target profession exists.

### TLC-08 — Seal reward does not reach champion and wave-clear rewards (P2, spec mismatch)

The seal panel promises "+{n}% mana, stones and Faith" for the seal's reward
(`scripts/structures.gd:291-293`); `BALANCE.md:242-243` lists the seal reward currencies as Faith,
mana, stones (and artifact rarity chances). In current code `seal_mult` is applied to kill
mana/stones (`scripts/game.gd:2178`) and kill Faith (`scripts/enemy_camps.gd:366-367`), but not to
the champion camp-destruction reward (`scripts/enemy_camps.gd:405-407`, `money_mult(tier)` only)
nor to wave-clear mana (`scripts/game.gd:1279-1283` multiplies by the double-wave bonus only;
`wave_clear_reward` at `:1664-1672` has no seal term). Scenario: a tier_add-0 `hp30` seal
(reward 0.25, `data/run_v3.json:339-342`) pays +25% on kills and +0% from the seal on the two
largest mana/stone lumps. Whether the seal was meant to scale those two is UNVERIFIED design intent;
either apply `seal_mult` at both sites or narrow the panel text.

### TG-N1 — Test gap: fresh-setup category offer and the TLC-02…05 behaviours (P2, test gap)

`tests/test_bazaar_v3.gd:158` asserts `v3_choose_category` results but nothing asserts that a
freshly set-up v3 game (no manual `v3_on_map_start`) actually has `castle_rune_category` pending —
the exact seam where TLC-01 lives; the manual calls at `:68,87` hide it. Likewise untested (by
search of `tests/`): observable HP after a `starts_next_map` priest heal across a map transition
(TLC-02), visitor exchange unavailability after a wave clear (TLC-03), a pack face carrying a curse
marker (TLC-04), a water court slot (TLC-05), and answering a profession letter after replacing its
resident (TLC-07). Add one integration test per item at the live seam (fresh game / map transition /
pack stage), not ledger-entry assertions.

## Disagreements

- **L-19's premise is wrong on the production path.** The first report describes the category letter
  as offered at map-1 start, then expiring silently / bypassable by the EV_K4 extra card. In the
  current code it is never offered at all on a fresh or loaded run (TLC-01: `game.gd:412` runs
  before `game.gd:443` creates `events`; the sole offer site is gated on `events != null`).
  The expiry and extra-choice-bypass defects in L-19 are real code paths but unreachable until
  TLC-01 is fixed; the player-facing symptom today is "no category choice exists", not "the letter
  expired". This also changes L-19's recommended remedy ordering: fix the offer first, then the
  expiry/re-offer rules.
- **L-16 is outdated in part.** It states seal mana/stones are paid "only via tier". Current code
  applies `seal_mult` to kill mana and stones (`scripts/game.gd:2178`, comment dated 10 Dec 2026,
  matching the "fixed" note in `existing/README.md`). The residual gaps are the champion and
  wave-clear sites in TLC-08, not the whole mana/stone promise.

## Overlap (one line each, already in existing/letters_castle__muse.md)

| id | overlap |
|---|---|
| L-01 | `artifact_offer` grants nothing live — `existing/letters_castle__muse.md:5` |
| L-02 | `pack` letter effects are ledger-only — `:6` |
| L-03 | Most `map_buff`/`faith`/`next_map_mult` axes have no live consumer — `:7` |
| L-04 | `seal_preview` never extends the seal choice — `:8` |
| L-05 | `castle_max_hp_run`/temp max wiped by artifact castle sync — `:9` |
| L-06 | `merchant_chest` letters promise free; bazaar charges — `:10` |
| L-07 | Named `merchant_visit` arrivals are substituted — `:11` |
| L-08 | Letter/pack curses mostly dead (delta curses, unread axes) — `:12` |
| L-09 | "Pick one of N" body/rune choices are predetermined — `:13` |
| L-10 | Artifact sacrifice auto-picks the first artifact — `:14` |
| L-11 | Unstable-rune upgrade targets a tower rune first — `:15` |
| L-12 | Graft coupons ignore `starts_next_map`/`family`/`tag` — `:16` |
| L-13 | Card application is non-atomic — `:17` |
| L-14 | `bazaar_closed` seal modifier has no consumer — `:18` |
| L-15 | Seal panel enemy tier double-counts current seal_add — `:19` |
| L-16 | Seal reward text vs payout (see Disagreements; partially fixed) — `:20` |
| L-17 | Seal choice lacks planned preview/power gauge — `:21` |
| L-18 | Profession letters use one `merchants` group, not per-profession groups — `:22` |
| L-19 | Category letter expiry/extra-choice bypass (see Disagreements; unreachable pre-TLC-01) — `:23` |
| L-20 | Court lamps ignore the slot rule; detached `_seen()` — `:24` |
| L-21 | Court booths truncate at 4 lots; 7 professions share 4 models — `:25` |
| L-22 | EV_M2/EV_M4 tree texts never mention the wings — `:26` |
| L-23 | HUD letter shows only the first pending letter — `:27` |
| L-24 | Vague category/fees/terrain texts — `:28` |
| L-25 | `tools/events_v2_build.py` would delete merchants letters if re-run — `:29` |
| L-26 | Duplicated ledger logic, dead entries/config — `:30` |
| L-27 | Three curse systems coexist — `:31` |
| L-28 | Two letter views; seal logic split; triple-sourced group truth — `:32` |
| TG-01…TG-07 | Ledger-as-assertion, artifact-offer, seal-panel, merchant-letter, court, castle-max, Python-twin test gaps — `:33-39` |

Cross-area note: TLC-03 and TLC-04 are also flagged in other-area reports inside the game copy
(`artifacts_economy__muse.md` AE-11 / AE-07 in `game/docs/research/game_review_2026-12-10/`); they
are new relative to the letters report and were independently reached in the trail
(`exchange_bought` and pack-stage curse searches), so they are recorded here rather than dropped.

UNVERIFIED: whether any current strip map places water on a court slot (TLC-05 trigger), and the
intended scope of `seal_mult` for champion/wave-clear rewards (TLC-08). `.glb` court assets are
absent from this text copy, so booth/wing appearance and click geometry are UNVERIFIED (the
missing-model cell-claim path overlaps the first report's R-8).

REPORT COMPLETE
