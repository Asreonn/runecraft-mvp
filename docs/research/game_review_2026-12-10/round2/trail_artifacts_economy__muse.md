# RuneCraft — Artifacts, packs and economy: trail follow-up

Trail followed: `trails/runecraft_artifacts_packs_and_economy_audit.md` (session
`ses_d9f8b8fa0ffeg5z9SL9mVtvfnB`, no report written). First report:
`existing/artifacts_economy__muse.md` (AE-01…AE-36); fix status in
`existing/README.md`. This report covers only findings **not** in that report.
The `game/` copy already contains several 10-Dec fixes named in the README;
those are noted as overlaps, not re-reported. Static audit only — no Godot run;
anything not settlable from the text is marked UNVERIFIED. Binary `assets/`
is absent from this text copy, so texture-manifest claims are UNVERIFIED.

## Summary (new findings)

| id | type | severity | title | file:line |
|---|---|---|---|---|
| TE-01 | bug | P2 | Save validator rejects pending artifact/gamble packs | `game/scripts/merchants.gd:1290` |
| TE-02 | bug / spec | P1 | Event "Free {chest}" is charged again at the showcase | `game/scripts/bazaar_v3.gd:1321`, `game/scripts/locale/en.json:3797` |
| TE-03 | spec / bug | P2 | Greed (`shop_price`) never applies to any rune price | `game/scripts/bazaar_v3.gd:878`, `game/scripts/economy.gd:51` |
| TE-04 | bug | P2 | Pack-delivered bodies carry no `paid`: sell/salvage refund 0 | `game/scripts/merchants.gd:1017` |
| TE-05 | bug | P2 | Gamble gate passes on any one free bag; roll may offer nothing deliverable | `game/scripts/bazaar_v3.gd:1155` |
| TE-06 | bug | P2 | Run v3 champion offers can include legendaries over the carry cap | `game/scripts/v3_artifacts.gd:741` |
| TE-07 | text / bug | P2 | Gamble artifact cards frame kept-pool relics as common | `game/scripts/bazaar_v3.gd:352` |
| TE-08 | spec / text | P2 | V1 pack kind pools ignored: "Deadeye Pack" can contain any body | `game/scripts/packs.gd:71`, `game/data/shop_v1.json:7` |
| TE-09 | text | P2 | C04 short has no roads variant (classic flat payout shown on roads) | `game/scripts/locale/en.json:1619` |
| TE-10 | test gap | P2 | New behaviours above have no outcome tests | `game/tests/test_v3_artifacts.gd:18` |

## New findings

### TE-01 — bug | P2 — Save validator rejects a pending artifact pack

Scenario: in Run v3 buy an artifact pack (packer/champion) or a gamble chest
whose roll contains an artifact card; the paid escrow sits in
`merchants.pending` (`game/scripts/bazaar_v3.gd:168`). Any `save_game()` that
serializes that state is rejected before writing ("bad paid pack item"):
the v3 branch of `check_blob` validates every option as rune-or-body
(`game/scripts/merchants.gd:1299`), and an artifact option
`{"artifact": aid, "rarity": rar}` (`game/scripts/bazaar_v3.gd:215`) fails
`Towers.body_ok` because it has no `tower` key
(`game/scripts/towers.gd:112`). The same applies to gamble packs mixing an
artifact card (`game/scripts/bazaar_v3.gd:350`). `publish()` keeps the
previous save intact and writes a `.rejected.json`
(`game/scripts/save_system.gd:286`), so this is not save loss; and in the
normal UI the pack modal blocks the save paths (full-screen mouse STOP
`game/ui/pack_stage.gd:58`, Hud keys swallowed while visible
`game/ui/hud.gd:1034`, menu built before the stage at `game/ui/hud.gd:195`),
so player reachability through the menu is UNVERIFIED — bots/tools calling
`save_game()` directly (or any future UI path) hit it deterministically.
Fix: in the v3 pending branch accept artifact options validated against the
catalogue (known id, rarity = `V3Artifacts.rarity(id, catalogue rarity)`),
mirroring the keeper check at `game/scripts/merchants.gd:1244`.

### TE-02 — bug / spec | P1 — Event merchant chests are "Free" on the card, charged at the showcase

Scenario: pick e.g. the gambler event card costing 8 stones whose effect is
a gamble chest (`game/data/events_v1.json:2301`), or Lost Cargo's 6-stone
artifact chest (`game/data/events_v1.json:2213`). The effect line promises
"Free {what}" (`game/scripts/locale/en.json:3797`) and the bazaar tags the
chest `free` (`game/scripts/bazaar_v3.gd:1143`, stored at
`game/scripts/bazaar_v3.gd:1114`) — but `free` is never read anywhere:
`_showcase_price` always charges the showcase rate
(`game/scripts/bazaar_v3.gd:1321`) and `buy_showcase` spends it
(`game/scripts/bazaar_v3.gd:81`). The player pays the event card **and** the
chest price (~0.8× pack price, scaled) for a reward sold as free.
Fix: `_showcase_price` returns 0 when `entry.free` (spend of 0 is already a
no-op at `game/scripts/bazaar_v3.gd:467`), and keep `free` in
`_normalize_showcase` (`game/scripts/bazaar_v3.gd:561`, currently dead code
that would drop the flag).

### TE-03 — spec / bug | P2 — Greed (`shop_price`) never applies to rune prices

Design: Greed is "bazaar and merchant price ×1.2"
(`game/docs/design/run_v3/BALANCE.md:192`). In code every bazaar product
except runes goes through `_price`, which multiplies by `_shop_price_mult()`
(`game/scripts/bazaar_v3.gd:892`). Rune products early-return through
`economy.rune_cost` with only the `_merchant_price_mult()` (traveling axis)
as extra (`game/scripts/bazaar_v3.gd:878`), and castle runes go through the
same economy path (`game/scripts/game.gd:3281` → `game/scripts/economy.gd:51`),
which never consults the bazaar ledger. Scenario: take a cursed pack card
with Greed — castle tower/chest/service prices rise 20%, but the castle rune
list and rune-merchant runes are unchanged. The traveling-axis discount from
events (`game/data/events_v1.json:268`) likewise reaches tower-merchant
bodies (both axes, `game/scripts/bazaar_v3.gd:892`) but rune-merchant runes
only via the traveling axis, never `shop_price`.
Fix: multiply rune quotes by `_shop_price_mult()` in `_price("rune")` and in
the castle rune path (or route castle runes through the bazaar price).

### TE-04 — bug | P2 — Pack-delivered bodies have no `paid`; sell and salvage pay 0

`confirm_pack` puts the kept body straight into the armory with no `paid`
stamp (`game/scripts/merchants.gd:1017`), and every pack generator emits
`{tower, grade}` only (e.g. `game/scripts/packs.gd:50`,
`game/scripts/bazaar_v3.gd:257`, V2 items `game/scripts/merchants.gd:289`).
Castle-bought (`game/scripts/game.gd:2407`) and tower-merchant bodies
(`game/scripts/bazaar_v3.gd:805`) do carry `paid`. Consequences: placing a
pack body writes tower meta `paid = 0` (`game/scripts/game.gd:3536`), so
mid-map sell refunds `floor(min(0, rebuild) × rate) = 0`
(`game/scripts/economy.gd:171`); leaving it in the armory at map end adds
0 stones to salvage (`game/scripts/game.gd:1607`). This covers V1/V2/V3 and
gamble pack bodies alike (the towers report's BUG-05 per
`existing/README.md:80`; not in AE-23, which covers rune valuation).
Fix: stamp the kept body's share of the pack price at delivery
(`pending.paid`, split over `kept` picks), as `buy_body` does with its cost.

### TE-05 — bug | P2 — Gamble-chest gate can sell a chest with no deliverable card

`_can_open_pack` for gamble accepts the purchase if **any one** bag has room
(rune bag OR armory OR artifact belt, `game/scripts/bazaar_v3.gd:1155`), but
the options are rolled afterwards, each card an independent kind
(`game/scripts/bazaar_v3.gd:344`). Scenario: rune bag full, belt full (8),
armory free, all three pools non-empty — each card is undeliverable with
probability 2/3, so all four cards are undeliverable in ~20% of buys.
`confirm_pack` then refuses the only legal picks on capacity
(`game/scripts/merchants.gd:996`) and the stage forces keep-nothing
(`game/ui/pack_stage.gd:821`): the 16-stone chest is paid for and discarded.
Fix: filter gamble kinds to capacities actually free at roll time, or
re-roll until at least one option is deliverable before opening the escrow.

### TE-06 — bug | P2 — Champion offers can present legendaries the belt cannot take

Legacy `artifacts.roll` filters candidates by `legendary_room`
(`game/scripts/artifacts.gd:268`), and `add()` enforces the cap
(`game/scripts/artifacts.gd:144`; base capacity 2,
`game/data/meta/progression_v1.json:213`). The Run v3 pools filter only by
ownership: `V3Artifacts.roll` (`game/scripts/v3_artifacts.gd:746`) and
`_artifact_pool` (`game/scripts/bazaar_v3.gd:222`). Scenario: carry 2
legendaries with a free belt slot, kill a fortress champion (15% legendary
weight, `game/data/artifacts_v3.json:935`) — the legendary card is offered
enabled (`game/scripts/structures.gd:1330` disables nothing for the cap),
clicking it silently fails in `add()` (`game/scripts/structures.gd:981`)
because the replace phase only opens when the belt is full. (The pack
surface of the same root cause is AE-14; this is the champion-offer surface.)
Fix: apply `legendary_room` in `V3Artifacts.roll`/`_artifact_pool`, or
disable over-cap legendary options in the offer view with the reason shown.

### TE-07 — text / bug | P2 — Gamble artifact cards are framed as common for kept-pool relics

Gamble artifact options set rarity from the v3 entry only:
`V3Artifacts.entry(a).get("rarity", "common")`
(`game/scripts/bazaar_v3.gd:352`). Most `keep` entries carry no `rarity`
(e.g. L01–L05 at `game/data/artifacts_v3.json:5`), so a legendary L01
(catalogue rarity at `game/data/artifacts_v1.json:337`) enters the ritual
with rarity "common": `CardV8.quality_of` reads the option's rarity
(`game/ui/card_v8.gd:221`), driving the socket/backlight in `_artifact`
(`game/ui/card_v8.gd:322`) and the ritual's best-rarity glow
(`game/ui/pack_stage.gd:394`). The pool itself groups by the correct
`V3Artifacts.rarity(...)` (`game/scripts/bazaar_v3.gd:228`); only the card
label is wrong.
Fix: use `V3Artifacts.rarity(a, catalogue_rarity)` when building the option,
as `_artifact_pool` does.

### TE-08 — spec / text | P2 — V1 pack kinds promise a body family the generator ignores

Each V1 kind names a legacy class pool (`tower_sharpshooter` → sharpshooter,
… `game/data/shop_v1.json:7`), offers are titled with the kind
(`game/ui/merchant_skin.gd:21`, ritual title `game/ui/pack_stage.gd:231`),
but `Packs.generate` never reads `def.pool`: every option is a random open
body of the rolled rarity (`game/scripts/packs.gd:71`). A "Deadeye Pack"
can therefore contain a siege/echo body of the rolled rarity; all seven
kinds are the same product at the same price. The VN3-2b conversion comment
(`game/scripts/packs.gd:41`) explains bodies replacing legacy classes, but
the kind names/pools were kept, so the promise on the card is false.
Fix: restrict `roll_body` to `legacy_class_map` targets of the kind's pool
(falling back down rarities), or stop generating/offering the named kinds
and sell only `tower_any` with a neutral name.

### TE-09 — text | P2 — C04 short text has no roads variant

On roads_v1 maps C04 pays `stones_per_attack × camp attacks_total`
(`game/scripts/artifacts.gd:497`, params at `game/data/artifacts_v1.json:84`)
and the long text correctly switches to the roads wording
(`game/scripts/locale/en.json:1618`). But `card_text` prefers the short line
(`game/scripts/artifacts.gd:581`) and there is no `artifact_C04_short_roads`
(only `desc_roads` exists, `game/scripts/locale/en.json:1618`), so reward
cards on roads show the classic "+2 Mana Stones per camp boss"
(`game/scripts/locale/en.json:1619`) — wrong amount and wrong rule.
(AE-17 already covers the missing C02/C03 short variants; C04 is the same
hole one id over, missed there.)
Fix: add `artifact_C04_short_roads` in EN/TR (and a placeholder-parity check
for shorts in `game/tests/test_artifact_texts.gd:39`, which only iterates
`desc`/`short`).

### TE-10 — test gap | P2 — The behaviours above are untested where it matters

Not covered in this copy (searched): `merchants.check_blob` with a v3
artifact pending (TE-01; existing pending checks cover V1/V2 escrows only,
`game/tests/test_artifacts.gd:172`); an event `merchant_chest` bought at
price 0 (TE-02; showcase tests assert stones decrease,
`game/tests/test_bazaar_v3.gd:186` per AE-27); Greed applied to a rune quote
(TE-03); a pack body's `paid` after `confirm_pack` and its sell/salvage
refund (TE-04); a gamble roll with two bags full (TE-05); a champion offer
at the legendary cap (TE-06). Each needs one outcome assertion (price paid /
refund / validator result), not a recording assertion — the pattern AE-27
already criticises.

## Overlap with existing/artifacts_economy__muse.md (one line each)

- AE-01 — Run v3 income numbers in `run_v3.json` still dead in live paths (`existing/artifacts_economy__muse.md:13`; `game/scripts/game.gd:1664` unchanged).
- AE-02 — Seal reward: kills now fixed (`game/scripts/game.gd:2178`), but champion money (`game/scripts/enemy_camps.gd:405`), wave-clear and salvage still lack `seal_mult` (`existing/artifacts_economy__muse.md:14`).
- AE-03 — Fixed in this copy: second `sync_build()` after restore (`game/scripts/save_system.gd:619`) (`existing/artifacts_economy__muse.md:15`).
- AE-04 — Wet Ground/Meteor Caller map-transition ordering unchanged (`existing/artifacts_economy__muse.md:16`).
- AE-05 — Event `pack` effects still charge and grant nothing (`existing/artifacts_economy__muse.md:17`).
- AE-06 — Ledger axes mostly unconsumed (`existing/artifacts_economy__muse.md:18`); see Disagreements on its Greed sentence.
- AE-07 — Cursed pack card still invisible in ritual and tips (`existing/artifacts_economy__muse.md:19`).
- AE-08 — Fixed in this copy: single bazaar price source (`game/scripts/game.gd:2383`, `game/scripts/bazaar_v3.gd:723`) (`existing/artifacts_economy__muse.md:20`).
- AE-09 — v3 kept-artifact texts still resolve v1 params only, also excluding F7 focus scaling (`game/scripts/artifacts.gd:591`) (`existing/artifacts_economy__muse.md:21`).
- AE-10 — Tower sell refund still 0.5 vs 0.6 design; map-end salvage correctly pays 0.6 (`game/scripts/run_v3.gd:109`) (`existing/artifacts_economy__muse.md:22`).
- AE-11 — Visitor `exchange_bought` still never set (`existing/artifacts_economy__muse.md:23`).
- AE-12 — Artifact packs can still roll a curse with no upgrade (`existing/artifacts_economy__muse.md:24`); merchant tip also hides it (`game/ui/merchant_panel.gd:1043` reads a `curse_chance` the artifact tables don't define).
- AE-13 — Champion/packer rune-mega fallbacks still unsellable (`existing/artifacts_economy__muse.md:25`).
- AE-14 — `confirm_pack` still ignores failed `add()`; reachability now verified via TE-06's unfiltered v3 pools (`existing/artifacts_economy__muse.md:26`).
- AE-15 — R08 extra options still dead in V2/Run v3 packs (`existing/artifacts_economy__muse.md:27`).
- AE-16 — L06 Royal Offer still includes the Keeper (`existing/artifacts_economy__muse.md:28`).
- AE-17 — S05 dead-economy text and C02/C03 shorts still ignore roads numbers (`existing/artifacts_economy__muse.md:29`).
- AE-18 — EN shorts mostly fixed; `V3_STEAM_short` still ends "steam bu…" (`game/scripts/locale/en.json:1511`) (`existing/artifacts_economy__muse.md:30`).
- AE-19 — Gamble title key missing and merchant chest labelled tower (`existing/artifacts_economy__muse.md:31`).
- AE-20 — `ARTIFACTS.md` v3 table numbers still differ from registry/code (`existing/artifacts_economy__muse.md:32`).
- AE-21 — Recruit cost still three-way (24 / 48 / dead 150) (`existing/artifacts_economy__muse.md:33`).
- AE-22 — DECISIONS economy-v2 numbers still stale vs data (`existing/artifacts_economy__muse.md:34`).
- AE-23 — Salvage valuation issues unchanged (`existing/artifacts_economy__muse.md:35`); pack-body `paid` loss is TE-04.
- AE-24 — Wet Ground still grants per-curve (`game/scripts/v3_artifacts.gd:291`) (`existing/artifacts_economy__muse.md:36`).
- AE-25 — Three pack/price generations and duplicated tables unchanged (`existing/artifacts_economy__muse.md:37`).
- AE-26 — `merchants.gd` god-object and duplicated ledger code unchanged (`existing/artifacts_economy__muse.md:38`).
- AE-27 — Test gaps as listed there, plus TE-10 (`existing/artifacts_economy__muse.md:39`).
- AE-28 — Early Master still consumed before the grade check (`game/scripts/tower.gd:322`) (`existing/artifacts_economy__muse.md:40`).
- AE-29 — Body/rune pack duplicates still allowed, artifact packs unique (`existing/artifacts_economy__muse.md:41`).
- AE-30 — Start-artifact mastery/rarity-shift still absent (`existing/artifacts_economy__muse.md:42`).
- AE-31 — Royal crafted-rune price still ignores graft discounts (`existing/artifacts_economy__muse.md:43`).
- AE-32 — Crowded Army wording still hides the growth replacement (`existing/artifacts_economy__muse.md:44`).
- AE-33 — Dead bazaar/quality data paths unchanged (`existing/artifacts_economy__muse.md:45`).
- AE-34 — Boiling Lava splash still missing (duration mod only) (`existing/artifacts_economy__muse.md:46`).
- AE-35 — Start cards still all-epic (`game/scripts/structures.gd:249`) (`existing/artifacts_economy__muse.md:47`).
- AE-36 — Won die card still not clickable (`game/ui/pack_stage.gd:273`) (`existing/artifacts_economy__muse.md:48`).
- R03/E03 (unnumbered in existing) — path-extension on classic `map.path` successor still likely no-ops on roads/v3 routes; excluded from the v3 pool (`existing/artifacts_economy__muse.md:443`).

## Disagreements

One scope correction to the existing report. AE-06 concludes "Only Greed
(`shop_price` ×1.2) works" (`existing/artifacts_economy__muse.md:244`).
That is overstated: Greed works for body, pack, service and resident prices
through `_price` (`game/scripts/bazaar_v3.gd:892`) but never reaches any rune
price — castle runes bypass the bazaar entirely and rune-merchant runes
early-return via `economy.rune_cost` (`game/scripts/bazaar_v3.gd:878`,
`game/scripts/economy.gd:51`). This is TE-03 above; the rest of AE-06
(axes with no consumer at all) stands.

No other material disagreement: spot-re-verified AE-11, AE-12, AE-13,
AE-24, AE-28 and AE-36 against this copy and they hold as written. AE-02,
AE-03, AE-08 and AE-18 differ only by the 10-Dec fixes noted in Overlap.

## Trail suspicions checked and cleared (no finding)

- All 36 `grants_effect` artifacts have consumers: burn/chain/graft/tower in
  `game/scripts/meta/spec_combat.gd:33` and `game/scripts/meta/spec_towers.gd:52`,
  poison clock/intensify in `game/scripts/combat_statuses.gd:354` and
  `game/scripts/combat_statuses.gd:699`; artifact-effects API
  (`effective/applied/expiring/graft/extend_field/field_expired`) is called
  from `game/scripts/combat_fields.gd:172`, `game/scripts/combat.gd:492`.
- Every v3 build-mod stat in `game/data/artifacts_v3.json` has a consumer
  (`dot_tick_rate`/`dot_max_stacks`/`threshold_reduce` in
  `game/scripts/combat.gd:251`, `chain_bounces` in
  `game/scripts/meta/spec_combat.gd:243`, `body_targets` in
  `game/scripts/bodies.gd:329`, field/area stats in
  `game/scripts/combat_fields.gd:150`); every named v3 `hook:` id is wired
  (poison trail, growing field, steam, storm cloud — Python twin applies
  wet+conductive too, `game/rules/python/sim_routes.py:187`, so that pairing
  is deliberate in both engines).
- N15 summing both bodies' `paid` is intended (`game/docs/DECISIONS.md:2794`);
  N18 watchtower exclusion is implemented (`game/scripts/structures.gd:1030`);
  L03 summon grouping being all-or-nothing matches its text
  (`game/scripts/locale/en.json:1666`, `game/scripts/minis.gd:50`).
- `render.chest128` family/size states in the ritual
  (`game/ui/pack_stage.gd:407`) could not be verified: this text copy has no
  `assets/` tree or F2D manifest — UNVERIFIED, no finding claimed.

REPORT COMPLETE
