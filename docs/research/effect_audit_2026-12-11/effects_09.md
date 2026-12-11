# Effects audit — chunk 09 (run v3 ARTIFACTS / FAITH-TREE wiring)

| id | verdict | one-line reason |
|---|---|---|
| MERCH_K4 | OK | resident_capacity +1 reaches the castle-capacity gate in the live v3 bazaar |
| MERCH_M3 | WEAK | money_changer is in the visitor pool even without the node (faith snapshot v3 flag never set) |
| MERCH_N1 | OK | extra_merchant flat +1 is added to the per-map visitor count |
| MERCH_K5 | WEAK | shop_price −2%/rank applies to body/pack/heal prices but rune and exchange prices bypass it |
| MERCH_K6 | OK | second resident_capacity +1, stacking with MERCH_K4 through the same flat sum |
| TOWER_ROOT | OK | sentinel/hunter are open from the start (start_open root, hardcoded in build_unlocks) |
| TW_MARK_K1 | OK | crit_chance flat +0.01/rank with body filter reaches the per-attack crit roll |
| TW_MARK_M1 | OK | piercer unlock feeds the body pool used by stall and merchants |
| TW_MARK_K2 | OK | crit_mult flat +0.05/rank with body filter reaches the crit snapshot multiplier |
| TW_MARK_N1 | VFX-MISMATCH | hunt mark damage works but the mark is invisible meta-only state with no status visual |
| TW_MARK_M2 | FIXED-PENDING | executioner is legendary-gated out of every pool in ./game; pending diff grants the rarity |
| TW_MULTI_K1 | FIXED-PENDING | attack_speed stat is read by Tower.attack_speed() but Bodies.period() never calls it in ./game; pending diff reroutes period through it |
| TW_MULTI_M1 | OK | ricochet unlock feeds the body pool (start list is overwritten in v3 builds) |
| TW_MULTI_M2 | OK | prism unlock feeds the body pool (start list is overwritten in v3 builds) |
| TW_MULTI_K2 | FIXED-PENDING | duplicate of TW_MULTI_K1: attack_speed bypassed by Bodies.period in ./game, fixed by pending reroute |
| TW_MULTI_M3 | OK | current unlock feeds the body pool |
| TW_MULTI_N1 | OK | flow haste stacks per landing and multiplies body attack speed via speed_mult |
| TW_SIEGE_K1 | OK | rune_power inc +2%/rank with body filter multiplies root hit power |
| TW_SIEGE_M1 | OK | bell unlock feeds the body pool |
| TW_SIEGE_M2 | OK | trapper unlock feeds the body pool |

### MERCH_K4
1. Claim: "+1 merchant can live in the castle" (rank 1, flat +1).
2. Wiring: faith entry stat `resident_capacity` kind flat per_rank 1, no filter (data/meta/faith_tree_v1.json:3170-3176). `FaithTree.mod_entries` scales value by rank (scripts/meta/faith_tree.gd:145) and `BuildMods.flat` sums flat entries (scripts/meta/build_mods.gd:111-118). Read at `BazaarV3.capacity()` via `_flat("resident_capacity")` (scripts/bazaar_v3.gd:691-700, helper at :711-712). Entries reach `game.mods` only in run v3 via `sync_build` (scripts/game.gd:2148-2149), which is the live path for this tree. No filter, so the caller context (empty) always matches.
3. Gameplay: base capacity 1 (data/merchants_v4.json:38) becomes 2; enforced at hire time `if _residents.size() >= capacity()` (scripts/bazaar_v3.gd:764). Size matches claim exactly (+1). No cap in mods for this stat.
4. Visual: no size/count visual owed (a housing limit); the extra resident wagon is ordinary castle staging. No VFX call involved.
5. Verdict: OK.

### MERCH_M3
1. Claim: "The Money Changer can visit on maps" (mechanic unlock, merchant type `money_changer`).
2. Wiring: unlock `{type: merchant, value: money_changer}` (data/meta/faith_tree_v1.json:3197-3200) → `build_unlocks` appends it via `apply_unlock("merchant", …)` (scripts/meta/faith_tree.gd:177) and game.gd also publishes it as declared open merchants (scripts/game.gd:401). Visitor pool gate is `_open_types()` (scripts/bazaar_v3.gd:945-958): a type passes if `tower_merchant`, or in declared, or `game.unlocks.merchant_open(type)`. `merchant_open` returns true for everything when the snapshot `v3` flag is false (scripts/unlocks.gd:196-197), and `_apply` defaults `v3=false` (scripts/unlocks.gd:87); `build_unlocks` never sets `u.v3 = true` (scripts/meta/faith_tree.gd:164-180). The profession exists (data/merchants_v4.json:57-67) and visitors are drawn from `_open_types()` (scripts/bazaar_v3.gd:1058-1061).
3. Gameplay: after buying the node the claim holds, but because the snapshot flag is false every profession (including money_changer) is already in the pool before purchase — the node is redundant and the gate over-delivers. Effect present, gating broken.
4. Visual: money-changer presence is a merchant UI/wagon, no size VFX owed; `v3_exchange` finds it among visiting merchants (scripts/merchants.gd:1405-1410).
5. Verdict: WEAK — set `u.v3 = true` in `build_unlocks` so `merchant_open` actually filters.

### MERCH_N1
1. Claim: "One more travelling merchant comes every map" (flat +1, rank 1).
2. Wiring: stat `extra_merchant` flat 1, no filter (data/meta/faith_tree_v1.json:3220-3226) → `mods.flat("extra_merchant")` added in `_extra_merchant_count()` (scripts/bazaar_v3.gd:604-605; BuildMods.flat scripts/meta/build_mods.gd:111-118). Count used in `on_map_start`: `mini(open.size(), base_count + _extra_merchant_count())` arrivals (scripts/bazaar_v3.gd:1060-1061), live path `game.gd:412` → `merchants.v3_on_map_start` (scripts/merchants.gd:1438-1439).
3. Gameplay: base_count 1 (data/merchants_v4.json:37) +1 = 2 visitors/map (until pool exhausted). Size matches. Note the separate arrivals-loop at :1062-1067 is reworked in the pending diff, but the base-count loop that this node feeds already works in ./game.
4. Visual: one extra merchant wagon/UI presence; no VFX size argument owed.
5. Verdict: OK.

### MERCH_K5
1. Claim: "All merchant prices −2 %" per rank, 5 ranks (inc −0.02/rank, max −10 %).
2. Wiring: stat `shop_price` inc −0.02, no filter (data/meta/faith_tree_v1.json:3252-3258) → `_shop_price_mult()` multiplies `mods.value("shop_price", 1.0)` (scripts/bazaar_v3.gd:447-451; caps [0.3, 2.0] data/meta/progression_v1.json:161-164). Applied inside `_price` quote (scripts/bazaar_v3.gd:892) for body/pack/heal/resident kinds.
3. Gameplay: direction and magnitude are right where applied (×0.98/rank via BuildMods inc, scripts/meta/build_mods.gd:97-102), but two price paths bypass it entirely: rune prices return early at scripts/bazaar_v3.gd:878 (`rune_cost(…, mult * _merchant_price_mult())`, no `_shop_price_mult()`), and exchange prices are computed in `_product_price` at :853-855 without shop_price. So castle/most rune stall prices — a large share of "all merchant prices" — never move. Partial effect, claim overstated.
4. Visual: none owed (prices are UI numbers).
5. Verdict: WEAK — multiply the rune early-return and the exchange price by `_shop_price_mult()`.

### MERCH_K6
1. Claim: "+1 merchant can live in the castle" (rank 1, flat +1, downstream of MERCH_K4).
2. Wiring: identical stat/kind/filter to MERCH_K4 (data/meta/faith_tree_v1.json:3280-3286) → same `flat` sum in `capacity()` (scripts/bazaar_v3.gd:694) and same hire gate (scripts/bazaar_v3.gd:764).
3. Gameplay: stacks additively with MERCH_K4 (BuildMods.flat sums all matching flat entries, scripts/meta/build_mods.gd:114-118): owning both gives base 1 + 2 = 3 residents (data/merchants_v4.json:38). Each node alone is exactly +1 as claimed.
4. Visual: none owed, as MERCH_K4.
5. Verdict: OK.

### TOWER_ROOT
1. Claim: "Unlocks towers: Sentinel, Hunter" (root node, cost 0).
2. Wiring: unlock `{type: body_group, value: [sentinel, hunter]}` with `start_open: true` (data/meta/faith_tree_v1.json:3307-3314). `rank()` returns 1 unconditionally for start_open nodes (scripts/meta/faith_tree.gd:51), `build_unlocks` hardcodes `u.bodies = ["sentinel", "hunter"]` (scripts/meta/faith_tree.gd:166) and also expands body_group unlocks (:173-174). `body_open` rarity gate passes: sentinel common / hunter uncommon are in starter rarity_access (data/unlocks_v1.json:20-25; scripts/unlocks.gd:221-224), and pools filter through it (scripts/bazaar_v3.gd:933-936).
3. Gameplay: both bodies are available from map 1 in run v3, as claimed. Caveat: they are open by construction regardless of this node (start_open + hardcode), so the node itself is an entry marker rather than a purchasable gate — that is the root-node design, not a broken effect.
4. Visual: none owed (content availability).
5. Verdict: OK.

### TW_MARK_K1
1. Claim: "Marksman towers (Hunter, Piercer, Executioner) crit chance +1 %" per rank, 5 ranks (flat +0.01/rank, max +5 pts).
2. Wiring: stat `crit_chance` flat 0.01, filter `{body: [hunter, piercer, executioner]}` (data/meta/faith_tree_v1.json:3338-3344ff). `Crit.values` builds ctx `{body, mechanic}` and calls `mods.value("crit_chance", chance, ctx)` (scripts/crit.gd:42-51); BuildMods filter matching (scripts/meta/build_mods.gd:59-71) requires ctx.body in list — the caller passes the tower's real body id, so it matches exactly for the three marksmen. Roll is per attack in `Tower._begin_attack` (scripts/tower.gd:500-502) via `Crit.roll` (scripts/crit.gd:56-69).
3. Gameplay: flat adds 0.01×rank to base chance (hunter 0.08 data/tower_bodies_v2.json:66, piercer 0.07 :225, executioner 0.12 :558), then clamped [0,1] (data/meta/progression_v1.json:113-116). Crits are live in new v3 runs: `crit_v1` set on new runs (scripts/game.gd:342-343) and read in `sync_build` (scripts/game.gd:2152). Size matches. Note: the executioner leg is hollow in ./game until its rarity gate is fixed (see TW_MARK_M2); hunter/piercer legs work now.
4. Visual: crit presentation already exists — `deal` passes `is_crit` to `damage_number` (scripts/combat.gd:1094) → `vfx.hit` crit layers (scripts/vfx.gd:805-814) and crit accent (scripts/vfx.gd:1745, :1798-1802 grep-verified). More frequent crits are therefore visible; no size argument is missing.
5. Verdict: OK.

### TW_MARK_M1
1. Claim: "Unlocks the Piercer tower: it appears at the stall and merchants" (mechanic body unlock).
2. Wiring: unlock `{type: body, value: piercer}` → `apply_unlock("body", …)` (scripts/meta/faith_tree.gd:172; scripts/unlocks.gd:125). Piercer is uncommon (:192-198 of data/tower_bodies_v2.json), rarity passes starter access (data/unlocks_v1.json:20-25). All pools go through `_open_bodies()` = `unlocks.filter("body", …, Bodies.rarity)` (scripts/bazaar_v3.gd:933-936; scripts/unlocks.gd:285-287): castle stall initialisation (:679-682), per-map stall growth (:1047-1050), merchant instance pools (:961-964), pack bands (:274-284).
3. Gameplay: piercer enters every pool once the mechanic is owned (snapshot at run start, scripts/game.gd:398-399); before that it is excluded because v3 `build_unlocks` overwrites the starter body list with sentinel/hunter only (scripts/meta/faith_tree.gd:166). Appearance is seeded-random within those pools, but the gate itself is correct and complete. Size matches claim.
4. Visual: none owed (availability).
5. Verdict: OK.

### TW_MARK_K2
1. Claim: "Marksman towers crit damage +5 %" per rank, 5 ranks (flat +0.05/rank on the multiplier).
2. Wiring: stat `crit_mult` flat 0.05, same body filter as TW_MARK_K1 → `Crit.values` calls `mods.value("crit_mult", mult, ctx)` with body ctx (scripts/crit.gd:45-51); snapshot mult rides in `ctx.crit` to native hits (scripts/tower.gd:598-602) and is applied by `Crit.hit_mult` (scripts/crit.gd:82-90, from scripts/combat.gd:633-643).
3. Gameplay: adds 0.05×rank to the multiplier (hunter/piercer base 1.6, executioner 1.8; data/tower_bodies_v2.json:67, :226, :559), cap [1,6] (data/meta/progression_v1.json:117-120) not binding. Read as multiplier points this is the promised "+5 %" per rank; as a relative % of the 1.6 base it is +3.1 %/rank — wording-level nuance only. Executioner leg hollow in ./game (see TW_MARK_M2); hunter/piercer live.
4. Visual: crit damage numbers and the crit flash above scale with the larger amount; no separate size call exists or is owed.
5. Verdict: OK.

### TW_MARK_N1
1. Claim: "Marksman crits mark the target for 2 s; marked enemies take ×1.15 damage" (flag with params dur_s 2.0, dmg_mult 1.15).
2. Wiring: stat `v3_crit_hunt_mark` flag with body filter → converted to flat 1.0 with params preserved (scripts/meta/faith_tree.gd:145-150). Read in `Combat.deal`: `has_entry("v3_crit_hunt_mark", {"body": tower.body_id})` + `entry_params` (scripts/combat.gd:989-990), setting enemy meta `v3_hunt_mark_until/mult/t` (:991-993) only when `is_crit` (deal's crit flag from `Crit.hit_mult > 1.0`, scripts/combat.gd:643). Damage side: any later hit while marked multiplies amount by the stored mult (scripts/combat.gd:984-985). Filter matches: caller passes the real body id; crits require crit_on (new v3 runs, scripts/game.gd:342-343, :2152) and native-op eligibility (scripts/crit.gd:73-90).
3. Gameplay: works as claimed in size — crit applies a 2 s ×1.15 vulnerability to all subsequent damage (the same-instant exclusion at :984 `v3_hunt_mark_t < game.now` correctly stops the marking crit itself and same-tick splash from double-dipping). Refresh extends duration and keeps max mult (:991-992). Executioner leg hollow in ./game (TW_MARK_M2).
4. Visual: VFX-MISMATCH — the entire effect is enemy meta with no VFX call at the application site (scripts/combat.gd:991-994 sets meta and counts only); no status is applied to `e.st`, so the status monitor never draws a mark, and the player gets no visible cue which enemy is marked ×1.15. Only the crit flash (scripts/combat.gd:1094 → scripts/vfx.gd:813-814) signals the triggering hit.
5. Verdict: VFX-MISMATCH — apply a real status (or VFX aura/mark) at scripts/combat.gd:991 so the mark is visible.

### TW_MARK_M2
1. Claim: "Unlocks the Executioner tower: it appears at the stall and merchants" (mechanic body unlock).
2. Wiring: unlock body `executioner` (scripts/meta/faith_tree.gd:172) adds the id, but `body_open` also requires the body's rarity in `rarity_access` (scripts/unlocks.gd:221-224), and every v3 pool filters with rarity (scripts/bazaar_v3.gd:933-936). Executioner rarity is `legendary` (data/tower_bodies_v2.json:524-529) while starter rarity_access is [common, uncommon, rare, epic] with no legendary (data/unlocks_v1.json:20-25), and `build_unlocks` copies that list unchanged (scripts/meta/faith_tree.gd:164-167).
3. Gameplay: in ./game executioner can never appear at stall/merchants/packs even after buying the mechanic — the filter never matches (id open, rarity closed). Pending diff fixes exactly this: grants `legendary` rarity in build_unlocks (pending/review_fixes.diff:1189-1190) with a regression check (pending/review_fixes.diff:2161-2162).
4. Visual: none owed (availability).
5. Verdict: FIXED-PENDING — broken in ./game; if the diff is not applied, grant legendary rarity_access in `build_unlocks` (scripts/meta/faith_tree.gd:164).

### TW_MULTI_K1
1. Claim: "Multi-shot towers (Ricochet, Prism, Current) attack speed +1.6 %" per rank, 5 ranks (inc 0.016/rank, max +8 %).
2. Wiring: stat `attack_speed` inc with body filter → `Tower._mod("attack_speed")` builds ctx `{body, mechanic, rune}` and calls `mods.value` (scripts/tower.gd:484-488), folded into `Tower.attack_speed()` ramp (scripts/tower.gd:457-465). Filter matches for the three bodies. BUT the live body-attack timer never uses that function: `Tower.step` with a body calls `Bodies.step` and returns for projectile/beam runes (scripts/tower.gd:631-639), and `Bodies.period` computes the interval from `aps × pace × speed_mult(t)` only (scripts/bodies.gd:217-220). `Bodies.speed_mult` reads artifacts/resonance/flow but not the `attack_speed` mod (scripts/bodies.gd:203-214). `Tower.attack_speed()` is reached only by summon/meteor clocks (e.g. scripts/tower.gd:610, :674).
3. Gameplay: for the actual multi bodies (bounce/split/slow_tile, all body-attack driven) the bonus changes nothing in ./game — tooltip-side `attack_speed()` even includes it, so display and reality diverge. The stat is applied only on non-body-clock paths the claim is not about. Pending diff fixes it: `Bodies.period` rerouted through `t.attack_speed(target)` (pending/review_fixes.diff:240-245) and `Tower.attack_speed(target)` passes target to supporter speed (pending/review_fixes.diff:1788-1797).
4. Visual: a speed change has no size VFX; firing cadence itself is the visual, and in ./game it does not change for these towers.
5. Verdict: FIXED-PENDING — broken in ./game for body attacks; the pending period reroute is the fix.

### TW_MULTI_M1
1. Claim: "Unlocks the Ricochet tower: it appears at the stall and merchants."
2. Wiring: body unlock ricochet (scripts/meta/faith_tree.gd:172), rarity rare passes starter access (data/tower_bodies_v2.json:69-74; data/unlocks_v1.json:20-25). Pools via `_open_bodies` (scripts/bazaar_v3.gd:933-936) feeding stall (:679-682), merchants (:961-964) and packs (:274-284).
3. Gameplay: correctly gated in run v3 despite ricochet being in the legacy starter list (data/unlocks_v1.json:12-17), because `build_unlocks` overwrites bodies with [sentinel, hunter] (scripts/meta/faith_tree.gd:166) — ricochet appears only after owning TW_MULTI_M1. Size matches claim.
4. Visual: none owed.
5. Verdict: OK.

### TW_MULTI_M2
1. Claim: "Unlocks the Prism tower: it appears at the stall and merchants."
2. Wiring: identical path to TW_MULTI_M1 for prism, rarity rare (data/tower_bodies_v2.json:106-111; scripts/meta/faith_tree.gd:166, :172; scripts/bazaar_v3.gd:933-936).
3. Gameplay: gated correctly (legacy starter inclusion overwritten in v3 builds); enters stall/merchant/pack pools after purchase. Size matches.
4. Visual: none owed.
5. Verdict: OK.

### TW_MULTI_K2
1. Claim: identical to TW_MULTI_K1 ("Multi-shot towers attack speed +1.6 %", inc 0.016/rank, same body filter).
2. Wiring: same stat/filter/entry point — the duplicate data row creates a second identical `attack_speed` inc entry; both fold through `Tower._mod` (scripts/tower.gd:484-488) into `Tower.attack_speed()` (:457-465), and both are bypassed by `Bodies.period` (scripts/bodies.gd:217-220) on the body-attack path (scripts/tower.gd:631-639).
3. Gameplay: same as TW_MULTI_K1 in ./game (no effect on bounce/split/slow_tile body timers; summon clocks only). If both K1 and K2 rows are owned, inc sums to 0.016×(r1+r2) once the pending reroute is applied — no double application in ./game because neither applies. Pending fix identical (pending/review_fixes.diff:240-245, :1788-1797).
4. Visual: none owed (cadence is the visual; unchanged in ./game).
5. Verdict: FIXED-PENDING — same fix as TW_MULTI_K1.

### TW_MULTI_M3
1. Claim: "Unlocks the Current tower: it appears at the stall and merchants."
2. Wiring: body unlock current (scripts/meta/faith_tree.gd:172), rarity common (data/tower_bodies_v2.json:444-451) passes starter access; pools via `_open_bodies` (scripts/bazaar_v3.gd:933-936) → stall (:679-682), merchants (:961-964), packs (:274-284). Current is not in the overwritten v3 starter list (scripts/meta/faith_tree.gd:166), so the gate is real.
3. Gameplay: appears in pools after purchase, excluded before. Size matches.
4. Visual: none owed.
5. Verdict: OK.

### TW_MULTI_N1
1. Claim: "Multi-shot towers gain 5 % speed per hit chain (up to 5 times)" (flag, params per_stack 0.05, max_stacks 5).
2. Wiring: stat `v3_multi_flow_haste` flag → flat 1.0 with params (scripts/meta/faith_tree.gd:145-150). Stack side: `Bodies._on_land` checks `has_entry(..., {"body": t.body_id})` and increments `v3_flow_stacks` capped at max_stacks, refreshing a 3.0 s window (scripts/bodies.gd:377-383). Speed side: `Bodies.speed_mult` re-checks the same entry+body ctx and multiplies by `1 + stacks × per_stack` while unexpired (scripts/bodies.gd:211-213), and `Bodies.period` uses `speed_mult` (scripts/bodies.gd:217-220) — unlike TW_MULTI_K1 this flag is genuinely on the body-attack path. Filter matches (real body id passed at both sites).
3. Gameplay: size matches (+5 %/stack, cap +25 %). Granularity caveat: stacks increment per landing (scripts/bodies.gd:373-383 is called per hit), so split/bounce volleys can grant several stacks from one attack rather than one per attack-chain; the 3 s window is hardcoded, not in the node params. Net effect is at least the claimed ramp within chains.
4. Visual: attack cadence visibly rises with stacks via `Bodies.period`; no size/count VFX is owed and none is taken (speed_mult has no VFX call, scripts/bodies.gd:211-213). No indicator shows stack count — cosmetic only.
5. Verdict: OK.

### TW_SIEGE_K1
1. Claim: "Siege towers (Sentinel, Bell, Trapper, Resonance) rune power +2 %" per rank, 5 ranks (inc 0.02/rank).
2. Wiring: stat `rune_power` inc 0.02, filter `{body: [sentinel, bell, trapper, resonance]}` → `Tower.power_mult()` calls `_mod("rune_power")` with ctx `{body, mechanic, rune}` (scripts/tower.gd:476-488), multiplying body rune_mult for body towers (:478-479). Filter matches via BuildMods body matching (scripts/meta/build_mods.gd:59-71, :97-105). Root power flows through `root_ctx` (scripts/tower.gd:594-596) into body hits (scripts/bodies.gd:349-350) and rune events.
3. Gameplay: inc +0.02×rank → ×1.10 at rank 5 on the rune portion of hit power for exactly those bodies; cap [0.1, 5.0] (data/meta/progression_v1.json:153-156) not binding. Single application (power handled once in root_ctx; the separate `damage` mod in combat is a different stat). Size matches claim.
4. Visual: none owed; larger damage numbers reflect it through the normal `deal` → damage_number path (scripts/combat.gd:1094).
5. Verdict: OK.

### TW_SIEGE_M1
1. Claim: "Unlocks the Bell tower: it appears at the stall and merchants."
2. Wiring: body unlock bell (scripts/meta/faith_tree.gd:172), rarity epic (data/tower_bodies_v2.json:148-153) passes starter rarity_access (data/unlocks_v1.json:20-25); pools via `_open_bodies` (scripts/bazaar_v3.gd:933-936) → stall (:679-682), merchants (:961-964), packs (:274-284).
3. Gameplay: gated out before purchase (not in overwritten starter list, scripts/meta/faith_tree.gd:166), present in all pools after. Size matches.
4. Visual: none owed.
5. Verdict: OK.

### TW_SIEGE_M2
1. Claim: "Unlocks the Trapper tower: it appears at the stall and merchants."
2. Wiring: body unlock trapper (scripts/meta/faith_tree.gd:172), rarity uncommon (data/tower_bodies_v2.json:336-341) passes starter access; pools via `_open_bodies` (scripts/bazaar_v3.gd:933-936) → stall, merchants, packs as above.
3. Gameplay: correctly gated by the mechanic node; appears after purchase. Size matches.
4. Visual: none owed.
5. Verdict: OK.

REPORT COMPLETE
