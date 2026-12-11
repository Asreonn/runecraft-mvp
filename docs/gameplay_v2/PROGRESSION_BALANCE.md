# Progression-aware balance, economy and calibration (Gameplay V2, from 2026-12-02)

Labels: **[M]** measured (tool + artifact path), **[D]** derived from code/data, **[H]** hypothesis,
**[J]** subjective gameplay judgment. Decisions live in `docs/DECISIONS.md` (2026-12-02 ~16:30 entry).

## 0. Framing

**Correction to Stage G (verified by Claude):** Neon's 57-run matrix (§S5) used `new_runs_all_unlocked = true`
(`tools/strategy_bot.gd:47`): those bots had every rune family, G5 rune/body caps and all bodies — *fully unlocked
diagnostic accounts*, not fresh accounts. Their deaths at W10–13 therefore come from policy quality, not from a lack of
unlocks. The ~582-mana "G3→G4 cliff" is the bot buying a brand-new G4 rune (`_do_root_replace` → `buy_rune(family, 4)`)
instead of combining two owned G3 runes (combine fee only) [D].

A fresh account is expected to fail in Biome 1. Balance is judged on the trajectory over successive runs with
legitimate Grace/Specialization progression, per competence tier and strategy, on held-out seeds.

## 1. Tower-body economy

### 1.1 Rules verified in code [D]

- Price of the next body = `base × min(mult(n), max_mult) × rarity × BODY_GRADE_PRICE[g] × tower_body_price_mult`
  (`scripts/economy.gd` `tower_cost`, `scripts/game.gd` `body_price`). roads_v1: base 7, growth 1.26, cap 12, body
  discount 0.85. Rarity ×1 / 1.25 / 1.65 / 2.4 / 3.75; grade ×1 / 1.85 / 3.4 / 6.4 / 12.
- Grades come from binary same-grade combination (`rune_store.gd combine_armory`): G2 = 2, G3 = 4, G4 = 8, G5 = 16
  G1-equivalent bodies. Combining never advances the purchase counter (also with N15 Ancient Foundation; test
  `test_tower_price_model`). The counter is per map (a new map creates a new `Economy`).
- `buy_body` advances the counter by **one per body whatever its grade**: a merchant G3 body costs 3.4× the current
  G1 price and +1 on the counter, while building it from the shelf costs four escalating purchases and +4. Direct
  high-grade purchases are therefore much cheaper than combining once the counter is high [D]. Kept as is for now
  (merchant stock is limited and random); measured in the matrix before deciding.
- Until 2026-12-02 supporters shared the attacker counter; a split counter is now available as data.

### 1.2 Cumulative cost tables [D] (`python3 tools/tower_econ_calc.py`, common body, no curses/relics)

| model | 1st..8th G1 price | Σ8 | Σ16 | cap at buy # | G2 | G3 | G4 | G5 (from shelf, fresh counter) |
|---|---|---|---|---|---|---|---|---|
| exp 1.10 | 6, 7, 7, 8, 9, 10, 11, 12 | 70 | 219 | 27 | 13 | 28 | 70 | 219 |
| exp 1.15 | 6, 7, 8, 10, 11, 12, 14, 17 | 85 | 339 | 18 | 13 | 31 | 85 | 339 |
| exp 1.18 | 6, 7, 9, 11, 12, 14, 17, 19 | 95 | 442 | 16 | 13 | 33 | 95 | 442 |
| exp 1.20 | 6, 7, 9, 11, 13, 15, 18, 22 | 101 | 501 | 14 | 13 | 33 | 101 | 501 |
| exp 1.22 | 6, 8, 9, 12, 14, 17, 20, 24 | 110 | 553 | 13 | 14 | 35 | 110 | 553 |
| exp 1.26 (control) | 6, 8, 10, 12, 16, 19, 24, 30 | 125 | 632 | 11 | 14 | 36 | 125 | 632 |
| legacy 1.50 base 8 (pre-roads) | 7, 11, 16, 23, 34, 52, 78, 117 | 338 | 3887 | 11 | 18 | 57 | 338 | 3887 |
| piecewise 1.26→1.10 knee 4 | 6, 8, 10, 12, 16, 17, 18, 20 | 107 | 362 | 21 | 14 | 36 | 107 | 362 |
| piecewise 1.20→1.08 knee 6 | 6, 7, 9, 11, 13, 15, 18, 20 | 99 | 324 | 25 | 13 | 33 | 99 | 324 |
| linear +15%/buy | 6, 7, 8, 9, 10, 11, 12, 12 | 75 | 209 | 74 | 13 | 30 | 75 | 209 |
| linear +20%/buy | 6, 7, 9, 10, 12, 12, 13, 15 | 84 | 244 | 55 | 13 | 32 | 84 | 244 |

Plans (stones; bodies bought from the shelf in order; supporters last):

| model | 4×G2 att | 4×G3 att | 4 G3 att + 2 G2 sup | 1 G4 + 3 G2 att | 1 G5 att | 6 G3 att + 3 G3 sup |
|---|---|---|---|---|---|---|
| exp 1.10 | 70 | 219 | 348 | 171 | 219 | 1379 |
| exp 1.15 | 85 | 339 | 604 | 247 | 339 | 1756 |
| exp 1.18 | 95 | 442 | 730 | 309 | 442 | 1882 |
| exp 1.20 | 101 | 501 | 789 | 357 | 501 | 1941 |
| exp 1.22 | 110 | 553 | 841 | 409 | 553 | 1993 |
| exp 1.26 (control) | 125 | 632 | 920 | 488 | 632 | 2072 |
| piecewise 1.20→1.08 knee 6 | 99 | 324 | 500 | 254 | 324 | 1601 |
| linear +15%/buy | 75 | 209 | 298 | 170 | 209 | 792 |

Split counters, plan "4 G3 attackers + 2 G2 supporters": control 920 → 668 split; exp 1.18 730 → 475.

Observations [D]: with exp growth the cap (12×) binds from purchase 11 (1.26) — any G4/G5 tower built from the shelf
reaches it, so Neon's "cap never binds" (≤ 8 purchases on map 1) does not hold for developed accounts. Under exp
growth the 16-body total is dominated by the cap; piecewise/linear functions keep later bodies affordable without
cheapening the first few. Stone income per wave (needed to turn these into waves of saving) comes from the C1
telemetry (§4).

## 2. Rune economy — historical human runs vs current [M]

Source: the user's run logs (`~/.local/share/godot/app_userdata/RuneCraft MVP/logs/run_2026-11-30_*`, pre-roads
single-route system with the old 1.50 tower growth).
- Run seed 66425: G2 at W1–3, **G3 fire at W4**, **G4 electric at W8** (eight electric G1 combined at W8 with ~800 mana
  available), 2 towers; stones accumulated unspent (105 at W9, 142 at W10) — the 3rd body would have cost 20+.
- Run seed 24562 (W19–W24): **G5 ice (W20) and G5 poison (W23)**, G4 fire; mana 1,628 → 2,510 before the W20 spend; only
  3 towers while holding 419–577 unspent stones (4th–7th sentinel cost 63 / 93 / 140 / 210 stones).
So the experience the user liked had G4 by ~W8 and G5 in the late twenties waves, with very few towers and stones
piling up because bodies were too expensive — consistent with the user's complaint.
Current-system prices [D] (`spec.economy`: G1 40 mana default / 60 summon families, growth 1.09 per purchase of that
rune capped ×2.5, counter halves per cleared wave; combine fee 10 × input grade):

| path (default family, fresh counter) | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|
| from G1 purchases + combine fees | 94 | 224 | 552 | 1,464 |
| summon families (base 60) | 135 | 314 | 772 | 2,064 |
| **upgrade an owned root one grade** (buy the second rune of that grade + one combine fee) | 50 | 104 | **254–328** | 584–~800 |

**The ~555–585 mana "G3→G4 cliff" is not the price of upgrading a G3 root.** It is the full price of a brand-new G4
(552 at k = 0 plus the root craft fee 30 = 582), which the Stage G bot bought instead of combining its owned G3 with a
second G3 (254 at k = 0, 328 right after buying four copies) [D; bot path verified in `tools/strategy_bot.gd`
`_do_root_replace`]. Classification per the user's list: inefficient bot purchasing + failure to reuse owned runes —
not excessive pricing, not an intentional threshold. Rune prices stay unchanged until the improved policies are measured.

Historical vs current mana [M, human logs]: the pre-roads run (seed 66425) had 43 / 83 / 148 / 262 / 331 / 572 / 500 /
807 mana at the start of waves 1–8 with **passive time-based mana** (removed in Gameplay V2: mana now comes from kills
and wave clears only). That passive income is why G4 at W8 was easy then. Current per-wave income and the wave at which
bots reach G3/G4/G5 come from the progression queue (`tests/artifacts/progression/q*`, analysed in §3–§4). [H] If
improved bots still cannot reach G4 within map 1 on developed accounts, the lever to test first is mana income per
wave (kill/clear rewards), not the rune price curve.

## 3. Progression (Grace / Specialization)

### 3.1 XP pace vs the V2 campaign — likely grind problem [D + pilot M]

The level curve (`data/meta/progression_v1.json`: 1 XP per kill, xp_to_next(L) = 37.63·L, 84 Grace points) was
calibrated with `tools/meta/level_sim.py` on the **pre-V2 campaign: ~1,965 kills per run for a novice, ~5,000 average**.
C1's pilot V2 run (fresh account, competent adaptive generalist, held-out seed 73013) died at map-1 wave 13 with
**99 kills → 99 XP → 1 Grace point** (`work/progression_sim/.../heldout_comparison`). Runs needed per Grace budget:

| XP per run | 3 pts | 5 pts | 10 pts | 20 pts | 40 pts | all 84 |
|---:|---:|---:|---:|---:|---:|---:|
| 100 (V2 pilot, map-1 death) | 2.3 | 5.7 | 20.7 | 79 | 309 | 1,343 |
| 400 | 0.6 | 1.4 | 5.2 | 20 | 77 | 336 |
| 2,000 (pre-V2 calibration) | 0.1 | 0.3 | 1.0 | 4.0 | 15 | 67 |

[H] Gameplay V2 cut the kills per run by roughly 20× (camp armies, 15-wave maps) without re-scaling the XP curve, so
a fresh account would need ~20 runs for its first 10 Grace points — a mandatory grind, the opposite of the spec. The
persistent queue (q1) measures the real XP per run as accounts improve; if it confirms ≪ 1,000 XP per early run, the
fix is to re-scale XP per kill / per wave clear / per camp (not the difficulty), keeping "fast deliberate loss" below
real play (q1 includes that control).

### 3.2 Trajectories — Phase 1 (C1, report `reports/PROGRESSION_SIM_C1_PHASE1.md`, tables `sim/progression_phase1/`)

- **Correction to 3.1 [M]:** with real persistent play (main-tree queue q1, seed 73013, competent generalist, 8 spending
  directions × 20 runs) every direction reached **10 earned Grace points at run 13–14**, faster than the ~21 runs
  estimated from a flat 100 XP/run; XP per run grows as the account improves (active q1 median 172 XP). First runs gave
  ~10 XP because the pre-revision bot died at wave 5 (opening stone lock, fixed afterwards).
- **Plateau [M]:** 163 active q1 runs → 129 reached biome 2, **0 reached biome 3, 0 completions**; stagnation streaks
  of 6–16 runs. Spending direction changed little (all end at 2/19–2/21). [H] Persistent progression is currently too
  weak to lift a competent bot beyond biome 2 within 20 runs; whether a human or the revised bot does better is open.
- **Deliberate fast loss [M]:** single-G1 early-loss control: 4 XP, 173 XP per gameplay hour vs ~1,050 for real play —
  losing on purpose is not an efficient progression path.
- **Policy > account [M]:** on held-out seeds 73121/73177/73237 the revised advanced generalist completed 20–21 waves
  vs 11–12 for the legacy bot (biome 1 → 2, XP 80–114 → 146–192), for both fresh and developing/grades accounts;
  the developing account added only 0 / 0 / 1 waves over fresh. Competent ≈ advanced on fresh accounts.

### 3.3 Account-state matrix with the revised bot (q2, 72 runs, held-out seeds 73121/73177/73237) [M]

| account | median waves | biome reached | towers at death | supporters | bodies | families |
|---|---|---|---|---|---|---|
| fresh/balanced | 20 | 1–2 | 5 | 0 | 2 | 4 |
| developing/balanced | 21 | 2 | 3 | 0 | 2 | 5 |
| fully_developed/balanced | 20–21 | 2 | 4.5 | 0 | 2 | 10 |
| advanced/grades | 21 | 2 | 3 | 0 | 2 | 10 |

Every account state, fresh to fully developed, stops at biome 2 waves 6–8 (no campaign completion). The bots enter
biome 2 with **3–5 towers and 15–30 unspent stones**, use **2 body types and 0 supporters** (the support_architect
policy places none — a policy defect, recorded for C1), and a developed account spreads over up to 10 families without
gaining power. [H] The flat result is mostly bot use of unlocks + the tower economy (body count capped by price growth),
not proof that progression is worthless; the price variants (q4b) and a supporter-policy fix come before any change
to the threat/HP curve. Biome 2 doubles HP (`hp_curve.map_mult` [1, 2, 4]) — a genuine step to re-check after q4b.

### 3.4 New level curve, price variants and the biome-2 wall (3 Dec) [M → D]
- **q1c (new curve a = 3.763, persistent 20 runs × 4 spending directions, seed 73013) [M]:** run 1 dies in biome 1 W14
  (7 Grace points), runs 2–20 all reach biome 2 and stall at 19–26 waves; Grace points per run fall 4 → 1 as the linear
  curve outgrows the flat ~150 XP/run; no direction reaches biome 3. The curve change alone does not end the plateau.
- **q4b (12 price variants × 3 accounts × 2 policies × 3 seeds = 216 runs, revised bot) [M]:** bodies bought per map
  10.4 (1.26 control) → 13–17 (1.10–1.20, linear 15 %); biome 2 reached 12/18 (control) vs 15–18/18; g118 + split
  counters: 16/18, supporters on board 1.7 (control 0.3), max stone price 44 (57). Outpost relic chance 15/25 %: no
  effect (no outpost destroyed). Every variant dies in biome 2 W6–8.
- **q5 (biome-2 HP map_mult ×2 / ×1.6 / ×1.4 with g118 split, fresh / advanced / fully developed, 3 seeds) [M]:**
  median death 21 → 21 → 22 waves; 0/36 runs reach biome 3; fully developed accounts end where fresh ones do.
- **Decision (Claude, reversible) [D]:** `camps_v2.economy.tower_price = exp 1.18, split counters`; biome-2 HP stays
  ×2 (insensitive); outpost relic chance unchanged. **Diagnosis [H]:** the wall is the bot's biome-2 board — 4–5 towers
  after the board reset and 55/237 biome-2 deaths where the most-damaging front never got a tower — and meta unlocks
  that the bot does not turn into board power. Next: bot front coverage + use of unlocked content, then re-measure;
  only then the threat curve.

## 4. Player policies and decision traces [M]

Root cause of the idle-currency deaths (583.5 mana / 53 stones, 1,034.5 mana, 0 scouting): in all three reproduced
cases the first chosen graft was rejected at execution and the legacy loop then **ended the preparation** (`legacy_action_rejected_aborted_prep`);
the legacy executor also read the emptied tower slot after removing a root. The revised policies use one shared
candidate planner (fronts, bodies + combining, supporters, visible scouting, merchants, artifacts; runes compare
owned runes, combine fees, socketed same-grade combines, direct buys and Mode C), log every candidate/score/rejection
(`decisions.jsonl`), keep a third-front reserve in the opening, and upgrade G3→G4 by combining (bot G4 at biome-1 wave
8–9 for 254–289 mana, matching the human logs' W8). Idle classes at stop with ≥ 120 mana or ≥ 16 stones: revised
`no_legal_candidate` 56, `available_below_threshold` 8; legacy `skipped_positive_candidate` 19, `rejected_aborted_prep` 7.

## 5. Artifact access and timing [M, q1 pre-revision bot]

153/163 active runs saw ≥ 1 artifact offer; first offer median at global wave 12; earliest acquisition biome 1 wave 6;
sources boss 360 / boss_final 119 / caravan 14 offers. (Stage G's 47/48 artifact-free runs were a bot effect: no
scouting, no camp kills.) Outpost relic variants could not trigger in Phase 1 (no outposts destroyed) → q4b.

## 6. Water graft completion [pending C2 `work/water_grafts`]

## 7. Controlled before/after and full three-biome campaign

Price variants on the pre-revision bot (q4, 2–3 pairs each): 1.26 → 1.10 / 1.15 / 1.18 / 1.20 / piecewise / linear
gave +14–17 waves and +4 artifacts median, 1.22 +9 — **inflated by that bot's opening stone lock at 1.26** (it died at
wave 5); not used for a decision. Split counters and outpost relics showed 0 effect because no supporter was placed
and no outpost destroyed. Re-measured with the revised bot and supporter / developed profiles in **q4b** (running).

## 7b. Director metrics under the final champion rule [M]

`tools/director_sim.gd --seeds 10000` per map (2026-12-02 20:02, real `wave_director.gd` with first-leak rout; raw
`docs/gameplay_v2/sim/director_30k_final_rule_{summary.json,histograms.csv}`). 0 deadlocks, 0 rule violations,
0 wrong attack counts, 0 avoidable repeats on all maps; schedule invariants identical to S3 (same-road merges
11,785 / 14,193 / 15,168; min front activity 26.7 % / 40 % / 37.5 %). With the final rule a champion leak no longer adds
retry waves: campaign length is exactly 15 / 15 / 16 waves on every seed (S3 with retries: median 16 / 16 / 17, max 19 / 19 / 20).
Under the probe's assumed 20 % final-attack leak rate, routed camps per map: median 1–2 (map 1: 0 = 16.9 %, 1 = 33.7 %,
2 = 29.4 %, ≥3 = 20.1 %). Real leak rates come from the bot matrix.

## 8. Remaining human playtest questions [J]

Only a human can answer these; bots measure reach, not feel.
1. **First runs.** After 2–3 fresh-account runs, does each loss teach something concrete (where it leaked, what to buy
   next), or does it feel like a wall? Is ~1 Grace point per early run (≈100 XP) felt as progress?
2. **Tower investment.** With the chosen price curve, does a 3rd–6th body still feel like a real decision (expand to a new
   front vs. upgrade the old tower), and do supporters feel worth a slot?
3. **Rune crafting.** Is upgrading an owned G3 root to G4 (≈250–330 mana) reachable at a satisfying moment? Does the run
   still produce the "my G4/G5 build" moments the old version had, now without passive mana?
4. **Champions.** Is the first-leak rout (heavy castle damage, no reward) readable before it happens — do players see the
   champion coming and know which front to reinforce?
5. **Artifacts.** Do early runs offer at least one interesting artifact decision (camp, cave, caravan, relic dealer,
   Royal Offer), and does Trade Favour (N18) feel like an exploration reward?
6. **Tutorial.** Is any step unclear, too slow or too wordy? Does the first-sighting cinematic help, or interrupt (once
   per kind; it can be turned off)? Is the 6-wave tutorial world long enough for free play?
7. **Water.** Is Hydrostatic Head readable in play (does the player notice head building up and the decompression
   splash), and does Water feel useful both alone and as a graft?
8. **Pacing.** Manual wave starts with unlimited preparation — does map 1 drag between waves once the defence is set?
