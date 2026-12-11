# RuneCraft audit, trail follow-up — Enemies, camps, armies and waves

Follow-up to the investigation trail in `trails/enemy_and_wave_systems_audit.md`, against the current
read-only copy in `./game` (which already contains the fixes listed in `existing/README.md`). Every
claim below cites a `file:line` re-opened for this report; anything not statically provable is marked
UNVERIFIED. Binding spec is `game/docs/DECISIONS.md`; numbers for run v3 live in `game/data/run_v3.json`
(`game/docs/DECISIONS.md:3015`, `game/data/run_v3.json:3` — "the user tunes ONLY this file").
Findings already in `existing/enemies__muse.md` (E01–E26) are listed only in the Overlap section.

| id | type | severity | title | file:line |
|---|---|---|---|---|
| T01 | bug / spec mismatch | P1 | Run-v3 kill mana, wave-clear mana and kill stones pay the classic spec numbers; the run_v3 economy table and its helpers are never called | `game/scripts/game.gd:1664`, `game/scripts/game.gd:2179`, `game/data/run_v3.json:283` |
| T02 | text / tangled | P2 | Dead tuning knobs: `wave.max_new_per_map` and `wave.double_wave_bonus` in the "tune only this file" data are never read | `game/data/run_v3.json:136`, `game/data/run_v3.json:161`, `game/scripts/game.gd:1500` |
| T03 | bug / text | P2 | Scout-report event option promises wave preview + double-wave bonus; both effects go to a ledger nobody reads | `game/data/events_v1.json:794`, `game/scripts/events.gd:774`, `game/scripts/game.gd:1502` |
| T04 | bug | P2 | Map-end salvage bonus scales by bare map tier, ignoring the seal tier step and chosen start tier | `game/scripts/game.gd:1610` |
| T05 | tangled / test gap | P2 | Save-codec director-camp validator (incl. its v3 branch) is gated off for v3 saves; a double wave's `recent`/`completed_wave` mismatch is masked by the same gate | `game/scripts/save_codec.gd:134`, `game/scripts/save_codec.gd:600`, `game/scripts/game.gd:358` |
| T06 | text / bug | P2 | Flagless build-phase enemy tip stats are computed for the *completed* wave, not the previewed next wave | `game/scripts/enemy_info.gd:14`, `game/ui/hud.gd:853` |
| T07 | spec mismatch | P2 | Boss-map wave 6 is the only v3 wave where the per-type camp axis activates, and its HP component drops while armor/resist/speed jump (intent UNVERIFIED) | `game/scripts/enemy.gd:346`, `game/data/rune_mechanics_v1.json:5741` |
| T08 | text | P2 | Roads/v3 camp inspector never shows an army (no counts, empty before first attack) despite its header promising "army … ×count" | `game/ui/camp_inspector.gd:4`, `game/ui/camp_inspector.gd:316`, `game/scripts/enemy_camps.gd:574` |
| T09 | spec mismatch | P2 | Wanda portals only affect enemies on the *same camp's* curve object; enemies from the linked second entry on the merged road never teleport (reachability UNVERIFIED) | `game/scripts/enemy_v3_runtime.gd:170`, `game/scripts/enemy_v3_runtime.gd:183` |

## New findings

### T01 (P1, bug/spec) — run-v3 wave economy pays classic numbers, run_v3 table dead

The v3 economy table says kill mana 5 × tier money multiplier, wave-clear `(45 + 10·wave) × money_mult`,
and kill stones halved (`game/data/run_v3.json:283-288`; helpers at `game/scripts/run_v3.gd:85-91`,
`money_mult` at `game/scripts/run_v3.gd:63-64`). No caller of `RunV3.wave_clear_mana`/`RunV3.kill_mana`
exists in `game/scripts` (only the definitions). Live payouts instead use the classic spec:

- Wave-clear: `wave_clear_reward` reads `spec.economy.wave_clear_mana` (`game/scripts/game.gd:1664-1667`):
  base 50 + 5·n plus the folded regen 2.0 × 50 s (`game/data/rune_mechanics_v1.json:594`, `:639-644`;
  `passive_mana` is false, `game/data/rune_mechanics_v1.json:595`, `game/scripts/game.gd:900-901`), i.e.
  **150 + 5n mana**. Tier-1 wave 1: designed `(45+10)·1 = 55`, paid **155**; wave 5: designed 95, paid 175.
  The tier money multiplier that champion money *does* apply (`game/scripts/enemy_camps.gd:405`) is absent here
  (artifacts/curse multipliers at `game/scripts/game.gd:1668-1671` aside).
- Kill mana: every kind's `mana_reward` is the classic fallback — no enemy kind defines `mana`
  (`game/scripts/enemy.gd:15-61`), so it is `mana_per_kill` = 6 (`game/scripts/enemy.gd:404`,
  `game/data/rune_mechanics_v1.json:597`), then × seal/double/mods/terrain (`game/scripts/game.gd:2177-2179`)
  but never × `money_mult(tier)`. At tier 7 the designed value is 5 × 1.9 = 9.5 vs paid 6 (before seal/double).
- Kill stones: kind stones × reward multiplier, rounded (`game/scripts/game.gd:2182`,
  table `game/data/rune_mechanics_v1.json:598-615`); `stones_per_kill_scale: 0.5`
  (`game/data/run_v3.json:284`) is never applied, so v3 stone income is roughly double the table's intent.

BALANCE §5.2 (`game/docs/design/run_v3/BALANCE.md:132-133`) also specifies tier-scaled kill/wave-clear income
(its absolute numbers 6 and 60+12n are themselves stale vs the data file, cf. E24 — but the live formula
150+5n/flat-6 matches neither text). `wave` is per-map in v3 (reset at `game/scripts/game.gd:1398`), so
`RunV3.wave_clear_mana(n, v3_tier())` would slot in directly.

*Suggested fix:* branch on `RunV3.active` in `wave_clear_reward` and in `on_enemy_killed`: wave-clear =
`RunV3.wave_clear_mana(n, v3_tier())` (keep artifacts/curse/seal/double multipliers at their existing call
sites, `game/scripts/game.gd:1279-1280`); kill mana base = `RunV3.kill_mana(v3_tier())`; apply
`stones_per_kill_scale` before `roundi` with an explicit rounding rule (normal/fast at 1 stone become the
borderline cases). Re-check the §8 seal-reward budget (E05) in the same pass. *Test gap:*
`game/tests/test_run_v3_flow.gd:19` asserts only the helpers (55/5); `game/tests/test_loop_v2.gd:127` pins the
live classic formula on a non-v3 game — nothing asserts a v3 payout.

### T02 (P2, text/tangled) — two run_v3 wave knobs do nothing

`wave.max_new_per_map: 1` (`game/data/run_v3.json:136`) has no reader in `game/scripts`;
`RunV3.intro_kind` limits by `max_new_per_run` (`game/scripts/run_v3.gd:214-215`, data `:137`). The
one-new-kind-per-map behaviour currently holds structurally (single `v3.intro[index]` slot,
`game/scripts/enemy_camps.gd:237-243`), so the field is dead but harmless — until someone tunes it.
`wave.double_wave_bonus: 0.25` (`game/data/run_v3.json:161`) likewise has no reader; the payout is the
hardcoded `V3_DOUBLE_BONUS := 1.25` (`game/scripts/game.gd:1500-1503`, matching DECISIONS
`game/docs/DECISIONS.md:3021-3022`). Both sit in the file the design says is the *only* tuning file
(`game/data/run_v3.json:3`).

*Suggested fix:* read both from `RunV3.cfg().wave` (intro: count distinct `v3.intro` values for the map;
double: `1.0 + float(cfg.wave.double_wave_bonus)`), or delete the fields. Add a data-usage test that every
`run_v3.json` wave/economy key has a reader.

### T03 (P2, bug/text) — scout-report event choice pays nothing

The free card of the scout-report event grants `wave_preview` with `double_wave_bonus_add: 0.1`
(`game/data/events_v1.json:791-797`); the card lines promise "The next {n} waves are revealed" and a
double-wave reward (`game/scripts/events.gd:1624-1628`, text at `game/scripts/locale/en.json:3445-3446`).
Applying the effect only writes a ledger entry (`game/scripts/events.gd:774-780`). No script reads a
`wave_preview` ledger entry or `double_wave_bonus_add` (search over `game/scripts` finds only the display
code): `v3_double_mult()` returns the constant regardless of ledger (`game/scripts/game.gd:1502-1503`), and
in exact v3 build phase the next-wave mix is suppressed for roads runs (`game/ui/hud.gd:849-856`,
`game/ui/hud_status.gd:526`), so the preview half is invisible too. The alternative card costs 20 mana
(`game/data/events_v1.json:802-812`), so picking the "free" option silently gets nothing.

*Suggested fix:* either wire it (`v3_double_mult` sums active `double_wave_bonus_add` ledger params;
build-phase preview shows `camps.armies(wave+1..wave+n)` kinds when a preview ledger entry is active) or
delete the effect fields and the two card lines.

### T04 (P2, bug) — salvage map bonus ignores seal/start tier steps

`_v3_salvage` computes `var k := RunV3.tier(int(campaign.run.map_index))`
(`game/scripts/game.gd:1610`) — the two extra arguments default to 0 (`game/scripts/run_v3.gd:39-43`) —
and scales the map-victory bonus by `money_mult(k)` (`game/scripts/game.gd:1612-1613`). The actual tier
includes the seal step and the run's chosen start tier (`game/scripts/game.gd:1451-1453`), and champion
money correctly uses it (`game/scripts/enemy_camps.gd:405`). BALANCE says the map bonus uses "the same
scale" (`game/docs/design/run_v3/BALANCE.md:136`). Scenario: seal `tier_add` 2 plus start tier 3 on a map
→ the bonus is short `0.15 × 5 × 80 = 60` mana and `0.15 × 5 × 8 = 6` stones versus the actual tier.
(The analytic balance tool replicates the bare-tier behaviour on purpose, noting the discrepancy in a
comment, `game/tools/balance_calc/model.py:500-502`.)

*Suggested fix:* `var k := v3_tier()` in `_v3_salvage`. *Test gap:* `game/tests/test_run_v3_flow.gd:57-62`
replicates the bare-tier formula, in a fixture where seal/start steps are 0 anyway.

### T05 (P2, tangled/test gap) — director-camp save validator never runs for v3 saves

`SaveCodec._director_camps` has a dedicated v3 branch (1–2 camps, max 6 attacks,
`game/scripts/save_codec.gd:583-587`), but it is only called when `roads_save` is true
(`game/scripts/save_codec.gd:143`), and `roads_save` requires the `roads_v1` modifier
(`game/scripts/save_codec.gd:134`) — which game setup deliberately sets only when the run is *not* v3
(`game/scripts/game.gd:354-358`). The neighbouring artifact check already treats v3 as roads
(`game/scripts/save_codec.gd:99`), so this looks like a missed case, not intent: corrupt v3 camp states
(`attacks_left` out of range, bogus `seen_kinds`, unknown troops in cached armies) pass `check()` at
publish/load (`game/scripts/save_codec.gd:588-621` never executes for v3).

The same gate masks a latent mismatch that a naive fix would expose: a double wave books one `recent`
entry but advances `completed_wave` by two (`game/scripts/enemy_camps.gd:189`, `:423-425`), while the
validator requires `recent.size() == mini(2, completed_wave)` (`game/scripts/save_codec.gd:600`). Today no
legitimate v3 save is rejected for this (the validator is off; production reachability of a save carrying
both modifiers is UNVERIFIED), and no corrupt save is rejected either.

*Suggested fix:* make `roads_save` include `run_v3` (as at `save_codec.gd:99`) **and** relax the recent
check to `recent.size() <= mini(2, completed_wave)` (or push per-wave entries in `resolve_directed`);
add save tests: (a) tampered v3 `attacks_left` is rejected, (b) a post-double-wave v3 save validates.
*Test gap:* `game/tests/test_run_v3_live.gd:91-93` resolves a double wave and asserts
`completed_wave == 2` but never re-validates a save afterwards (the check at `:49` runs pre-double-wave).

### T06 (P2, text/bug) — preview tip describes the previous wave (flagless mode)

`EnemyInfo.info` computes stats for `game.wave` (`game/scripts/enemy_info.gd:14`, `:21-23`). In flagless
build phase the HUD preview fills next-wave icons for `wave + 1` (`game/ui/hud.gd:853-856`) and their
hover tip is `enemy_tip` → `info(kind, game)` (`game/ui/hud_status.gd:571-572`, `:579-586`) — still the
just-completed wave. After wave 1 the tip therefore shows wave-1 HP (including the wave-1-only
`initial_hp_mult`, `game/scripts/game.gd:1948`) for wave-2 troops, understating the preview by roughly one
classic hp-curve step (`game/scripts/game.gd:1988`). Roads/v3 combat tips are unaffected (preview mix is
hidden there, T08, and in combat `game.wave` is current).

*Suggested fix:* give `info()` an explicit wave parameter (or use `game.wave + 1` while
`wave_state == "build"`), pass the preview wave through the mix cell meta. *Test gap:*
`game/tests/test_enemy_info.gd:11-26` sets `g.wave = 11` and re-derives expectations at that same wave —
the build-phase off-by-one cannot fail it.

### T07 (P2, spec mismatch, intent UNVERIFIED) — boss-map wave 6 per-type axis discontinuity

Per-type scaling derives camp/within from the global wave with a hardcoded default of 5 waves per camp
(`game/scripts/enemy.gd:346-348`; there is no `waves_per_camp` key in `game/data/rune_mechanics_v1.json`),
and multiplies `(1 + camp·c) × (1 + within·w)` (`game/scripts/enemy.gd:330-370`). For a v3 boss map
(6 waves, `game/data/run_v3.json:94-114`) waves 1–5 get camp 0 / within 0–4, and wave 6 alone flips to
camp 1 / within 0. With the authored coefficients (normal hp camp 0.12 / wave 0.04,
`game/data/rune_mechanics_v1.json:5741-5744`; brute camp 0.09 `:5796-5799`; boss camp 0.08 `:5822-5825`)
the per-type HP factor *falls* at the warlord wave (normal 1.16 → 1.12, boss 1.16 → 1.08) while the
additive armor/control-resist axes jump by their camp terms (normal +0.01 armor / +0.02 resist,
`game/data/rune_mechanics_v1.json:5751-5758`) and fast speed gains its camp term (+3%,
`game/data/rune_mechanics_v1.json:5774-5777`). Net HP still rises via `wave_hp` in-map growth
(`game/data/run_v3.json:73`), but the type-scaling progression reverses exactly on the final wave, and
the axis is indexed by global wave rather than by the attacking camp's own attack count (both boss camps
have been attacking since wave 1). DECISIONS keeps camp/wave type multipliers in v3
(`game/docs/DECISIONS.md:3112`) without defining them per boss map, so intent is UNVERIFIED; the classic
flagless origin of the axes (camp = `(wave-1)/5`, `game/scripts/enemy.gd:346-348`) explains the shape.

*Suggested fix (if unintended):* pass the owning camp's local attack index as the scaling wave in v3
spawn paths, or set `waves_per_camp` in data per map kind (6 for boss maps → within 5 at wave 6, camp 0).
Either way, pin wave-5→6 factors for normal/brute/boss in `test_v3_stats` (currently only checks
`enemy_map_index`, `game/tests/test_v3_stats.gd:116-118`).

### T08 (P2, text) — roads/v3 camp inspector shows no army

The inspector header promises "Camp: … army as inventory slots with ×count"
(`game/ui/camp_inspector.gd:4`). For directed (roads/v3) camps it instead lists only `seen_kinds` —
kinds already spawned from that camp (`game/scripts/enemy_camps.gd:574-575`,
`game/ui/camp_inspector.gd:316-324`) — renders no counts (`game/ui/camp_inspector.gd:359-366`), and before
a camp's first attack (`seen_kinds` starts empty, `game/scripts/world/strip_net.gd:57`) the army grid is
completely empty, showing only status + attacks remaining. In v3 the strip is fully explored and camps are
`discovered` from the start (`game/scripts/world/strip_net.gd:57`), so this is the normal first-click
experience, and there is no other build-phase army preview for roads runs (T03/T06). Whether hiding the
composition is intended fog-of-war design in classic roads is UNVERIFIED; in v3 it reads as a missing panel.

*Suggested fix:* for directed camps, show `camps.armies(next_wave)[camp].troops` counts (the reserved army
already exists) — or correct the header text to describe the seen-kinds gallery.

### T09 (P2, spec mismatch, reachability UNVERIFIED) — portals are per-curve, not per-road

On death Wanda stores `portal.route = e.path` (`game/scripts/enemy_v3_runtime.gd:170-176`) and teleport
checks compare curve object identity (`game/scripts/enemy_v3_runtime.gd:183`, `:193`). Each camp has its
own `Curve3D` (`game/scripts/world_builder.gd:112-113`), even where routes merge: on a linked two-entry
boss map the two entries are separate roads/camps whose routes share the segment from the merge cell
(`game/scripts/world/strip_net.gd:28-30`, `:43`; topology `game/scripts/world/strip_gen.gd:666-669`), and
both camps attack every wave. An enemy from the *other* entry reaching the shared IN cell within the
5 s lifetime therefore never teleports, against "any enemy reaching IN while it lives is moved to OUT"
(`game/docs/design/ENEMIES_V3.md:61`). `RoadRoute.project` exists for cross-route same-road projection
(`game/scripts/world/road_route.gd:41-56`) but the runtime does not use it (and the strip entries are
distinct road ids, so even project would return INF there today). Same-camp followers — the common case —
work. Timing reachability (Wanda death + other-entry enemy at IN within 5 s) is UNVERIFIED.

*Suggested fix:* key portals by route cell/gate distance (e.g. store IN as a road cell + distance from
gate via `RoadRoute.project` semantics extended across the merged entries), or compare enemy `cell()`
against the portal IN cell instead of curve identity.

## Overlap with existing/enemies__muse.md (one line each, status re-checked in current code)

- **E01** cap-0 seal/intro insertion stall — still present as traced (`game/scripts/enemy_camps.gd:328-338`, `game/scripts/game.gd:1230-1234`, `:2030-2043`).
- **E02** double-wave first army at wave-2 scaling — still present (`game/scripts/game.gd:1690-1697`, `game/scripts/enemy_camps.gd:198-207`).
- **E03** run-v3 champion hp/escort tables dead — still present (`game/data/run_v3.json:234-276`, `game/scripts/game.gd:2072-2083`).
- **E04** tier `armor_add` never called — still present (`game/scripts/run_v3.gd:53-55`, armor only from `game/scripts/enemy.gd:357-364`).
- **E05** seal reward Faith-only — **partially fixed since**: kill mana/stones now take `seal_mult` (`game/scripts/game.gd:2178`, `game/scripts/locale/en.json:3724`), but wave-clear (`game/scripts/game.gd:1279-1283`) and champion money (`game/scripts/enemy_camps.gd:405-407`) still do not.
- **E06** v3 kinds `contact_dps = 0` — still present (`game/scripts/enemy.gd:381`, `game/scripts/golem_defense.gd:87-90`, spec `game/docs/DECISIONS.md:1210`).
- **E07** fast `hp_override` 0.6 dead — still present (`game/data/run_v3.json:230-232`, fast hp 0.55 at `game/data/rune_mechanics_v1.json:5763`).
- **E08** director rear-camp fallback vs rule — still present, reachability still UNVERIFIED (`game/scripts/world/wave_director.gd:105-109`, `:148-153`).
- **E09** seal panel shows previous map's seal step in tier — still present (`game/scripts/structures.gd:274-286`).
- **E10** tip HP excludes champion factor/elite — still present (`game/scripts/enemy_info.gd:21-23` vs `game/scripts/game.gd:2081-2084`); distinct from T06's wave off-by-one.
- **E11** splitter children/rattles pay full kill mana — still present (`game/scripts/enemy.gd:404`, `game/data/rune_mechanics_v1.json:598-609`); see T01 for the base-value half.
- **E12** elite flag/Faith leaks onto children — still present (`game/scripts/game.gd:2084`, `:2116-2118`, `game/scripts/enemy_camps.gd:366-367`).
- **E13** v3 auras include source/bosses vs older exclusion — still present, texts still conflict (`game/scripts/enemy_v3_runtime.gd:52-61`, `game/docs/DECISIONS.md:939`, `game/docs/design/ENEMIES_V3.md:44-45`).
- **E14** Otto/Fergus exempt supporter towers — still present (`game/scripts/enemy_v3_runtime.gd:83`, `:126`, `game/scripts/locale/en.json:2811`, `:2816`).
- **E15** champion leak damage never shown numerically — still present (`game/scripts/game.gd:1103-1106`).
- **E16** routed camps silent — still present (destroyed notifies at `game/scripts/enemy_camps.gd:409`, `:416`; routed only syncs props at `:421-422`).
- **E17** weak/strong lines computed but never displayed — still present (`game/ui/hud_status.gd:569-570`, `game/scripts/locale/en.json:2571`, `:2807`).
- **E18** boss intro repeats / per-kind keying — still present (`game/scripts/intro_director.gd:44-53`, `game/scripts/run_v3.gd:223-226`).
- **E19** seal descriptions incomplete — still present (`game/scripts/locale/en.json:3726`, `:3728`, `game/scripts/enemy_camps.gd:273-274`, `:307-318`).
- **E20** three aura/support systems, two dead for live data — still present (`game/scripts/game.gd:990-997`, `game/scripts/enemy_support.gd:8-10`).
- **E21** director retries/coordinated pick legacy-dead — still present (`game/scripts/world/wave_director.gd:100-101`, `:127-138`, `game/scripts/world/road_net.gd:213`).
- **E22** kind stats triple-duplicated — still present (`game/scripts/enemy.gd:15-61`, `game/scripts/camp_threat.gd:8-26`, `game/rules/python/enemy_v3.py:10-38`).
- **E23** classic roads double map scaling — retained by decision, still present (`game/scripts/game.gd:1980-1985`, `game/scripts/enemy.gd:339`).
- **E24** stale BALANCE numbers / shielded stones conflict — still present; note tier hp growth has since moved 1.55 → 1.35 in data (`game/data/run_v3.json:65`, `game/docs/DECISIONS.md:3114`) while `game/docs/design/run_v3/BALANCE.md:89-94` still shows the older values.
- **E25** portal forced-move divergence Godot vs spec — still present on the Godot side (`game/scripts/combat.gd:1441-1442`); see T09 for the separate route-identity half.
- **E26** stale "W4+W5" double-wave comment — still present (`game/scripts/game.gd:1495-1498`, exclusion at `:1514-1516`).

## Disagreements

No outright disagreement: every load-bearing E01–E26 claim I re-traced in the current code still holds,
with two currency updates rather than errors — E05 is now half-fixed (kill mana/stones take `seal_mult`,
`game/scripts/game.gd:2178`; wave-clear and champion money still do not), and E24's tier example moved
again (1.55 → 1.35, `game/data/run_v3.json:65`). One candidate finding from the trail did **not** survive
verification and is therefore not claimed above: a post-double-wave save being rejected by the codec —
the validator is gated off for v3 saves (T05), so today nothing legitimate is rejected; the mismatch at
`game/scripts/save_codec.gd:600` is latent behind that gate.

REPORT COMPLETE
