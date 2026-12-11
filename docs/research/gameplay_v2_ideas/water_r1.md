<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
Now I have a complete picture of all rune families and the current Water mechanics. Let me propose 6 genuinely distinct Water mechanics.

---

# Water Rune Rework — 6 Distinct Mechanical Proposals

## Current Water (Baseline)
| Grade | Mechanic | Carrier | Core Effect |
|-------|----------|---------|-------------|
| G1 | `water_hit` | `projectile_hit` | Damage 8 |
| G2 | `wet` | `status_apply` | Apply `wet` (3s, `control_resist_down 0.2`) |
| G3 | `push` | `forced_move` | Knockback 0.35 |
| G4 | `backflow` | `impact_hit` | Delayed replay (0.8s, 35% damage) |
| G5 | `wave` | `impact_area` | Traveling fan wave (r=0.8, frac=0.4) |

**Problems**: G3/G4/G5 are all position-displacement (push, replay, wave). G2 is a pure enabler for other elements (wet_conducts, wet_freezes_faster, wet_douses_burn). No standalone identity, no damage scaling past G1, no unique carrier usage.

---

## Proposal 1: **Erosion (Corrosive Deluge)**
**Inspiration**: *Deep Rock Galactic* corrosion, *Warframe* viral/corrosive, *Path of Exile* wither — progressive defense shred that accelerates on wet targets.

| | |
|---|---|
| **Native Behaviour** | On `status_apply` (when any status is applied to a wet target), apply `eroded` stacks. Each stack: `-4%` armor/elemental resistance, `-2%` max HP (capped at 15 stacks). Stacks decay 1 per 2s without refresh. At 10+ stacks, target takes `15%` increased damage from all sources. |
| **G1–G5 Progression** | G1: `eroded` application on wet targets (1 stack/status). G2: Stacks also apply on `dot_tick` (DoT ticks on wet targets). G3: `eroded` spreads to nearby wet enemies on `death` (radius 1.5, 50% stacks). G4: `eroded` stacks grant `shred` effect to attacker's damage vs that target (additive with Stone). G5: **Cataclysm** — at 15 stacks, target erupts in `acid_burst` (Damage, r=1.2, frac=0.6, element=host). |
| **Graft Donor** | Adds `eroded` application to host's `status_apply`/`dot_tick`/`death` events. Adapts to host element (e.g., Fire donor → `eroded` on `burn` ticks). Does NOT grant `wet` — requires host/target to already have `wet`. |
| **Graft Host** | Receiving `eroded` transforms host's existing DoT/status: adds `eroded` stack on each tick/apply. If host has no DoT, creates `imprint` carrier that applies `eroded` on any hit. |
| **Deep Nesting** | Donor (Water G3) → Host (Fire G2 burn) → Grandchild (Electric G3 conductive): `eroded` applies on burn tick, conductive marks target, chain hits spread `eroded` to chained wet targets. Lineage: `status_apply(wet)` → `dot_tick(burn)` → `retarget(chain)` → `status_apply(eroded)`. No recursion (different carriers). |
| **Single vs Multi** | **Multi-target excels**: spreads on death, AoE burst at cap. Single-target: slow ramp, needs sustained application. |
| **Supporter Tower** | High value: applies `eroded` to all wet enemies in aura radius via `field` carrier, enabling burst for damage towers. |
| **Element Interactions** | `wet` required (synergy with self/other water). `burn` accelerates stacks (heat = faster corrosion). `frozen` pauses decay. `shred` (Stone) stacks additively. `poison` contagion spreads `eroded` on death. |
| **Performance Risks** | Stack counting per target per frame. Spread on death iterates nearby enemies. Mitigation: cap stacks at 15, ICD 0.1s per target for stack application, spatial hash for death spread. |

---

## Proposal 2: **Undertow (Gravitational Pull)**
**Inspiration**: *Dota 2* Dark Seer Vacuum, *LoL* Nautilus/Orianna, *Diablo III* Cyclone Strike — positional control via pull, not push.

| | |
|---|---|
| **Native Behaviour** | On `impact_hit`, create `undertow_anchor` at impact position (duration 3s). All wet enemies within 2.5 tiles are **pulled** toward anchor at 1.2 tiles/s (ForceMove with `pull: true`). Pull ignores push resistance. Anchor persists through multiple hits, refreshing duration. Max 1 anchor per tower. |
| **G1–G5 Progression** | G1: Pull on `impact_hit` (strength 0.8 tiles/s). G2: Anchor also forms on `projectile_hit` vs wet targets. G3: Pulled enemies gain `held` (control, 0.4s) on reaching anchor center. G4: **Converge** — anchors from same player merge within 3 tiles (stronger pull, shared center). G5: **Maelstrom** — anchor becomes damaging field (Damage, r=1.0, DPS = 0.3×tower DPS, `wet` application). |
| **Graft Donor** | Adds `undertow_anchor` creation to host's `impact_hit`/`projectile_hit`. Pull strength scales with donor grade. Host element determines anchor visual/damage type. |
| **Graft Host** | Host gains pull on its impact events. If host is summon (Volcano/Golem/Hive), anchor attaches to summon. If host has field (Fire trail, Lava pool), anchor centers on field. |
| **Deep Nesting** | Water G2 (donor) → Fire G4 (ember_splash host) → Electric G2 (chain): Ember splashes create anchors at each fork target; chained hits refresh anchors; wet targets from wet_conducts get pulled to nearest anchor. Lineage: `retarget(fork)` → `impact_hit` → `impact_hit(chain)` — no self-recursion. |
| **Single vs Multi** | **Multi-target excels**: groups enemies for AoE. Single-target: holds boss in place (held at G3). |
| **Supporter Tower** | **Highest value**: anchors become rally points for summons (`support_anchor` targets anchor), concentrate enemy density for Meteor/Volcano. |
| **Element Interactions** | `wet` required for pull. `frozen` enemies pulled at 50% speed (frozen_pushed_short). `held` (G3) stacks with `stun`/`slow` (control saturation applies). `bleed` counts pull distance (forced_bleed). |
| **Performance Risks** | Continuous ForceMove on many targets. Mitigation: fixed 0.1s physics step, max 20 targets per anchor, merge anchors (G4) reduces entity count. No recursion (anchor creation on impact, pull is ForceMove carrier). |

---

## Proposal 3: **Cavitation (Bubble Collapse)**
**Inspiration**: Physics cavitation, *Path of Exile* Detonate Dead / Profane Bloom, *Risk of Rain 2* Chrysalis — delayed high-burst on marked targets.

| | |
|---|---|
| **Native Behaviour** | On `projectile_hit` vs wet target, plant `cavitation_bubble` (invisible, 1.5s fuse). On fuse expiry: **Damage** burst (frac=1.2, r=0.6, element=host). Bubble inherits `wet` duration (refreshes on re-wet). Max 3 bubbles per target. Bubbles on same target merge (fuse resets, damage ×1.3 per merge). |
| **G1–G5 Progression** | G1: Bubble on `projectile_hit` (damage 0.8×hit). G2: Bubbles also plant on `dot_tick` vs wet. G3: **Implosion** — bubble burst applies `stun` 0.3s and `shred` 0.1 (3s). G4: **Sympathetic Resonance** — bubble burst triggers other bubbles on same target instantly (chain reaction, max 3). G5: **Supercavitation** — bubbles become visible, pull nearby wet enemies 0.5 tiles toward bubble center on plant (ForceMove pull). |
| **Graft Donor** | Adds `cavitation_bubble` plant to host's `projectile_hit`/`dot_tick`/`impact_hit`. Host element sets burst element. Bubble fuse = 1.5s × (1 + 0.15×max(0, host_grade - donor_grade)). |
| **Graft Host** | Host's existing projectiles/DoTs plant bubbles. If host is Meteor/Volcano/Golem, their impact/spawn events plant bubbles at event position (area_seed adapter). |
| **Deep Nesting** | Water G1 (donor) → Poison G1 (poison_tick host) → Poison G4 (contagion): Poison ticks plant bubbles on wet targets; on death, contagion spreads poison to nearby → new poison ticks plant more bubbles. Lineage: `dot_tick(poison)` → `death(contagion)` → `dot_tick(poison)` — new lineage on death. |
| **Single vs Multi** | **Single-target excels**: bubble stacking → chain reaction (G4) = massive burst. Multi-target: bubbles don't spread naturally (needs G5 pull or other spread). |
| **Supporter Tower** | Low value: no innate AoE. Needs G5 or graft to area rune. |
| **Element Interactions** | `wet` required to plant. `frozen` pauses fuse. `burn` reduces fuse by 0.2s/tick (heat = faster collapse). `conductive` (Electric) causes bubble burst to chain (wet_conducts). |
| **Performance Risks** | Many bubble entities (max 3/target). Chain reaction (G4) could cascade. Mitigation: hard cap 50 bubbles/tower, merge logic O(1) per target, fuse countdown in fixed array. No recursion (bubble burst doesn't plant new bubbles). |

---

## Proposal 4: **Tidal Resonance (Stacking Amplification)**
**Inspiration**: *WoW* Shaman Tidal Waves / Maelstrom Weapon, *League* Syndra orbs, *Hades* Doom stacks — resource stacking on wet targets, released as AoE.

| | |
|---|---|
| **Native Behaviour** | On any `Damage` event vs wet target, apply `resonance` stack (max 8). Each stack: `+5%` damage taken from Water. At 8 stacks, **auto-release**: `tidal_surge` (AreaImpact, r=1.5, frac=0.5, element=host, damage = 2.5×hit × stacks). Stacks decay 1 per 1.5s. Manual release via `retarget` (every 3rd hit) at G3+. |
| **G1–G5 Progression** | G1: Stack gain on `Damage` vs wet. G2: Stacks also grant `+3%` damage taken from **all elements** (wet_conducts synergy). G3: **Controlled Release** — every 3rd `retarget` (fork/chain/pierce) consumes all stacks for `tidal_surge` at that target. G4: **Resonant Harmony** — allies' damage vs wet targets adds stacks (team-wide). G5: **Tsunami** — auto-release at 8 stacks creates **traveling wave** (TravelingWave, length=3, width=1.2, frac=0.6, slows 40% 2s). |
| **Graft Donor** | Adds `resonance` stack gain to host's `Damage` events vs wet. Host's element determines which damage types grant stacks (all at G2). |
| **Graft Host** | Host's damage events vs wet gain stacks. If host has no wet application, creates `imprint` that grants stacks on any hit (consumes wet on target). |
| **Deep Nesting** | Water G1 (donor) → Electric G2 (chain host) → Fire G4 (ember_splash): Chain hits grant stacks on wet targets; ember forks grant stacks on each new target; 3rd fork triggers surge. Lineage: `retarget(chain)` → `retarget(fork)` — distinct carriers, no self-recursion. |
| **Single vs Multi** | **Balanced**: Single-target builds stacks fast for big surge. Multi-target: team-wide stacks (G4) + traveling wave (G5) clears waves. |
| **Supporter Tower** | High value: team-wide stack generation (G4) amplifies all damage dealers. |
| **Element Interactions** | `wet` required. `wet_conducts` (Electric) → chain hits = more stacks. `wet_freezes_faster` (Ice) → freeze = more hits = more stacks. `burn` (Fire) → ember forks = controlled release triggers. |
| **Performance Risks** | Stack tracking per target. Team-wide (G4) iterates all allies' damage events. Mitigation: stack as integer on target, decay via timer wheel, team-wide only checks `wet` targets (filtered). |

---

## Proposal 5: **Reflection (Mirror Surface)**
**Inspiration**: *LoL* Braum/ Windwall, *Overwatch* Genji Deflect, *D&D* Spell Reflection — defensive projectile reflection from water surfaces.

| | |
|---|---|
| **Native Behaviour** | On `field_enter` (enemy enters water field) or `projectile_hit` (enemy projectile hits wet target), create `mirror_surface` at position (duration 2s). Next **enemy projectile** hitting surface: **reflected** back to attacker (Damage, frac=0.8, element=host). Surface consumes 1 projectile per 0.3s ICD. Max 2 surfaces per tower. |
| **G1–G5 Progression** | G1: Surface on `field_enter` (requires `CreateGroundField` from graft/host). G2: Surface on `projectile_hit` vs wet (retaliation). G3: **Prismatic** — reflected projectile gains `pierce 1` and `fork 1` (hits attacker + chains). G4: **Absorb** — surface also reflects `beam` (Light) and `meteor` (Meteor) projectiles. G5: **Tsunami Mirror** — surface becomes moving wall (TravelingWave, length=2, speed=2, reflects all projectiles in path). |
| **Graft Donor** | Adds `mirror_surface` creation to host's `field_enter`/`projectile_hit`. Host must provide field or wet application. |
| **Graft Host** | Host gains reflective surface on its field/impact. If host is Light (beam), surface reflects beams. If host is Meteor, surface reflects meteor shards. |
| **Deep Nesting** | Water G2 (donor) → Fire G3 (fire_trail host) → Light G3 (pierce): Fire trail creates field → field_enter creates mirror → Light pierce hits mirror → reflected pierce chains. Lineage: `field` → `field_enter` → `retarget(pierce)` — no recursion. |
| **Single vs Multi** | **Anti-projectile**: excels vs ranged enemies/boss projectiles. Low value vs melee. |
| **Supporter Tower** | **Unique defensive value**: protects castle/caravan from projectiles. Synergy with Golem intercept. |
| **Element Interactions** | `wet` enables surface on hit. `frozen` surface reflects at 2× frac (ice mirror). `conductive` surface reflects electric chains with bonus hops. |
| **Performance Risks** | Projectile collision detection for reflection. Mitigation: spatial query on projectile spawn, not per-frame. ICD prevents multi-reflect. No recursion (reflected projectile is new lineage). |

---

## Proposal 6: **Hydroplane (Uncontrolled Slide)**
**Inspiration**: Hydroplaning physics, *D&D* Grease / *Pathfinder* Slick, *Divinity: Original Sin* oil surfaces — wet enemies lose friction, slide past towers uncontrollably.

| | |
|---|---|
| **Native Behaviour** | On `movement` (enemy moves while wet), apply `hydroplane`: movement speed **×1.5**, but **steering disabled** — enemy continues in current direction for 1.0s (ForceMove with `dist = speed × 1.0`, no turning). On collision with terrain/tower: `stun` 0.2s, `hydroplane` ends. ICD 2s per target. |
| **G1–G5 Progression** | G1: Hydroplane on `movement` (speed ×1.3, slide 0.8s). G2: Hydroplane also on `forced_move` (push/pull extends slide). G3: **Wipeout** — collision deals `Damage` (frac=0.5, element=host) + `shred` 0.05. G4: **Riptide** — hydroplaning enemies leave `wet_trail` (field, r=0.4, 2s, applies wet). G5: **Flash Flood** — all wet enemies in 3-tile radius simultaneously hydroplane away from tower (radial ForceMove pull=false, dist=1.5). |
| **Graft Donor** | Adds `hydroplane` to host's `movement`/`forced_move` events vs wet targets. Host element sets collision damage element. |
| **Graft Host** | Host's movement-forcing effects (push, pull, knockback) trigger hydroplane. If host is Ice (freeze), thaw triggers hydroplane. |
| **Deep Nesting** | Water G3 (donor) → Stone G3 (fragments host) → Wind G? (push): Fragment hits push enemy → hydroplane extends slide → collision deals wipeout damage. Lineage: `retarget(fragment)` → `forced_move` → `movement(hydroplane)` — no recursion. |
| **Single vs Multi** | **Multi-target excels**: Flash Flood (G5) displaces entire wave. Single-target: forces boss into bad position (collision stun). |
| **Supporter Tower** | **Positioning tool**: forces enemies past damage towers, into kill zones, or off-path. |
| **Element Interactions** | `wet` required. `frozen` → thaw = instant hydroplane (G2). `burn` → burning_push ×1.5 dist = longer slide. `held`/`stun` prevents hydroplane (control saturation). |
| **Performance Risks** | Continuous forced movement + collision checks. Mitigation: hydroplane is single ForceMove with fixed vector, collision only at end or on terrain raycast. Flash Flood (G5) = one radial ForceMove per enemy. No recursion. |

---

## Ranking & Recommendation

| Rank | Mechanic | Identity Fit | Strategic Depth | Graft Flexibility | Performance Safety | Novelty vs Existing |
|------|----------|--------------|-----------------|-------------------|---------------------|---------------------|
| **1** | **Erosion** | ⭐⭐⭐⭐⭐ (water = corrosion) | ⭐⭐⭐⭐⭐ (stack mgmt, spread, burst) | ⭐⭐⭐⭐ (transforms DoTs, spreads) | ⭐⭐⭐⭐ (capped stacks, ICD) | ⭐⭐⭐⭐⭐ (no current corrosion) |
| **2** | **Tidal Resonance** | ⭐⭐⭐⭐ (tides = stacking waves) | ⭐⭐⭐⭐ (resource game, team sync) | ⭐⭐⭐⭐ (works on any damage) | ⭐⭐⭐⭐ (simple counters) | ⭐⭐⭐⭐ (no stack→burst rune) |
| **3** | **Undertow** | ⭐⭐⭐⭐ (undertow = pull) | ⭐⭐⭐ (positioning, grouping) | ⭐⭐⭐ (anchors on any impact) | ⭐⭐⭐ (ForceMove on many) | ⭐⭐⭐ (pull exists but not anchor-based) |
| **4** | **Cavitation** | ⭐⭐⭐ (cavitation = water physics) | ⭐⭐⭐ (delayed burst, chain react) | ⭐⭐⭐ (plants on any hit/DoT) | ⭐⭐⭐ (bubble entities) | ⭐⭐⭐ (delayed burst exists on Meteor) |
| **5** | **Hydroplane** | ⭐⭐⭐ (hydroplane = water physics) | ⭐⭐ (slide = positioning) | ⭐⭐ (only on movement/force) | ⭐⭐⭐⭐ (simple physics) | ⭐⭐ (push exists, slide is variant) |
| **6** | **Reflection** | ⭐⭐ (mirror = water surface) | ⭐⭐ (anti-projectile niche) | ⭐⭐ (needs field/wet) | ⭐⭐⭐⭐ (event-based) | ⭐⭐ (no reflection mechanic) |

### **Recommendation: Erosion (Corrosive Deluge)**

**Reasons:**
1. **Fills a genuine gap**: No rune currently does progressive defense shred + max HP reduction. Stone's `shred` is flat % on status apply; Erosion *stacks* and *accelerates* on wet targets.
2. **Water identity**: Corrosion/erosion is the quintessential water mechanic (geological, chemical), distinct from ice (freeze) or poison (toxin).
3. **Graft ecosystem anchor**: 
   - As **donor**: Turns any DoT/status into a stacking debuff engine (Fire burn, Poison, Blood bleed, Electric charge).
   - As **host**: Receives `eroded` from any graft, making Water the *amplifier* for all DoT runes.
   - **Deep nesting** creates emergent combos: Poison contagion spreads erosion → Fire ember forks spread erosion → Electric chain spreads erosion to wet targets.
4. **Strategic decision-making**: Player manages stack caps, spread timing, burst windows. Not passive.
5. **Performance-safe**: Integer stacks per target, ICD, hard caps, no entity proliferation.
6. **Synergy with existing interactions**: `wet_conducts`, `wet_freezes_faster`, `burning_push`, `forced_bleed` all gain new meaning with erosion stacks.

**Suggested G1–G5 for Implementation:**
| Grade | Ability | Carrier | Core |
|-------|---------|---------|------|
| G1 | `erode` | `status_apply` | 1 stack/status on wet |
| G2 | `corrosive_tide` | `dot_tick` | Stacks on DoT ticks vs wet |
| G3 | `acidic_death` | `death` | Spread stacks to wet neighbors |
| G4 | `shredding_current` | `status_apply` (transform) | Host DoT gains shred per stack |
| G5 | `cataclysm` | `threshold` (at 15 stacks) | Acid burst AoE |

This replaces the current G3 push / G4 backflow / G5 wave (all displacement) with a coherent **corrosion → spread → amplify → burst** arc that defines Water as the **DoT amplifier / defense shredder** element.
