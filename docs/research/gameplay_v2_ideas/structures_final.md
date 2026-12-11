<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
Now I have the complete picture. Let me write the corrected, grounded design.

---

# Structures & Exploration v2 — RuneCraft (Revised, Data-Grounded)

---

## 1. Existing Structures — Redesigned (Compatible with Current Code & Data)

| Structure | Current Identity (1 line) | What's Weak | **Redesigned Interaction Model** |
|-----------|---------------------------|-------------|----------------------------------|
| **Altar** | Bless 1 rune (inventory or tower) → ×1.5 on damage params + **mandatory curse**; cleanse 30 stones | Curse feels like a tax; blessing is pure stat boost; no connection to camps/roads | **Oath of the Ward** — When blessing, *also* pick **one camp archetype** (Outpost/Camp/Town/Fortress) from those currently on the map. The blessed rune gains **Ward Echo**: while at least one camp of that archetype exists, the rune's *main effect params* (slow, freeze, siphon, mark, pull, etc.) also apply as a **castle ward aura** (range 3 tiles from each gate). If all camps of that archetype are destroyed, Ward Echo fades but the ×1.5 blessing stays. **Risk:** Overcommit defense to one archetype; peaceful road archetype gives no ward. **Reward:** Castle defense that scales with your best tower's utility. **Connects to:** camps (archetype tracking exists in `enemy_camps.gd`), castle HP, wave director (which fronts active). **Implementation:** Add `chosen_archetype` to blessing state; `structure_run.altar_blessings[]` already persists; ward aura reuses supporter aura code. |
| **Cave** | Pay mana+stones per depth → roll from `pools_by_depth[depth]`; depth 3+ adds curse (6→14) + cursed_cache (artifact+curse); trap burns bag + seals cave | Bag mechanic good but opaque; "descend or leave" is binary with no strategic branching; artifact_token only 3 weight vs ~100 total | **Delving Contracts** — Each depth shows its **contract** *before* paying: {depth, mana_cost, stones_cost, **guaranteed_min_reward**, risk_clause}. Contracts are deterministic per depth (seeded):<br>• **Depth 1–2:** Guaranteed Common artifact token (weight 3 → promoted to 100% if rolled empty/mana/stones/rune).<br>• **Depth 3:** Guaranteed Rare artifact token **or** G3 rune; **curse risk** (weight 6, replaces empty).<br>• **Depth 4:** Guaranteed Epic artifact token **or** G4 rune; **cursed_cache** (artifact + curse) weight 3.<br>• **Depth 5:** **Deep Cache** — pick 1 of 3: (a) G5 rune, (b) Legendary artifact, (c) **Rune Shard** (new: 1 shard = extract *one mechanic* from any owned rune as a graftable node; costs 5 shards to craft a graft).<br>**Decision:** See next contract before paying. Can abort and keep accumulated bag.<br>**Risk:** Trap weight grows (seals cave, loses bag). Curse/cursed_cache are explicit in contract.<br>**Connects to:** artifacts (primary source per `artifacts_v1.json`), curses (CURSES_V1.md §3), rune economy (Shards → grafts), camp threat (deeper caves on roads with more camps via `progression`). **Implementation:** `pools_by_depth` already has 10 entries; promote `artifact_token` weight at low depths; add `rune_shard` kind; graft extractor in `rules/python/`. |
| **Caravan** | Single roll from pool (mana 22, stones 22, rune 20, stones_quote 15, body 15, trap 6); used once | Single roll, no agency; "Search" button meaningless; no connection to roads/merchants | **Trade Route** — Caravan sits at **junction** or **roadside**. Interaction reveals **3 trade offers** (refreshable once per wave for 10 stones). Each offer is a **binding delivery contract**:<br>• **Supply Run:** "Deliver X mana to Camp [ID] before wave W → Rare artifact token."<br>• **Escort:** "Escort caravan to next junction (survive 2 waves on this road) → choose 1: G3 rune / Rare artifact / 40 stones."<br>• **Scout Report:** "Pay 50 stones → reveal composition + next attack wave of target camp" (respects D16: reveals *only* that camp's next attack, not full schedule).<br>**Risk:** Accepting reserves an artifact slot; **failure** loses slot + spawns **Bandit Ambush** (extra light front next wave on that road, threat ×0.5).<br>**Reward:** Artifacts (uses `caravan` source: Common 70%/Rare 30%), runes, stones, or **Merchant Favor** (permanent +1 offer from traveling merchants, max +3).<br>**Connects to:** camps (delivery targets use existing `camp.id`), wave director (timed contracts), merchants (Favor), road topology (escort path = road graph edges). **Implementation:** New `caravan_contracts` array in `structure_run`; bandit ambush = temporary camp with `archetype: outpost`, `threat_class: light`, `attacks_total: 1`. |
| **Tribe** | Pay stones → reveal 1 hidden POI (structure or camp) from list; cost scales per map/camp; 1 right recharges/wave | Pure revelation; no interaction with revealed thing; cost scales but value doesn't | **Scout Network** — Tribe sits at **branch_end** or **dead_end**. Pay stones to **hire a scout** (consumes 1 "scout right", recharges 1/wave). A hired scout **travels along the road graph**: each wave, moves 1 junction toward a target you designate (camp or structure). When it arrives, you get **intel**:<br>• **Camp:** archetype, threat_class, **next attack wave number + front** (D16-compliant: only the *next* attack, not full schedule), champion type.<br>• **Structure:** full reward table + curse risks (from `pools_by_depth` or `caravan` pool).<br>Scout can be **recalled early** for partial intel (reveals fog cells along path).<br>**Risk:** 10% per camp on path → intercepted (lost stones, no intel).<br>**Reward:** Turns hidden schedule (D16) into plannable defense for *one* front.<br>**Connects to:** camps (intel on composition/schedule), wave director (knowing which fronts attack), structures (previewing risks), fog system (scout reveals cells along path per D23). **Implementation:** Scout = lightweight entity on road graph (`road_net.gd`); intel = existing `camp.composition` + `camp.attacks_left` + director's next-wave computation for that camp. |
| **Runestone** | Pick 1 of 3: mana / stones / rune (grade = depth+1); single use | Trivial choice; no risk, no depth, no connection to anything | **Leyline Focus** — Runestone sits at **junction** (3+ roads meet). Interaction opens **Leyline Map**: 3 dormant leylines radiate to nearest camps/structures along roads (distance = road cells). Spend mana to **activate one leyline** (cost = 20 × distance). Active leyline grants a **persistent buff** to *all towers on that road segment* (from runestone to target):<br>• **Elemental:** Fire/Ice/Electric/Poison/Water/Stone/Light/Blood — +20% status potency (burn DPS, slow %, charge max, poison stacks, wet dur, shred %, blind %, lit %).<br>• **Mana:** +1 mana/kill on that segment.<br>Only 1 leyline per runestone active. **Deactivating** refunds 50% mana.<br>**Risk:** Mana spent is permanent sink. Activating a leyline **awakens the connected camp early** (adds 1 attack to its schedule *if feasible per D15*; otherwise queued).<br>**Reward:** Road-specific, element-specific power that shapes front defense.<br>**Connects to:** camps (early awakening respects D15 feasibility), towers (status potency buffs), road topology (leyline follows road cells), wave director (schedule perturbation). **Implementation:** Road segment = `road_net.get_cells_between(runestone_node, target_node)`; buff = global modifier keyed by `(segment_id, element)`; tower queries modifier on attack. |

---

## 2. Five New Structure Types (Data-Driven, No New Core Systems)

Each uses existing placement rules (`data/structures_v1.json` → `placement: {anchor, dist_min, dist_max, per_map}`), existing reward kinds, and existing camp/road/director hooks.

| # | Name | Placement | Interaction Model (Risk / Decision / Unique Reward / System Connections) |
|---|------|-----------|--------------------------------------------------------------------------|
| **1** | **Ruined Observatory** | `roadside` (on principal road, ≥ 8 tiles from castle, clear LOS to ≥ 1 camp) | **Stargazing** — Pay 60 mana to *observe* **the next wave's fronts for one principal road** (reveals which gates, threat budget share, and *which camps* on that road attack). **Risk:** Observation consumes the **entire prep phase** (you skip one build phase — D3 gate). **Decision:** Which road? Peaceful road wastes observation. **Reward:** Perfect information for *one wave* on *one road* — enables precise tower placement. **Connects to:** wave director (reads next-wave fronts for one road), fog (observing reveals cells along that road per D23), camps (archetype intel). **No schedule revelation beyond next wave (D16 respected).** |
| **2** | **Echoing Monolith** | `junction` (where side road meets principal road) | **Resonance Tuning** — Shows 3 dormant frequencies (Fire/Ice/Electric/Poison/Water/Stone/Light/Blood/Mana). Spend 40 stones to **tune one**. Tuned frequency emits a pulse **every wave**: all enemies on connected roads (both the principal and the side road) take 1 instance of that element's status (burn/chill/charge/poison/wet/shred/blind/bleed/mana_mark). **Risk:** Pulse **also applies to your towers** on those roads (friendly status — e.g., chill slows your projectiles, wet conducts your lightning). Cannot retune until **cleansed at Altar** (cost = `altar.cleanse_stones` × 2 = 60 stones scaled). **Decision:** Pick element matching your build; accept self-harm for front-wide pressure. **Reward:** Free, automatic status application on *every* enemy on 2+ roads. **Connects to:** rune mechanics (status application), camps (status vulnerability per profile), towers (friendly fire forces placement care), wave director (pulse timing). **Implementation:** `monolith_tuned_element` in `structure_run`; pulse in `wave_director.on_wave_start`; status application reuses `apply_status` with `source: monolith`. |
| **3** | **Fungal Bloom** | `dead_end` (end of side road, no camp beyond) | **Spore Cultivation** — Bloom has 3 growth stages. Each wave, choose:<br>• **Harvest** → gain Spores = stage × 15 (new currency), reset to stage 1.<br>• **Feed** → pay 30 mana + 5 stones → advance 1 stage (max 3).<br>• **Inoculate** → spend a rune (consumed) → bloom gains that rune's element; future harvests grant **Elemental Spores (element)** (graftable nodes of that element's *selected mechanic*).<br>**Risk:** At stage 3, 15% chance/wave to **burst** → bloom dies, spawns a **Fungal Outpost** (new camp: archetype `outpost`, profile `swarm`, threat ×0.75, champion = Spore Lord) on that road's end. **Decision:** Push for high-yield Elemental Spores vs. safe steady harvest. **Reward:** Elemental Spores = pre-selected mechanic grafts (bypasses graft fee + donor rune cost). **Connects to:** rune economy (Spore = graft node), camps (spawns new camp mid-run — director feasibility check D15 handles it), graft system (spores are `graft_node{mechanic_id, element}`), artifacts (spore-efficiency artifacts). **Implementation:** `bloom_stage`, `bloom_element`, `bloom_spore_type` in `structure_run`; burst spawns camp via `enemy_camps.spawn_midrun()` (new but minimal). |
| **4** | **Mercenary Bastion** | `branch_end` (end of side road that branches from a principal road with a camp) | **Contract Army** — Offers 3 mercenary contracts per wave. Contract = {cost (stones), duration (waves), unit type}. Units:<br>• **Vanguard** (melee, high HP, taunt) — 80 stones / 3 waves.<br>• **Arbalest** (ranged, pierce, applies slow) — 100 stones / 3 waves.<br>• **Sapper** (fast, applies shred on hit) — 120 stones / 2 waves.<br>Hired units spawn at bastion, walk to castle, fight autonomously (AI: attack nearest). **Risk:** Mercenaries **leak damage to castle** (1 HP per mercenary that reaches castle). No population cap (summon limits are per-tower via artifacts). If stones insufficient, contract fails. **Reward:** Temporary front-line reinforcement without tower slots. Sappers uniquely apply shred — enables physical damage builds. **Connects to:** camps (sappers counter armored/shielded profiles), castle HP (leaks), economy (stones sink), summon system (mercenaries are `summon_unit` with `ai: mercenary`). **Implementation:** `mercenary_contracts[]` in `structure_run`; units use existing summon framework with `owner: mercenary`, `target: nearest_enemy`, `on_reach_castle: castle.take_damage(1)`. |
| **5** | **Chronos Anchor** | `junction` (≥ 3 roads meet, **only 1 per map**) | **Time Tithe** — Once per map, pay **30% of current mana + 30% of current stones** to *anchor* the **next wave**. Anchored wave: (a) all camps on *all* roads attack simultaneously (director computes max feasible parallelism per D15), (b) threat budget ×1.25, (c) all camps' **next attacks** launch together (champions only if it's their final attack). **Survive** → gain **Chronos Shard** (consumable: **replay the just-finished wave** with full knowledge + keep rewards from both runs; shard consumed). **Risk:** Near-certain castle damage; may lose run. Cost scales with economy (late game = huge). **Decision:** When to anchor? Early = manageable but weak shard (low-tier rewards). Late = powerful shard (boss/epic rewards) but likely death. **Reward:** Chronos Shard = single-run meta item for "perfect wave" practice or artifact farming. **Connects to:** wave director (forced parallelism via `director.anchor_next_wave()`), camps (all next attacks), economy (massive sink), save/load (shard persists in run). **Implementation:** `anchor_used` bool + `chronos_shard` count in `structure_run`; `director.anchor_next_wave()` sets `forced_parallelism = true`, `threat_mult = 1.25` for one wave; shard triggers `wave_director.replay_last_wave()`. |

---

## 3. Exploration as Artifact Source — Grounded in `artifacts_v1.json`

**Design Principle:** Artifacts from exploration feel *earned through discovery*, not grinding. Fog hints (D23) show tall silhouettes — the *choice to investigate* is the gameplay.

### Actual Artifact Source Tables (from `artifacts_v1.json → sources`)

| Source | Offers | Rarity Distribution | Trigger |
|--------|--------|---------------------|---------|
| **boss** (camp final attack) | 3 | Camp 1: C75/R22/E3 • Camp 2: C65/R30/E5 • Camp 3: C55/R35/E10 • Camp 4: C40/R44/E16 • Camp 5: C25/R48/E27 | Camp destruction (D14) |
| **boss_final** (map boss, camp 6) | 3 | R40 / E45 / L15 | Final camp destruction |
| **caravan** | 1 | C70 / R30 | Caravan interaction (single roll) |
| **cave** | 1 | Depth 1–2: C70/R30 • Depth 3–4: R60/E40 • Depth 5: E70/L30 | Cave depth completion |
| **altar** | 3 | R50 / E50 | Altar blessing (CURSES_V1: blessing + curse only) |
| **keeper** (artifact merchant) | 3 | E60 / L40 | Merchant purchase (150/300 stones) |
| **E04** (artifact artifact) | 3 | C60 / R30 / E10 | Artifact E04 effect (every 2 bosses) |

### Exploration Artifact Yield — Per Structure (Revised)

| Structure | Artifact Offer Chance | Rarity Distribution | Offers | Notes |
|-----------|----------------------|---------------------|--------|-------|
| **Cave** (depth 1–2) | **100% per depth** (guaranteed token) | Common 70% / Rare 30% | 1 | Low depth = safe, low yield. `artifact_token` weight promoted from 3→100% if rolled. |
| **Cave** (depth 3) | 100% | Rare 60% / Epic 40% | 1 | Cursed Cache possible (artifact + curse, weight 3). |
| **Cave** (depth 4) | 100% | Rare 60% / Epic 40% | 1 | Cursed Cache possible. |
| **Cave** (depth 5) | 100% (Deep Cache) | **Pick 1 of 3:** Epic / Legendary / Rune Shard | 3-choice | Guaranteed, but trap risk max (weight 18 empty + 14 curse + 3 cursed_cache). |
| **Caravan** (trade contract fulfilled) | 100% | Common 70% / Rare 30% | 1 choice of 3 | Uses `caravan` source. Contract difficulty scales reward tier (supply run → Rare; escort → Rare+choice). |
| **Caravan** (escort success) | 100% | Common 70% / Rare 30% | 1 choice of 3 | |
| **Altar** (blessing) | 100% | Rare 50% / Epic 50% | 3 | **CURSES_V1.md §3:** Blessing gives curse + artifact choice (3 offers). Curse is the price. |
| **Altar** (cleanse) | 0% | — | — | Curse removal only. |
| **Tribe** (scout reaches structure) | 50% | Matches target structure's table | 1 | Intel *includes* artifact preview; no extra roll. |
| **Runestone** (leyline activation) | 0% | — | — | Leyline buff is the reward. |
| **Ruined Observatory** | 0% | — | — | Information is the reward. |
| **Echoing Monolith** | 0% | — | — | Status pulse is the reward. |
| **Fungal Bloom** (harvest stage 3) | 30% | Epic 70% / Legendary 30% | 1 | Alternative to Elemental Spores. |
| **Mercenary Bastion** | 0% | — | — | Mercenaries are the reward. |
| **Chronos Anchor** (survive) | 100% | **Chronos Shard** (unique) | 1 | One per map max. |

### Global Exploration Artifact Rate — Per Map (3 Biomes)

- **Caves:** 3–5 per map × 1–2 artifact rolls each = **3–10 artifact chances** (mostly Common/Rare early, Epic/Legendary deep).
- **Caravans:** 2–3 per map × 1 roll each = **2–3 artifact chances** (Common/Rare).
- **Altars:** 1–2 per map × 3 offers each = **3–6 artifact choices** (Rare/Epic).
- **Fungal Blooms:** 0–2 per map × 30% at stage 3 = **0–1 Epic/Legendary**.
- **Bosses (camps):** 7–12 camps × 3 offers = **21–36 artifact choices** (scaling by camp depth).
- **Keeper (merchant):** 0–1 per map (6% spawn) × 3 offers = **0–3 Epic/Legendary**.

**Total expected artifact *choices* per run (3 maps): ~40–70** (vs. current ~30–50). **Artifact *slots* = 8** → heavy curation pressure. Exploration contributes **~30–40%** of total choices (caves + caravans + altars + blooms), bosses **~50–60%**, keeper **~5%**.

### Rarity Luck (from `artifacts_v1.json → rarity_luck`)

- Each positive luck tier transfers `min(luck × 0.1, 0.9)` of its **original weight** to the next originally positive tier.
- Zero tiers stay locked (no legendary from common without epic tier existing).
- Exploration sources respect this; luck gained from artifacts (e.g., `R08 extra_options`) applies globally.

---

## 4. Placement Rules Summary (for `data/structures_v1.json`)

| Structure | Anchor | Dist Min | Dist Max | Per Map |
|-----------|--------|----------|----------|---------|
| Altar | `junction` | 6 | 20 | 1–2 |
| Cave | `dead_end` | 8 | — | 3–5 |
| Caravan | `junction` \| `roadside` | 10 | 30 | 2–3 |
| Tribe | `branch_end` \| `dead_end` | 12 | — | 1–2 |
| Runestone | `junction` (3+ roads) | 15 | — | 1–2 |
| Ruined Observatory | `roadside` (principal) | 8 | — | 1–2 |
| Echoing Monolith | `junction` (side↔principal) | 10 | — | 1–2 |
| Fungal Bloom | `dead_end` (no camp beyond) | 10 | — | 0–2 |
| Mercenary Bastion | `branch_end` (has camp on principal) | 10 | — | 1–2 |
| Chronos Anchor | `junction` (≥3 roads) | 20 | — | **1** (global) |

---

## 5. Implementation Checklist (No New Core Systems)

| Feature | Reuses Existing | New Data | New Code (Minimal) |
|---------|-----------------|----------|-------------------|
| Altar Ward Echo | Supporter aura, camp archetype | `chosen_archetype` in blessing | `castle_ward.gd` (30 lines) |
| Cave Contracts | `pools_by_depth`, progression | `rune_shard` kind, contract UI | `cave_contract.gd` (50 lines) |
| Caravan Contracts | Road graph, camp IDs, bandit camp | Contract types, Merchant Favor | `caravan_contract.gd` (80 lines) |
| Tribe Scouts | Road graph, fog reveal, camp data | Scout entity, intel packet | `scout.gd` (60 lines) |
| Runestone Leylines | Road segments, tower modifiers | Leyline state, awakening hook | `leyline.gd` (70 lines) |
| Observatory | Wave director next-wave query | — | `observatory.gd` (20 lines) |
| Monolith | Status application, wave start | Tuned element, friendly fire | `monolith.gd` (40 lines) |
| Fungal Bloom | Summon camp, graft nodes | Spore currency, burst logic | `bloom.gd` (50 lines) |
| Mercenary Bastion | Summon framework, castle damage | Mercenary AI, leak mechanic | `mercenary.gd` (40 lines) |
| Chronos Anchor | Director feasibility, replay | Anchor flag, shard item | `chronos.gd` (30 lines) |

**Total new GDScript: ~470 lines** — all data-driven, no engine changes.

---

## 6. Open Decisions (For `OPEN_DECISIONS.md`)

1. **Rune Shard cost:** 5 shards per graft? 3? Scales with mechanic grade?
2. **Merchant Favor cap:** +3 offers max? Diminishing returns?
3. **Monolith friendly fire:** Full status potency or 50% on towers?
4. **Fungal Bloom burst camp:** Fixed `outpost` or scales with map/biome?
5. **Chronos Shard:** Persist across runs (meta) or single-run only? (Current: single-run.)

---

**Next step:** Update `data/structures_v1.json` with new kinds + placement rules; add locale keys for new structures; implement handlers in `scripts/structures/`.
