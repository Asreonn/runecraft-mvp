<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
# Artifact Pool V2 — Revised Final Answer

## 1) Audit of Current Artifacts — Weak / Redundant / Obsolete

| ID | Reason |
|---|---|
| **C01** | Flat +50 mana +3 stones +1 rune grade — generic start bonus, no strategic pivot; merged into wave/start tuning |
| **C02** | +5% merchant discount — **violates V2**: castle shop must have no discounts; traveling merchant discounts fine but +5% too weak to change decisions |
| **C03** | +10% attack speed — generic stat, no trigger/condition, doesn't change *how* you play |
| **C04** | +2 stones per boss — flat reward, no decision change; boss rewards are already stones |
| **R01** | Graft discount per boss (-2% per boss, max 95%) — marginal, doesn't enable new graft strategies; grafts paid in mana |
| **R02** | +20% status duration — generic multiplier; overlaps with Legendary freeze/poison specific artifacts; no new build |
| **R03** | +1 field cell — narrow, only matters for field-heavy builds; R04 (+25% field duration) overlaps |
| **R04** | +25% field duration — generic, no trigger condition, no strategy creation |
| **R05** | 70% tower sell refund — economy-only; V2 makes selling a prep-only commitment (D3), refund % doesn't create a playstyle |
| **R06** | +2 castle heal per wave — flat passive healing, no decision; castle HP is a resource but this is passive |
| **R07** | Shared target bonus (+10% dmg if diff tower hit same enemy in 2s) — fiddly ICD + window; better as trigger on *status application* |
| **R08** | +1 extra artifact option — meta choice, not a run strategy |
| **E01** | Mirage (on death, copy status to nearby enemy @ 50%) — radius 2 small; overlaps L05 garden |
| **E02** | Echo every 3rd graft repeats — graft-specific; V2 grafts less frequent (no passive mana), needs broader trigger |
| **E03** | Field echo (expired field repeats at 50% power/dur) — field-specific, narrow |
| **E04** | Boss reward every 2 bosses (3 choices) — meta progression, not combat strategy; V2 camp rewards already give artifacts |
| **E05** | Spark (last status expiry → lightning, 2s ICD) — ICD per tower limits multi-front value |
| **L01** | Poison→chill, freeze threshold +1, cold threshold 4→freeze 1s — only poison/ice synergy; V2 wants broader graft interactions |
| **L02** | Chill cold ×2 — single-family multiplier, redundant with L01 |
| **L03** | Summon 3 units at 67% dmg / 85% scale, 24 active/tower — just "more summons", no trigger |
| **L04** | Share stacks across same-status enemies — status-specific, redundant with L01/L02; V2 wants cross-family |
| **L05** | Death garden (2s, r=0.6) — overlaps E01 mirage; radius too small for multi-front |
| **S01–S04** | Simple unlocks (armory slots, charm bag, inventory, castle HP) — progression unlocks, not strategic artifacts |
| **S05** | +10% mana regen — **OBSOLETE**: V2 removes passive mana regen entirely (D6) |
| **XUF*/XUE*/XUP*/XUC*/XUT*** | Spec artifacts granting single rune abilities — these are **rune ability unlocks**, not artifacts. Move to rune tree/graft system. 30+ entries dilute pool. |
| **dry_spring / short_fuse curses** | **Obsolete in V2**: `dry_spring` targets passive mana regen (removed D6), `short_fuse` targets countdown (removed D2). Need redesign if kept as curses. |

---

## 2) Artifact Pool V2 — 36 Artifacts (Complete)

**Design Principles:**
- **Common (12):** Meaningful strategic *direction* — pick one, it suggests a build path
- **Rare (12):** Strong *specialization* — available from start, doubles down on a mechanic
- **Epic (8):** *Rule modification* — changes a core system rule for the run
- **Legendary (4):** *Run-defining transformation* — unlocked by meta progression, reshapes the whole run

All effects implementable as generic rules (no rune-pair code). Numbers are simulation starting points.

---

### COMMON (12) — Strategic Direction

| ID | Name | Domain | Trigger + Effect | Decision It Changes | Synergies | Counter / Limit | Abuse Risk |
|---|---|---|---|---|---|---|---|
| **C01** | **Scout's Ledger** | Exploration | **On structure interaction:** Reveal all structures within 12 tiles of that structure. Gain 15 mana. | Makes early exploration + structure rushing viable; changes fog route planning | Cave diving, tribe/altar chains | Once per structure; no combat value | Low — pure info advantage |
| **C02** | **Anchor Front** | Multi-front Defense | **When a wave starts:** Choose one principal road. Towers on that road gain +25% damage for this wave. 60s cooldown. | **REVISED from Road Warden's Mark:** Forces commitment to one front per wave; enables "anchor front" strategy. *V2 multi-front design (D9/D15) means other fronts still need coverage — this creates a decision: which front to anchor this wave?* | Long-range bodies, supporter networks | Single road per wave; 60s cooldown prevents wave-spam | Medium — mitigated by multi-front requirement |
| **C03** | **Kill-to-Mana Converter** | Mana from Combat | **On enemy death:** 15% chance to gain 8 mana (scales with enemy max HP: normal 8, fast 8, brute 12, boss 25). | Shifts economy from wave-clear to kill-density; favors AoE / multi-hit | Chain lightning, fragment, meteor, hive | % chance + ICD 0.5s per tower; boss cap 25 | Low — RNG + ICD |
| **C04** | **Stone Resonance** | Mana-Stone Acquisition | **On picking up a mana stone:** Next tower build within 10s costs -2 stones (min 1). Stacks 3x. | Encourages burst-building after camp clears; ties stone pickup to placement timing | Caravan visits, camp destruction rewards | 10s window, 3 stacks max; stones still needed | Low — time-gated |
| **C05** | **Graft Seed** | Graft Interactions | **First graft each wave:** Fee reduced by 50% (mana). | Lowers barrier to experimenting with grafts mid-combat | Multi-graft builds, echo artifacts | Once per wave; only first graft | Low — single use per wave |
| **C06** | **Status Conductor** | Control / DoT | **When you apply a status that the target already has:** Refresh duration + add 1 stack (if stackable). | Rewards status-focus towers; makes DoT/control stacking a viable wincon | Poison, cold, burn, charge | Only on *re-application*; no new status | Medium — strong with fast-attack towers |
| **C07** | **Frontline Engineer** | Tower Architecture | **Towers built within 3 tiles of a road junction:** +1 range, -15% attack speed. | Incentivizes junction control points; creates "anchor towers" | Long-range bodies, supporter range buffs | Junction-only; attack speed penalty | Low — positional constraint |
| **C08** | **Camp Stalker** | Camp/Reward Interaction | **On camp destruction:** Next wave, the first enemy on that road takes 3× damage from your towers for 8s. | Rewards camp clearing; creates "punish the next wave" planning | High single-target: meteor, golem, volcano | One road, first enemy only, 8s | Low — single target, short window |
| **C09** | **Merchant's Favor** | Traveling Merchants | **Traveling merchant prices:** -15% (epic/legendary artifacts, rune packs, bodies). **Castle shop: no effect.** | Makes merchant hunting a gold/stone strategy; V2-compliant (D21) | Artifact keeper, charm seller | Only traveling merchants; castle shop excluded | Low — V2 enforces this |
| **C10** | **Echo Primer** | Mechanical Triggers | **Every 4th tower attack:** Next graft trigger (if any) fires twice. | Rewards attack-speed / multi-hit builds for graft value | Chain, fork, fragment, multi-impact | Only on graft triggers; 4th attack | Medium — needs graft investment |
| **C11** | **Summoner's Pact** | Summons | **Your summons gain:** +1 max active per tower, but summon damage ×0.75. | Quantity-over-quality summon playstyle; enables zone control | Hive, golem, volcano, distributed realm | Damage penalty; cap still applies per tower | Low — explicit tradeoff |
| **C12** | **Resource Transmuter** | Resource Conversion | **Once per wave (prep):** Convert 20 mana → 1 mana stone, OR 1 mana stone → 25 mana. | Flexible economy pivot; adapts to mana/stone scarcity | Wave clear mana, stone-heavy builds | Once per wave; prep only | Low — prep-only, fixed rates |

---

### RARE (12) — Strong Specialization (Available from Start)

| ID | Name | Domain | Trigger + Effect | Decision It Changes | Synergies | Counter / Limit | Abuse Risk |
|---|---|---|---|---|---|---|---|
| **R01** | **Chain Reaction** | Direct Combat / Mechanical | **On chain hop (electric or grafted chain):** 25% chance to add +1 hop and +0.1 power. Max 3 bonus hops per chain. | Turns chain into primary damage; rewards chain-heavy grafts | Electric, conductive, fork, storm_net | Chance-based; 3 bonus hop cap per chain | Medium — chain can snowball |
| **R02** | **Field Architect** | Area Fields | **Your ground fields:** +1 radius, +50% duration. **Enemies entering your field:** Gain 1 stack of the field's status (if any). | Makes field placement the core strategy; field = zone denial + status spread | Fire trail, ice nova, poison cloud, wind shear | Field stacking rule (1 tick/enemy); status caps apply | Medium — strong zone control |
| **R03** | **DoT Mastery** | Damage Over Time | **Your DoT ticks (burn/poison/bleed/cold):** Deal +40% damage. **On DoT kill:** Spread the DoT to nearest enemy at 50% stacks. | Pure DoT wincon; kill-spread creates chain reactions | Poison contagion, burn trail, cold shards | Spread only on kill; 50% stacks | Medium — exponential on dense waves |
| **R04** | **Summoner's Legion** | Summons | **Your summons:** +50% HP, inherit 50% of tower's grafted abilities. **Max active per tower:** +2. | Summons become damage dealers with graft inheritance | Hive, golem, volcano, distributed realm | HP/dmg inherit cap; graft slots limited | High — needs graft slot management |
| **R05** | **Control Nexus** | Control | **Your slow/freeze/stun/paralysis:** Duration ×1.5. **When an enemy becomes controlled:** All your towers targeting it gain +20% damage for 3s. | Control = damage amplifier; rewards multi-status control | Ice, electric shock, wind hold, earth bind | Damage buff requires active targeting; 3s | Medium — needs tower coordination |
| **R06** | **Graft Amplifier** | Graft Interactions | **Each grafted ability on your towers:** +10% effect strength (damage/control/duration). **Max 3 grafts/tower benefit.** | **REVISED from +15%:** Rewards deep graft trees; "tall" over "wide" grafts. *Reduced to +10% to avoid warping graft economy.* | Mechanic fusion, root replacement | 3 graft cap per tower; diminishing returns | Medium — graft power scales fast |
| **R07** | **Tower Synergy** | Tower Architecture / Supporters | **Supporter towers (within 3 tiles):** Grant their effect to 1 additional tower. **Supporter range:** +1 tile. | Doubles supporter efficiency; enables dense supporter networks | Damage buff, attack speed, range, mana siphon supporters | Only 1 extra target; range +1 | Medium — supporter stacking |
| **R08** | **Frontline Supremacy** | Multi-front Defense | **Towers attacking enemies on 2+ different principal roads simultaneously:** +35% damage. | Rewards covering multiple fronts; anti-single-front specialization | Long-range, multi-target, supporter range | Requires actual multi-front engagement | Low — map design enforces multi-front |
| **R09** | **Camp Breaker** | Camp/Reward Interaction | **Camp champions:** Take 50% more damage from your towers. **On champion kill:** Gain 1 artifact choice (common/rare). | Makes champion sniping a viable strategy; rewards camp completion | High burst: meteor, golem, volcano, overcharge | Champion only; artifact roll is RNG | Low — single target per camp |
| **R10** | **Cursed Prosperity** | Risk / Curses | **Start with 1 random curse.** **All rewards (mana, stones, artifacts, runes):** ×1.3. | **REVISED from ×1.5:** Risk/reward tradeoff. *Reduced multiplier to ×1.3 to avoid run-bricking by RNG curse combos.* | Curse mitigation, high-reward camping | Curse RNG can still be harsh; ×1.3 doesn't fully offset `greed` + `thin_stock` | High — **flagged for testing**; may need curse whitelist |
| **R11** | **Traveling Cartographer** | Exploration | **Fog reveal radius:** +2 tiles. **Structures show reward preview.** **Traveling merchant spawn chance:** ×2. | Pure information advantage, no direct combat power. Rewards exploration (D16). | Scout's Ledger, early structure rushing | No combat value; info only | Low — pure info advantage |
| **R12** | **Mana Siphon Specialist** | Mana from Combat / Supporters | **Supporter towers with mana-siphon effect:** Grant their mana gain to 1 additional tower. **Your mana-from-combat effects:** +25%. | Turns supporter mana generation into a team-wide economy engine | Mana siphon supporters, kill-to-mana artifacts | Only 1 extra target; combat mana only | Medium — economy snowball potential |

---

### EPIC (8) — Rule Modification

| ID | Name | Domain | Trigger + Effect | Decision It Changes | Synergies | Counter / Limit | Abuse Risk |
|---|---|---|---|---|---|---|---|
| **E01** | **Unbound Grafting** | Graft Interactions | **Graft fee formula:** Base 15 (was 20), growth 1.20 (was 1.30). **Graft removal:** Returns donor rune intact (no destruction). | **REVISED from base 10 / 1.15:** Makes grafting accessible but not trivial. *Base 15, growth 1.20 keeps the "commit or save" decision meaningful while reducing punishment for experimentation.* | Multi-graft builds, graft echo artifacts | Growth still exponential; removal safety net | Medium — core economy gate modified |
| **E02** | **Wave Compression** | Multi-front / Pacing | **Waves spawn 25% faster.** **Enemy HP ×0.85.** **Mana-from-combat drops ×1.25.** | Compresses time pressure; rewards fast clear and combat-mana engines. Changes pacing from "survive" to "clear fast." | Kill-to-mana, chain, AoE, multi-front | Faster waves = less prep time; HP reduction partial | High — pacing shift can break balance; needs wave HP scaling test |
| **E03** | **Field Persistence** | Area Fields | **Your fields:** Do not expire on wave end. Persist until manually cleared or replaced. Max 3 persistent fields total. | Fields become long-term zone control investments, not per-wave reactives. | Field Architect, DoT fields, zone denial | Max 3 persistent; manual clear costs prep action | Medium — persistent fields strong on multi-front |
| **E04** | **Summon Independence** | Summons | **Your summons:** Do not despawn on wave end. Persist until killed. **Max active total (all towers):** +4. | Summons become persistent army; shifts from "spawn per wave" to "build an army." | Summoner's Legion, hive, golem, volcano | Global cap +4; summons can be killed | High — persistent army changes game loop |
| **E05** | **Status Transmutation** | Control / DoT / Graft | **When a status expires on an enemy:** It transforms to the next status in cycle: Burn → Poison → Cold → Shock → Burn. **Duration reset to 50%.** | Creates status rotation chains; rewards multi-status application. Cross-family interaction. | DoT Mastery, Control Nexus, graft status spread | 50% duration on transform; cycle fixed | Medium — complex but generic rule |
| **E06** | **Supporter Network** | Tower Architecture / Supporters | **Supporter effects:** No longer require proximity. All your supporters affect all your towers. **Supporter effect strength:** ×0.7. | Removes positional constraint on supporters; enables spread-out multi-front supporter coverage. | Tower Synergy, Frontline Supremacy | Strength penalty ×0.7; no range limit | Medium — removes placement puzzle |
| **E07** | **Camp Dominance** | Camp/Reward Interaction | **Camp structures (altars, caves, caravans, tribes, runestones):** Can be claimed by destroying camp. **Claimed structures:** Passive effects apply to you (altar: +1 rune choice; caravan: +10% stone drop; tribe: +15% mana from combat; runestone: +1 graft slot). | Turns camp destruction into permanent strategic upgrades, not one-time rewards. | Camp Breaker, camp clearing focus | Requires camp destruction; structures have types | High — permanent upgrades shift run trajectory |
| **E08** | **Mana Stone Resonance** | Mana-Stone / Economy | **Mana stones:** No longer consumed on tower build. Instead, each stone grants a permanent +5 max mana (cap 100). **Tower build cost:** Paid in mana only. | **REDESIGNED:** Decouples stones from build cost → stones become permanent mana capacity upgrades. Changes economy from "stone management" to "mana capacity growth." | Resource Transmuter, kill-to-mana, high-mana builds | Cap 100 max mana; stones still needed for capacity | High — fundamental economy rewrite; needs careful tuning |

---

### LEGENDARY (4) — Run-Defining Transformation (Unlocked by Meta Progression)

| ID | Name | Domain | Trigger + Effect | Decision It Changes | Synergies | Counter / Limit | Abuse Risk |
|---|---|---|---|---|---|---|---|
| **L01** | **Living Rune** | Graft / Rune Core | **One rune of your choice (selected at artifact pickup):** Becomes a **Living Rune**. It can hold **unlimited grafts** (no slot limit). **All grafts on it:** Cost 0 mana. **Its base ability:** Scales with total graft count (+5% effect per graft). | **REDESIGNED from status-specific:** Single rune becomes the build centerpiece. Infinite graft slots + free grafts + scaling base ability = run-defining. *Not status-family specific — works with any rune family.* | All graft artifacts, any rune family | Only 1 Living Rune per run; other runes normal | High — centerpiece design; balanced by single-rune focus |
| **L02** | **World Anchor** | Multi-front / Castle | **Castle becomes a tower:** Gains a **Castle Cannon** (range: entire map, attacks all roads, 2s attack speed, 200% damage). **Castle HP:** ×2. **Castle loses HP → mana:** 1 HP = 2 mana (on damage taken). | Castle becomes active combat participant. Mana from damage taken rewards aggressive play / controlled damage. | Frontline Supremacy, mana-from-combat, castle HP artifacts | Castle can still fall; HP→mana only on damage taken | High — castle as tower changes core loop |
| **L03** | **Echo Chamber** | Mechanical Triggers / Universal | **Every trigger effect (graft, field, status, summon, supporter, camp, kill, wave, build):** Fires an additional time at 50% strength. **Global ICD:** 0.5s per trigger type. | **Universal echo** — every mechanic in the game double-fires at half strength. Turns "triggers" into the core mechanic. | All trigger-based artifacts, multi-mechanic builds | 50% strength; 0.5s ICD per type; not 100% | Very High — universal multiplier; **flagged for simulation** |
| **L04** | **Cursed Ascension** | Risk / Curses / Meta | **Start with 3 curses (player chooses from 6 offered).** **Each active curse:** Grants a unique **Curse Boon** (see below). **Curse Boons are powerful, specific, and build-enabling.** | Turns curses from penalties into **build-defining choices**. Player selects 3 curses → gets 3 boons that shape the run. | All curse interactions, risk builds | 3 curses active; boons don't cancel curse penalties | High — but player choice mitigates RNG brick risk |

**Curse Boons (examples, one per curse):**
- `greed` (merchant prices +20%) → **Boon:** Traveling merchants always stock 1 Epic+ artifact
- `heavy_magic` (graft cost +25%) → **Boon:** Grafts can be moved between runes freely (no removal cost)
- `sealed_bag` (4 slots locked) → **Boon:** Your towers have +2 rune slots each
- `fragile_throne` (castle HP ×0.8) → **Boon:** Castle Cannon (as L02) unlocked early
- `thin_stock` (merchant stock -30%) → **Boon:** Camp rewards always include 1 artifact choice
- `slow_recovery` (castle heal ×0.5) → **Boon:** Enemies dying near castle grant 20 mana

---

## Summary of Changes from Critique

| Original | Revised / Status |
|---|---|
| **C02 Road Warden's Mark** | → **C02 Anchor Front** (kept but clarified: multi-front design means other fronts still need coverage; creates wave-by-wave anchor decision) |
| **E01 Unbound Grafting** | Base 15 / growth 1.20 (was 10 / 1.15) — keeps "commit or save" decision meaningful |
| **E03 Wave Compression** | **Completed** (was truncated): waves 25% faster, HP ×0.85, combat mana ×1.25 |
| **R06 Graft Amplifier** | +10% per graft (was +15%), max 3 grafts benefit — reduces economy warp risk |
| **R10 Cursed Prosperity** | ×1.3 rewards (was ×1.5) — reduces RNG brick risk; **flagged for testing** |
| **L01–L03 (status/summon narrow)** | → **L01 Living Rune** (universal graft centerpiece), **L02 World Anchor** (castle as tower), **L03 Echo Chamber** (universal trigger echo) |
| **L04 Share stacks** | → **L04 Cursed Ascension** (curses become build-defining choices with boons) |
| **Missing Epics (5)** | **Added:** E03 Field Persistence, E04 Summon Independence, E05 Status Transmutation, E06 Supporter Network, E07 Camp Dominance, E08 Mana Stone Resonance |
| **Curses dry_spring / short_fuse** | Noted as obsolete in V2; need redesign if kept |

---

## Implementation Notes

1. **All effects are generic rules** — no rune-pair code. Triggers use existing event hooks (on_death, on_graft, on_wave_start, on_status_apply, on_camp_destroy, on_structure_interact, on_mana_stone_pickup, on_merchant_interact, on_field_enter, on_field_expire, on_summon_spawn, on_control_apply, on_build, on_sell).

2. **Abuse risks flagged** — R01, R04, E02, E04, E07, E08, L03, L04 need simulation tuning. Suggested: implement behind feature flags, test in sandbox runs.

3. **Meta unlocks** — Legendary artifacts (L01–L04) require meta progression (e.g., "Complete 5 runs on Ascension 3+", "Defeat all 4 camp types in one run", "Reach wave 50 on any run"). Unlock criteria defined in meta progression system, not here.

4. **Curse system update** — If `dry_spring` and `short_fuse` are removed, curse pool needs replacement curses that interact with V2 mechanics (combat mana, multi-front, graft economy, camp rewards). Suggested new curses: `mana_drought` (combat mana ×0.5), `divided_focus` (multi-front damage -20%), `graft_decay` (grafts lose 1 level per wave), `camp_apathy` (camp rewards ×0.5).

5. **Numbers are starting hypotheses** — All percentages, flat values, cooldowns, caps, and ICDs are starting points for `tools/sandbox.sh` simulation. Real tuning requires headless Godot runs with artifact permutations.
