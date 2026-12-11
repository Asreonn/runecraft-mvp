# RuneCraft — Player-facing texts audit, trail follow-up (reports/trail_texts__muse.md)

Scope: follows `trails/runecraft_player_facing_text_audit.md`. Every file/line below was re-opened in this session. Paths are relative to `game/`. No files under `game/` were modified; no Godot/Python tests were executed, so runtime behaviour derived only from static reading is marked UNVERIFIED where relevant. Binding spec: `docs/DECISIONS.md`, `docs/UI_RULES.md:75` ("No helper or explainer text. A panel is its title plus the decision.").

## Summary table

| id | type | severity | title | file:line |
|---|---|---|---|---|
| NT-01 | bug | P1 | Roads-retargeted artifact cards use pre-roads `_short` texts (C02/C03/C04/S05 have no `_short_roads`) | `scripts/locale/en.json:1611` |
| NT-02 | bug | P1 | S05 plain text and Dry Spring / Short Fuse plain curse texts describe passive-mana/countdown systems removed by Model A | `scripts/locale/en.json:1693` |
| NT-03 | spec mismatch | P1 | Classic named tower packs ("Deadeye", "Barrage", …) roll any open v2 body; authored `pool` is ignored | `data/shop_v1.json:7` |
| NT-04 | bug | P2 | Run-v3 gamble pack title renders the raw key `pack_kind_gamble_any` | `scripts/bazaar_v3.gd:169` |
| NT-05 | text | P2 | V3 STEAM `_short` is cut mid-word in EN and TR ("steam bu…") | `scripts/locale/en.json:1511` |
| NT-06 | text | P2 | Compiled mana-mark text still uses undefined "income budget" jargon after the static-text rewrite | `scripts/locale/en.json:804` |
| NT-07 | text | P2 | TR altar line leaks the EN decimal point (`×1.5`) via a raw-float `T.t` value | `scripts/structures.gd:1367` |
| NT-08 | text | P2 | Portal enemy desc omits the 5 s portal lifetime that the info layer already supplies | `scripts/locale/en.json:2806` |
| NT-09 | text | P2 | RuneLib `_f()` rounds radii/values to one decimal, inflating quarter values (0.45→0.5, 1.25→1.2) | `scripts/rune_lib.gd:1338` |
| NT-10 | tangled | P2 | D6-removed helper lines survive as dead locale keys (`body_use`, `body_tip_inv`, `inspect_*_help`, `body_mechanic_short_*`) | `scripts/locale/en.json:1254` |

Severity key (per brief): P0 = crash, softlock or save loss; P1 = wrong gameplay information; P2 = minor. No P0 was found in this trail.

---

## NT-01 — Roads artifact cards show the pre-roads short text (P1, bug)

- **Scenario:** Run V3 / roads_v1 map. An artifact reward card is what the player reads before taking the relic. `card_text` prefers `_short` (`scripts/artifacts.gd:581-582`), and `text()` appends `_roads` only when that key exists (`scripts/artifacts.gd:587-588`). Four of the five roads-retargeted artifacts have a `_desc_roads` but **no** `_short_roads` — the only `_short_roads` key in EN is N18's (`scripts/locale/en.json:2597`). So on roads maps the card shows the classic effect while the tooltip (`text(id, "desc")`, `scripts/artifacts.gd:603-604`) shows the roads effect:
  - C02 Trader's Seal: card `"{merchant_discount_pct}% off shop and merchant prices"` = 5% (`scripts/locale/en.json:1611`; param `merchant_discount` 0.05 at `data/artifacts_v1.json:50`). Roads reality: travelling merchants 20% (`traveling_discount` 0.2 at `data/artifacts_v1.json:51`, applied at `scripts/artifacts.gd:321`), castle shop unchanged (`scripts/artifacts.gd:324-326`), plus one extra wave — exactly what the roads desc says (`scripts/locale/en.json:1610`).
  - C03 Founding Hammer: card `"First tower on each map attacks ×{attack_speed_mult} as fast"` = ×1.1 once per map (`scripts/locale/en.json:1615`; `data/artifacts_v1.json:68`). Roads desc: first tower beside **each road**, ×1.2, while held (`scripts/locale/en.json:1614`; `data/artifacts_v1.json:69`).
  - C04 Cracked Chalice: card `"+{boss_stones} Mana Stones per camp boss"` = +2 per boss (`scripts/locale/en.json:1619`). Roads desc: +2 Mana Stones **for every attack its camp made** (`scripts/locale/en.json:1618`; `stones_per_attack` at `data/artifacts_v1.json:86`) — a much larger payout described as the small one.
  - S05 Mana Spring: card `"×{mana_regen_mult} passive mana and early-start bonus"` = ×1.1 (`scripts/locale/en.json:1695`). Roads desc: wave-clear mana ×1.25 (`scripts/locale/en.json:1694`; `data/artifacts_v1.json:512-513`). See also NT-02.
- **file:line:** `scripts/artifacts.gd:581`, `scripts/artifacts.gd:587`, `scripts/locale/en.json:1611`, `scripts/locale/en.json:1615`, `scripts/locale/en.json:1619`, `scripts/locale/en.json:1695`.
- **Test gap:** `tests/test_artifact_texts.gd:39-53` only iterates suffixes `desc`/`short`, checks placeholders against classic params, and checks `card_text` length ≤ 70 (`tests/test_artifact_texts.gd:30`). Nothing resolves a `_desc_roads`/`_short_roads` key or calls `card_text` in a roads context (`_ctx_roads`, `scripts/artifacts.gd:82-84`), so the card/tooltip mismatch above passes the suite. Green/red status of the suite is UNVERIFIED (not run).
- **Suggested fix:** add `_short_roads` for C02/C03/C04/S05 in EN+TR, each ≤ 70 characters (e.g. C02 "Travelling merchants −20%, stay 1 wave longer", C03 "First tower beside each road ×1.2 while held", C04 "+2 stones per camp attack", S05 "Wave-clear mana ×1.25"); extend `test_artifact_texts.gd` to resolve roads variants and assert `card_text` under a roads context equals the `_short_roads` text.

## NT-02 — Passive-mana / countdown texts describe systems Model A removed (P1, bug)

- **Scenario:** Shipped spec: `passive_mana: false` (`data/rune_mechanics_v1.json:595`, note at `:596` "no mana from waiting"), `manual_start: true` (`data/rune_mechanics_v1.json:5370`), decided in `docs/DECISIONS.md:2743-2744` (unlimited preparation, no passive mana). Against that:
  - **S05 (all shipped runs off-roads):** plain desc/short promise multiplying passive income and early-start mana by ×1.1 (`scripts/locale/en.json:1693`, `:1695`). Runtime: passive ticks run only `if passive_mana()` (`scripts/game.gd:982-983`); `early_call_bonus()` returns 0 when not passive (`scripts/game.gd:3170-3172`). S05's real shipped effect is `wave_clear_mult` ×1.25 (`scripts/artifacts.gd:315-317`), applied on every wave clear when passive mana is off (`scripts/game.gd:1668-1670`). The roads desc already says this (`scripts/locale/en.json:1694`); the plain texts do not.
  - **Dry Spring (off-roads):** effect text "Passive mana income −{n}%" (`scripts/locale/en.json:1460`) for axis `mana_regen` ×0.8 (`data/structures_v1.json:260-262`). The only consumer is `effective_mana_regen()` (`scripts/game.gd:3175-3176`, via `structures.modifier("mana_regen")` at `scripts/structures.gd:614-619`), reachable only under the passive guards above — so in shipped off-roads runs the curse is a no-op wearing a −20% label. On roads the retargeted text/effect is correct (`scripts/locale/en.json:1461`, `scripts/game.gd:1671`, `:1677-1680`).
  - **Short Fuse (off-roads):** effect text "Build countdown −{n}%" (`scripts/locale/en.json:1463`) for axis `countdown` ×0.75 (`data/structures_v1.json:267-269`). The countdown value is still assigned (`scripts/game.gd:1404`, `:1162`) but `_waves` returns immediately when `manual_start()` (`scripts/game.gd:1135-1136`), so it never ticks and the curse does nothing off-roads. Roads variant ("Enemies move +{n}% faster", `scripts/locale/en.json:1464`) is the live one.
- **file:line:** `scripts/locale/en.json:1693`, `scripts/locale/en.json:1460`, `scripts/locale/en.json:1463`, `data/rune_mechanics_v1.json:595`, `scripts/game.gd:3170`.
- **Caveat:** frozen old-loop fixtures (`fresh_loop_v2 = false`, `docs/DECISIONS.md:2748`) legitimately run with passive mana/countdown; there the plain texts are correct. Reachability of a non-roads player run in the shipped build is UNVERIFIED (flagless saves keep the v1 map per `game/CLAUDE.md:53-55`).
- **Suggested fix:** key the wording on the live predicates like the roads retarget already does (`scripts/structures.gd:647-655`): when `not passive_mana()`, S05 plain desc/short should state the wave-clear multiplier actually applied and Dry Spring should state its roads/wave-clear axis or be disabled off-roads; when `manual_start()` is true, Short Fuse's plain effect should not promise a countdown. Do not blanket-rewrite, or the frozen old-loop fixtures lose their correct texts.

## NT-03 — Named classic tower packs do not deliver their named body (P1, spec mismatch)

- **Scenario:** Classic travelling/castle merchants sell packs whose kind names a legacy tower class: `tower_sharpshooter` pool `["sharpshooter"]` (`data/shop_v1.json:7-12`), likewise volley/siege/nova/focus/trapper (`data/shop_v1.json:13-42`), labelled "Deadeye", "Barrage", "Bombard", "Pulse", "Sear", "Snare" (`scripts/locale/en.json:1257-1262`). Offers pick a random tower kind (`scripts/merchant_pools.gd:82-84`, `scripts/merchants.gd:90-95`). On purchase, `Packs.generate` reads only the def's `type` for rarity weights (`scripts/packs.gd:74-83`); the authored `pool` is never read (no `.pool` access in `scripts/packs.gd`), and `roll_body` returns any open body of the rolled rarity (`scripts/packs.gd:41-55`) — attackers only, or supporters too on `supporters_v1` runs (`scripts/bodies.gd:114-116`). A "Deadeye Pack" therefore routinely contains e.g. a Rhythm or Sentinel body. The pack name/quality/size is all the player knows before paying (`ui/merchant_skin.gd:21`, `ui/merchant_panel.gd:1803`).
- **file:line:** `data/shop_v1.json:7`, `scripts/packs.gd:71`, `scripts/locale/en.json:1257`.
- **Intent UNVERIFIED:** no design document naming these packs as flavour-only archetypes was found under `docs/` (grep `Deadeye.*pack|tower_sharpshooter` in `docs/` found nothing); if the names are meant as flavour, the `pool` fields in `data/shop_v1.json` are dead data that invites exactly this misreading.
- **Suggested fix:** either (a) make `generate` respect `pool` by mapping each legacy class to its v2 body (design decision), or (b) retire the six specific kinds from offer pools so only `tower_any` is sold (`scripts/merchant_pools.gd:82` filter), and delete the six `pack_kind_tower_*` labels with NT-10's sweep.

## NT-04 — Run-v3 gamble pack title shows a raw locale key (P2, bug)

- **Scenario:** Run V3 gambler sells a `gamble` pack (`data/merchants_v4.json:80-85`, size table `:103-110`, size `small`). Opening it sets pending kind `gamble_any` (`scripts/bazaar_v3.gd:169`). The reveal title is built as `T.t("v8_pack_title", {"kind": T.t("pack_kind_" + pack.kind)})` (`ui/pack_stage.gd:231`, blank variant `:332`), and the merchant card name uses the same lookup (`ui/merchant_skin.gd:21`). No `pack_kind_gamble_any` key exists in EN or TR (neighbouring keys are `pack_kind_tower_any` at `scripts/locale/en.json:1263`, `pack_kind_rune_any` at `:1815`, `pack_kind_artifact_any` at `:3760`), and `I18n.t` returns the key itself for a missing key (`ui/i18n.gd:50`), so the title reads "pack_kind_gamble_any Pack". The stall line itself is correctly named via `bz4_gamble_name` (`ui/merchant_panel.gd:1625`), so only the opening ritual title is broken.
- **file:line:** `scripts/bazaar_v3.gd:169`, `ui/pack_stage.gd:231`, `ui/i18n.gd:50`.
- **Suggested fix:** add `pack_kind_gamble_any` to both locales (EN "Gamble", TR "Kumar", cf. TR `bz4_gamble_name` "Kumarbaz Sandığı" at `scripts/locale/tr.json:3783`), and add a dynamic-key existence check for `pack_kind_*`/`pack_size_*`/`rarity_*` in `tests/test_artifact_texts.gd` style (no such sweep exists today; see NT-10).

## NT-05 — STEAM artifact short is cut mid-word (P2, text)

- **Scenario:** EN card short reads "A fire hit on a wet enemy consumes wet: a 1-tile steam bu…" (`scripts/locale/en.json:1511`) against the full desc (`:1510`); TR likewise ends "1 karo buha…" (`scripts/locale/tr.json:1511`). Reward cards prefer `_short` (`scripts/artifacts.gd:581-582`), so this is the text players actually read for V3 STEAM. It is the only EN `_short` ending in an ellipsis (grep `"…"` over `_short` keys). Every other fixed V3 short now reproduces its desc minus the final period (e.g. `:1478`, `:1526`).
- **file:line:** `scripts/locale/en.json:1511`, `scripts/locale/tr.json:1511`.
- **Suggested fix:** rephrase to a complete short ≤ 70 chars, e.g. EN "Fire hit consumes Wet: 1-tile steam burst + 1 Burn", TR equivalent; the 70-char card limit is enforced at `tests/test_artifact_texts.gd:30`.

## NT-06 — Compiled mana-mark text still says "income budget" (P2, text)

- **Scenario:** The Dec 9/10 round-3 rewrite replaced "income budget" with "the tower's mana gain limit" in the static mana texts (`tools/vnext/text_overrides.json:2` doc line; applied at `scripts/locale/en.json:505`, `:511`, `:517`). The compiled (dynamic) template was missed: `op_mana_mark` still reads "…into the income budget" (`scripts/locale/en.json:804`; TR "gelir bütçesine" at `scripts/locale/tr.json:804`). The keyword definition repeats the term (`data/keywords_v1.json:313`) and its alias list contains no "income budget" entry (`data/keywords_v1.json:314-319`), so Alt-hover cannot open a definition for the phrase from that sentence. The compiled text also omits the cap the static text states ("Up to the tower's mana gain limit", `scripts/locale/en.json:505`).
- **file:line:** `scripts/locale/en.json:804`, `data/keywords_v1.json:313`.
- **Suggested fix:** rewrite `op_mana_mark` in both locales to the gain-limit wording (keeping `{dur}`/`{pct}`), and align the `mana_mark` keyword definition (`data/keywords_v1.json:313`, `:323`).

## NT-07 — TR altar blessing multiplier shows an EN decimal point (P2, text)

- **Scenario:** The altar decision line substitutes `{mult}` with the raw float `data().blessing.multiplier` (1.5, `data/structures_v1.json:104-105`) via `scripts/structures.gd:1367`. `I18n.t` stringifies explicit values with plain `str()` and no locale decimal handling (`ui/i18n.gd:69-70`) — the TR-aware `_fmt_param` (`ui/i18n.gd:24-26`) is only used for auto-injected artifact params. TR locale declares `decimal: ","` (`scripts/locale/tr.json:3`) and its altar line is "Bir rünü ×{mult} kutsa…" (`scripts/locale/tr.json:1346`), so a TR player reads "×1.5" where every other TR number uses a comma.
- **file:line:** `scripts/structures.gd:1367`, `ui/i18n.gd:69`, `scripts/locale/tr.json:1346`.
- **Suggested fix:** format the value at the call site with the existing TR-aware helpers (e.g. `Artifacts._number` pattern at `scripts/artifacts.gd:599-601`), or localize float values inside `I18n.t` for explicit `vals` too; add a TR decimal-separator assertion for this line.

## NT-08 — Portal desc omits the portal lifetime (P2, text)

- **Scenario:** `enemy_portal_desc` says enemies reaching the first portal "come out {ahead} tiles further along the road" with no lifetime (`scripts/locale/en.json:2806`; TR same at `scripts/locale/tr.json:2806`). The portals actually expire after `duration` seconds (`scripts/enemy.gd:47` config; expired portals are filtered out at `scripts/enemy_v3_runtime.gd:38-39`, created with `left = duration` at `:170-171`). `EnemyInfo` already supplies a `{duration}` param (`scripts/enemy_info.gd:51-53`), and the duration text exists — in `enemy_portal_weak` ("The portals vanish after {duration} s.", `scripts/locale/en.json:2807`) — which no renderer displays (see Overlap, TX-18). First-sighting and hover therefore never tell the player the window is 5 s at base stats. Execution UNVERIFIED (static reading).
- **file:line:** `scripts/locale/en.json:2806`, `scripts/enemy_info.gd:52`, `scripts/enemy_v3_runtime.gd:170`.
- **Suggested fix:** append the lifetime to the desc template in both locales (e.g. "…for {duration} s"), or render the `weak` line; the param is already plumbed.

## NT-09 — One-decimal formatting inflates quarter radii in rune texts (P2, text)

- **Scenario:** `RuneLib._f` formats every non-integer with one decimal (`scripts/rune_lib.gd:1338-1341`, via `_fixed` at `:1295-1296`, whose comment at `:1292-1294` documents ties-to-even rounding), and `_tmpl` routes all grade stats and op params through it (`scripts/rune_lib.gd:1367-1387`). Concrete quarter values therefore display rounded:
  - Meteor Crater Impact radius: grade stats `area_r` 0.45/0.55/0.65/0.75 (`data/rune_mechanics_v1.json:3202`, `:3207`, `:3213`, `:3219`), runtime `r: "$area_r"` (`:3237`), static text "within {area_r} tiles" (`scripts/locale/en.json:367-368`) → displayed ≈0.5/0.6/0.7/0.8 tiles.
  - ExpandingRing graft radius 1.25 (`data/rune_mechanics_v1.json:3447-3448`) via `rl._f(p.r)` (`scripts/rune_describe.gd:296`) into "radius of {radius} tiles" (`scripts/locale/en.json:732`) → 1.2 tiles.
  - ScatteredImpacts graft spread 0.75 / r 0.45 (`data/rune_mechanics_v1.json:3495-3496`) via `rl._f(p.spread)` (`scripts/rune_describe.gd:300`) into "within {spread} tiles" (`scripts/locale/en.json:734`) → 0.8 tiles.
  The codebase already has the exact-precision alternative (`_seconds`, two decimals, `scripts/rune_lib.gd:1346-1348`, used only for the stacks interval at `scripts/rune_describe.gd:125`) and uses up to 4 decimals for body texts (`ui/merchant_skin.gd:38-42`). Displayed values above are derived from the documented ties-to-even `%.1f` rule; exact Godot output was not executed (UNVERIFIED by execution).
- **file:line:** `scripts/rune_lib.gd:1338`, `data/rune_mechanics_v1.json:3202`, `scripts/locale/en.json:367`.
- **Test gap:** `tests/test_locale.gd` (per existing report §1) asserts resolution/`?`-freeness, not numeric fidelity, so a 0.45→0.5 display passes. (Suite status UNVERIFIED here.)
- **Suggested fix:** route radii/spreads/durations through a trims-trailing-zero 2-decimal formatter (generalize `_seconds` or mirror `exact_number`), and add a numeric-fidelity test comparing formatted output against the source stat for the meteor grades.

## NT-10 — D6-removed helper lines survive as dead locale keys (P2, tangled)

- **Scenario:** Playtest decision D6 removed the `body_mechanic_short_*` line and the `body_use` advice line from cards/tips and rewrote mechanic lines as concrete numbered sentences (`docs/design/run_v3/PLAYTEST_2026-12-09.md:100-102`). The code complies — `body_tip` builds name/stats/mechanic line only (`ui/merchant_skin.gd:118-127`) and the drag hint now uses `body_place_hint` (`ui/hud_tower_card.gd:131`) — but the removed texts remain in both locales: `body_use` (`scripts/locale/en.json:1254`), `body_tip_inv` (`:1256`), `inspect_dps_help`/`inspect_mana_help` (`:1724-1725`), and `body_mechanic_short_*` for all 14 attacker mechanics (`:1793-1806`). A grep over `scripts/`, `ui/` and `tests/` finds no caller for any of them (only the locale files, the playtest doc, and `tests/test_playtest_1209_ui.gd:49`, which asserts tips do **not** contain `body_use` — an absence check on output text, not on key existence). The EN/TR schema-parity rule (`scripts/rune_lib.gd:1482-1497`) keeps the dead keys symmetric forever, and nothing sweeps for unused keys, so re-adding one to a tooltip would silently reintroduce exactly the helper text `docs/UI_RULES.md:75` bans.
- **file:line:** `scripts/locale/en.json:1254`, `scripts/locale/en.json:1793`, `tests/test_playtest_1209_ui.gd:49`.
- **Suggested fix:** delete the D6 set from both locales, and add a report-only-then-enforcing usage sweep for `ui.*` keys that is allowlist-aware for dynamically built keys (e.g. `"body_mechanic_" + mech`, `ui/merchant_skin.gd:103`).

---

## Overlap

- NT-01 partial overlap with TX-29(b) (`_desc_roads` skipped by the `i18n.gd` injection test) — distinct shipped cause: the `_short_roads` keys mostly do not exist.
- NT-02 partial overlap with TX-29/TX-30 (fragile artifact text paths / hardcoded numbers) — the passive/countdown semantics themselves were not in the existing report.
- NT-05 is the residual of TX-01 after its fix (see Disagreements).
- NT-06 is the surviving half of TX-28's "income budget" item (see Disagreements).
- NT-08 overlaps TX-18 (enemy `weak` computed but never rendered), which is where the portal duration text currently lives.
- NT-09 overlaps existing §7.1 (no numeric-binding test for dynamic descriptions); the `_f` rounding mechanism itself is new.
- NT-10 overlaps TX-19 (dead locale material in general); the D6 decision trail and the specific key set are new.
- Trail items re-verified and already in the existing report, not re-filed: TX-02 contagion 50% (`scripts/rune_describe.gd:129`), TX-05 boss HP (`scripts/enemy_info.gd:17-21`), TX-06 tutorial soft-lock (`scripts/intro_director.gd:222-230`), TX-15 `tip_alt` (`ui/hud_tooltip.gd:97`), TX-16 glossary gaps (no `prime`/`static`/`lit`/… keys in `data/keywords_v1.json` or `ui/keyword_text.gd`), TX-31 intro `DURATION` dead constant (`scripts/intro_director.gd:11`).

## Disagreements

- **TX-28 is partly stale in this snapshot.** Its "income budget" examples cite the static mana texts (`scripts/locale/en.json:505,511,517`) and its hive example cites "every {op_summon_bite_s} s before Mother Hive" at `:469`. Neither string exists now: the static mana texts read "Up to the tower's mana gain limit" (`:505`, `:511`, `:517`) and the hive desc ends "…every {op_summon_bite_s} s." (`:469`), matching round-3 override doc `tools/vnext/text_overrides.json:2` ("no 'before Mother Hive', 'income budget' jargon -> the tower's mana gain limit", applied at `:252-272`). The item survives only in the compiled template (NT-06). Its remaining parts still reproduce: identities naming gated abilities — Fire (`scripts/locale/en.json:69`; `fire_trail` grade 3 at `data/rune_mechanics_v1.json:955-956`), Poison naming Contagion (`scripts/locale/en.json:177`; grade 4 at `data/rune_mechanics_v1.json:1937-1938`), Hive "kills hatch more beetles" (`scripts/locale/en.json:465`; `brood` grade 2 at `data/rune_mechanics_v1.json:4336-4337`) — and the unquantified static Wet resist drop (`scripts/locale/en.json:223` vs quantified compiled `:800`).
- **TX-01 no longer reproduces as filed.** The EN V3 `_short` texts are complete in this snapshot (e.g. "ticks 1.5× as often" `scripts/locale/en.json:1478`, "Bleed damage × 1.25" `:1487`, "Meteors fall every × 0.75 of the time" `:1526`), consistent with `existing/README.md:69` ("Düzeltildi. 14 metin"). The trail's search snippets still show the truncated forms, i.e. the trail predates that fix. The one remaining truncation-family defect is the STEAM mid-word cut (NT-05); the V3S first-clause shorts (e.g. `scripts/locale/en.json:1568`, `:1574`, `:1586`) are a consistent convention with full descs in tooltips, not decimal truncation.

UNVERIFIED items: NT-03 design intent for named packs; NT-09 exact Godot `%.1f` output (derived from the documented ties-to-even rule, not executed); NT-02 reachability of non-roads player runs; current pass/fail status of every cited test (none were run).

REPORT COMPLETE
