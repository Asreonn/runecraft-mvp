| id | type | severity | title | file:line |
|---|---|---|---|---|
| N01 | bug | P2 | Godot ally aura is anchored to a snapshot position; Python (and Godot intercept wards) follow the live ally unit | game/scripts/combat_statuses.gd:1000 |
| N02 | bug | P2 | Python chain transfer ignores `chain_range` build modifiers (SZ1/SZ4) | game/rules/python/sim.py:3221 |
| N03 | bug | P2 | `v3_chain_pierce_power` is a flat per-hop multiplier in Godot but is folded into the decaying base in Python (chain and pierce) | game/scripts/combat_propagators.gd:148 |
| N04 | bug | P2 | Python `ThresholdCounter` ignores `threshold_reduce` (SK4 / V3S_ICE_HEART); Godot lowers rupture counters | game/scripts/combat_statuses.gd:219 |
| N05 | bug | P2 | Godot Frost Nova runs neighbour `nova` grafts even when the freeze (primary or neighbour) is denied by reapply immunity | game/scripts/combat_statuses.gd:126 |
| N06 | spec mismatch | P2 | L03 quota check reserves only the 3-unit group, but one grafted/native-legion hive event adds up to 15 bodies — "only appears if all of it fits" is false for hives | game/scripts/minis.gd:50 |
| N07 | bug | P2 | Native hive opening wave: Godot adds the Queen Bee/beetle bonus to the *initial* beetles; Python and the rune text stagger the bonus beetles | game/scripts/tower.gd:1014 |
| N08 | spec mismatch | P2 | Shared mana-income cap walkers never descend `root_replacement` chains (both runtimes): nested mana nodes are missed and the carrier grade is counted instead of the effective root grade | game/scripts/economy.gd:235 |
| N09 | text | P2 | `docs/RUNES_REPORT.md` is a stale generated report (13 runes, pre-rework Water, pre-heal_supp Poison) despite claiming every number comes from the spec | game/docs/RUNES_REPORT.md:125 |
| N10 | text | P2 | `economy.currencies.mana` prose in the spec contradicts the live economy numbers in the same file | game/data/rune_mechanics_v1.json:558 |
| N11 | test gap | P2 | Existing tests are direction-only at hop 1 / without the relevant modifiers, so N01–N08 all pass the current suites | game/tests/test_v3_stats.gd:330 |
| D01 | disagreement | P1 (reference) | Existing S15 calls the Python MeteorCall mini "latent"; it is reachable today via an L03 native meteor tower | game/scripts/tower.gd:663 |

Scope note: static re-audit following `trails/runecraft_crafting_and_runes_audit.md`. Every
claim below was re-opened in `game/` for this report; no tests were executed. Findings already
in `existing/crafting_runes__muse.md` are listed only in "Overlap". `game/` was not modified.

## New findings

**N01 — bug | P2 — Ally aura anchored to a snapshot (Godot) vs live ally unit (Python).**
Mother Hive's graft is an `ally_only` Aura (`game/data/rune_mechanics_v1.json:4519`–`:4526`,
r 1.5, dur 3, mult `$mother`), and DECISIONS K-V4-08 defines it as a uid-deduped ally aura
with tower fallback (`game/docs/DECISIONS.md:1635`). Godot `apply_aura` resolves the ally
anchor once and stores only its position at apply time (`game/scripts/combat_statuses.gd:1003`–`:1007`);
`aura_interval` then tests distance to that frozen point (`game/scripts/combat.gd:1762`–`:1773`).
Python stores the anchor unit and re-tests `anchor_live` plus live distance on every call
(`game/rules/python/sim_statuses.py:633`–`:648`; `game/rules/python/sim.py:1628`–`:1642`).
Godot's own intercept wards do it the live way — `anchor_pos(ward.anchor)` every tick, ward
erased when the anchor dies (`game/scripts/combat_statuses.gd:989`–`:997`, `:1118`–`:1125`) —
so the aura path is internally inconsistent, not just cross-runtime different.
Scenario: a golem anchored by a Mother Hive aura walks more than 1.5 tiles from the snapshot
between host hits (or dies): Godot keeps speeding units near the empty snapshot point until
the 3 s record expires (`game/scripts/combat.gd:1655`–`:1659` only decrements `left`), while
Python speeds the anchor unit itself (distance 0 to itself) and stops when it dies.
Fix: store the resolved anchor in the aura record (as intercept wards do), resolve
`anchor_pos` live in `aura_interval`, and skip/`tower_fallback`-only when the anchor unit is
dead; keep the existing tower-fallback branch unchanged.

**N02 — bug | P2 — Python ignores `chain_range`.**
SZ1 and SZ4 grant `chain_range` +0.1 inc each, unfiltered
(`game/data/meta/spec_v3.json:2040`–`:2044`, `:2170`–`:2174`). Godot folds them into
`chain_mods.range_mult` (`game/scripts/meta/spec_combat.gd:242`–`:244`) and multiplies every
hop range (`game/scripts/combat_propagators.gd:162`). Python's chain range is only the base
range times the wet-conducts factor (`game/rules/python/sim.py:3221`); `chain_range` appears
nowhere else in `game/rules/python/`.
Scenario: SZ1+SZ4 owned (×1.2): an enemy 1.65 tiles from the current chain target is reached
in Godot (1.5 × 1.2 = 1.8) and unreachable in the Python reference (1.5), so reference balance
runs understate chain reach for Long Reach builds.
Fix: in the Python ChainTransfer (non-reaction branch), multiply `rng` by
`mods.value("chain_range", 1.0, cctx)` under `mods.any("chain_range")`, mirroring Godot.

**N03 — bug | P2 — `v3_chain_pierce_power` exponent semantics diverge.**
The stat is `inc` 0.04/rank (`game/data/meta/faith_tree_v1.json:1332`–`:1337`), so at rank 5
`value("v3_chain_pierce_power", 1.0)` = 1.2. Godot treats that as a flat per-hop multiplier:
chain `hop = base^k * … * cp_mult` (`game/scripts/combat_propagators.gd:148`, `:184`) and
pierce `power^k * cp_mult` (`game/scripts/combat_geometry.gd:223`, `:240`). Python folds it
into the base that is then exponentiated: chain `base = value(…, base)` then `base**k`
(`game/rules/python/sim.py:3206`–`:3207`, `:3237`), pierce `pierce_pow = value(…, pierce_pow)`
then `pierce_pow**k` (`game/rules/python/sim_geometry.py:211`–`:212`, `:225`).
Scenario: base power 0.8, pierce stat at rank 5, hop 3 — Godot: 0.8³ × 1.2 = 0.614;
Python: (0.8 × 1.2)³ = 0.885, a 44% overstatement that grows with k. Hop 1 agrees in both,
which is why the existing direction-only test passes (see N11).
Fix: pick the Godot flat-multiplier semantics (it is the shipped game) and change both
Python sites to `base**k * pierce_mult` with `pierce_mult = value("v3_chain_pierce_power", 1.0, ctx)`.

**N04 — bug | P2 — Python rupture counters ignore `threshold_reduce`.**
Godot `threshold_counter` first applies `mods_threshold` ("ST3 Threshold Master (never below 2)")
and only then the rupture multiplier (`game/scripts/combat_statuses.gd:219`–`:224`;
`game/scripts/combat.gd:335`–`:344`). Python applies only the rupture multiplier, with no
`threshold_reduce` handling (`game/rules/python/sim_statuses.py:478`–`:489`).
SK4 grants unfiltered `threshold_reduce` +1 (`game/data/meta/spec_v3.json:1054`–`:1060`) and
V3S_ICE_HEART grants unfiltered +2 (`game/data/artifacts_v3.json:708`–`:722` in the mods list
at `:710`–`:712`), so both match a counter context in Godot.
Scenario: SK4 owned, grafted rupture counter (data fallback threshold 3,
`game/data/rune_mechanics_v1.json:3125`–`:3131`): Godot bursts on the 2nd valid contact,
Python on the 3rd. (With BLOOD_N1 alone both give 2 for base 3 — floor(2.25)=round(2.25)=2 —
so the divergence is specifically the `threshold_reduce` step.)
Fix: mirror Godot order in Python `threshold_counter`: apply the flat `threshold_reduce`
(floor 2) before the rupture multiplier.

**N05 — bug | P2 — Frost Nova neighbour grafts fire on denied freezes (Godot).**
Native Ice G5: at the cold threshold Godot resets stacks, freezes the primary, then for every
neighbour within `nova_r` runs `freeze(...)` and unconditionally runs the cold op's `nova`
slot (`game/scripts/combat_statuses.gd:126`–`:137`). `freeze()` itself early-returns on
shield delivery and on reapply immunity (`game/scripts/combat_statuses.gd:501`–`:514`;
immunity 0.4 s at `game/data/rune_mechanics_v1.json:669`), but the caller ignores that because
`freeze` returns void. Python returns admission from `freeze` (`game/rules/python/sim.py:2310`–`:2316`)
and gates both the neighbour loop (primary denied → return) and each neighbour's `nova` slot
on admission (`game/rules/python/sim_statuses.py:448`–`:462`).
Scenario: `ice5{frost_nova:[stone3:fragments]}` (fixture recipe,
`game/tests/fixtures/crafting_v4/scenarios_130.json:1079`): the primary re-reaches the cold
threshold inside the 0.4 s immunity window — Godot still freezes admissible neighbours and
fires their nova-slot grafts (and fires nova subs on neighbours whose own freeze was denied);
Python does nothing. The nova slot is reachable in normal crafting (frost_nova slot "nova",
`game/data/rune_mechanics_v1.json:1379`–`:1384`).
Fix: make Godot `freeze()` return whether the freeze was admitted; in the cold branch, return
early if the primary was denied and run `nova` subs only for admitted neighbours.

**N06 — spec mismatch | P2 — L03 "group only appears if all of it fits" fails for hives.**
The artifact text promises the group appears only if all of it fits the per-tower cap
(`game/scripts/locale/en.json:1666`); cap 24, group size 3
(`game/data/artifacts_v1.json:371`–`:381`). `can_spawn` reserves exactly `summon_units`
(`game/scripts/minis.gd:50`–`:52`; `game/rules/python/sim.py:1338`–`:1341`) and `spawn` then
creates that many units (`game/scripts/minis.gd:54`–`:61`; `game/rules/python/sim.py:1343`–`:1349`).
But a hive `_spawn_one` immediately creates the whole swarm — 1 + (`beetles` − 1) children
(`game/scripts/minis.gd:143`–`:157`; `game/rules/python/sim.py:1376`–`:1383`) — and
`active_units` counts every child (`game/scripts/minis.gd:40`–`:47`).
Scenario: L03 held, grafted Hive G5 (beetles 5, `game/data/rune_mechanics_v1.json:4246`–`:4254`):
starting from 18 active units, `can_spawn` passes (18 + 3 ≤ 24) and one event adds
3 hives × 5 bodies = 15 units, landing at 33 — 9 over the cap the text says cannot be exceeded.
The native-legion path has the same shape (`game/scripts/tower.gd:1114`–`:1131` even comments
that "the shared mini quota still governs every child").
Fix: make the admission check account for the bodies one spawn event will create
(`summon_units × (beetles + bonus)` for SummonHive, giant count when giant, else
`summon_units`), in both runtimes; or re-check `can_spawn` before each `_spawn_one`.

**N07 — bug | P2 — Beetle bonus joins the opening wave in Godot only.**
Native hive text: "Its first {initial_beetles} beetles leave together and the rest follow
every {spawn_s} s up to {beetles} in all" (`game/scripts/locale/en.json:469`), with
`initial_beetles` 2 at every grade (`game/data/rune_mechanics_v1.json:4216`–`:4254`).
Queen Bee adds +2 capacity (`game/data/artifacts_v3.json:470`–`:476`;
`game/scripts/v3_artifacts.gd:204`–`:211`). Python: initial = min(beetles + bonus, initial_beetles)
— bonus beetles stagger in (`game/rules/python/sim.py:3764`, cap at `:3774`–`:3777`).
Godot: initial = min(cap0, initial_beetles + bonus) — the bonus beetles leave immediately
(`game/scripts/tower.gd:999`, `:1013`–`:1016`; stagger timer at `:1022`–`:1025`).
Scenario: Queen Bee held, Hive G1 (beetles 2): Godot fields 4 biting beetles at spawn;
Python fields 2, then one every 1.5 s (`game/data/rune_mechanics_v1.json:4261`).
Fix: Godot initial = min(cap0, initial_beetles) (drop the `+ bonus_b`), matching the text and Python.

**N08 — spec mismatch | P2 — Mana-cap walkers skip `root_replacement` subtrees.**
The shared budget is defined over "sum_equipped_caps" (`game/data/rune_mechanics_v1.json:622`–`:624`,
exponent at `:623`). Both walkers recurse only through `grafts`:
Godot `_mana_caps` (`game/scripts/economy.gd:235`–`:240`, used at `:209`–`:220`) and Python
`node_caps` (`game/rules/python/sim.py:2031`–`:2036`). Neither descends `root_replacement`,
although the compiler's Mode C path runs the *effective* (innermost prepared) root at its own
grade (`game/scripts/rune_lib.gd:835`–`:845`) and other collectors in the same codebase do
descend RR chains (`game/scripts/artifacts.gd:384`–`:395`, `:402`–`:415` in the same file).
Scenario (undercount): tower B is `mana5=(mana5{mana_hit:[mana3:…]})` — the nested mana
node's cap (10) never enters `caps`, so the shared budget is 26 instead of
26 × (36/26)^0.7 ≈ 32.6, and siphon/mark income is throttled early.
Scenario (overcount): carrier `mana5=(mana1)` — the walker counts the carrier's G5 cap 26
even though the running root is G1 (cap 3), inflating the shared pool for every other tower.
Fix: walk the effective root plus grafts collected across all RR layers
(`collect_replacement_grafts` semantics, `game/scripts/rune_modes.gd:78`–`:112`), counting the
root cap from the effective root's grade only; apply in both runtimes.

**N09 — text | P2 — Generated rune report is stale.**
`docs/RUNES_REPORT.md` claims all numbers are taken automatically from the spec
(`game/docs/RUNES_REPORT.md:3`; generator `game/tools/rune_report.py:2`–`:7`), but it lists
13 runes with no Wind (`game/docs/RUNES_REPORT.md:119`–`:133`) and describes Water by its
pre-rework abilities — push/backflow/wave with `tide_r`
(`game/docs/RUNES_REPORT.md:125`, `:283`–`:304`) — whereas the shipped spec abilities are
wet / hydrostatic_head / decompression / pressure_wave
(`game/data/rune_mechanics_v1.json:2127`, `:2173`, `:2216`, `:2261`). Poison's table shows
`heal_supp` only at G3/G5 and no `acid_shred` row (`game/docs/RUNES_REPORT.md:247`–`:255`),
while the spec carries `heal_supp` at every grade (0.2…0.4) and `acid_shred` from G3
(`game/data/rune_mechanics_v1.json:1755`–`:1785`).
Scenario: a balance reader trusting the report for Water G3–G5 or Poison G1/G2 heal
suppression designs against mechanics that no longer exist.
Fix: regenerate with `python3 tools/rune_report.py`, and add a freshness check (regenerate to
a temp file and diff) to the Python test run so the report cannot silently rot again.

**N10 — text | P2 — In-spec economy prose contradicts the live numbers.**
`economy.currencies.mana` says "+2,5/sn; öldürme +8; dalga temizleme 65+7×dalga"
(`game/data/rune_mechanics_v1.json:558`). The live values in the same file are regen 2.0/s
with passive mana off (`:594`–`:597`), kill mana 6 (`:597`), and wave-clear base 50 + 5×wave
plus a folded 50 s × 2.0 regen equivalent = 150 + 5×wave before multipliers
(`:639`–`:643`; `game/scripts/game.gd:1664`–`:1672`). Python agrees with the numbers, not the
prose (`game/rules/python/sim.py:2225` reads `mana_per_kill`).
Scenario: anyone tuning the economy from the spec's own summary note starts from three wrong
numbers. (The stones clause of the same note still matches `:598`–`:615`.)
Fix: rewrite the `currencies.mana` string from the live fields or delete the block.

**N11 — test gap | P2 — Direction-only tests cannot catch N01–N08.**
Pierce power is asserted only as "hop-1 damage increases" (`game/tests/test_v3_stats.gd:324`–`:330`)
— hop 1 is identical under both N03 semantics. The rupture-counter test uses a synthetic
threshold-4 op with BLOOD_N1 only (`game/tests/test_v3_stats.gd:378`–`:392`), never
`threshold_reduce` (N04). The hive opening test runs without Queen Bee
(`game/tests/test_summons.gd:90`–`:110`), never with the beetle bonus (N07). The freeze test
covers only the primary target (`game/tests/test_family_identity.gd:27`–`:32`), never a
nova-slot neighbour under immunity (N05). No test moves/deletes an aura anchor unit (N01),
places a chain target between 1.5 and 1.8 tiles (N02), spawns an L03 hive group near the cap
(N06), or reads mana caps through a Mode C root (N08).
Fix: add the exact-value parity cases listed per finding (k≥2 pierce damage, 1.65-tile chain
target, SK4 counter burst count, denied-freeze nova slot count, Queen Bee initial count,
L03 hive-group active count, RR mana-cap sum, moving/dead aura anchor).

## Overlap

One line per already-reported item (see `existing/crafting_runes__muse.md`); not re-argued here.

- S01 — Godot sub-events depth-first under model "vnext" vs breadth-first decision/Python (`existing/crafting_runes__muse.md:3`).
- S02 — Picker native `ability_short` contradicts Mode A graft exports (`existing/crafting_runes__muse.md:4`).
- S03 — `contagion_frac` dead; text promises 50% remaining time, copies keep 100% (`existing/crafting_runes__muse.md:5`).
- S04 — DECISIONS vNext pressure numbers (0.45/0.9) vs shipped data (0.3/1.35) (`existing/crafting_runes__muse.md:6`).
- S05 — DECISIONS mana caps/siphon numbers vs shipped data (`existing/crafting_runes__muse.md:7`).
- S06 — Craft fee depends on staging order, not canonical build order (`existing/crafting_runes__muse.md:8`).
- S07 — Tower combine requires identical trees; craft-output combine branch dead (`existing/crafting_runes__muse.md:9`).
- S08 — Mode C root transfer bypasses graft-depth unlock (`existing/crafting_runes__muse.md:10`).
- S09 — Godot Mana Echo always copies fresh; Python honours `echo_fresh` (`existing/crafting_runes__muse.md:11`).
- S10 — Python tower/mini timers discard cooldown overshoot (`existing/crafting_runes__muse.md:12`).
- S11 — Godot `every_due` counts dead-target contacts; Python rejects (`existing/crafting_runes__muse.md:13`).
- S12 — Burn-trail first tick at +0.3 s vs deferred-first-tick rule (`existing/crafting_runes__muse.md:14`).
- S13 — Native Frost Ring/Heat Wave instant vs grafted expanding rings; contract unqualified (`existing/crafting_runes__muse.md:15`).
- S14 — Trade-favour bundle discount vs "direct grade never cheaper" (`existing/crafting_runes__muse.md:16`).
- S15 — Python grafted MeteorCall mini would melee (`existing/crafting_runes__muse.md:17`) — see Disagreements on reachability/severity.
- S16 — Unbounded graft depth in saves vs recursive compiler (UNVERIFIED) (`existing/crafting_runes__muse.md:18`).
- S17 — Mother Hive "15% faster" is a 15% interval cut (+17.6% rate) (`existing/crafting_runes__muse.md:19`).
- T01 — Dead legacy paths/handlers/coefficient blocks (`existing/crafting_runes__muse.md:20`).
- T02 — Duplicated craft-UI picker/footer and field-creation logic (`existing/crafting_runes__muse.md:21`).
- T03 — Duplicated family registries/summon lists/describe across Godot/Python (`existing/crafting_runes__muse.md:22`).
- G01 — No breadth-first ordering test (`existing/crafting_runes__muse.md:23`).
- G02 — No Godot native Corrosion/contagion-duration runtime test (`existing/crafting_runes__muse.md:24`).
- G03 — No picker short-text vs graft-export test (`existing/crafting_runes__muse.md:25`).
- G04 — No staging-order-independence fee test (`existing/crafting_runes__muse.md:26`).
- G05/G06 — Codified tower-combine ambiguity, Mode C depth, and parity edges (`existing/crafting_runes__muse.md:550`–`:556`).
- R01–R10 — Refactor options attached to the above (`existing/crafting_runes__muse.md:27`–`:36`).

## Disagreements

**D01 — S15 is not latent; it is reachable shipped behaviour (Python reference).**
Existing S15 rates the Python MeteorCall mini P2 and "latent", reasoning that no shipped
recipe produces a MeteorCall mini because the compiler emits MeteorFall
(`existing/crafting_runes__muse.md:17`, `:324`–`:332`). That overlooks the L03 legion path,
which bypasses recipe compilation: a native meteor tower's depth-0 summon op is MeteorCall
(`game/data/rune_mechanics_v1.json:3224`–`:3228`; `MeteorCall` is in SUMMONS,
`game/scripts/rune_lib.gd:19`; tower picks it as its summon at
`game/scripts/tower.gd:399`–`:403`). With L03 held, both towers route kind "meteor" through
the legion step — Godot `game/scripts/tower.gd:663`–`:665` → `_legion_step`
(`game/scripts/tower.gd:1116`–`:1131`), Python `game/rules/python/sim.py:3600`–`:3611` — and
both pass that MeteorCall op to the mini spawner. Godot schedules a falling meteor
(`game/scripts/minis.gd:116`–`:132`); Python appends a standing unit
(`game/rules/python/sim.py:1359`, `:1367`–`:1384`) that then melees with the default 1 s
bite interval (`game/rules/python/sim.py:1505`–`:1511`, `:1531`–`:1533`) and never increments
`pending_meteors` on this path. So an L03 meteor tower is a falling-meteor tower in the game
and a melee area tower in the reference — a live parity break (P1 for the Python twin, which
DECISIONS requires to stay in parity at `game/docs/DECISIONS.md:1637`), not a latent one.
The shipped Godot behaviour itself is correct; only the reference (and any balance measured
with it for L03 meteor builds) is wrong. Verified by static trace; not executed.

REPORT COMPLETE
