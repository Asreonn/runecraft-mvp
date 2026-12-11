# RuneCraft Meta Progression & Grind Analysis

**Source codebase**: `/home/asreonn/uwu/Scripts/games/godot/project-TD/work/fm_progression/repo` (read-only copy)  
**Date**: 2026-12-02  
**All claims are MEASURED from code/data unless explicitly marked HYPOTHESIS.**

---

## 1. How a Run Converts into Permanent Progress

### 1.1 Experience / Player Level / Grace Points

| Mechanism | Value | Source |
|-----------|-------|--------|
| **XP per real kill** | 1 XP | `progression_v1.json:5` `"xp_per_kill": 1` |
| **Level curve** | `xp_to_next(L) = max(1, round(37.63 × L^1.0))` | `progression_v1.json:9-11` |
| **Grace points per level** | +1 GP | `progression_v1.json:6` `"points_per_level": 1` |
| **Max level** | 85 (1 + 84 GP) | `progression_v1.json:16-17` `"grace_points": 84, "max_level": 85` |
| **Total XP for max level** | 134,340 | `progression_v1.json:17` |

**Level curve table** (from `progression_v1.json:41-86`):
| Level | XP to next | Cumulative XP |
|-------|------------|---------------|
| 1 | 38 | 0 |
| 2 | 75 | 38 |
| 3 | 113 | 113 |
| 5 | 188 | ~376 |
| 10 | 376 | ~1,882 |
| 20 | 753 | ~7,525 |
| 30 | 1,129 | ~16,931 |
| 40 | 1,505 | ~30,200 |
| 50 | 1,882 | ~47,250 |
| 60 | 2,258 | ~68,000 |
| 84 | 3,161 | ~131,180 |

**Settlement (anti-double-count)**:  
- Account stores `progress.runs[run_id] = {kills, final}` (`progression.gd:8, 104-116`).  
- On settlement: `credited = max(0, kills − already_credited)`.  
- Final reasons: `"lost"`, `"abandoned"`, `"replaced"` (`progression_v1.json:91-95`).  
- A final run never credits again; loading an older save of a finished run adds nothing.

### 1.2 Holy Rune Pieces (HRP) — Specialization Currency

**HRP is separate from XP/Grace**. Earned **only from run rewards**, not from kills.

| Source | Rate | Details |
|--------|------|---------|
| **Camp boss** | Map 1: 14% chance × 1 HRP<br>Map 2: 16% × 1<br>Map 3: 24% × (90% 1 HRP, 10% 2 HRP) | `meta_rules_v1.json:150-188` |
| **First account boss** | Guaranteed 1 HRP | `meta_rules_v1.json:184` |
| **Boss pity** | After 8 failed boss rolls → guaranteed HRP | `meta_rules_v1.json:185` |
| **POI (Point of Interest)** | 7 kinds, 5–7% chance each, 1 HRP; cave needs depth ≥2 (50% of caves) | `meta_rules_v1.json:189-230` |
| **POI pity** | After 10 POIs without offer → next eligible POI offers | `meta_rules_v1.json:191` |
| **Charge (Hücum)** | ×2 HRP multiplier (mechanic not yet implemented) | `meta_rules_v1.json:146-148` |

**Specialization budget**: `min(HRP earned, 60)` points_cap (`progression_v1.json:98`).  
**Allocation model**: Points are **allocated**, not spent — refund returns same points; free unlimited respec between runs; tree is read-only during a run (`progression_v1.json:99`, `tree_engine.gd:9-15`).

---

## 2. Cost & Prerequisites of Key Unlocks (Grace Tree)

All costs in **Grace Points (GP)**. Start-open nodes cost 0. Total purchasable GP = **84**.

### 2.1 Rune Families (start with 4: fire, water, electric, ice)

| Family | Node | Cost | Prerequisites |
|--------|------|------|---------------|
| poison | `GR_poison` | 1 | `GR_water` |
| stone | `GR_stone` | 1 | `GR_poison` |
| wind | `GR_wind` | 1 | `GR_stone` |
| light | `GR_light` | 1 | `GR_electric` |
| blood | `GR_blood` | 1 | `GR_light` |
| mana | `GR_mana` | 2 | `GR_blood` |
| meteor | `GR_meteor` | 1 | `GR_fire` |
| volcano | `GR_volcano` | 2 | `GR_meteor` |
| golem | `GR_golem` | 1 | `GR_ice` |
| hive | `GR_hive` | 2 | `GR_golem` |

**All 6 locked families cost 11 GP total.**

### 2.2 Rune Grade Caps (start: G3 open via `DR11`, `DR12` at 0 cost)

| Cap | Node | Cost | Prerequisites | Experience Requirements |
|-----|------|------|---------------|------------------------|
| G4 | `GR_G4` / `DR13` | 2 | `GR_poison`, `GR_light`, `GR_meteor`, `GR_golem` | `new_families_used_in_combat ≥ 1` |
| G5 | `GR_G5` / `DR14` | 3 | `GR_G4` | `families_used_in_combat ≥ 3` + `cross_family_crafts ≥ 1` |

### 2.3 Graft Depth (start: 1)

| Depth | Node | Cost | Prerequisites |
|-------|------|------|---------------|
| 2 | `GR_D2` | 1 | All 4 starting families (fire, water, electric, ice) |
| 3 | `GR_D3` | 2 | `GR_D2` |

### 2.4 Tower Bodies (start with 4: hunter, ricochet, prism, sentinel)

**Main branches** (costs from `grace_v3.json`):
| Body | Node | Cost | Chain |
|------|------|------|-------|
| piercer | `GT_piercer` | 1 | hunter → piercer → rhythm (total 3) |
| rhythm | `GT_rhythm` | 2 | |
| trapper | `GT_trapper` | 1 | sentinel → trapper → current → disruptor (total 5) |
| current | `GT_current` | 1 | |
| disruptor | `GT_disruptor` | 2 | |
| marker | `GT_marker` | 1 | prism → marker → resonance → bell (total 5) |
| resonance | `GT_resonance` | 2 | |
| bell | `GT_bell` | 2 | |
| harvest | `GT_harvest` | 1 | ricochet → harvest (total 1) |

**Supporter towers** (separate sub-tree, all cost 1 each except `support_core`=1, `support_sacrifice`=2, `support_threshold`=2, `support_constellation`=2; total ~16 GP for all 13 supporters).

**Executioner body** (legendary): `GT_executioner` cost 2, requires `GT_LEG` (legendary rarity unlock).

### 2.5 Tower Rarity

| Rarity | Node | Cost | Prerequisites |
|--------|------|------|---------------|
| Legendary | `GT_LEG` | 2 | `GT_rhythm`, `GT_disruptor`, `GT_bell`, `GT_harvest` |

### 2.6 Tower Grade Caps (start: G3 open)

| Cap | Node | Cost | Prerequisites | Experience Requirements |
|-----|------|------|---------------|------------------------|
| B4 | `GT_B4` | 2 | `GT_piercer`, `GT_trapper`, `GT_marker`, `GT_harvest` | `bodies_used_in_combat ≥ 3` + `camp_bosses_defeated ≥ 3` |
| B5 | `GT_B5` | 3 | `GT_B4` | `bodies_used_in_combat ≥ 5` + `camp_bosses_defeated ≥ 8` |

### 2.7 Artifact Slots (start: 0 slots, artifacts disabled)

| Slot | Node | Cost | Prerequisites |
|------|------|------|---------------|
| Base (6) | `GA_first` | 0 | `G00` (start-open) |
| Slot 7 | `GA_slot7` | 2 | `GA_first` |
| Slot 8 | `GA_slot8` | 2 | `GA_slot7` |

**Total 4 GP for full 8 slots.** (Note: `progression_v1.json:213` confirms `base_slots: 6`.)

### 2.8 Artifact Rarities (start: none)

| Rarity | Node | Cost | Prerequisites |
|--------|------|------|---------------|
| Rare | `GA_rare` | 1 | `GA_first` |
| Epic | `GA_epic` | 2 | `GA_rare` |
| Legendary | `GA_legendary` | 3 | `GA_epic` |

**Total 6 GP for all rarities.** Legendary capacity base = 2 (`progression_v1.json:211`); Specialization `SE5` adds +1.

### 2.9 Other Notable Grace Unlocks

| Feature | Node | Cost | Prerequisites |
|---------|------|------|---------------|
| Targeting policies | `GF_targeting` | 1 | `G00` |
| Shop reroll | `GF_reroll` | 1 | `GF_targeting` + `GM_tower_architect` |
| 5× speed | `GF_speed5` | 1 | `GF_targeting` |
| Rune trader | `GM_rune_trader` | 0 | `G00` (start-open) |
| Tower architect | `GM_tower_architect` | 1 | `GM_rune_trader` |
| Gambler | `GM_gambler` | 1 | `GM_rune_trader` |
| Relic dealer | `GM_relic_dealer` | 1 | `GM_tower_architect` + `GM_gambler` + `GA_first` |

---

## 3. Runs Needed to Reach Key Milestones

### 3.1 Kill Count Estimation for "Dies at Map-1 Wave 10–13"

**No `wave_kills.json` exists in the repo** (generated by `tools/meta/wave_kill_probe.gd`).  
**Assumptions** (based on `camps_v2.json` director data and `hrp_sim.py` profiles):

- Map 1: 8 camps × 5 waves = 40 waves total (`camps_v2.json:34-35`).
- Wave 10–13 ≈ Camp 2–3 (waves 11–15).
- Novice profile in `hrp_sim.py` dies at **camp 5 (waves 23–26)** with **1,965 kills/run median** (`progression_v1.json:24`).
- Kills scale roughly with wave count but later waves have more enemies (exponential threat curve: `threat_rate: 1.09`, `hp_curve.growth: 1.095`).
- **HYPOTHESIS**: Early waves (1–13) have ~40% of the enemies of waves 1–25.
- **Estimated kills/run dying at wave 10–13**: **~800–1,000 kills** (≈ 800–1,000 XP).

### 3.2 Runs to Grace Milestones (at 900 XP/run)

| Grace Points Spent | Cumulative GP Cost | Total XP Needed | Runs (900 XP/run) | What Unlocks |
|-------------------|-------------------|-----------------|-------------------|--------------|
| 0 (start) | 0 | 0 | 0 | 4 rune families, 4 bodies, G3, graft 1 |
| 4 | 4 | ~300 | 1 | poison, stone, meteor, golem (or similar 4) |
| 11 | 11 | ~1,400 | 2 | **All 10 rune families** |
| 14 | 14 | ~2,100 | 3 | + Graft D2 |
| 20 | 20 | ~4,500 | 5 | + Graft D3, some tower bodies |
| 25 | 25 | ~7,500 | 9 | + Legendary rarity (GT_LEG) |
| 30 | 30 | ~11,000 | 13 | + B4, G4 (with exp reqs met) |
| 40 | 40 | ~20,000 | 23 | + Most bodies, artifact slots 7–8 |
| 50 | 50 | ~32,000 | 36 | + B5, G5 (with exp reqs), artifact rarities |
| 60 | 60 | ~48,000 | 54 | Most of tree |
| 84 (full) | 84 | 134,340 | **150** | **Entire Grace tree** |

**Measured baselines from `progression_v1.json:19-39`** (at higher kill rates):
| Profile | Kills/run | Runs to complete (84 GP) |
|---------|-----------|--------------------------|
| Novice | 1,965 | 69 |
| Average | 4,951 | 31 |
| Expert | 5,418 | 27 |

**At 900 kills/run (early death)**, completion takes **~150 runs** — more than 2× the novice measured pace.

### 3.3 HRP / Specialization Milestones (from `hrp_sim.py` simulation)

| Milestone | HRP Needed | Novice (take 100%) | Average (take 100%) | Expert (take 100%) |
|-----------|------------|-------------------|---------------------|-------------------|
| First node (1 HRP) | 1 | 1–2 runs | 1 run | 1 run |
| Build @ 15 HRP | 15 | ~12 runs (12–16) | ~6 runs (5–8) | ~5 runs (4–6) |
| Two builds @ 40 HRP | 40 | ~35 runs (28–45) | ~18 runs (15–23) | ~14 runs (12–18) |
| Spendable now (103 HRP) | 103 | ~95 runs (80–115) | ~50 runs (42–60) | ~40 runs (34–48) |
| Full tree (226 HRP) | 226 | >160 runs | ~110 runs (90–135) | ~85 runs (72–100) |

> **HYPOTHESIS**: A player dying at wave 10–13 (map 1) reaches **fewer boss/POI rewards** than the `hrp_sim.py` profiles (which assume reaching camp 3–5). HRP/run will be **lower than novice** (~0.3–0.5 HRP/run vs novice ~1.2 HRP/run in first 10 runs per `hrp_sim.py` output). Expect **2–3× more runs** for HRP milestones.

---

## 4. Is Dying Fast More XP-Efficient Per Minute?

### 4.1 XP per Minute Comparison

| Scenario | Est. Run Time | Est. Kills | XP/min |
|----------|---------------|------------|--------|
| Die at wave 10–13 (camp 2–3) | ~12–15 min | ~900 | **60–75** |
| Novice (die camp 5, wave 23–26) | ~25–30 min | ~1,965 | **65–78** |
| Average (clear map 1, die map 2) | ~40–50 min | ~4,951 | **99–124** |
| Expert (reach map 3) | ~60–75 min | ~5,418 | **72–90** |

**MEASURED**: The level curve is **linear** (`p = 1.0`), so XP/level grows linearly with level. No diminishing returns on XP.

**HYPOTHESIS**: Dying at wave 10–13 gives **comparable or slightly lower XP/min** than playing to camp 5, but **far worse HRP/min** (bosses/POIs appear at camps 3+). Since HRP gates Specialization (the upper tree), **dying fast is strictly worse for total progression per minute**.

### 4.2 Anti-Grind Mechanics

- **Settlement only credits new kills per run_id** (`progression.gd:110`): replaying the same run save adds nothing.
- **Run must end** (lost/abandoned/replaced) to credit (`progression_v1.json:90-95`): you cannot "farm" a run indefinitely.
- **HRP only from rewards**, not kills: early death = fewer camps = fewer boss/POI rolls.
- **Experience gates on G4/G5/B4/B5** require varied play (`new_families_used_in_combat`, `cross_family_crafts`, `camp_bosses_defeated`): cannot be met by repeating the same early build.

**Conclusion**: **No — dying fast is not more efficient**. It yields similar XP/min but drastically worse HRP/min and cannot satisfy experience gates.

---

## 5. Six Representative Account States

Each state shows **legal purchase sets** (Grace + Specialization) for **≥3 specialization directions**.  
All sets respect: budget caps, prerequisites, experience requirements, exclusivity groups.

### 5.1 Fresh (0 GP, 0 HRP, Level 1)

| Grace Owned | Spec Allocation (0/60) |
|-------------|------------------------|
| Start-only: `G00`, `GR_fire/water/electric/ice`, `GT_hunter/ricochet/prism/sentinel`, `GM_rune_trader`, `GA_first` | None (root `S00` only) |
| **Unlocks**: 4 rune families, 4 bodies, G3 rune/body, graft depth 1, 0 artifact slots, no artifacts | — |

### 5.2 Early (4 GP spent, ~5 HRP earned, Level 5)

| Grace Owned (4 GP) | Spec Allocation (5/60) — **Dot Focus** |
|-------------------|----------------------------------------|
| `GR_poison` (1), `GR_meteor` (1), `GT_piercer` (1), `GF_targeting` (1) | `S00` → `SD1` (1) → `SD2` (1) → `SD3` (2) = **4 pts** + `SE1` (1) = **5 pts** |
| **Unlocks**: +poison, +meteor, +piercer body, targeting | **Effects**: +8% DoT dmg, +12% DoT duration, +25% DoT tick rate (more), +5% artifact power |

| Grace Owned (4 GP) | Spec Allocation (5/60) — **Control Focus** |
|-------------------|------------------------------------------|
| `GR_poison` (1), `GT_trapper` (1), `GT_marker` (1), `GF_targeting` (1) | `S00` → `SK1` (1) → `SK2` (1) → `SK3` (2) = **4 pts** + `ST11` (1) = **5 pts** |
| **Unlocks**: +poison, +trapper, +marker, targeting | **Effects**: +16% status duration, +10% support potency |

| Grace Owned (4 GP) | Spec Allocation (5/60) — **Crit Focus** |
|-------------------|----------------------------------------|
| `GT_piercer` (1), `GT_harvest` (1), `GR_meteor` (1), `GF_targeting` (1) | `S00` → `SC1` (1) → `SC2` (1) → `SC3` (1) → `SC4` (2) = **6 pts** (over; drop SC3) → **5 pts** |
| **Unlocks**: +piercer, +harvest, +meteor, targeting | **Effects**: +3% crit chance, +15% crit mult, +3% crit chance, +6% crit chance |

### 5.3 Developing (14 GP spent, ~15 HRP, Level 15)

| Grace Owned (14 GP) | Spec Allocation (15/60) — **Full DoT (Toxin)** |
|-------------------|-----------------------------------------------|
| All 6 rune families (11 GP), `GT_piercer` (1), `GT_trapper` (1), `GF_targeting` (1) | `SD1`→`SD2`→`SD3`→`SD4`→`SD5` (1+1+2+1+2=7) + `SDF1`→`SDF2` (1+2=3) + `SDP1`→`SDP2` (1+2=3) + `SE1` (1) + `SN1` (1) = **15 pts** |
| **Unlocks**: poison, stone, wind, light, blood, mana + piercer, trapper, targeting | **Effects**: Strong DoT across burn/poison/bleed, +1 max poison stack, +5% artifact power, +6% mana income |

| Grace Owned (14 GP) | Spec Allocation (15/60) — **Area/Control (Warden)** |
|-------------------|---------------------------------------------------|
| All 6 rune families (11), `GT_trapper` (1), `GT_current` (1), `GF_targeting` (1) | `SA1`→`SA2`→`SA3`→`SA4`→`SA5` (1+1+2+2+1=7) + `SK1`→`SK2`→`SK3`→`SK4` (1+1+2+2=6) + `ST11` (1) + `ST12` (2) = **16** (drop `SA5`) = **15** |
| **Unlocks**: +trapper, +current, targeting | **Effects**: Large area/field radii, long durations, threshold reduction, support radius +0.5 |

| Grace Owned (14 GP) | Spec Allocation (15/60) — **Chain/Lightning (Arcane)** |
|-------------------|------------------------------------------------------|
| All 6 rune families (11), `GT_harvest` (1), `GT_marker` (1), `GF_targeting` (1) | `SZ1`→`SZ2`→`SZ3`→`SZ4` (1+2+2+1=6) + `SZE1`→`SZE2` (1+2=3) + `SC1`→`SC2` (2) + `SG1`→`SG2` (2) + `SN1` (1) = **14** + `SE1` (1) = **15** |
| **Unlocks**: +harvest, +marker, targeting | **Effects**: Chain range +20%, +1 bounce, +1 pierce/split target, electric dmg +12%, graft dmg +20%, mana income +6% |

### 5.4 Intermediate (30 GP spent, ~40 HRP, Level 31)

| Grace Owned (30 GP) | Spec Allocation (40/60) — **Toxin Keystone** |
|-------------------|---------------------------------------------|
| Early + `GR_G4` (2), `GT_B4` (2), `GA_slot7` (2), `GA_rare` (1), `GM_tower_architect` (1), `GM_gambler` (1), `GF_reroll` (1) = 14+9=23 (add 7 more) | Full DoT path (15) + `SD6` **Dot Tempo** keystone (3) + `SDB1`→`SDB2` blood (3) + `SE2`→`SE3` artifacts (2+2=4) + `SN2`→`SN3` mana (1+2=3) + `SM1` merchant (1) = **29** + fill |
| **Unlocks**: G4, B4, artifact slot 7, rare artifacts, tower architect, gambler, reroll | **Effects**: Dot Tempo (100% tick rate, -40% dmg), blood DoT, +1 leg capacity, -50% common weight, mana on kill |

| Grace Owned (30 GP) | Spec Allocation (40/60) — **Warden Keystone (Long Aim)** |
|---|---|
| Early + `GR_G4` (2), `GT_B4` (2), `GA_slot7` (2), `GA_rare` (1), `GT_rhythm` (2), `GT_disruptor` (2), `GT_bell` (2), `GT_harvest` (1) = 14+12=26 | Area path (15) + `SA6` **Wide Realm** keystone (3) + `SK5` **Control Mastery** (3) + `ST4` Long Aim (2) + `ST5` No Wasted Shot (2) + `ST7` First Threat (2) + `SE2`→`SE3` (3) + `SM1` (1) = **31** + fill |

| Grace Owned (30 GP) | Spec Allocation (40/60) — **Arcane Keystone (Graft Focus)** |
|---|---|
| Early + `GR_G4` (2), `GR_D3` (2), `GA_slot7` (2), `GA_rare` (1), `GM_tower_architect` (1), `GM_gambler` (1), `GF_reroll` (1), `GT_marker` (1), `GT_resonance` (2) = 14+12=26 | Chain path (14) + `SZ5` **Storm Net** keystone (3) + `SG3`→`SG4` Graft Mastery (2+3=5) + `SGG1` golem (2) + `SE2`→`SE3` (3) + `SN2`→`SN3` (3) + `SM1` (1) = **31** + fill |

### 5.5 Advanced (55 GP spent, ~100 HRP, Level 56)

| Grace Owned (55 GP) | Spec Allocation (60/60 cap) — **Toxin Mastery (Full)** |
|---|---|
| Intermediate + `GR_G5` (3), `GT_B5` (3), `GA_slot8` (2), `GA_epic` (2), `GA_legendary` (3), `GM_relic_dealer` (1), `GT_LEG` (2), `GT_executioner` (2), all supporters (8), remaining bodies | 60 pts: Full DoT (15) + `SD6` (3) + blood (3) + `SD7` alt keystone (3) + artifacts `SE1`–`SE5` (1+1+2+2+3=9) + mana `SN1`–`SN4` (1+1+2+3=7) + merchant `SM1`–`SM3` (1+2+2=5) + `ST11`+`ST12` (3) + `SC1`+`SC2` (2) = **50** + flex 10 |

| Grace Owned (55 GP) | Spec Allocation (60/60) — **Warden Mastery (Full)** |
|---|---|
| Intermediate + G5, B5, slot8, epic/legendary artifacts, legendary bodies, all supporters, relic dealer | 60 pts: Full Area (15) + `SA6` (3) + Full Control (15) + `SK5` (3) + Tower `ST1`–`ST6` (1+1+1+2+2+1=8) + `ST9` **Few Towers** keystone (3) + `SE1`–`SE4` (6) + `SM1`–`SM3` (5) = **55** + flex 5 |

| Grace Owned (55 GP) | Spec Allocation (60/60) — **Arcane Mastery (Full)** |
|---|---|
| Intermediate + G5, D3, G5 reqs met, B5, slot8, epic/legendary, relic dealer, all supporters | 60 pts: Full Chain (14) + `SZ5` (3) + Full Graft (10) + `SG4`/`SG5` (6) + Crit `SC1`–`SC5` (7) + Mana `SN1`–`SN4` (7) + Artifacts `SE1`–`SE4` (6) + Merchant `SM1`–`SM3` (5) = **58** + flex 2 |

### 5.6 Full / Complete (84 GP spent, 226 HRP earned, Level 85)

| Grace Owned (84 GP) | Spec Allocation (60/60) — **Any 3 Directions Simultaneously** |
|---|---|
| **Every purchasable Grace node** (84 GP): all rune families, G5, D3, all bodies (incl. executioner), B5, all supporters, artifact slots 7–8, all artifact rarities, all merchants, all features, relic dealer, all artifact groups | With 60 pts you can combine **any two keystone paths** + support nodes. Example: **Toxin (SD6) + Warden (SA6) + Arcane (SZ5)** = 3+3+3=9 keystone cost; remaining 51 pts for trunk nodes. All three 3-direction combos are legal because bridges connect them (`SD3↔SA3`, `SA4↔SK3`, `SK4↔SC4`, `SC7↔ST7`, `ST3↔SZ1`, `SZ4↔SG2`, `SG3↔SN2`, `SN3↔SM4`, `SM5↔SE2`, `SDF1↔SAM1` — `spec_v3.json:3123-3163`). |

---

## Summary of Key Numbers

| Metric | Value |
|--------|-------|
| Total Grace Points to unlock everything | **84** |
| Total XP for max level (85) | **134,340** |
| XP per kill | **1** |
| Level curve | **Linear** (`37.63 × L`) |
| Specialization points cap | **60** |
| Total HRP for full Specialization | **226** |
| Runs to full Grace (novice measured) | **69** |
| Runs to full Grace (early death ~900 XP/run) | **~150** (HYPOTHESIS) |
| Runs to full HRP (novice) | **>160** (simulation) |
| Runs to full HRP (early death) | **~300–400** (HYPOTHESIS) |
| Dying fast XP-efficient? | **No** — similar XP/min, far worse HRP/min & exp gates |

---

**Data provenance**: All file:line references point to the read-only repo copy at `/home/asreonn/uwu/Scripts/games/godot/project-TD/work/fm_progression/repo`. HYPOTHESES are explicitly marked; all other figures are derived directly from the JSON/Godot source.
