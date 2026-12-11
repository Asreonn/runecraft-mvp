# Rune Identity Audit & Water Rework Reconciliation (Stage F design, 2026-12-01)

Verified directly against `data/rune_mechanics_v1.json` (all **14** canonical rune families, 70 abilities, 8 cross-element interactions), `docs/reports/BUILD_ANALYSIS_2026-11-30.md`, `docs/gameplay_v2/WATER_REWORK_CANDIDATES.md`, and `docs/research/water_rework_critique.md`.

---

## 1. All 14 Canonical Rune Families — Role & Distinctness Audit

| # | Family | Kind / Elem | Role | Native Identity (G1 → G5) | Graft Identity (Donor / Host) | Audit Verdict |
|---|---|---|---|---|---|---|
| 1 | **Fire** (`fire`) | projectile / fire | dot | `fire_hit → burn → fire_trail → ember_splash → heat_wave` | Strong host (burn ticks + trail fields + fork); strong donor (burn, trail field) | **Strong.** Watch element inheritance clarity (already improved in TEXT-V2). |
| 2 | **Ice** (`ice`) | projectile / ice | control | `ice_hit → chill → freeze → ice_shards → frost_nova` | Premier CC donor/host; `wet_freezes_faster` & `frozen_refracts` synergies | **Strong.** Keep threshold 4; measure freeze rates under V2 director in Stage D/F. |
| 3 | **Electric** (`electric`) | projectile / electric | damage | `electric_hit → chain → conductive → overload → fork_arc` | Dominant propagator host (`fork_arc` + poison drove 85 % of damage in 30 Nov build log) | **Watch.** `fork_arc` + multi-target status spread is dominant; evaluate propagation power scaling in Stage F sims. |
| 4 | **Poison** (`poison`) | projectile / poison | dot | `poison_tick → toxic_stack → heal_suppression → contagion → resistant_toxin` | Dominant donor on multi-target hosts (`fork_arc`, `chain`, `pierce`); essential vs `healers` & `armored` | **Watch.** Strongest donor in 30 Nov build log; verify in Stage D/F multi-front sims before changing numbers. |
| 5 | **Water** (`water`) | projectile / water | control | `water_hit → wet → push → backflow → wave` | `wet` enables Electric/Ice, but `push` overlaps Wind, `backflow` overlaps Echo, `wave` overlaps Meteor | **REWORK (primary Stage F target).** See §2–§3 below. |
| 6 | **Stone** (`stone`) | projectile / physical | damage | `stone_hit → armor_shred → fragments → fracture_line → concussion` | Premier armor-shred enabler (`burn_softens_shred`) + slow heavy hit + linear/fragment reach | **Strong.** Essential vs `armored` and `shielded`. |
| 7 | **Light** (`light`) | beam / light | damage | `light_beam → dazzle → pierce → prism → illuminate` | Only beam family; `dazzle` counters `support` auras, `lit` gives +15 % team amp, `frozen_refracts` synergy | **Strong.** Future Fog/sight hook stays reserved (DECISIONS #7). |
| 8 | **Blood** (`blood`) | projectile / blood | dot | `bleed → intensity → open_wound → rupture → arterial_link` | Unique movement-driven DoT (`forced_bleed` with Wind/Water/push) + burst rupture | **Strong.** Natural counter to `raiders` (high speed + haste). |
| 9 | **Meteor** (`meteor`) | meteor / impact | area | `meteor_strike → meteor_area → meteor_fragments → aftershock → meteor_shower` | Delayed high-radius impact burst + expanding ring | **Watch.** 30 Nov build log showed deep nested meteor donor (`depth 3`) contributing only ~1 % damage; audit depth falloff ×0.72 vs graft fee in Stage F. |
| 10 | **Volcano** (`volcano`) | volcano / lava | summon | `lava_blob → splash → wide_eruption → lava_pool → heating_crater` | Persistent ramping area summon + lava pool field | **Strong.** Clear stationary area-denial summon identity. |
| 11 | **Golem** (`golem`) | golem / physical | summon | `golem_punch → stone_skin → ground_slam → intercept → quake_step` | Road-blocking defensive summon (contact HP pool, `stone_skin` damage reduction + counter-grafts) | **Strong.** Unique defensive/blocker niche on choke roads. |
| 12 | **Hive** (`hive`) | hive / physical | summon | `beetle_bite → brood → swarm_focus → swarm_relay → mother_hive` | Mobile pursuing swarm summon; high hit rate vs `shielded` & `distributed` | **Strong.** L03 body-counting quota already aligned (30 Nov). |
| 13 | **Mana** (`mana`) | projectile / arcane | economy | `mana_siphon → harvest → mana_mark → mana_echo → crystallize` | Pure economy engine (mana conversion + G5 stone crystal); becomes *more* important in V2 because passive mana is removed (D6) | **Key V2 Pillar.** Re-measure mana multiplier vs no-Mana builds in Stage D under V2 economy. |
| 14 | **Wind** (`wind`) | projectile / wind | control | `wind_hit → confluence (PathGather) → countercurrent → wind_tunnel → vortex` | Route-space crowd manipulation (gathers stretched squads, pushes back along path, feeds AoE & `forced_bleed`) | **Strong (provisional numbers).** Already owns route displacement/gathering; note G2 ability ID is `confluence`! |

---

## 2. Reconciling the Water Rework Proposals (`[Experimental — NO final pick yet]`)

Per the user's 2026-12-02 review (§10), **Basin Share is an experimental candidate, NOT the approved final Water design**, because its multi-target sharing role risks overlapping Electric (`chain`/`fork_arc`), Fire (`ember_splash`), and Poison (`contagion`).

`WATER_REWORK_CANDIDATES.md` now evaluates **four complete G1–G5 candidates** across all 9 axes (Native, Host, Donor, Deep Nesting, Single-Target, Multi-Target, Supporter, Visual Clarity, Performance):
1. **Candidate A — Basin Share** (`water_puddle` + `basin_share` + `carry_current` + `deluge`): spatial liquid medium, strong on dense swarms, weak on single-target bosses, overlap risk with propagators.
2. **Candidate B — Hydrostatic / Waterlog** (`water_hit` + `wet` + `waterlog` [haste suppression + +25 % DoT tick rate] + `pressure_crush` [damage scaling with distinct active statuses, up to ×2.0] + `abyssal_tide` [bounded +1 s status refresh + wet splash]): **highest distinctness across all 14 families**, strong single-target & supporter identity, zero propagation overlap, O(1) performance.
3. **Candidate C — Tidal Reservoir** (tower-level hydraulic accumulator & armor-piercing surge): distinct cadence, weaker as deep nested donor.
4. **Candidate D — Tidal Resonance** (wet stacking team-amp counter): overlaps Light `lit`, Stone `shred`, and Electric `overload`.

### Fact-check catches preserved for ALL candidates
1. **Zero ID collision:** Wind G2 already owns `confluence` (`PathGather`) in `data/rune_mechanics_v1.json`. No Water candidate may use `confluence`.
2. **`wet` already carries `control_resist_down: 0.2`** in `data/rune_mechanics_v1.json` (`runes.water.ops.wet`) alongside `wet_conducts`, `wet_freezes_faster`, and `wet_douses_burn`.
3. **1:1 Grade-preserving save migration:** Whichever candidate wins Stage F benchmarking MUST map `G1→G1`, `G2→G2`, `G3(push)→G3`, `G4(backflow)→G4`, `G5(wave)→G5` so existing recipes never lose grades.

---

## 3. Stage F Water Evaluation Gate (Before Final Selection)

Compare **Candidate B (Hydrostatic / Waterlog)** and **Candidate A (Basin Share)** against current Water in equal-cost sandbox benchmarks across all 6 enemy camp profiles + single boss + supporter networks + 300-enemy stress bench, then present measured results to the user for final approval.

---

## 4. Open Balance Probes for Stage F (Measurement-First, No Premature Tuning)

Per DECISIONS #19 ("No new numbers without test results"), Stage F measures these three build-log findings under the V2 multi-front director before proposing number changes:
1. **Poison / Electric `fork_arc` dominance** (85 % of total damage in 30 Nov player build log).
2. **Deep graft diminishing returns** (`0.72^depth` made depth-3 Meteor G4 deal 1 % of damage while costing escalated graft fees; compare against N17 *Grafter's Insight* and R01 *Graft Ledger* reworks).
3. **Water rework sandbox & stress bench** (vs current Water, Electric, Poison on `swarm`, `armored`, `shielded`, `distributed` + 300-enemy single-pool CPU probe).
