> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/GAMEPLAY_SIMULATION_MATRIX.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Gameplay V2 — Automated Campaign Simulation Matrix (`GAMEPLAY_SIMULATION_MATRIX.md`)

Status: `[Measured — Stage D1 Initial Stage C Matrix (pre-Stage D2 Economy/Difficulty Calibration)]`
Tool: `tools/strategy_bot.gd` (fair `PlayerObservation`, Model A prep-only actions, live Godot `roads_v1` + `director_v1` runtime).
Raw per-run JSON summaries & JSONL decision traces: `tests/artifacts/policy_runs/`.

---

## 1. Pre-Calibration Competence Ordering Check (`adaptive_generalist`, Map 1, `roads_v1 = 1`)

| Tier | Seed | Outcome | Waves | Towers | Grafts | Distinct Families | Notes |
|---|---:|---|---:|---:|---:|---:|---|
| `novice` | 7 | `castle_lost` | 7 | 1 | 0 | 1 | Single-front blind; naive Wave-1 spend stone-locks Front #2 |
| `novice` | 11 | `castle_lost` | 6 | 1 | 0 | 1 | Single-front blind |
| `novice` | 19 | `castle_lost` | 7 | 1 | 0 | 1 | Single-front blind |
| `competent` | 7 | `castle_lost` | 7 | 2 | 4 | 3 | Covers 2 fronts & grafts cleanly, stone-locked from Front #3 |
| `competent` | 11 | `castle_lost` | 7 | 2 | 7 | 3 | Covers 2 fronts & grafts cleanly, stone-locked from Front #3 |
| `competent` | 19 | `castle_lost` | 7 | 3 | 6 | 7 | Reaches 3 towers via extra stone drops |
| `advanced` | 7 | `castle_lost` | 7 | 2 | 4 | 3 | Same stone bottleneck prevents Front #3 tower |
| `advanced` | 11 | `castle_lost` | 7 | 2 | 7 | 3 | Ends with 254 mana, 16 stones (short of Tower #3 cost) |
| `advanced` | 19 | `castle_lost` | 7 | 3 | 6 | 7 | Multi-front pressure + pre-V2 HP scaling wall at Wave 6–7 |

---

## 2. Pre-Calibration 8-Policy Diversity Matrix (`tier = advanced`, Seed 11, Map 1)

| Policy | Outcome | Waves | Towers | Grafts | Distinct Families | Observed Strategic Differentiation |
|---|---|---:|---:|---:|---:|---|
| `concentrated_builder` | `castle_lost` | 7 | 2 | 4 | 4 | Fewer grafts, favors direct grade & anchor scaling |
| `multi_front_defender` | `castle_lost` | 7 | 2 | 5 | 5 | Prioritizes covering open fronts immediately when stones permit |
| `mechanic_crafter` | `castle_lost` | 7 | 2 | 8 | 5 | Heavy carrier-matched grafting (8 grafts by Wave 7) |
| `economy_specialist` | `castle_lost` | 7 | 2 | 9 | 5 | Opens Mana engine + highest mana turnover (9 grafts), still stone-locked without Mint Licence |
| **`explorer`** | `castle_lost` | **8** | **3** | **10** | **7** | **Highest survival wave (8) — POI/exploration stone rewards unlock Tower #3 on Front #3!** |
| `artifact_adapter` | `castle_lost` | 7 | 2 | 5 | 5 | Adapts family choices cleanly as relics arrive |
| `support_architect` | `castle_lost` | 7 | 2 | 5 | 5 | Places supporters once attacker cluster & stones allow |
| `adaptive_generalist` | `castle_lost` | 7 | 2 | 7 | 3 | Responds to post-wave leaks and observed enemy kinds |

---

## 3. Root-Cause Diagnosis (Input to Stage D2 Calibration)

1. **Multi-Front Stone Bottleneck (Primary Finding):**
   - Current pre-V2 economy (`20` starting stones, `×1.5` tower cost growth) lets a player buy **2 towers** (`7 + 11 = 18 stones`) but prices Tower #3 at `~17–22 stones`.
   - On a **3-hostile-road** `roads_v1` map where parallel fronts begin at Wave 3, **all 7 non-explorer policies remain stuck at 2 towers through Wave 7**, leaving the 3rd hostile road completely undefended even while holding `250–1,000+` unspent mana!
   - `explorer` reaching **Wave 8** purely because POI stone rewards unlocked Tower #3 confirms the diagnosis directly.
2. **Stage D2 Action Items (Before Finalizing Any V2 Balance Numbers):**
   - Calibrate multi-front stone income / `tower_cost_growth` (and test **Mint Licence** mana→stone conversion in Stage E) so players can reliably field **3 front defenders by Waves 3–5** without trivializing stone scarcity.
   - Calibrate Wave 1–15 threat & HP scaling curves (linear / bounded-exponential / piecewise) on `director_v1` so `advanced` policies clear Map 1 reliably while `novice` trails significantly (verified competence separation).
   - Run dedicated **champion double-leak rout exploit tests** alongside Stage D2 calibration.
