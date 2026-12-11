<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
Now I have a comprehensive understanding of the current system. Let me analyze and create the v2 artifact catalog.

---

## 1) Audit of Current Artifacts — Weak / Redundant / Obsolete

| ID | Reason |
|---|---|
| **C01** | Grants flat +50 mana +3 stones +1 rune grade — generic economy start bonus, no strategic pivot; merged into wave/start tuning |
| **C02** | +5% merchant discount — **violates V2**: castle shop must have no discounts; traveling merchant discounts are fine but +5% is too weak to change decisions |
| **C03** | +10% attack speed — generic stat, doesn't change *how* you play; no trigger/condition |
| **C04** | +2 stones per boss — flat reward, no decision change; boss rewards are already stones |
| **R01** | Graft discount per boss (-2% per boss, max 95%) — scales with boss count, but grafts are paid in mana; discount is marginal, doesn't enable new graft strategies |
| **R02** | +20% status duration — generic multiplier; L01/L02 already cover freeze/poison specifically; doesn't create a new build |
| **R03** | +1 field cell — narrow, only matters for field-heavy builds; R04 (+25% field duration) overlaps; neither creates a strategy |
| **R04** | +25% field duration — same as R03; generic, no trigger condition |
| **R05** | 70% tower sell refund — economy-only; V2 makes selling a strategic commitment (prep-only), refund % doesn't create a playstyle |
| **R06** | +2 castle heal per wave — flat healing, no decision; castle HP is a resource but this is passive |
| **R07** | Shared target bonus (+10% dmg if diff tower hit same enemy in 2s) — decent mechanic but ICD + window make it fiddly; better as a trigger on *status application* |
| **R08** | +1 extra artifact option — meta choice, not a run strategy |
| **E01** | Mirage (on death, copy status to nearby enemy @ 50%) — good concept but radius 2 is small; overlaps with L05 garden |
| **E02** | Echo every 3rd graft repeats — strong but graft-specific; V2 grafts are less frequent (no passive mana), needs broader trigger |
| **E03** | Field echo (expired field repeats at 50% power/dur) — field-specific, narrow |
| **E04** | Boss reward every 2 bosses (3 choices) — meta progression, not a combat strategy; V2 camp rewards already give artifacts |
| **E05** | Spark (last status expiry → lightning, 2s ICD) — good reactive mechanic but ICD per tower limits multi-front value |
| **L01** | Poison→chill, freeze threshold +1, cold threshold 4→freeze 1s — strong but only poison/ice synergy; V2 wants broader graft interactions |
| **L02** | Chill cold ×2 — single-family multiplier, redundant with L01 |
| **L03** | Summon 3 units at 67% dmg / 85% scale, 24 active/tower — summon-focused but no trigger; just "more summons" |
| **L04** | Share stacks across same-status enemies — strong but status-specific; V2 wants cross-family interactions |
| **L05** | Death garden (2s, r=0.6) — overlaps E01 mirage; radius too small for multi-front |
| **S01/S02/S03/S04** | Simple unlocks (armory slots, charm bag, inventory, castle HP) — progression unlocks, not artifacts that change *how* you play a run |
| **S05** | +10% mana regen — **OBSOLETE**: V2 removes passive mana regen entirely |
| **XUF*/XUE*/XUP*/XUC*/XUT*** | Spec artifacts granting single rune abilities — these are *rune ability unlocks*, not artifacts. They belong in the rune tree/graft system, not the artifact pool. 30+ entries that dilute the pool |

**Summary for removal/merge:**  
- Remove all **spec artifacts** (XUF/XUE/XUP/XUC/XUT) — move to rune ability system  
- Remove **S01–S05** — progression unlocks, not strategic artifacts  
- Remove **C01–C04, R01–R06, R08, E04** — flat economy/stat bonuses with no decision pivot  
- Rework **R03, R04, R07, E01, E02, E03, E05, L01–L05** into new designs with clear triggers, domains, and counters

---

## 2) Artifact Pool V2 — 36 Artifacts

**Design principles applied:**
- **Common (12):** Meaningful strategic *direction* — pick one, it suggests a build
- **Rare (12):** Strong *specialization* — available from start, doubles down on a mechanic
- **Epic (8):** *Rule modification* — changes a core system rule for the run
- **Legendary (4):** *Run-defining transformation* — unlocked by meta progression, reshapes the whole run

All effects use generic rules (no rune-pair code). Numbers are starting hypotheses for simulation.

---

### COMMON (12) — Strategic Direction

| ID | Name | Domain | Trigger + Effect | Decision It Changes | Synergies | Counter / Limit | Abuse Risk |
|---|---|---|---|---|---|---|---|
| **C01** | **Scout's Ledger** | Exploration | **On structure interaction:** Reveal all structures within 12 tiles of that structure. Gain 15 mana. | Makes early exploration + structure rushing viable; changes fog route planning | Cave diving, tribe/altar chains | Once per structure; no combat value | Low — pure info advantage |
| **C02** | **Road Warden's Mark** | Multi-front Defense | **When a wave starts:** Choose one principal road. Towers on that road gain +25% damage for this wave. 60s cooldown. | Forces commitment to one front per wave; enables "anchor front" strategy | Long-range bodies, supporter networks | Single road per wave; cooldown prevents wave-spam | Medium — if 1 road dominates, but multi-front design prevents this |
| **C03** | **Kill-to-Mana Converter** | Mana from Combat | **On enemy death:** 15% chance to gain 8 mana (scales with enemy max HP: normal 8, fast 8, brute 12, boss 25). | Shifts economy from wave-clear to kill-density; favors AoE / multi-hit | Chain lightning, fragment, meteor, hive | % chance + ICD 0.5s per tower; boss cap | Low — RNG + ICD |
| **C04** | **Stone Resonance** | Mana-Stone Acquisition | **On picking up a mana stone:** Next tower build within 10s costs -2 stones (min 1). Stacks 3x. | Encourages burst-building after camp clears; ties stone pickup to placement timing | Caravan visits, camp destruction rewards | 10s window, 3 stacks max; stones still needed | Low — time-gated |
| **C05** | **Graft Seed** | Graft Interactions | **First graft each wave:** Fee reduced by 50% (mana). | Lowers barrier to experimenting with grafts mid-combat | Multi-graft builds, echo artifacts | Once per wave; only first graft | Low — single use per wave |
| **C06** | **Status Conductor** | Control / DoT | **When you apply a status that the target already has:** Refresh duration + add 1 stack (if stackable). | Rewards status-focus towers; makes DoT/control stacking a viable wincon | Poison, cold, burn, charge | Only on *re-application*; no new status | Medium — strong with fast-attack towers |
| **C07** | **Frontline Engineer** | Tower Architecture | **Towers built within 3 tiles of a road junction:** +1 range, -15% attack speed. | Incentivizes junction control points; creates "anchor towers" | Long-range bodies, supporter range buffs | Junction-only; attack speed penalty | Low — positional constraint |
| **C08** | **Camp Stalker** | Camp/Reward Interaction | **On camp destruction:** Next wave, the first enemy on that road takes 3× damage from your towers for 8s. | Rewards camp clearing; creates "punish the next wave" planning | High single-target: meteor, golem, volcano | One road, first enemy only, 8s | Low — single target, short window |
| **C09** | **Merchant's Favor** | Traveling Merchants | **Traveling merchant prices:** -15% (epic/legendary artifacts, rune packs, bodies). **Castle shop: no effect.** | Makes merchant hunting a gold/stone strategy; V2-compliant | Artifact keeper, charm seller | Only traveling merchants; castle shop excluded | Low — V2 enforces this |
| **C10** | **Echo Primer** | Mechanical Triggers | **Every 4th tower attack:** Next graft trigger (if any) fires twice. | Rewards attack-speed / multi-hit builds for graft value | Chain, fork, fragment, multi-impact | Only on graft triggers; 4th attack | Medium — needs graft investment |
| **C11** | **Summoner's Pact** | Summons | **Your summons gain:** +1 max active per tower, but summon damage ×0.75. | Quantity-over-quality summon playstyle; enables zone control | Hive, golem, volcano, distributed realm | Damage penalty; cap still applies per tower | Low — explicit tradeoff |
| **C12** | **Resource Transmuter** | Resource Conversion | **Once per wave (prep):** Convert 20 mana → 1 mana stone, OR 1 mana stone → 25 mana. | Flexible economy pivot; adapts to mana/stone scarcity | Wave clear mana, stone-heavy builds | Once per wave; prep only | Low — prep-only, fixed rates |

---

### RARE (12) — Strong Specialization (Available from Start)

| ID | Name | Domain | Trigger + Effect | Decision It Changes | Synergies | Counter / Limit | Abuse Risk |
|---|---|---|---|---|---|---|---|
| **R01** | **Chain Reaction** | Direct Combat / Mechanical | **On chain hop (electric or grafted chain):** 25% chance to add +1 hop and +0.1 power. Max 3 bonus hops per chain. | Turns chain into primary damage; rewards chain-heavy grafts | Electric, conductive, fork, storm_net | Chance-based; hop cap | Medium — chain can snowball |
| **R02** | **Field Architect** | Area Fields | **Your ground fields:** +1 radius, +50% duration. **Enemies entering your field:** Gain 1 stack of the field's status (if any). | Makes field placement the core strategy; field = zone denial + status spread | Fire trail, ice nova, poison cloud, wind shear | Field stacking rule (1/tick/enemy); status caps apply | Medium — strong zone control |
| **R03** | **DoT Mastery** | Damage Over Time | **Your DoT ticks (burn/poison/bleed/cold):** Deal +40% damage. **On DoT kill:** Spread the DoT to nearest enemy at 50% stacks. | Pure DoT wincon; kill-spread creates chain reactions | Poison contagion, burn trail, cold shards | Spread only on kill; 50% stacks | Medium — exponential on dense waves |
| **R04** | **Summoner's Legion** | Summons | **Your summons:** +50% HP, inherit 50% of tower's grafted abilities. **Max active per tower:** +2. | Summons become damage dealers with graft inheritance | Hive, golem, volcano, distributed realm | HP/dmg inherit cap; graft slots limited | High — needs graft slot management |
| **R05** | **Control Nexus** | Control | **Your slow/freeze/stun/paralysis:** Duration ×1.5. **When an enemy becomes controlled:** All your towers targeting it gain +20% damage for 3s. | Control = damage amplifier; rewards multi-status control | Ice, electric shock, wind hold, earth bind | Damage buff requires active targeting; 3s | Medium — needs tower coordination |
| **R06** | **Graft Amplifier** | Graft Interactions | **Each grafted ability on your towers:** +15% effect strength (damage/control/duration). **Max 3 grafts/tower benefit.** | Rewards deep graft trees; "tall" over "wide" grafts | Mechanic fusion, root replacement | 3 graft cap per tower; diminishing returns | High — graft power scales fast |
| **R07** | **Tower Synergy** | Tower Architecture / Supporters | **Supporter towers (within 3 tiles):** Grant their effect to 1 additional tower. **Supporter range:** +1 tile. | Doubles supporter efficiency; enables dense supporter networks | Damage buff, attack speed, range, mana siphon supporters | Only 1 extra target; range +1 | Medium — supporter stacking |
| **R08** | **Frontline Supremacy** | Multi-front Defense | **Towers attacking enemies on 2+ different principal roads simultaneously:** +35% damage. | Rewards covering multiple fronts; anti-single-front specialization | Long-range, multi-target, supporter range | Requires actual multi-front engagement | Low — map design enforces multi-front |
| **R09** | **Camp Breaker** | Camp/Reward Interaction | **Camp champions:** Take 50% more damage from your towers. **On champion kill:** Gain 1 artifact choice (common/rare). | Makes champion sniping a viable strategy; rewards camp completion | High burst: meteor, golem, volcano, overcharge | Champion only; artifact roll is RNG | Low — single target per camp |
| **R10** | **Cursed Prosperity** | Risk / Curses | **Start with 1 random curse.** **All rewards (mana, stones, artifacts, runes):** ×1.5 quantity. | High-risk/high-reward; curse management becomes core skill | Curse cleanse at altar, curse-immune builds | Curse is random; can be crippling | High — curse RNG can brick run |
| **R11** | **Mana Siphon Network** | Mana from Combat | **Your ManaSiphon effects:** +50% siphon amount, mark radius +1 tile. **Marked enemies:** All your towers gain +10% damage vs them. | Mana generation = damage amplifier; mark = focus fire | Mana mark, siphon grafts, mark propagation | Mark radius limited; siphon caps per node | Medium — strong economy→damage loop |
| **R12** | **Traveling Cartographer** | Exploration / Merchants | **Fog reveal radius:** +2 tiles. **Structures:** Show reward preview before interaction. **Merchant spawn chance:** ×2. | Exploration-heavy play; informed structure/merchant decisions | Scout's Ledger, cave diving, tribe hunting | Info only; no direct combat power | Low — pure information advantage |

---

### EPIC (8) — Rule Modification

| ID | Name | Domain | Trigger + Effect | Decision It Changes | Synergies | Counter / Limit | Abuse Risk |
|---|---|---|---|---|---|---|---|
| **E01** | **Unbound Grafting** | Graft Interactions | **Graft fee formula changed:** Base 10 mana (was 20), growth 1.15 (was 1.3). **Graft removal returns donor rune intact** (fee still burns). | Makes grafting cheap and reversible; encourages constant experimentation | All graft builds, mechanic fusion | Fee still scales; removal fee burns | High — removes graft commitment cost |
| **E02** | **Tower Fusion** | Tower Architecture | **You may socket 2 runes per tower** (primary + secondary). Secondary rune: grade ≤ primary, effects at 50% strength. **Tower cost:** +3 stones. | Dual-rune towers; hybrid damage/control/summon per tower | Any two families; supporter + damage | Cost increase; secondary at 50% | High — doubles rune slots effectively |
| **E03** | **Wave Compression** | Multi-front / Economy | **Wave clear reward:** ×2 mana, ×1.5 stones. **But:** Waves spawn 25% faster (less prep time). | Trade prep time for rewards; rewards aggressive play | Fast-build, pre-planned layouts | Less prep time; waves come faster | Medium — time pressure is real |
| **E04** | **Mana-for-Stones** | Resource Conversion | **Passive:** 1 mana stone per 40 mana spent (any purchase). **Active (prep):** Spend 100 mana → gain 3 mana stones (once/wave). | Mana becomes stone income; enables stone-heavy builds without camps | Castle shop, tower spam, supporter networks | Cap: 3 stones/wave from active; passive is slow | Medium — shifts economy base |
| **E05** | **Champion's Bounty** | Camp/Reward Interaction | **Camp destruction reward:** Always includes 1 artifact choice (rarity = camp archetype: outpost=C, camp=R, town=E, fortress=L). **Camp HP:** ×1.2. | Camps = artifact farms; changes camp priority | Camp breaker, camp stalker | Camps tougher; artifact is random within tier | Medium — camp grind for artifacts |
| **E06** | **Supporter Dominion** | Supporter Towers | **Supporter effects:** No longer require tower in range. Instead, **assign up to 4 towers globally** to each supporter (UI). Supporter range removed. | Supporters become global buff managers; frees positioning | Any supporter type | 4 tower cap per supporter; manual assignment | Low — UI management cost |
| **E07** | **Fog Walker** | Exploration | **All structures and camps:** Visible on map from start (geometry only, no interaction until discovered). **Road network:** Fully revealed. **Merchant spawns:** Predictable (show next 3). | Perfect information exploration; enables long-term planning | Cartographer, structure routing | No early interaction; still need to travel | Low — info only, no power |
| **E08** | **Living Fortress** | Multi-front / Castle | **Castle HP:** +15. **Castle gains 4 auto-turrets** (one per gate, range 5, attack 1.5s, 12 dmg, no runes). **Towers within 6 tiles of castle:** +25% damage. | Castle becomes active defender; enables "turtle + anchor" strategy | Castle healing, gate control | Turrets fixed; no rune sockets; castle HP still lose condition | Medium — strong late-game anchor |

---

### LEGENDARY (4) — Run-Defining Transformation (Meta Unlock)

| ID | Name | Domain | Trigger + Effect | Decision It Changes | Synergies | Counter / Limit | Abuse Risk |
|---|---|---|---|---|---|---|---|
| **L01** | **Rune Singularity** | Graft / Rune Identity | **All your runes:** Gain *all* abilities of their family at current grade (no graft needed). **Grafting disabled.** **Tower limit:** -2. | Removes graft system; every tower = full family kit. Fewer towers, each a powerhouse. | Any family; mechanic fusion irrelevant | No grafts; -2 tower cap | Very High — removes core system |
| **L02** | **World Tree** | Summons / Area Fields | **Your summons become permanent structures** (don't despawn, can be healed). **Fields you create:** Persist until manually removed (prep), max 8 active. **Summon cap:** +50%. | Summons/fields = persistent map control; build a "garden" of zones | Hive, golem, volcano, all fields | Prep-only removal; 8 field cap; summon HP | Very High — persistent map state |
| **L03** | **Timekeeper's Hourglass** | Multi-front / Economy / Rule Mod | **Combat speed:** You control a **global time dial** (0.5× to 3×) in real-time during combat. **Mana income:** ×2 at 0.5×, ×0.5 at 3×. **Wave cooldown:** Scales with dial. | Real-time tempo control; slow for precision/mana, fast for stone/clear speed | All builds; rewards APM | Requires active management; mana penalty at high speed | High — adds real-time skill layer |
| **L04** | **Mirror Realm** | Multi-front / Camp Interaction | **Each principal road** spawns a **mirror camp** (same archetype, shared HP pool). **Destroying one damages all mirrors.** **Rewards:** Merged (single reward per mirror set). **Threat:** ×1.5 per wave. | 4 roads = 4 mirrors = 1 HP pool; multi-front becomes single-target focus fire | Camp breaker, frontline supremacy, AoE | Shared HP = single point of failure; threat ×1.5 | Very High — changes camp math entirely |

---

## Implementation Notes

**Generic rule compliance:**
- All triggers use existing carriers/events: `projectile_hit`, `retarget`, `threshold`, `death`, `dot_tick`, `status_apply`, `field`, `spawn`, `movement`, `mark`, `forced_move`
- All effects modify parameters in `coefficients.width_params`, `damage_params`, `control_params`, `economy` — no rune-pair code
- Counters use existing systems: `field_stacking`, `off_carrier_min_icd_s`, `field_reentry_icd_s`, graft width decay, sibling diminishing, tower limit, summon cap

**V2 alignment:**
- No artifact touches `mana_regen_per_s` or countdown
- Merchant discounts explicitly exclude castle shop (C09, merchant archetype prices unchanged)
- Multi-front mechanics (R08, E08, L04) leverage 4-road topology
- Camp interactions (C08, R09, E05) use camp archetype system
- Mana from combat (C03, R11) uses kill/siphon/mark carriers
- Exploration (C01, R12, E07) uses fog/structure discovery

**Meta unlocks for Legendaries:**
- L01: Unlock after 5 runs with ≥3 different grafted families used
- L02: Unlock after 3 runs reaching map 3 with ≥10 summons active simultaneously
- L03: Unlock after 10 runs completed (any outcome)
- L04: Unlock after 5 runs with all 4 principal roads having active towers simultaneously at wave 10+

**Rarity weights (suggested for V2):**
```json
"rarity_weights": { "common": 50, "rare": 30, "epic": 15, "legendary": 5 }
```
Legendary weight 5% only when meta-unlocked; otherwise 0 (as current).
