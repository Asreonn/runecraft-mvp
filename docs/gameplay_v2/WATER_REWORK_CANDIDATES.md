# Water Rework — Multi-Candidate G1–G5 Evaluation (revised 2026-12-02)

Status: **`[Experimental — NO final Water rework chosen yet]`** (per user 2026-12-02 §10).
Basin Share is **NOT** finalized; all four complete G1–G5 candidates below remain experimental until Stage F sandbox benchmarks, equal-cost build comparisons, supporter tests, and user review select a winner.

**Baseline (`data/rune_mechanics_v1.json` → `runes.water`):**
- G1 `water_hit`: `Damage(water, hit: 8→14→28→58→120)`
- G2 `wet`: `ApplyStatus(wet, dur: 3.0→4.0, control_resist_down: 0.2)` — feeds 3 real cross-element interactions: `wet_conducts` (Electric ×1.5 dmg & ×1.5 chain range), `wet_freezes_faster` (Cold threshold −1), `wet_douses_burn` (Burn dur ×0.5, clears wet).
- G3 `push`: `ForceMove(dist: 0.35→0.55)` — overlaps Wind (`PathGather`, `route_current`, `vortex`).
- G4 `backflow`: `Replay(delay: 0.8, frac: 0.35)` — overlaps Echo / `E02 Echo Seed`.
- G5 `wave`: `AreaImpact(r: 0.8, frac: 0.4)` — overlaps Meteor / Volcano.

**Hard constraints (§10):** Must NOT duplicate Electric chaining, Poison death-spread, Fire ember propagation, Ice slow/freeze, or Wind/plain push. Every candidate preserves `water_hit` (G1), `wet` (G2, keeping all 3 cross-element interactions), and **1:1 grade-preserving save migration** (`G3→G3`, `G4→G4`, `G5→G5`).

---

## 1. Four Complete G1–G5 Candidates

### Candidate A — Basin Share (Liquid Medium) `[Experimental]`
*(Renamed from "Confluence" to avoid Wind G2 `confluence` ID collision.)*
- **G1 `water_hit`:** Water Bolt (`hit 8→120`).
- **G2 `wet`:** Hit leaves a `water_puddle` ground field (`r 0.6`, `3–4 s`); enemies inside are `wet` (`control_resist_down: 0.2`).
- **G3 `basin_share` (replaces `push`):** `ShareWithinField` — `30 %` of this tower's damage to an enemy in a puddle flows to every other enemy in the same puddle (`cap 8`, lineage-guarded).
- **G4 `carry_current` (replaces `backflow`):** `ShareWithinField` (statuses) — statuses this tower applies to an enemy in a puddle flow to every other enemy in that puddle at `×0.5` power/duration (`cap 8`).
- **G5 `deluge` (replaces `wave`):** Puddles expand (`r 1.0`, `5 s`) and touching puddles merge into one connected pool (`cap 12`).
- **Overlap caution (§10):** While medium-based, its practical role (multi-target damage & status spread on dense clusters) risks overlapping Electric (`chain`/`fork_arc`), Fire (`ember_splash`), and Poison (`contagion`). Weak single-target boss identity.

---

### Candidate B — Hydrostatic / Waterlog (Status Catalyst & Momentum Drain) `[Experimental — Strong Contender]`
Water becomes the **status-tempo and multi-status catalyst** — zero overlap with any propagation, chain, push, or shred family!
- **G1 `water_hit`:** Water Bolt (`hit 8→120`).
- **G2 `wet`:** Soak (`wet`, `3–4 s`, `control_resist_down: 0.2`, preserves `wet_conducts`, `wet_freezes_faster`, `wet_douses_burn`).
- **G3 `waterlog` (replaces `push`):** **Waterlog** — while `wet`, enemy **haste buffs are suppressed** (neutralizes `mage` haste aura cleanly without duplicating Ice slow!) AND all active DoT / timed damage statuses on the target tick **`+25 %` faster** (`tick_rate_mult: 1.25`, strongest-wins utility rule, bounded).
- **G4 `pressure_crush` (replaces `backflow`):** **Hydrostatic Crush** — `StatusScaledDamage` hit that deals bonus water damage scaling with the count of **distinct active statuses** on the `wet` target (`+20 %` per distinct status, cap 5 = `×2.0`, single-target boss/brute payoff!).
- **G5 `abyssal_tide` (replaces `wave`):** **Abyssal Refresh** — hitting a `wet` enemy extends the remaining duration of all other active statuses on it by `+1.0 s` (per-target ICD `1.5 s`, hard cap `+50 %` over base duration to prevent infinite stunlock/freeze!) and splashes `wet` in `r 1.0`.
- **Distinctness:** **Zero overlap across all 14 families.** No other rune accelerates DoT tick cadence, scales burst off distinct status diversity, suppresses enemy haste auras, or refreshes active statuses.

---

### Candidate C — Tidal Reservoir (Rhythmic Pressure & Discharge) `[Experimental]`
Water acts as a **hydraulic accumulator** that stores pressure across attacks and discharges an overwhelming single-line or choke surge.
- **G1 `water_hit`:** Water Bolt (`hit 8→120`).
- **G2 `wet`:** Soak (`wet`, `3–4 s`, `control_resist_down: 0.2`).
- **G3 `reservoir` (replaces `push`):** Each attack stores `+1` Reservoir charge on the tower (max 5); hitting a `wet` enemy at max charge discharges a **Pressurized Jet** (`×2.2` damage + pierces 1 tile along the road, resetting charge).
- **G4 `high_tide` (replaces `backflow`):** Reservoir charges build `+1` faster when hitting enemies with >75 % HP or shields; Pressurized Jet ignores `50 %` of enemy armor/shields.
- **G5 `breakwater` (replaces `wave`):** At max charge, discharge unleashes a `TravelingWave` along the road (`length 2.5`, `frac 0.55`) applying `wet` and executing every grafted hit payload along its front (capped).
- **Weakness:** Tower-state accumulator is harder to export cleanly as a deep nested graft donor (must bind to donor node's own counter).

---

### Candidate D — Tidal Resonance (Wet Stacking Amplifier) `[Experimental]`
*(From `docs/research/water_rework_critique.md` with retarget→counter fix.)*
- **G1 `water_hit`:** Water Bolt (`hit 8→120`).
- **G2 `wet`:** Soak (`wet`, `3–4 s`, `control_resist_down: 0.2`).
- **G3 `resonance` (replaces `push`):** Hits vs `wet` add `resonance` stacks (max 8; `+3 %` damage taken per stack).
- **G4 `harmony` (replaces `backflow`):** Allied towers' hits vs `wet` also add `resonance` stacks (team-wide amp).
- **G5 `tsunami` (replaces `wave`):** Reaching 8 stacks consumes stacks for a `TravelingWave` (`length 3.0`, `frac 0.6`).
- **Overlap caution:** Team-wide damage amp overlaps Light G5 `lit` (+15 %) and Stone G2 `shred`; 8-stack threshold burst overlaps Electric G4 `overload` and Ice G3 `freeze`.

---

### Candidate E — Hydrostatic Head (Revocable Time-Submerged Ramp) `[Implemented — Stage F]`
Continuous `wet` raises the target’s head over time. It amplifies direct hits, including those from a supporter’s carry. It leaves DoT ticks alone.
- **G1 `water_hit`.** Water Bolt (8 at G1 to 120 at G5).
- **G2 `wet`.** Soak lasts 3 s at G2, rising to 4 s at G4. It lowers control resistance by 0.2.
- **G3 Hydrostatic Head.** Wet begins at head 1 and adds 1 every 0.5 s of continuous wet, up to 5. Direct damage gains +5% per head at G3, +6% at G4, and +7% at G5. That is +25%, +30%, and +35% at cap. Wet expiry and Fire douse immediately clear head.
- **G4 Decompression.** A Water hit at the target’s head cap gains +35% damage and splashes 35% of the hit in a 0.7-tile radius. The splash cannot trigger Decompression. The source retains its head.
- **G5 Pressure Wave.** The splash share stays at 35%, with a 1.2-tile radius. After splash damage, each surviving neighbour with active wet carrying head gains +1 head up to its own cap. Dry neighbours take splash damage and stay dry. Wet duration is unaffected.
- The shipped rune retains the legacy `push`, `backflow` and `wave` slots for existing recipes. Each Decompression scans the enemy list in order without creating a filtered neighbour array. Godot measures distance in world tiles and the Python reference uses its route axis.

**Critical flaws caught by isolated critique (must fix if A or B are ever benchmarked):**
- **Cross-cutting proposal (A, B, E):** Removing `push` removes Water's displacement synergy with Blood `forced_bleed` (Wind still provides it) and shifts Water from `control` toward `debuff/enabler` (update metadata cleanly when finalized).
- **Candidate A (`Basin Share`):** Structurally `0` on single-target bosses; `0.3 × 7 = 2.1` diverges without a global per-event `non_shareable` flag (not just lineage); `cap 8` must split a fixed 30 % total budget across targets rather than injecting +240 % damage; G3 is dead on supporters.
- **Candidate B (`Waterlog`):** `+25 %` global DoT tick rate × `×1.5` duration refresh = `1.875×` global DoT multiplier (stronger than rejected Light `lit` overlap + mandatory on supporters in DoT comps); G5 refresh must cap at `<= base_duration` (refresh only, never extend above base) and use an integer accumulator for Godot/Python parity.

---

## 2. Full 9-Axis Comparative Evaluation

| Axis | A: Basin Share | B: Hydrostatic / Waterlog | C: Tidal Reservoir | D: Tidal Resonance | E: Hydrostatic Head |
|---|---|---|---|---|---|
| **Mechanical Distinctness** | Medium (shares multi-target spread with Electric/Fire/Poison) | **Very High** (DoT haste + refresh, but 1.875× supporter risk) | High (accumulator cadence), less graft-general | Low–Medium (overlaps Light/Stone/Electric) | **Very High** (only revocable time-submerged ramp across all 14 families) |
| **Native Rune** | Strong crowd AoE; weak single-target | Strong anti-haste + DoT catalyst | Rhythmic heavy hitter | Wet team-amp carry | Strong sustained carry; `wet` duration + Fire douse become crisp decisions |
| **Graft Host** | Excellent (puddle spread) | **Excellent** (DoT speed + refresh) | Moderate | Good | **Excellent** (hit-rate agnostic ramp scales any direct donor) |
| **Graft Donor** | Good (puddle-gated) | **Excellent** (DoT amp) | Weak | Good | **Excellent** (projects revocable head ramp onto any host) |
| **Deep Nesting** | Needs global `non_shareable` flag | Needs `<= base_duration` cap + integer accumulator | Awkward | Clean | **Clean** (`non_decompressive` prevents splash cascades) |
| **Single-Target / Boss** | **Weak** (0 sharing on 1 enemy) | **Strong** | **Strong** | Moderate | **Strong** (damage ramps with continuous wet and capped Water hits trigger Decompression) |
| **Multi-Target / Swarm** | **Very Strong** | Moderate | Moderate | Strong | **Strong** (G5 `pressure_wave` spreads `+1 head` across wet clusters) |
| **Supporter Tower** | G3 dead on supporters | **Over-dominant** (1.875× global DoT amp) | Weak | Strong | **Balanced** (sustains `wet` uptime so carries hit cap 5 without multiplying DoTs) |
| **Visual Clarity & Perf** | Puddle decals; O(N²) merge risk | **O(1)** | **O(1)** | **O(1)** | **O(1)** state per wet record and **O(N)** neighbour scan per Decompression |

---

## 3. Stage F Benchmarking Plan (No Premature Choice)

Do **not** implement any Water rework until Stage F benchmarks compare **Candidate E (Hydrostatic Head)**, **Candidate B (fixed Waterlog with `<= base_duration` cap)**, **Candidate A (fixed fixed-budget Basin Share)**, and the current Water baseline (`bare_water3` measured at `20.2 DPS` vs Fire `36.1` / Electric `39.5` in `BUILD_BENCHMARK_RESULTS.md`) in isolated Godot + Python parity sandboxes across:
1. All 6 camp profiles (`swarm`, `raiders`, `armored`, `distributed`, `shielded`, `healers`) + single boss.
2. Equal-cost comparisons as Native, Host (with Fire/Poison/Ice/Blood), Donor (on Electric/Fire/Poison/Wind), and Supporter.
3. Stress bench (300 enemies) and recursion/exploit tests.
4. User visual & design sign-off on the measured comparison.
