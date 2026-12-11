<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
Now I have a complete picture. Let me synthesize a concrete v2 design for structures and exploration.

---

# Structures & Exploration v2 — RuneCraft

---

## 1. Existing Structures — Redesigned

| Structure | Current Identity (1 line) | What's Weak | Redesigned Interaction Model |
|-----------|---------------------------|-------------|------------------------------|
| **Altar** | Bless a rune/tower at stone cost → gain 1.5× multiplier on damage params + a random curse | Pure stat boost; curse feels like a tax, not a decision. No connection to camps/roads. | **Sacrifice & Oath** — Choose *one* rune on a tower *or* in inventory. Pay stones. The rune gains **Blessed** (all its damage params ×1.5) **and** you swear an Oath: pick one camp archetype (Outpost/Camp/Town/Fortress). While that camp archetype exists on the map, the blessed rune's effects *also* apply to the castle ward (retaliation aura). If the camp is destroyed, the Oath breaks → lose the ward effect but keep the rune blessing. **Risk:** Oath ties power to a specific front; you may overcommit defense there. **Reward:** Castle ward scales with your best tower. **Connects to:** camps (archetype), castle HP, wave director (which fronts are active). |
| **Cave** | Pay mana+stones per depth → roll loot bag; trap burns bag; curses/cursed caches appear deeper | Bag mechanic is good but opaque; "descend or leave" is a binary push-your-luck with no strategic branching. | **Delving Contract** — Each depth is a *contract* you sign before paying. Contract = {depth, cost, *guaranteed* reward tier, *risk* clause}. At depth 1: guaranteed Common artifact token. Depth 2: Rare artifact token *or* rune G2. Depth 3: Epic artifact token *or* rune G3 + **curse risk** (weight 6→14). Depth 4: Legendary artifact token *or* rune G4 + **cursed cache** (artifact + curse). Depth 5: Unique "Deep Cache" — pick 1 of 3: (a) rune G5, (b) Legendary artifact, (c) **Rune Essence** (new currency: extract a mechanic from any rune as a graftable node). **Decision:** At each depth, see the *next* contract before paying. Can abort and keep bag. **Risk:** Trap (burns bag + seals cave) weight grows with depth. **Connects to:** artifacts (primary source), curses, rune economy (Essence), camp threat (deeper caves on roads with more camps). |
| **Caravan** | Pay mana → single random roll from pool (mana/stones/rune/body/trap/artifact_token) | Single roll, no agency. "Search" button is meaningless. No connection to roads/merchants. | **Trade Route** — Caravan sits at a **junction** or **roadside**. When interacted, it reveals **3 trade offers** (refreshable once per wave for stones). Offers are *binding contracts*: e.g., "Deliver 200 mana to Camp 3's outpost before wave 8 → receive Epic artifact token". Or "Escort caravan to next junction (survive 2 waves on this road) → choose 1: rune G3, Rare artifact, 50 stones". **Risk:** Accepting a contract reserves an artifact slot; failing it loses the slot *and* spawns a bandit ambush on that road (extra front next wave). **Reward:** Artifacts, runes, stones, or **Merchant Favor** (permanent +1 offer from traveling merchants). **Connects to:** camps (delivery targets), wave director (timed contracts), merchants (Favor), road topology (escort path). |
| **Tribe** | Pay stones → reveal one hidden POI (structure or camp) from a list | Pure revelation; no interaction with the revealed thing. Cost scales but value doesn't. | **Scout Network** — Tribe sits at a **branch_end** or **dead_end**. Pay stones to *hire* a scout (consumes 1 "scout right", recharges 1 per wave). A hired scout *travels* along the road graph: each wave, it moves 1 junction toward a target you designate (camp or structure). When it arrives, you get **intel**: camp composition + next attack wave + champion type (for camps) OR the structure's full reward table + curse risks (for structures). Scout can be *recalled* early for partial intel. **Risk:** Scout can be intercepted (10% per camp on its path) → lost stones, no intel. **Reward:** Information asymmetry removal — turns hidden schedule (D16) into plannable defense. **Connects to:** camps (intel on composition/schedule), wave director (knowing which fronts attack), structures (previewing risks), fog system (scout reveals cells along path). |
| **Runestone** | Pick 1 of 3: mana / stones / rune (grade = depth+1) | Trivial choice; no risk, no depth, no connection to anything. | **Leyline Anchor** — Runestone sits at a **junction** (where 3+ roads meet). Interacting opens a **Leyline Map**: 3–5 dormant leylines radiate to nearby camps/structures. Spend mana to *activate* a leyline (cost scales with distance). Active leyline grants a **persistent buff** to all towers on that road segment: e.g., Fire leyline → +20% burn DPS; Ice leyline → +15% slow potency; Mana leyline → +1 mana/kill. Only 1 leyline per runestone can be active. **Risk:** Mana spent is permanent (no refund). Activating a leyline *awakens* the connected camp/structure early (adds 1 attack to its schedule, or reveals a hidden structure). **Reward:** Permanent, road-specific power that shapes front defense. **Connects to:** camps (early awakening), wave director (schedule perturbation), towers (element-specific buffs), road topology (leyline follows road cells). |

---

## 2. Five New Structure Types

| # | Name | Placement Rule | Interaction Model (Risk / Decision / Unique Reward / System Connections) |
|---|------|----------------|--------------------------------------------------------------------------|
| **1** | **Ruined Observatory** | `roadside` (on principal road, ≥ 8 tiles from castle, clear line of sight to ≥ 1 camp) | **Stargazing** — Pay mana to *observe* the next 3 waves' front schedule for *one* principal road (reveals which camps attack, their archetypes, and threat budget shares). **Risk:** Observation takes 1 prep phase (you skip one build phase). **Decision:** Which road to observe? Peaceful road wastes the observation. **Reward:** Perfect information for 3 waves on that road — enables precise tower placement. **Connects to:** wave director (schedule access), fog (observing reveals cells along road), camps (archetype intel). |
| **2** | **Echoing Monolith** | `junction` (where side road meets principal road) | **Resonance Tuning** — Monolith shows 3 dormant resonance frequencies (Fire/Ice/Electric/Poison/Water/Stone/Light/Blood/Mana). Spend stones to *tune* one frequency. Tuned frequency emits a pulse every wave: all enemies on connected roads take 1 instance of that element's status (burn/chill/charge/poison/wet/shred/blind/bleed/mana_mark). **Risk:** Tuned pulse *also* applies to your towers on those roads (friendly fire). Cannot retune until monolith is "cleansed" (altar cleanse cost ×2). **Decision:** Pick element matching your build; accept self-harm for front-wide pressure. **Reward:** Free, automatic status application on *every* enemy on 2+ roads. **Connects to:** rune mechanics (status application), camps (status vulnerability per profile), towers (friendly fire forces placement care), wave director (pulse timing). |
| **3** | **Fungal Bloom** | `dead_end` (end of side road, no camp beyond) | **Spore Cultivation** — Bloom has 3 growth stages. Each wave, choose: (a) *Harvest* → gain spores = current stage × 10 (currency), reset to stage 1. (b) *Feed* → pay mana/stones → advance 1 stage (max 3). (c) *Inoculate* → spend a rune → bloom gains that rune's element; future harvests grant **Elemental Spores** (graftable nodes of that element). **Risk:** At stage 3, 20% chance per wave to *burst* → bloom dies, spawns a **Fungal Camp** (new camp archetype: swarm + poison aura) on that road. **Decision:** Push for high-yield Elemental Spores vs. safe steady harvest. **Reward:** Elemental Spores = graftable mechanic nodes (bypasses rune grade/graft cost). **Connects to:** rune economy (Essence/Spore grafts), camps (spawns new camp type), graft system (spores are pre-grafted nodes), artifacts (spore-grafting artifacts). |
| **4** | **Mercenary Bastion** | `branch_end` (end of side road that has a camp on the principal road it branches from) | **Contract Army** — Bastion offers 3 mercenary contracts per wave. Contract = {cost (stones), duration (waves), unit type}. Units: **Vanguard** (melee, high HP, taunt), **Arbalest** (ranged, pierce, slow), **Sapper** (fast, disables enemy shields/armor). Hired units spawn at bastion, walk to castle, fight autonomously (cannot be commanded). **Risk:** Mercenaries consume population cap (shared with golems/hive beetles). If population full, contract fails, stones lost. Mercenaries *leak* → castle takes damage. **Reward:** Temporary front-line reinforcement without tower slots. Sappers uniquely strip shred/armor — enables physical damage builds. **Connects to:** summon system (population cap), camps (sappers counter armored/shielded profiles), castle HP (leaks), economy (stones sink). |
| **5** | **Chronos Anchor** | `junction` (where ≥ 3 roads meet, only 1 per map) | **Time Tithe** — Once per map, pay **50% of current mana + 50% of current stones** to *anchor* the current wave. Anchored wave: (a) all camps on *all* roads attack simultaneously (max parallelism), (b) threat budget ×1.5, (c) **all** camps' champions spawn together. Survive → gain **Chronos Shard** (consumable: replay any one wave with full knowledge + keep rewards from both runs). **Risk:** Near-certain castle damage; may lose run. Cost scales with economy (late game = huge). **Decision:** When to anchor? Early = manageable but weak shard. Late = powerful shard but likely death. **Reward:** Chronos Shard = meta-progression item (persists across runs? No — single run only, but enables "perfect wave" for boss practice or artifact farming). **Connects to:** wave director (forced parallelism), camps (all champions), economy (massive sink), meta (shard usage), save/load (shard persists in run). |

---

## 3. Exploration as Artifact Source

**Design Principle:** Artifacts from exploration should feel *earned through discovery*, not grinding. The fog-hint system (D23) means players see tall silhouettes — the *choice* to investigate is the gameplay.

### Artifact Yield Table

| Structure Type | Artifact Offer Chance | Rarity Distribution | Offers per Interaction | Notes |
|----------------|----------------------|---------------------|------------------------|-------|
| **Cave** (depth 1–2) | 10% per depth | Common 70% / Rare 30% | 1 | Low depth = safe, low yield |
| **Cave** (depth 3) | 25% | Rare 60% / Epic 40% | 1 | Cursed Cache possible (artifact + curse) |
| **Cave** (depth 4) | 40% | Epic 70% / Legendary 30% | 1 | High risk, high reward |
| **Cave** (depth 5) | 100% (Deep Cache) | Pick 1 of 3: Epic / Legendary / Rune Essence | 3-choice | Guaranteed, but trap risk max |
| **Caravan** (trade contract fulfilled) | 100% | Rare 50% / Epic 50% | 1 choice of 3 | Contract difficulty scales rarity |
| **Caravan** (escort success) | 100% | Rare 60% / Epic 40% | 1 choice of 3 | |
| **Altar** (blessing) | 0% | — | — | Blessing *is* the reward; curse is the cost |
| **Altar** (cleanse) | 0% | — | — | Curse removal only |
| **Tribe** (scout reaches structure) | 50% | Matches target structure's table | 1 | Intel *includes* artifact preview |
| **Runestone** (leyline activation) | 0% | — | — | Leyline buff is the reward |
| **Ruined Observatory** | 0% | — | — | Information is the reward |
| **Echoing Monolith** | 0% | — | — | Status pulse is the reward |
| **Fungal Bloom** (harvest stage 3) | 30% | Epic 70% / Legendary 30% | 1 | Elemental Spores alternative |
| **Mercenary Bastion** | 0% | — | — | Mercenaries are the reward |
| **Chronos Anchor** (survive) | 100% | **Chronos Shard** (unique, non-rarity) | 1 | One per run max |

### Global Exploration Artifact Rate

- **Per map (3 biomes, ~7–12 camps, ~15–25 structures):**
  - **Caves:** 3–5 per map × 1–2 artifact rolls each = **3–10 artifact chances** (mostly Common/Rare early, Epic/Legendary deep)
  - **Caravans:** 2–3 per map × 1 artifact each (on success) = **2–3 artifact chances** (Rare/Epic)
  - **Tribe scouting:** 1–2 per map × 50% × structure yield = **1–2 artifact chances**
  - **Fungal Bloom:** 0–1 per map × 30% = **0–1 Epic/Legendary chance**
  - **Chronos Anchor:** 0–1 per run = **1 unique item**

**Total expected artifacts from exploration per run: ~7–15** (vs. ~5–6 from boss rewards at 1 per camp × 5 camps × 3 offers × ~30% take rate = ~4.5 taken).

### Rarity Curve by Map

| Map | Cave Depths Available | Caravan Quality | Expected Artifact Haul |
|-----|----------------------|-----------------|------------------------|
| 1 (Biome 1) | 1–2 | Common/Rare | 2–4 Common, 1–2 Rare |
| 2 (Biome 2) | 1–3 | Rare/Epic | 1–2 Common, 3–5 Rare, 1–2 Epic |
| 3 (Biome 3) | 1–5 | Epic/Legendary | 0–1 Common, 2–3 Rare, 3–5 Epic, 1–2 Legendary |

### Implementation Notes

1. **Artifact token** in `structures_v1.json` pools → replace with explicit per-structure tables above.
2. **Cave `pools_by_depth`** → restructure: depth 1–2 use `artifact_token` weight 3 (Common/Rare); depth 3 weight 8 (Rare/Epic); depth 4 weight 15 (Epic/Legendary); depth 5 = Deep Cache (fixed 3-choice).
3. **Caravan** → remove `artifact_token` from pool; add `contract_reward` and `escort_reward` kinds with their own rarity tables.
4. **Tribe** → scout result includes `artifact_preview` (shows exact artifact ID if target structure would yield one).
5. **New structures** → add to `structures_v1.json` kinds with `placement` rules and handler scripts.

---

## 4. Placement Rules Summary (for Generator)

| Structure | Anchor | Dist Min/Max | Per Map | Notes |
|-----------|--------|--------------|---------|-------|
| Altar | `junction` | 4–12 tiles from castle | 1–2 | Near road crossings |
| Cave | `dead_end` / `branch_end` | 6–20 tiles | 3–5 | Deep on side roads |
| Caravan | `roadside` / `junction` | 8–16 tiles | 2–3 | On principal roads |
| Tribe | `branch_end` / `dead_end` | 10–25 tiles | 1–2 | Far ends |
| Runestone | `junction` (≥3 roads) | 12–30 tiles | 1–2 | Major intersections |
| Ruined Observatory | `roadside` (principal) | 8–20 tiles, LOS to camp | 1–2 | Line of sight check |
| Echoing Monolith | `junction` (side↔principal) | 6–18 tiles | 1–2 | Side road connections |
| Fungal Bloom | `dead_end` | 10–30 tiles | 0–1 | Furthest reaches |
| Mercenary Bastion | `branch_end` (near camp) | 4–12 tiles from camp | 0–1 | Guards camp approach |
| Chronos Anchor | `junction` (≥3 roads) | 20–40 tiles | 0–1 | Deep, central-ish |

---

## 5. Integration Checklist

- [ ] Update `data/structures_v1.json` with new kinds, placement rules, reward tables, progression scaling
- [ ] Add handler scripts: `observatory.gd`, `monolith.gd`, `fungal_bloom.gd`, `mercenary_bastion.gd`, `chronos_anchor.gd`
- [ ] Extend `structures.gd` decision_view for new archetypes
- [ ] Add fog-hint models (tall parts) for each new structure in `structure_dressing.gd`
- [ ] Add locale keys for all new interactions
- [ ] Update road generator (`road_net.gd`) to place structures per placement rules
- [ ] Add Chronos Shard to artifact catalog (unique kind, non-rarity)
- [ ] Add Elemental Spore / Rune Essence to graft economy
- [ ] Add Fungal Camp archetype to camp templates
- [ ] Add mercenary population cap logic to summon system
- [ ] Add scout system (movement along road graph, interception risk)
- [ ] Add leyline buff system (persistent road-segment buffs)

---

This design makes every structure a **strategic node** on the road graph with distinct risk/decision/reward loops, connects them to camps/merchants/runes/artifacts, and makes exploration the primary artifact engine — exactly what the brief demands.
