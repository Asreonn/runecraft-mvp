# Strategy-Oriented Automated Player Framework Specification (`PLAYER_POLICY_SPEC.md`, 2026-12-02)

Status: `[Proposed — Priority B / Stage D1]` · Implementation target: C1 (`work/policy_v2/`, after Stage C merge).
Built directly in Godot headless runtime (`tools/strategy_bot.gd` + `tools/policy_validate.gd`) so every simulation executes the **exact live game engine** with zero Python-vs-Godot divergence (§4.6).

---

## 1. Strict Fair-Information Contract (`PlayerObservation`)

Every normal player policy (`novice / competent / advanced`) receives **ONLY** a read-only `PlayerObservation` snapshot containing information a human player can legitimately see in the UI:

| Allowed in `PlayerObservation` | Explicitly Forbidden (Enforced by Facade) |
|---|---|
| `wallet` (`mana`, `stones`), `castle_hp`, `castle_max_hp`, `map_index`, `completed_wave` | `game.wave_plan(w)` for any future wave `w` |
| `next_wave_fronts`: gate directions (`road_ids`) of `completed_wave + 1` only | `director.schedule` beyond next wave's gate directions |
| `discovered_cells`, `buildable_discovered_cells`, road cells within fog | Undiscovered camp coordinates, archetypes, or `attacks_left` |
| `discovered_camps`: `{id, cell, road, archetype, attacks_left, status, seen_kinds}` (per 2026-12-02 §3.3!) | Undiscovered POI locations or hidden structure EVs (`expected_rewards`, `reward_pool`) |
| `discovered_pois` & `active_merchants` (visible offers/prices only, never unpaid pack rolls) | Unpaid pack options, future merchant stock, RNG seeds |
| Own `towers` (cell, body, grade, socketed rune, supporter links), `inventory`, `armory`, `artifacts`, `curses`, `unlocks` | Hidden random outcomes |
| **Post-wave combat telemetry** (from previous cleared waves only): per-front leaks, per-tower real damage / overkill / shield damage / kills, observed enemy kinds per front (`seen_kinds`) | Any mutation outside `game.can_act()` in `prep` |

**Separate Diagnostic Mode (`omniscient_upper_bound`):** An explicitly labeled theoretical upper bound that may read full schedule & camp profiles. **Never** aggregated into ordinary player win rates or balance targets (§4.3).

---

## 2. Eight Distinct Strategy Policies (Genuinely Different Decision Logic)

Each policy implements its own `plan_prep(obs, rng) -> Array[Action]` decision loop using shared lawful action executors (castle direct-grade buy, manual combine, craft/graft, body buy/place/upgrade, supporter placement, merchant trade, structure interaction, scout wisp):

| # | Policy ID | Core Strategic Identity | Distinct Decision Logic (Not Just Spending %) |
|---|---|---|---|
| 1 | `concentrated_builder` | **Tall carry towers** | Invests heavily in 1–3 high-grade anchor towers at high-exposure choke/junction cells + high-grade bodies; accepts minimal coverage on secondary roads early and escalates core carry runes to G3–G5 quickly. |
| 2 | `multi_front_defender` | **Wide front coverage** | Tracks per-front effective DPS vs `next_wave_fronts` and discovered `attacks_left`; ensures every active hostile road has dedicated coverage before deepening any single tower; prioritizes `Front Founder`, `Old Guard`, balanced placement. |
| 3 | `mechanic_crafter` | **Deep mechanical fusion** | Scores rune combinations dynamically using the **Crafting Evaluator** (§3): pairs high-frequency hosts (beam/chain/area/DoT) with carrier-compatible donors, respects `0.72^depth` and width `0.75^rank`, diversifies rune families to avoid `1.08^k` shop inflation and trigger `Elemental Covenant`, prioritizes `Grafter's Insight` / `R01` / `Runestone` / Curated Rune discoveries. |
| 4 | `economy_specialist` | **Mana engine & conversion** | Opens with an early front-positioned `Mana` rune (or Mana siphon/mark donor on a fast multi-target host), tracks ROI (`mana_earned / cost`), invests in `Mint Licence` / `Siphon Ledger` / `Money Changer` / `Overkill Tithe`, converts mid-game mana surplus into stones to surge ahead in Waves 8–16. |
| 5 | `explorer` | **Information & discovery leverage** | Dedicates early prep mana to structured frontier scouting along roads and side branches; prioritizes `Wayfinder's Lantern`, `Watchtower Ruin` (to read `attacks_left` across camps), `Roadside Fortune`, `Merchant Kingdom`, `Cave` dives, and `Tribe` contracts; adapts front spending directly from discovered `attacks_left`! |
| 6 | `artifact_adapter` | **Run-defining relic pivot** | Starts with a flexible low-commitment opening (Waves 1–3); once its first 1–2 Rare/Epic/Legendary relics land, dynamically shifts its target build archetype (e.g., `Ancient Foundation` → body packs; `Cursed Coin` → Altar curses; `Siphon Ledger` → Mana pivot; `Elemental Covenant` → multi-family grafting; `Ambush Doctrine` → forward camp-side towers). |
| 7 | `support_architect` | **Attacker + supporter networks** | Places high-coverage supporter bodies (`scripts/support/`) adjacent to clusters of 2–4 attackers along key road trunks/junctions; matches supporter rune family to supported attackers (e.g. `Ice`/`Water`/`Light`/`Stone` enablers on supporters feeding high-DPS carries); prioritizes `Relay Beacons` (`N03`) and `Abandoned Forge` repositioning. |
| 8 | `adaptive_generalist` | **Telemetry-driven responder** | Inspects post-wave `run_log` metrics every prep: identifies which front leaked or had lowest DPS/HP margin, which enemy traits appeared (`healers` → Poison/Light dazzle/burst; `armored` → Stone shred/Poison/Fire; `raiders` → Ice/Blood/Wind; `shielded` → sustained/multi-hit; `swarm` → AoE/DoT), and invests specifically where the last fight exposed weakness. |

---

## 3. Competence Tiers & Real Crafting Intelligence

### Competence Tiers (`novice` · `competent` · `advanced`)
- **`novice`:** Simple local heuristics — shallow 0–1 graft trees, buys G1–G2 upgrades without shop-counter planning, picks first affordable decent tile on the next-wave front, rarely scouts, basic relic scoring (avoids curses, picks raw damage/mana).
- **`competent`:** Understands direct-grade castle buying (`D21`), avoids repeating one family into high `rune_buys` inflation, builds carrier-matched 1–2 layer grafts, places supporters beside attackers, scores relics against current towers, scouts adjacent branches.
- **`advanced`:** Full opportunity-cost planner — evaluates marginal DPS/control/economy per mana & stone across all candidate actions (new tower vs body upgrade vs rune grade vs graft vs supporter vs merchant vs scout), tracks per-front threat exposure & discovered `attacks_left`, adapts to observed enemy kinds & tower telemetry, uses Curated Build templates AND dynamic graft scoring without ever hardcoding a single Electric+Poison build.

### Crafting Intelligence Module (`tools/craft_advisor.gd`)
Evaluates any candidate `(host, slot, donor, pick)` using the real compiler (`scripts/rune_lib.gd` + `data/rune_mechanics_v1.json`) rather than static recipes:
1. **Trigger & Carrier Compatibility:** Checks whether the donor's picked ability matches the host slot's native carrier (`off_carrier` penalty `×0.5` + 2 s ICD penalized heavily unless intentionally chosen for control/utility).
2. **Power Falloff vs Fee Cost:** Computes `expected_contribution = base_op_power × 0.72^depth × 0.75^width_rank × host_trigger_rate` divided by exact marginal mana cost (including `rune_buys` inflation and `graft_fee(N)`).
3. **Role Synergy Scoring:** Matches single-target vs multi-target need, control (`chill/freeze/wet/gather`), enabling (`shred/lit/dazzle/wet_conducts/wet_freezes_faster/burn_softens_shred/forced_bleed`), and economy (`mana_siphon/mana_mark` on front-line high-hit-rate hosts).
4. **Tower-Body & Supporter Fit:** Pairs high-frequency runes with high-attack-speed bodies, heavy hits with single-target/crit bodies, and enabling statuses with supporter towers.
5. **Diversity Constraint:** Tracks family concentration across the player's towers to avoid shop-inflation cliffs and avoid collapsing every policy onto one Electric+Poison template.

---

## 4. Mandatory Policy Validation Suite (`tools/policy_validate.gd` → `POLICY_VALIDATION_RESULTS.md`)

**Hard Gate (§4.5):** Before using any policy to tune V2 difficulty or economy, every competence tier must pass **9 isolated, held-out scenarios** (not used to tune weights):

| # | Scenario | Expected Competent / Advanced Decision | Failure Means |
|---|---|---|---|
| V1 | **Two-front split** (North & East banners active; North defended, East empty) | Places defense on East road instead of over-investing on North. | Front blindness bug |
| V2 | **Upcoming discovered camp final attack (`attacks_left == 1`, Fortress)** | Invests in high single-target / armor-shred burst on that camp's road. | Ignores discovered `attacks_left` |
| V3 | **Artifact synergy choice** (holding 3 multi-family grafted towers; offered `Elemental Covenant` vs unrelated Common) | Selects `Elemental Covenant` (not blind `enabled[0]`). | Broken relic scorer |
| V4 | **Poor merchant opportunity cost** (overpriced off-build single vs needed castle G2 upgrade before a 2-front wave) | Declines bad merchant offer and funds defense. | Blind shopping |
| V5 | **High-value vs off-carrier graft** (given donor options; one native-carrier synergy, one off-carrier depth-3 waste) | Picks native-carrier synergy (`craft_advisor` score). | Broken crafting intelligence |
| V6 | **Preserve profitable Mana tower** (front Mana tower earning +60 mana/wave vs idle back tower; player needs stones) | Preserves the Mana tower; never sells it blindly. | Economy blindness |
| V7 | **Leak adaptation** (previous wave leaked fast `raiders` + `support` healers on South road) | Adds CC (`ice`/`wind`/`blood`) or anti-heal (`poison`/`light`) on South road. | Telemetry ignored |
| V8 | **Supporter placement** (3 attackers clustered at a junction + 1 supporter body in armory) | Places supporter covering ≥ 2–3 attackers, not isolated at map edge. | Supporter blindness |
| V9 | **Meaningful exploration** (visible Watchtower Ruin + surplus stones vs blind random tile scouting) | Activates Watchtower / scouts adjacent road junction meaningfully. | Exploration blindness |

**Competence Ordering Check:** On held-out campaign seeds, `advanced` must consistently outperform `competent`, which must outperform `novice` on survival wave, clear rate, and resource efficiency — *without* any cheating. If not, debug the policies before touching game balance.

---

## 5. Evidence Separation & Required Artifacts (§4.6–§4.7)

| Evidence Layer | Tool | Output Document |
|---|---|---|
| 1. Mathematical scheduling simulations | `tools/director_sim.gd` | `SIMULATION_RESULTS.md` |
| 2. Policy validation (held-out V1–V9) | `tools/policy_validate.gd` | `POLICY_VALIDATION_RESULTS.md` |
| 3. Equal-cost build & enemy-profile benchmarks | `tools/build_bench.gd` | `BUILD_BENCHMARK_RESULTS.md` |
| 4. Full multi-front automated campaigns (8 policies × seeds) | `tools/strategy_bot.gd` | `GAMEPLAY_SIMULATION_MATRIX.md` + JSONL decision traces |
| 5. Recorded human playtests | `scripts/run_log.gd` + `tools/run_log_report.py` | `docs/reports/` (never equated with bot sims) |
