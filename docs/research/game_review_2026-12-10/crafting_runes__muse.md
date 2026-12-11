| id | type | severity | title | file:line |
|---|---|---|---|---|
| S01 | BUG | P1 | vNext model makes Godot sub-events depth-first; Python and DECISIONS require breadth-first | game/scripts/combat.gd:143 |
| S02 | EXPLAIN | P1 | Picker shows native ability text that contradicts the Mode A graft export (wet, brood, frost_nova, meteor_shower) | game/ui/graft_ring.gd:306 |
| S03 | SPEC | P2 | `contagion_frac` is dead in both runtimes; transform text promises 50% remaining time, actual copy is 100% | game/scripts/rune_describe.gd:129 |
| S04 | SPEC | P2 | DECISIONS vNext pressure numbers (0.45 / 0.9 depth) contradict data and both compilers (0.3 / 1.35) | game/docs/DECISIONS.md:1322 |
| S05 | SPEC | P2 | DECISIONS mana caps/siphon numbers contradict shipped data | game/docs/DECISIONS.md:1360 |
| S06 | BUG | P2 | Craft fee depends on staging order, not the spec's canonical build order | game/scripts/game.gd:3438 |
| S07 | BUG | P2 | Tower combine requires identical trees (unlike inventory combine); craft-output combine branch is dead | game/scripts/rune_store.gd:335 |
| S08 | SPEC | P2 | Mode C root transfer bypasses the graft-depth unlock check applied to Mode A/B | game/scripts/rune_store.gd:571 |
| S09 | BUG | P2 | Godot Mana Echo always copies fresh; Python honours `echo_fresh` | game/scripts/combat_statuses.gd:794 |
| S10 | BUG | P2 | Python tower/mini timers discard cooldown overshoot; Godot carries it | game/rules/python/sim.py:3616 |
| S11 | BUG | P2 | Godot `every_due` counts dead-target contacts; Python rejects them | game/scripts/combat_propagators.gd:685 |
| S12 | SPEC | P2 | Burn-trail first tick at 0.3 s contradicts V4 deferred-first-tick rule | game/scripts/combat.gd:1309 |
| S13 | SPEC | P2 | Native Frost Ring/Heat Wave are instant; grafted forms are expanding rings — contract does not qualify | game/scripts/combat_statuses.gd:129 |
| S14 | BUG | P2 | Trade-favour bundle discount contradicts "direct grade never cheaper" | game/scripts/game.gd:3277 |
| S15 | BUG | P2 | Python MeteorCall mini would melee; reachable through L03 native meteor towers (fixed in trail_fixes) | game/rules/python/sim.py:1505 |
| S16 | BUG | P1 (UNVERIFIED) | Unbounded graft depth in saves vs recursive compiler — crafted deep save may crash load | game/scripts/save_codec.gd:385 |
| S17 | EXPLAIN | P2 | Mother Hive "15% faster" is a 15% interval cut, i.e. +17.6% bite rate | game/scripts/locale/en.json:493 |
| T01 | TANGLED | P2 | Dead legacy paths: `_patch_status`, statuses-only slow fallback, Ring/Wave/Replay handlers, `minis.gate`, dead coefficient blocks | game/scripts/rune_lib.gd:773 |
| T02 | TANGLED | P2 | Duplicated craft-UI picker/footer logic and duplicated field-creation logic | game/ui/craft_table.gd:331 |
| T03 | TANGLED | P2 | Family registries, SUMMONS constants and describe implementations duplicated across Godot/Python | game/scripts/combat.gd:21 |
| G01 | TEST | P2 | No breadth-first/depth ordering test in either runtime | game/tests/test_crafting_v4.gd:565 |
| G02 | TEST | P2 | No Godot runtime test of native Corrosion armor or of contagion copy duration | game/tests/test_v3_stats.gd:418 |
| G03 | TEST | P2 | No picker test asserting short text matches the graft export | game/ui/graft_ring.gd:297 |
| G04 | TEST | P2 | No staging-order-independence test for craft fees (test codifies insertion order) | game/tests/test_crafting_v4.gd:480 |
| R01 | REFACTOR | P2 | Fix the `v2` flag to include the vnext model (or always defer) | game/scripts/combat.gd:143 |
| R02 | REFACTOR | P2 | Make picker first line graft-specific instead of native `ability_short` | game/ui/graft_ring.gd:306 |
| R03 | REFACTOR | P2 | Implement or remove `contagion_frac` consistently in data, both runtimes and text | game/data/rune_mechanics_v1.json:1973 |
| R04 | REFACTOR | P2 | Price multi-donor crafts in canonical order in one shared function | game/scripts/game.gd:3438 |
| R05 | REFACTOR | P2 | Decide one tower-combine rule; wire or delete the dead output branch | game/scripts/rune_store.gd:345 |
| R06 | REFACTOR | P2 | Honour `echo_fresh` in Godot death-copy | game/scripts/combat_statuses.gd:777 |
| R07 | REFACTOR | P2 | Port timer overshoot carry to Python tower/mini resets | game/rules/python/sim.py:3616 |
| R08 | REFACTOR | P2 | Remove or formally reserve dead legacy handlers/params; fix stale `v4.save_version` | game/data/rune_mechanics_v1.json:6398 |
| R09 | REFACTOR | P2 | Extract shared craft-picker/footer and field-creation helpers | game/ui/craft_graph_expanded.gd:523 |
| R10 | REFACTOR | P2 | Bound graft depth in save validation; make compiler depth failures errors, not recursion crashes | game/scripts/save_codec.gd:429 |

Scope note: read-only static audit of the areas named in the task. Files were opened and
traced directly; no tests were executed in this audit, so runtime-order and crash claims
that depend on execution are marked UNVERIFIED where noted. `game/` was not modified.

## 1. HOW IT WORKS NOW

**Data is the single mechanics spec.** `game/data/rune_mechanics_v1.json:3` declares
`"version": 2`, `:5` states Crafting Engine V4 with 70 abilities (14 runes × 5 in the
shipped file, Wind included), `:34` sets `coefficients.model` to `"vnext"`, `:6274`
starts the `vnext` pressure block and `:6377` the `v4` block (craft modes at
`:6392`, `field_first_tick_deferred` at `:6399`).

**Recipe text → node → ops.** `game/scripts/rune_lib.gd:185` `parse()` tokenises and
calls `_parse_node` (`:224`), which accepts the Mode C form `rune<g>=(<prepared>):<pick>!{...}`
in either pick/RR order (`:241`–`:257`) and the blessed marker (`:258`–`:260`).
`validate()` (`:287`) applies slot migrations (`:290`), validates a root replacement
against the carrier (`:300`–`:305`), checks the pick exists and is unlocked at the
donor grade (`:306`–`:311`), normalises a slot-alias graft key to the ability id
(`:313`–`:317`), then checks every graft slot is a known, unlocked ability (`:318`–`:327`).
`canonical()` (`:330`) emits RR before pick before `!` (`:340`–`:345`); `sorted_kids`
(`:348`) orders siblings by `(order, -grade, canonical)`. `compile_recipe()` (`:413`)
parses/validates, compiles, applies blessings once (`:423`), plans event phases
(`:424`, `_plan_event` at `:1213`) and rejects an empty program (`:425`).

**Modes.** `_compile_node` (`game/scripts/rune_lib.gd:832`) resolves the mode via
`RuneModes.resolve_craft_mode` (`game/scripts/rune_modes.gd:30`): depth 0 with a
non-empty `root_replacement` is Mode C (`rune_lib.gd:835`–`:845`, effective root's
grade/stats, grafts collected across the whole RR chain); a G1 pick at depth ≥1 is
Mode B (`:853`–`:854`); otherwise Mode A/legacy loops the picked (or, legacy, every
open) ability through `_compile_graft` (`:857`–`:871`). `_compile_native` (`:874`)
builds shared ops once per op key and nests `under` ops into their parent slot
(`:884`–`:894`). `_compile_native_attack` (`:919`) builds the donor's full native
program at its real grade/element, wrapping summons as `mini` units (`:980`–`:1003`),
meteor as `MeteorFall` with an `impact` slot (`:959`–`:979`), and everything else as
`InvokeNativeAttack` (`:1004`–`:1017`); only the G1 slot's grafts travel for a plain
Mode B donor, all prepared grafts for an RR carrier (`:1033`). `_compile_graft`
(`:1085`) resolves capability adapters (`:1088`), then tries, in order: summon patch
on a matching host summon (`:1103`), threshold-counter fallback (`:1120`), cadence-ramp
fallback (`:1133`), transform patch on a host status or a fresh imprint/micro-mark
(`:1143`–`:1161`), else added ops bound to the host element — except ApplyStatus ops,
which keep the donor element (`:1164`–`:1168`) — scaled once by pressure
(`:1169`–`:1186`, summon ops marked `mini` at `:1182`–`:1184`). The donor's own subtree
hangs on the produced owner (`:1197`–`:1209`).

**Power.** `pressure_mult` (`game/scripts/rune_lib.gd:640`) computes
`R = max(1, N/N0)` from projected contacts in a 6 s window (`:613`–`:617`,
`contacts_per_trigger` at `:559`), then `m = R^-alpha × depth_base^(depth-1) × Q`
(`:647`–`:652`) with data values alpha 0.3 / depth_base 1.35
(`game/data/rune_mechanics_v1.json:6286`–`:6292`). Counts, durations and radii are
never scaled (`_scale_params`, `rune_lib.gd:720`). Transform stacking is normalised
order-independently in `game/scripts/rune_modes.gd:230` (`_tf_base` stored on the op,
`:233`; F^-alpha × depth factor at `:272`). Runtime realised-contact pressure is in
`game/scripts/combat.gd:1701` (`pressure_hit`, `:1720`) with buckets counted at
`:1723`; scheduled MeteorFall contacts are counted at scheduling time in
`game/scripts/combat_propagators.gd:516`.

**Grades.** `grade_stats` merges grade tables cumulatively 1..g
(`game/scripts/rune_lib.gd:384`–`:389`); an ability is open iff `ability.grade <= node.grade`
(e.g. `:860`, `:930`). Combine = grade: `game/scripts/rune_store.gd:273` requires the
same rune and grade (`Towers.same_item`, `game/scripts/towers.gd:65`–`:73`), rejects
two RR carriers (`rune_store.gd:294`–`:296`), merges both graft sets and ORs blessed
(`:313`–`:324`), and charges `10 × input_grade` via `game.combine_fee`
(`game/scripts/game.gd:3286`–`:3287`, fee key at `game/data/rune_mechanics_v1.json:567`).

**Craft table.** A new graft always carries a pick: `pick_split`
(`game/scripts/rune_store.gd:442`) keeps only the picked branch for Mode A (returning
the RR carrier, `:446`–`:449`), only the G1 branch plus any RR carrier for Mode B
(`:450`–`:453`), and strips pickless legacy nodes with their subtrees (`:458`–`:470`);
returns are capacity-checked atomically in `add_pending` (`:508`–`:526`).
`set_root_replacement` stages Mode C and returns previously staged pending donors
(`:571`–`:588`); `merged()` (`:650`) builds the carrier node with `root_replacement`
when staged; `craft()` (`:672`) revalidates, reserves one inventory slot for the
result and the rest for returned base grafts (`:686`–`:698`), then charges the fee
(`game.craft_fee()` → `game/scripts/game.gd:3438`). The picker ring
(`game/ui/graft_ring.gd:56`) offers Mode C on same-family G1 slots
(`:135`–`:136`, button at `:139`–`:149`), previews via the real compiler
(`:211`, `_preview_text` at `:297`) and confirms through `game.craft_add` (`:217`).

**Combat.** `run_event` (`game/scripts/combat.gd:415`) duplicates the ctx, captures
route state (`:417`), assigns delivery/hit-uid (`:427`–`:433`), runs the supporter
grants, then partitions ops into payload vs propagators (`:450`–`:463`); ops that are
neither but carry `params.mini` spawn grafted units immediately if lineage allows
(`:457`–`:463`). Payload is applied to the target first (`:469`–`:470`), then each
propagator runs with the event carry (`:486`–`:492`). `apply_payload` (`:546`)
handles Damage (with water HeadReader/Decompression pre-scan at `:576`–`:588`),
ApplyStatus, fields, ForceMove, ThresholdCounter, Guard/Intercept/CadenceRamp and
deferred OnKill/Link (`:716`–`:737`). Propagator dispatch is in
`game/scripts/combat_propagators.gd:28` (every-due gate `:32`, lineage `:41`,
handler match `:66`–`:121`); V4 geometry lives in `game/scripts/combat_geometry.gd`
(expanding ring `:23`, traveling wave `:52`, scattered impacts `:113`, disc/splash/
ground-slam `:153`, directional pierce `:193`, angle-split fork `:248`).
Statuses/DoTs/death differentiation are in `game/scripts/combat_statuses.gd`
(apply `:18`, prime `:50` and consume `:170`, threshold counter `:208`, `apply_dot`
`:257`, spread/echo `:752`/`:777`, Brood child event `:853`, link graph `:893`,
intercept `:1019`, guard `:1044`).

**Grafted summons.** `game/scripts/minis.gd:36` `gate()` is a deliberate no-op seam.
`spawn` (`:54`) respects only the L03 artifact quota (`:50`–`:52`); `_spawn_one`
(`:98`) schedules grafted meteors (`:116`–`:131`), starts golem defence (`:136`–`:139`)
or creates the hive with all beetles immediately (`:154`–`:157`). `step` (`:197`)
erupts volcanoes (`:218`), melees golems (`:254`) and hives/helpers (`:260`);
`_strike` (`:330`) routes ground slams through `SummonRuntime.ground_slam`
(`game/scripts/summon_runtime.gd:109`), relay (`:356`) and brood-on-kill (`:366`).

**Python twin.** `game/rules/python/resolver.py:143` parse, `:210` validate,
`:355` compile, `:773` `_compile_node`, `:845` `_compile_native_attack`,
`:973` `_compile_graft`, `:1106` `check_graft`, `:1586` `cost`;
`game/rules/python/rune_modes.py:32` mode resolution;
`game/rules/python/sim.py:1232` `run_event`, `:1327` gate (no-op), `:1343`
`spawn_mini`, `:1445` `update_minis`, `:3111` `propagate`.

**Poison/Water (current).** Poison's native op carries `heal_supp` at every grade
(`game/data/rune_mechanics_v1.json:1797`, grades `:1755`–`:1785`) and
`acid_shred` from G3 (`:1803`); Corrosion is a transform patch of `acid_shred`
(`:1929`–`:1934`) applied to any DoT host record (`game/scripts/combat_statuses.gd:300`–`:301`,
`:323`–`:324`) and read per stack in `game/scripts/enemy.gd:718`–`:724`.
Heal suppression is the strongest active poison record's `heal_supp`
(`game/scripts/enemy_support.gd:68`–`:82`). Water: native `wet` builds `wet_head`
1→5 every 0.5 s (`game/data/rune_mechanics_v1.json:694`–`:697`,
`game/scripts/combat_statuses.gd:580`–`:588`); HeadReader amplifies direct hits
(`game/scripts/combat.gd:576`–`:588`, applied in `deal` at `:995`–`:1008`);
Decompression splash + optional head spread is `_decompress`
(`game/scripts/combat.gd:1101`–`:1156`); grafted Water G2 is `prime`, never `wet`
(data `:2158`–`:2170`, runtime `game/scripts/combat_statuses.gd:50`–`:63`).

## 2. SPEC vs IMPLEMENTATION

**S01 — Breadth-first sub-events.** Quoted decision: "remaining nested sub-events
stay breadth-first" (`game/docs/DECISIONS.md:68`, Mechanics v3 refining decision 12).
Actual: Godot defers post-phase sub-events only when `cb.v2` is true
(`game/scripts/combat_propagators.gd:607`–`:610`), and `v2` is set by
`model == "v2"` (`game/scripts/combat.gd:143`) while the shipped spec model is
`"vnext"` (`game/data/rune_mechanics_v1.json:34`). Python always defers
(`game/rules/python/sim.py:3138`–`:3140`, run at `:3461`–`:3462`). Inside Godot
itself the behaviour is inconsistent: V4-geometry delivery always defers
(`game/scripts/combat_geometry.gd:388`–`:397`), classic transfer runs immediately
(`game/scripts/combat_propagators.gd:599`, `:607`–`:610`) — so the same Fork family
differs by its `angle_split` flag (`game/scripts/combat_propagators.gd:92`–`:96`;
prism data `game/data/rune_mechanics_v1.json:2656`–`:2663`).

**S04 — Pressure numbers.** Quoted decision: "temas başına hasar × R^-0,45 ×
0,9^(d−1) × Q … ek (R_gerçek/R_proj)^-0,45" (`game/docs/DECISIONS.md:1321`–`:1326`).
Actual (both runtimes, and the generator): alpha 0.30, depth_base 1.35 (>1, so deeper
grafts hit harder per contact before R), economy_depth_base 1.0
(`game/tools/vnext/build_spec.py:685`–`:691`, note at `:701`);
`game/scripts/rune_lib.gd:647`–`:652`, `game/rules/python/resolver.py:573`–`:578`,
transform factor `game/scripts/rune_modes.gd:272`. The later GAP analysis already
records alpha 0.3/depth_base 1.35 as live reality
(`game/docs/design/crafting_v4/GAP_ANALYSIS_AND_DECISIONS.md:29`), so DECISIONS'
vNext paragraph is stale, not the code — but DECISIONS is the binding record, so the
record must be corrected rather than the tuning assumed wrong.

**S05 — Mana numbers.** Quoted decision: "Mana gelir tavanı G1–G5 3/5/10/19/22,
sifon G4 0,42 / G5 0,45" (`game/docs/DECISIONS.md:1358`–`:1361`). Actual shipped
data: caps 3/5/10/21.5/26 and siphon 0.47/0.53 at G4/G5
(`game/data/rune_mechanics_v1.json:4552`–`:4583`). Player text uses data placeholders
(`game/scripts/locale/en.json:503`–`:507`), so in-game text is correct; the DECISIONS
prose is not.

**S06 — Graft-fee build order.** Quoted spec: `"build_order": "en derindeki
düğümden başlanır, kardeşler kanonik sırada"` (`game/data/rune_mechanics_v1.json:574`),
fee `20 * 1.3^(N-2)` (`:571`). Actual: `craft_fee_for` charges one fee per staged
donor subtree in pending-insertion order (`game/scripts/game.gd:3441`–`:3446`), so
the same final recipe costs different amounts depending on staging order (see §3).
Python `cost()` does use canonical deep-first order
(`game/rules/python/resolver.py:1589`–`:1608`), but that is a valuation function, not
the transaction price.

**S03 — Contagion fraction.** Quoted decision: "Contagion (Zehir G4) = hedefteki
kalan konak yığın/süresini devreder" (`game/docs/DECISIONS.md:1631`) — transfer the
remaining stacks/duration. Data additionally carries `contagion_frac: 0.5`
(`game/data/rune_mechanics_v1.json:1801`, patch `:1973`) and the transform text
promises "(%50 of the time left)" (`game/scripts/locale/en.json:892`). Actual: no
runtime reads `contagion_frac` (grep: only `game/scripts/rune_describe.gd:129`
mentions it); copies receive the full remaining timers
(`game/scripts/combat_statuses.gd:804`, `:836`; Python
`game/rules/python/sim_statuses.py:79`–`:102`). The mechanic matches the DECISIONS
sentence; the data parameter and the player text do not.

**S12 — Field first tick.** Quoted decision: "`field_enter` ile ilk `field_tick`
ayrılır (ilk tik alan aralığı sonunda atılır)" (`game/docs/DECISIONS.md:1633`) and
`field_first_tick_deferred: true` (`game/data/rune_mechanics_v1.json:6399`).
Actual: placed fields comply (`game/scripts/combat_fields.gd:160`,
`next_tick = now + interval`), but the burn-trail strip's first tick is hard-coded
+0.3 s in both runtimes (`game/scripts/combat.gd:1309`,
`game/rules/python/sim.py:2363`) while its interval defaults to 1.0
(`game/scripts/combat_fields.gd:325`). Ash fields use +0.3 s as well
(`game/scripts/combat_fields.gd:267`).

**S13 — Frost Ring geometry.** Quoted decision: "`Frost Ring` / `Heat Wave` /
`Aftershock` = zamanla genişleyen halka cephesi (`ExpandingRing` …)"
(`game/docs/DECISIONS.md:1628`). Actual: grafted forms are ExpandingRing
(`game/data/rune_mechanics_v1.json:1413`–`:1423`, `:1096`–`:1111`), but native Ice
G5 freezes neighbours instantly at half duration inside the cold op
(`game/data/rune_mechanics_v1.json:1182`, `game/scripts/combat_statuses.gd:129`–`:137`)
and native Heat Wave is an instant AreaImpact pulse under the burn op
(`game/data/rune_mechanics_v1.json:844`–`:861`). The contract never says whether its
geometry table binds native abilities or only Mode A grafts; the abilities share one
name across both behaviours.

**S08 — Depth lock vs Mode C.** The graft-depth unlock is enforced only inside
`graft_check` (`game/scripts/game.gd:3389`–`:3390`, "only new depth is refused").
The Mode C path (`game.craft_set_root_replacement` → `store.set_root_replacement`,
`game/scripts/rune_store.gd:571`–`:588`) checks family/grade/cycle only
(`:559`–`:568`); `craft()` rechecks slots but never depth (`:684`–`:685`). A
pre-existing deep prepared rune (e.g. from a curated runestone build, whose filter
checks grade cap and family but not graft depth,
`game/scripts/structures.gd:520`–`:529`) can therefore be root-transferred by an
account whose depth limit is 1. Impact is bounded because the same rune could simply
be socketed directly, but the creation-path rule is applied inconsistently.

**S14 — Grade-bundle price.** Stated intent in code: direct grade price is "never
cheaper than the manual one" (`game/scripts/economy.gd:66`–`:69`). Actual: the
castle price applies the N18 trade-favour −30% to the whole bundle
(`game/scripts/game.gd:3275`–`:3278`, `game/scripts/artifacts.gd:370`–`:374`),
including combine fees the manual path never discounts, while manual G1 purchases
consume one favour per purchase (`game/scripts/game.gd:3223`–`:3226`, cap 3 at
`game/scripts/artifacts.gd:365`–`:368`). With a favour held, buying G5 directly is
cheaper than assembling it.

## 3. BUGS / BROKEN / FRAGILE

**S01 (P1) — Depth-first sub-events in Godot classic propagators.**
Scenario: a ChainTransfer whose jump slot carries a killing sub-event. Python (and
the DECISIONS rule) applies the carried payload to every chain target first, then
runs sub-events (`game/rules/python/sim.py:3138`–`:3140`); Godot runs target 1's
sub-event immediately (`game/scripts/combat_propagators.gd:607`–`:610` because
`game/scripts/combat.gd:143` sets `v2=false` for model `"vnext"`,
`game/data/rune_mechanics_v1.json:34`). If that sub-event kills the next chain
target, the chain retargets differently and kill attribution changes. The same
Fork family is breadth-first when `angle_split` is set (prism,
`game/scripts/combat_geometry.gd:248`) and depth-first otherwise
(`game/scripts/combat_propagators.gd:318`). Static trace; not executed in this audit.

**S06 (P2) — Staging-order craft fees.**
Scenario: base size 1; stage a size-3 donor subtree in the first ability slot and a
size-1 donor in a later slot. Canonical order fees: gf(4)+gf(5)=33.8+43.94 mana.
Staging the small donor first fees: gf(2)+gf(5)=20+43.94 mana — about 18% cheaper
for the identical final recipe (`game/scripts/game.gd:3443`–`:3446`,
`gf(n)=20*1.3^(n-2)` at `game/scripts/rune_lib.gd:1415`–`:1417`). The existing test
codifies insertion order as intended (`game/tests/test_crafting_v4.gd:480`–`:488`),
which contradicts the spec build order quoted in §2.

**S07 (P2) — Tower combine is stricter than inventory combine, and one branch is dead.**
Scenario: tower holds plain `fire2`; player drags `fire2{burn:[ice1]}` onto it.
Inventory combine of the same two items merges grafts
(`game/scripts/rune_store.gd:313`–`:324`), but the tower path requires canonical
equality (`:335`–`:336`) and silently swaps instead (`game/scripts/game.gd:3313`–`:3315`;
drag hint correctly shows swap, `game/ui/world_input.gd:44`–`:47`). Separately,
`combine_on_tower` supports the craft-output source (`game/scripts/rune_store.gd:349`–`:362`)
but no game caller reaches it: `socket_output` goes straight to replacement
(`game/scripts/game.gd:3334`–`:3339`), and the test header claims the output combines
(`game/tests/test_tower_combine.gd:2`–`:4`) while its body asserts the opposite
(`:35`–`:37`).

**S08 (P2) — Mode C depth-limit bypass.** Scenario in §2: depth-limit-1 account
root-transfers a depth-3 prepared rune obtained from a structure/curated source;
Mode A/B grafting the same donor would be refused
(`game/scripts/game.gd:3389`–`:3390`), Mode C is not
(`game/scripts/rune_store.gd:571`–`:588`).

**S09 (P2) — `echo_fresh` ignored in Godot.** Python copies freshly only when the
flag is set (`game/rules/python/sim_statuses.py:68`); Godot always copies fresh
(`game/scripts/combat_statuses.gd:794`, duration from op params at `:804`). Shipped
crafted/native paths set the flag true (`game/data/rune_mechanics_v1.json:4610`,
`:4784`), so they agree; a supporter DeathMarkEcho patch sets only `echo_n`
(`game/data/support_projections_v1.json:627`–`:629`) and any future
`echo_fresh: false` data would be silently overridden in Godot.

**S10 (P2) — Python timers discard overshoot.** Godot resets every tower/mini
cooldown as `period + carry(timer, dt)` (`game/scripts/tower.gd:660`, `:674`, `:884`;
`game/scripts/combat.gd` BA8 rule recorded at `game/docs/DECISIONS.md:843`–`:850`;
carry definition `game/scripts/summon_runtime.gd:31`–`:34`). Python resets to the
bare interval (`game/rules/python/sim.py:3616`, `:3633`, `:3670`, mini volcano
`:1473`, melee `:1532`), losing up to one dt (0.05 s,
`game/data/rune_mechanics_v1.json:30`) per cycle — a few percent systematic rate
difference on short intervals, additive with the documented pace difference.

**S11 (P2) — Dead-target every-counting.** Python `_every_due` returns false
without counting when a target-scoped op's target is dead/leaked
(`game/rules/python/sim.py:2972`–`:2976`). Godot counts the contact regardless
(`game/scripts/combat_propagators.gd:685`–`:693`). Scenario: Frost Nova
(`every: 2, every_scope: target`, `game/data/rune_mechanics_v1.json:1415`–`:1416`)
triggered by an event whose payload already killed the target advances its counter
in Godot but not in Python.

**S15 (P1 reference parity, reachable) — Python meteor mini melee fall-through (fixed in trail_fixes).**
`_spawn_one` maps MeteorCall to kind `"meteor"` and appends it as a standing unit
(`game/rules/python/sim.py:1359`, `:1367`–`:1384`); `update_minis` then treats it in
the generic melee branch (`:1505`–`:1511`) instead of scheduling a fall like Godot
(`game/scripts/minis.gd:116`–`:131`). Reachability is confirmed: `scripts/tower.gd` routes native
meteor towers with L03 through `_legion_step` → `minis.spawn` with a MeteorCall.
Ordinary grafted meteors use MeteorFall, but that does not make this native path
latent. The Python twin now reserves pending meteors and schedules one delayed
impact instead of adding a standing melee unit; regressions cover the live L03
route, owner cancellation, quota admission and exactly one delayed payload.

**S16 (P1, UNVERIFIED) — Deep graft recursion from saves.**
Save validation is iterative and imposes no graft-depth bound (only the RR-chain
bound, `game/scripts/save_codec.gd:427`–`:431`, header `:22`). The compiler is
recursive: `validate` (`game/scripts/rune_lib.gd:325`), `canonical` (`:330`),
`node_size` (`:366`), `_compile_node` (`:832`); Python mirrors this
(`game/rules/python/resolver.py:250`–`:251`). Scenario: a hand-edited save with a
thousands-deep graft chain passes `_node_ok` (`game/scripts/save_codec.gd:385`–`:432`)
and then recurses on load (tower compile at `game/scripts/tower.gd:324`), instead of
being rejected as a bad file per `game/docs/DECISIONS.md:149`–`:150`. Not executed;
legitimate depths are fee-bounded in practice, so this needs a crafted save.

**Fragile spots (P2).** `_compile_graft` resolves a data `owner` such as
`"watch.then.0"` by unchecked slot indexing
(`game/scripts/rune_lib.gd:1195`–`:1196`; the one shipped use is guaranteed by the
inline `then` slot at `game/data/rune_mechanics_v1.json:1358`–`:1374`), and
`_compile_native_attack` assumes `abilities[0]` is the G1 ability
(`game/scripts/rune_lib.gd:927`, mirroring `game/rules/python/resolver.py:853`) —
both hold for shipped data and are unguarded for registered synthetic runes
(`register_rune` at `game/scripts/rune_lib.gd:58` validates carriers/ops but not
ability order or owner strings, `:92`–`:111`).

## 4. EXPLANATIONS

**S02 (P1) — Picker first line describes the native ability, not the graft.**
`_preview_text` opens with `ability_short(donor, pick, donor.grade)`
(`game/ui/graft_ring.gd:306`) and only then shows the compiled graft export
(`:310`–`:312`). For abilities whose Mode A export differs from native behaviour the
two lines contradict each other in the same tooltip:
- Water G2 `wet`: short text promises Wet interactions (chain farther, freeze with
  fewer Cold, burn shorter — `game/scripts/locale/en.json:223`); the graft applies
  `prime`, never `wet` (data `game/data/rune_mechanics_v1.json:2158`–`:2170`;
  runtime `game/scripts/combat_statuses.gd:50`–`:63`).
- Hive G2 `brood`: short text says a beetle hatches on kill
  (`game/scripts/locale/en.json:475`); the graft emits one child host event with no
  beetle (data `:4367`–`:4383`; runtime `game/scripts/combat_statuses.gd:853`–`:873`;
  asserted in `game/tests/test_crafting_v4.gd:622`–`:630`).
- Ice G5 `frost_nova`: short text says freeze spreads at half duration
  (`game/scripts/locale/en.json:133`); the graft is an ExpandingRing carrying the
  host status, with no freeze of its own (data `:1410`–`:1424`).
- Meteor G5 `meteor_shower`: short text uses `{minis}` = 2 at G5 (data `:3220`,
  `game/scripts/locale/en.json:385`); the graft hard-codes `n: 3` scattered impacts
  (data `:3489`–`:3501`).
Mode B picks have the complementary issue in miniature: the short line is the donor
ability's native text, which is accurate there, so the fix in R02 must key on mode.

**S03 (P2) — Contagion duration text.** The transform line claims copies keep
"{pct}% of the time left" with pct from the dead `contagion_frac`
(`game/scripts/locale/en.json:892`, `game/scripts/rune_describe.gd:128`–`:129`);
actual copies keep 100% of remaining stacks and timers (§2). The native poison line
("spreads the active stacks and their remaining time",
`game/scripts/locale/en.json:799`) is accurate — the two texts disagree.

**S17 (P2) — Mother Hive percentage wording.** Data `mother: 0.85`,
`mother_speed: 0.15` (`game/data/rune_mechanics_v1.json:4252`–`:4253`); bite
interval is multiplied by `mother` (`game/scripts/minis.gd:273`,
`game/scripts/tower.gd:1057`). "Bite 15% faster" (`game/scripts/locale/en.json:493`)
describes the interval cut; the bite rate rises by 1/0.85−1 ≈ 17.6%.

**Tower-combine surprise (P2).** Dragging a same-rune/same-grade but different-tree
rune onto a tower shows the swap hint, not the combine hint
(`game/ui/world_input.gd:44`–`:47`), with no text explaining why inventory combine
would have merged the grafts (`game/scripts/rune_store.gd:313`–`:324`). The test
suite codifies the strict rule (`game/tests/test_tower_combine.gd:26`–`:32`), so this
is an undocumented rule split, not a hint bug.

**EN/TR parity (verified sample).** The v4 mode/fallback keys match 16:16 across
locales (`game/scripts/locale/en.json:711`–`:726` vs `game/scripts/locale/tr.json:711`–`:726`),
and poison/water/hive/mana/wind ability blocks carry identical placeholder sets
(e.g. `game/scripts/locale/en.json:181`–`:243` vs `game/scripts/locale/tr.json:181`–`:243`;
hive/mana/wind at `en:463`–`:570` vs `tr:463`–`:570`, spot-checked line by line).
No EN/TR mismatch was found in the sampled rune texts; remaining wording risks are
the semantic ones above, present in both languages. The user's K1 text audit is still
open for Wind/Hive/Mana in their own tracker (`game/TODO.md:60`), consistent with
S02/S17 being the live wording problems rather than missing translations.

## 5. TANGLED CODE

**T01 — Dead legacy paths still live.** `_patch_status` exists in both twins with no
caller (grep: only definitions at `game/scripts/rune_lib.gd:773` and
`game/rules/python/resolver.py:691`, plus a report mention
`game/tools/vnext/write_report.py:102`); transforms go through
`apply_transform_normalized` (`game/scripts/rune_modes.gd:230`). The statuses-only
AreaImpact slow-fallback (the pre-V4 Frost Nova leak) survives as a runtime branch
(`game/scripts/combat_propagators.gd:76`, `:265`–`:266`, `:675`–`:676`) and describe
branches (`game/scripts/rune_describe.gd:544`–`:546`) although no shipped op sets
`statuses_only`/`fallback_status` (data grep: no matches). Ring/Wave/Replay handlers
remain (`game/scripts/combat_propagators.gd:97`–`:102`, `:350`–`:387`) with no
shipped ops of those families (data grep: no `"family": "Ring"/"Wave"/"Replay"` op).
`minis.gate` is a no-op seam called from `run_event`
(`game/scripts/combat.gd:426`) and geometry delivery
(`game/scripts/combat_geometry.gd:364`). Legacy coefficient blocks in data
(width_decay/sibling/depth keys, `game/data/rune_mechanics_v1.json:35`–`:152`) are
unread by either runtime (grep: no hits in `scripts/` or `rules/python/`), while
`damage_params`/`economy_params` in the same block are live
(`game/scripts/rune_lib.gd:729`–`:732`). Data claims `v4.save_version: 13`
(`game/data/rune_mechanics_v1.json:6398`); shipped saves are v14
(`game/scripts/save_codec.gd:52`).

**T02 — Duplicated logic.** `_can_open_picker` is byte-identical in both craft views
(`game/ui/craft_table.gd:331`–`:333`, `game/ui/craft_graph_expanded.gd:523`–`:525`),
and the fee/fits footer computation is duplicated with small drift
(`game/ui/craft_table.gd:354`–`:362` vs `game/ui/craft_graph_expanded.gd:528`–`:536`).
Field creation exists twice: `make_field` (`game/scripts/combat_fields.gd:130`–`:164`)
and the trailing-strip builder `_drop_trailing_strip`
(`game/scripts/combat.gd:1337`–`:1375`) copy the same radius/duration/interval/mods
logic. `Towers.walk` (`game/scripts/towers.gd:76`–`:82`) duplicates
`RuneLib.walk` (`game/scripts/rune_lib.gd:1246`–`:1252`).

**T03 — Duplicated registries and describe.** Payload/propagator family lists are
hand-copied in `game/scripts/combat.gd:21`–`:25` and
`game/rules/python/resolver.py:25`–`:33`; the summon family list is copied in
`game/scripts/rune_lib.gd:19`, `game/scripts/rune_describe.gd:9` and as KINDS in
`game/scripts/minis.gd:13`. Player-text formatting exists twice: the Godot
`game/scripts/rune_describe.gd` (911 lines, locale-template driven) and Python's
`game/rules/python/resolver.py:1152`ff, parts of which are still hard-coded Turkish
(`:1229`–`:1239`) rather than template-driven — parity tests cover compiled ops
(`to_json`), not these two text paths against each other.

## 6. REFACTOR OPTIONS

**R01 — Fix the `v2` breadth flag.** Accept `model in ["v2", "vnext"]` at
`game/scripts/combat.gd:143`, or delete the flag and always defer in `sub()`.
Benefit: Godot matches DECISIONS + Python ordering everywhere, including classic
Fork. Risk: ordering-sensitive balance/tests calibrated under depth-first may shift;
needs the R01 ordering test (G01) first. Size: S (one line + tests).

**R02 — Graft-specific picker first line.** Replace `ability_short` at
`game/ui/graft_ring.gd:306` with the compiled export's own short text (the preview
already computes it at `:312`), or label the native line explicitly when mode is
Mode A. Benefit: removes S02 contradictions at the decision point. Risk: picker
layout/height churn in two views. Size: S–M.

**R03 — Resolve `contagion_frac`.** Either implement the fraction in both death-copy
paths (scale copied timers; decide stack rounding) or delete the param from data
(`game/data/rune_mechanics_v1.json:1801`, `:1973`) and the pct from the transform
text (`game/scripts/rune_describe.gd:129`). Benefit: data, runtime and text agree.
Risk: implementing changes Contagion strength materially (half-duration copies).
Size: S either way; decision required.

**R04 — Canonical craft-fee ordering.** Sort staged donors by ability order +
`sorted_kids` inside `craft_fee_for` (`game/scripts/game.gd:3443`), shared by picker
quote (`game/ui/graft_ring.gd:263`–`:277`) and commit. Benefit: fee becomes a
function of the recipe, matching spec build order and Python `cost()` ordering.
Risk: existing staged tables reprice; test at
`game/tests/test_crafting_v4.gd:480`–`:488` must be updated deliberately. Size: M.

**R05 — One tower-combine rule.** Decide: allow differing-tree tower combine with
merge semantics (like inventory), or keep strict identity and document it in the
drop hint. Then either wire `socket_output` through `tower_combine_ok`
(`game/scripts/game.gd:3334`) or delete the dead output branch
(`game/scripts/rune_store.gd:349`–`:362`) and fix the test header
(`game/tests/test_tower_combine.gd:2`–`:4`). Benefit: removes a silent swap surprise
and dead code. Risk: UX change for players used to swap-by-drop. Size: M.

**R06 — Honour `echo_fresh` in Godot.** Read the flag in `echo_on_death`
(`game/scripts/combat_statuses.gd:777`) like Python (`:68`), and decide the supporter
patch's intended freshness explicitly in its data. Benefit: closes the parity hole
before data uses it. Risk: supporter DeathMarkEcho copies change from fresh to
remaining if data says so — pick deliberately. Size: S.

**R07 — Python timer carry.** Add overshoot carry to Python tower/mini/volcano
resets (`game/rules/python/sim.py:3616`, `:3633`, `:3670`, `:1473`, `:1532`),
mirroring `game/scripts/summon_runtime.gd:33`. Benefit: reference rates stop
depending on dt alignment. Risk: Python balance expectations shift a few percent;
rerun mechanics/monotonicity suites. Size: M.

**R08 — Retire dead legacy surface.** Remove `_patch_status` (both twins),
statuses-only fallback branches, unused Ring/Wave/Replay handlers (or mark them
reserved-for-supporter with a test), the `minis.gate` no-op seam, dead coefficient
keys, and correct `v4.save_version` (`game/data/rune_mechanics_v1.json:6398`).
Benefit: smaller audit surface; prevents resurrecting the Frost Nova slow leak via
data. Risk: extensibility/synthetic-rune tests may exercise these paths — check
`game/tests/test_extensibility.gd` coverage before deleting. Size: M.

**R09 — Deduplicate craft UI and field creation.** Extract the shared picker-open
predicate, fee/fits footer and slot construction used by
`game/ui/craft_table.gd`/`game/ui/craft_graph_expanded.gd`, and one field-spec
builder used by `make_field` and `_drop_trailing_strip`. Benefit: Mode C/fee fixes
land once. Risk: UI regression surface is wide (two views, pixel-sensitive per
project UI rules). Size: L.

**R10 — Bound graft depth at save/codec level.** Add an explicit depth cap (well
above fee-feasible play depths) to save validation
(`game/scripts/save_codec.gd:385`–`:432`) and return a compile error instead of
recursing past it in `validate`/`canonical` (`game/scripts/rune_lib.gd:287`, `:330`).
Benefit: bad saves are rejected, not crashed on (S16). Risk: rejecting a legitimately
deep rune — cap must be generous and documented. Size: M.

## 7. TEST GAPS

**G01 — No ordering test.** The Godot V4 runtime suite
(`game/tests/test_crafting_v4.gd:565`–`:675`) asserts counts and effects but never
sub-event order relative to propagator targets; no test in either suite mentions
deferred/breadth ordering (grep in both crafting_v4 test files: no matches). S01
would not be caught by the current suites.

**G02 — Corrosion/contagion runtime depth.** Python tests assert the compiled
`acid_shred` param and migration (`game/tests/python/test_crafting_v3.py:209`–`:218`)
but no Godot test asserts native poison stacks actually reduce `effective_armor`
(the Godot armor test covers only the v3-mod acid source,
`game/tests/test_v3_stats.gd:418`–`:429`), and no test in either runtime asserts
copied contagion stacks/durations — `contagion_frac` appears in no test.

**G03 — Picker text coherence.** Text tests assert placeholders and required substrings
(`game/tests/test_crafting_v4.gd:530`–`:561`) but never compare the picker's first
line (`ability_short`, `game/ui/graft_ring.gd:306`) against the compiled graft export
for wet/brood/frost_nova/meteor_shower (S02).

**G04 — Fee order.** The only multi-donor fee test pins insertion order
(`game/tests/test_crafting_v4.gd:480`–`:488`); no test stages the same donors in
reverse order and compares fees (S06), and no test compares `craft_fee_for` against
Python `cost()` ordering for a multi-slot craft.

**G05 — Codified ambiguities without intent tests.** Tower combine with differing
trees is asserted *not* to combine (`game/tests/test_tower_combine.gd:26`–`:32`) and
craft output *never* to combine (`:35`–`:37`), contradicting that file's own header
(`:2`–`:4`) — the intended rule needs a decision-level test, not just code-level.
No test covers Mode C under a depth-limited account (S08).

**G06 — Parity edges.** No test drives a MeteorCall mini in Python (S15), no test
compares Python vs Godot attack counts over long windows at odd intervals for timer
carry (S10), and no test feeds an `echo_n` status without `echo_fresh` through both
runtimes' death handling (S09).

REPORT COMPLETE
