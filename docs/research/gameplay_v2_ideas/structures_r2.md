<!-- openrouter/openrouter/free -->
I'll read the actual files before critiquing, so I can check their numbers and claims against ground truth.
Let me locate the actual files.
Now I have a thorough understanding of the current system. Let me provide the critique.

---

# Critique: Structures & Exploration v2

## Summary

The proposed answer has **strong ideas** but **serious implementation gaps** and **several direct conflicts** with existing mechanics in `data/structures_v1.json`, `data/artifacts_v1.json`, `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md`, and `docs/design/CURSES_V1.md`.

---

## Part 1 — Existing Structures: Fact-Check vs. Proposed Redesigns

| Structure | Current Reality (from code + data) | Proposed Weakness | Proposed Redesign | **Verdict** |
|-----------|-----------------------------------|-------------------|-------------------|-------------|
| **Altar** | Bless 1 rune (inventory or tower) → ×1.5 on damage params + **mandatory curse**; cleanse costs 30 stones (scaled) | "Pure stat boost; curse feels like a tax" | **Sacrifice & Oath** — pick camp archetype, blessed rune also applies to castle ward while that archetype exists | ⚠️ **Conflict**: Current altar already *requires* a curse per blessing (`_roll_curse` always runs, line 684). Adding "Oath" requires **new camp archetype tracking per rune** — no generic system exists. Castle ward system doesn't exist. "Oath breaks when camp destroyed" — camps already have final champion wave; what does "destroyed" mean mid-run? |
| **Cave** | Bag mechanic: pay per depth, roll pool. Depth 1–2: no curses. Depth 3+: `curse` weight 6→14, `cursed_cache` (artifact+curse) weight 3. Trap burns bag + seals cave. 10 depths in `depth_costs` | "Opaque; binary push-your-luck" | **Delving Contract** — guaranteed rewards per depth, see next contract before paying, Rune Essence at depth 5 | ✅ **Mostly compatible**: Contract model maps to existing `pools_by_depth` + `depth_costs`. **Conflict**: "Rune Essence (extract mechanic as graftable node)" — graft system has **no mechanism to extract mechanics from runes**. `rules/python/` graft simulator doesn't support this. Would need entirely new graft node type. |
| **Caravan** | Single roll from pool (mana/stones/rune/body/trap). Artifact token added via `reward_pool` if artifacts unlocked. Cost: mana only. Used once → `s.used = true` | "Single roll, no agency. Search button meaningless" | **Trade Route** — 3 binding contracts (refreshable per wave), e.g., "Deliver mana to Camp 3" or "Escort caravan" | ⚠️ **Major new system**: Contracts, delivery targets, timed objectives, bandit ambush spawns — **none of this exists**. `enemy_camps.gd` has no delivery mechanic. Wave director has no contract hooks. "Merchant Favor" = new persistent state. |
| **Tribe** | Pay stones → reveal 1 hidden POI (structure or camp). Cost scales by map/camp. 1 right recharges per wave. `hidden_candidates()` filters undiscovered | "Pure revelation; no interaction with revealed thing" | **Scout Network** — hire scout, moves 1 junction/wave, gives intel on camp composition/next attack/champion OR structure rewards/curse risks. Interceptable | ⚠️ **Partial conflict**: "Scout travels along road graph" — road graph exists (`road_net.gd`), but **scout entity doesn't**. "Intel = camp composition + next attack wave + champion type" — D16 explicitly says **no compositions/counts revealed in prep**. This directly violates the information design. |
| **Runestone** | Pick 1 of 3: mana / stones / rune (grade = depth+1). Single use. | "Trivial choice; no risk, no depth" | **Leyline Anchor** — 3-5 dormant leylines to nearby camps/structures, spend mana to activate persistent road-segment buff. Awakens connected camp early | ⚠️ **New system**: Leyline graph, persistent road-segment buffs, early camp awakening. Road graph supports distance queries but **no "road segment" concept in tower buffs**. Tower buffs are per-tower, not per-road-cell. "Awakens camp early" — schedule is precomputed (D15); perturbing it requires recomputing from seed + state. |

---

## Part 2 — Five New Structure Types

| # | Name | **Critical Issues** |
|---|------|---------------------|
| **1. Ruined Observatory** | "Pay mana to observe next 3 waves' front schedule for one principal road" — **Directly violates D16**: "In prep the player sees the **fronts** of the next wave only — gate banners and the road glowing up to the discovered edge. No compositions, no counts, no later schedule." Giving 3-wave perfect information breaks the hidden-schedule design entirely. |
| **2. Echoing Monolith** | "Tuned pulse applies to enemies AND your towers (friendly fire)" — **No friendly fire system exists**. All status application is enemy-only. Would need new damage pipeline. "Cannot retune until cleansed (altar cleanse cost ×2)" — altar cleanse only removes curses, not structure states. |
| **3. Fungal Bloom** | "Elemental Spores = graftable mechanic nodes (bypasses rune grade/graft cost)" — **Graft system doesn't support "pre-grafted nodes"**. Every graft carries a selected mechanic from a donor rune. "Spore-grafting artifacts" don't exist. "20% chance to burst → spawns Fungal Camp (new camp archetype)" — camp archetypes are fixed at map generation (D13); spawning new camps mid-run breaks the director's precomputed schedule (D15). |
| **4. Mercenary Bastion** | "Mercenaries consume population cap (shared with golems/hive beetles)" — **No shared population cap exists**. Summon limits are per-tower (`active_units_per_tower` in artifacts, tower body limits). "Mercenaries leak → castle takes damage" — leak system only exists for camp champions (D14). "Sappers uniquely strip shred/armor" — shred is a status; no unit type applies status on hit without a rune. |
| **5. Chronos Anchor** | "Pay 50% mana + 50% stones to anchor current wave → all camps attack simultaneously (max parallelism), threat ×1.5, all champions spawn" — **Violates D15 director constraints**: "a camp never attacks two waves in a row", "rear camp down-weighted until front camp attacked", "feasibility check guarantees all remaining attacks fit". Forcing max parallelism breaks the schedule's mathematical guarantees. "Chronos Shard = replay any wave with full knowledge + keep rewards from both runs" — save/load already permits this via save-scumming; a formal item doesn't add gameplay, just legitimizes it. |

---

## Part 3 — Exploration as Artifact Source: Numbers vs. Reality

### Artifact Source Table from `data/artifacts_v1.json` (actual sources)

```json
"sources": {
  "boss": { "offers": 3, "by_depth": [ {common:75,rare:22,epic:3} ... ] },
  "boss_final": { "offers": 3, "weights": {rare:40,epic:45,legendary:15} },
  "caravan": { "offers": 1, "weights": {common:70,rare:30} },
  "cave": { "offers": 1, "by_depth": [ {common:70,rare:30}, {common:70,rare:30}, {rare:60,epic:40}, {rare:60,epic:40}, {epic:70,legendary:30} ] },
  "altar": { "offers": 3, "weights": {rare:50,epic:50} },
  "keeper": { "offers": 3, "weights": {epic:60,legendary:40} }
}
```

### Proposed Table vs. Actual

| Proposed Claim | Reality Check |
|----------------|---------------|
| "Cave depth 1–2: 10% per depth, Common 70%/Rare 30%" | **False**: `artifacts_v1.json` cave source has **no % chance** — it's `offers: 1` per interaction, always gives an artifact. Rarity is determined by depth table. Current pool in `structures_v1.json` has `artifact_token` weight 3 vs total ~100 → **~3% chance per depth roll**, not 10%. |
| "Caravan: 100% on contract/escort success, Rare 50%/Epic 50%" | **False**: Caravan source is Common 70% / Rare 30%. No Epic. Contract/escort system doesn't exist. |
| "Altar blessing: 0% artifact" | **False**: Altar source gives 3 offers at Rare 50% / Epic 50%. The proposed redesign *removes* this, but CURSES_V1.md §3 explicitly says Altar blessing gives **curse only, no artifact token** — artifact reward from altar is **separate** (altar source in artifacts_v1.json). |
| "Total expected artifacts from exploration per run: ~7–15" | **Inflated**. Actual: Cave ~3–5 × 1 offer = 3–5; Caravan 2–3 × 1 = 2–3; Tribe 0 (no artifact source); Runestone 0; Altar 1–2 × 3 offers = 3–6 but only if player *takes* them. **Real total: ~5–10 artifact offers, not 7–15 acquired.** |
| "vs ~5–6 from boss rewards at 1 per camp × 5 camps × 3 offers × ~30% take rate" | **Wrong**: 7 camps minimum (D9), 5 waves = boss_final at wave 6. `boss` source by_depth has 5 entries (camps 1–5), `boss_final` at camp 6. That's **6 boss encounters × 3 offers = 18 offers**. At ~30% take rate = ~5–6 **taken**, but **18 offered**. Exploration artifacts are additive, not competitive. |

---

## Part 4 — Duplicates of Existing Mechanics

| Proposed Idea | Already Exists As |
|---------------|-------------------|
| "Scout reveals camp composition/next attack" | **Tribe** already reveals hidden POIs. `hidden_candidates()` + `reveal_disk()` = fog reveal. |
| "Caravan contracts = timed delivery" | **Merchants** already have `restock.waves`, `recruitment.stones`, traveling stock. No delivery mechanic. |
| "Leyline buffs on road segments" | **Runestone** already gives elemental choice (mana/stones/rune). No road-segment buff system. |
| "Rune Essence = extract mechanic as graftable node" | **Graft system** already lets you pick any mechanic from donor rune. No extraction currency. |
| "Fungal Camp = new camp archetype mid-run" | **Camp archetypes** fixed at generation (D13). Director schedule precomputed (D15). |
| "Chronos Shard = replay wave" | **Save/load** between waves already does this. |
| "Mercenary population cap shared with summons" | **No shared cap** — each tower has `active_units_per_tower` (artifact L03) or body limit. |

---

## Part 5 — The 5 Best Ideas (Salvageable with Work)

1. **Cave → Delving Contract** (core concept): The "see next contract before paying" is a clean UI improvement on the existing bag mechanic. Guaranteed reward tiers per depth replace RNG frustration. *Implementation*: Restructure `pools_by_depth` to have guaranteed `artifact_token` at depths 3–5, keep trap risk.

2. **Altar → Oath/Blessing duality**: Tying a blessed rune to a **camp archetype** (outpost/camp/town/fortress) is a strong strategic hook. *But* implement as: while *any camp of that archetype exists on the map*, the blessed rune grants a minor global aura (e.g., +5% damage vs that archetype). No castle ward. No schedule perturbation.

3. **Tribe → Scout Network (lite)**: Hire a scout (cost stones) → **reveals fog along one road segment** (uses existing `reveal_disk` + road graph). Intel = "this road has a Town at distance X" (structure kind only, not composition). Fits D16 (no composition reveal).

4. **Runestone → Leyline (lite)**: Activate one leyline per runestone → **permanent buff to all towers on that principal road** (Fire: +burn DPS, Ice: +slow, etc.). Uses existing road graph (`roads[0..3]`). Cost = mana. No early awakening.

5. **New: Ruined Observatory (fixed)**: Pay mana → **reveals the *next wave's fronts* for ALL 4 roads** (not just the one you're on). Currently D16 shows only the active fronts. This gives global info without breaking hidden schedule. One-time use.

---

## Part 6 — The 5 Worst Ideas (Cut or Completely Redesign)

1. **Chronos Anchor** — Breaks director math (D15), legitimizes save-scumming, massive economy sink with no strategic depth. **Cut.**

2. **Fungal Bloom → Fungal Camp spawn** — Spawning new camp archetypes mid-run violates precomputed schedule (D15) and camp distribution (D9). "Elemental Spores" duplicate graft system. **Cut.**

3. **Echoing Monolith friendly fire** — No friendly fire system, no structure state persistence beyond `used/vanished`, altar cleanse doesn't work on structures. **Redesign as: pulse applies random status to enemies only, element chosen from 3, cost stones, one-time.**

4. **Mercenary Bastion** — Population cap doesn't exist, leak system only for champions, sappers need new unit type with status application. **Redesign as: hire 1 temporary tower body (Vanguard/Arbalest/Sapper) for N waves, costs stones, occupies a build cell, dies when waves done.**

5. **Ruined Observatory (3-wave perfect info)** — Directly violates D16 hidden-schedule design. **Redesign as above (global next-wave fronts).**

---

## Concrete Fixes for the Designer's Tables

### Artifact Yield — Use Actual Data
```json
// From artifacts_v1.json → sources
"cave":      { "offers": 1, "by_depth": [C/R, C/R, R/E, R/E, E/L] }  // 5 depths
"caravan":   { "offers": 1, "weights": {C:70, R:30} }
"altar":     { "offers": 3, "weights": {R:50, E:50} }
"boss":      { "offers": 3, "by_depth": 5 entries (camps 1–5) }
"boss_final":{ "offers": 3, "weights": {R:40, E:45, L:15} }
"keeper":    { "offers": 3, "weights": {E:60, L:40} }
```
No "% chance" — every interaction gives `offers` choices. Rarity = weights.

### Cave Depth → Artifact Rarity (Actual)
| Depth | Pool (structures_v1.json) | Artifact Source (artifacts_v1.json) |
|-------|---------------------------|-------------------------------------|
| 0–1   | artifact_token weight 3 / ~100 | Common 70% / Rare 30% |
| 2     | artifact_token weight 3 / ~100 | Common 70% / Rare 30% |
| 3     | curse weight 6, cursed_cache 3 | Rare 60% / Epic 40% |
| 4     | curse weight 8, cursed_cache 3 | Rare 60% / Epic 40% |
| 5+    | curse weight 12–14, cursed_cache 3 | Epic 70% / Legendary 30% |

### Placement Rules (D12) — Must Match `structures_v1.json` Schema
```json
"kinds": {
  "altar": { "placement": { "anchor": "junction", "dist_min": 4, "dist_max": 12, "per_map": 2 } },
  "cave":  { "placement": { "anchor": "dead_end", "dist_min": 6, "dist_max": 20, "per_map": 4 } },
  ...
}
```
The proposal's table is fine but must be *data*, not prose.

---

## Final Recommendation

**Accept**: Cave Delving Contract (lite), Altar Oath (archetype aura), Tribe Scout (fog reveal only), Runestone Leyline (road buff), Ruined Observatory (global next-wave fronts).

**Reject**: Chronos Anchor, Fungal Bloom/Camp, Echoing Monolith (friendly fire), Mercenary Bastion (population cap), Ruined Observatory (3-wave schedule).

**Fix Numbers**: Use `artifacts_v1.json` source tables directly; remove "% chance" columns; artifact_token in cave pool is ~3% per roll, not 10%.

**Implementation Path**: Each accepted structure = 1 new handler in `scripts/structures.gd` + data entry in `structures_v1.json` + decision UI in `ui/structure_decision.gd`. No new systems (contracts, scouts, leylines, population caps, friendly fire, mid-run camp spawns, schedule perturbation).
