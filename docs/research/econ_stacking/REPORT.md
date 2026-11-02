# RuneCraft economy and status measurements

Commit **5065a12c7e3afd63c90af3e1e395711dc87101c0**, Godot **4.7.2.stable.arch_linux.ed1daf0bf**. Measurement only: no tracked game source, rule or number changed. Date: 2026-10-31.

## Method and coverage

- **108 complete eight-wave runs**: A = 36 (seeds **3, 17, 42** × 3 placements × none/G1/G3/G5); B = 72 (the same seeds × 6 recipes × 1/2/4/6 carrying towers). Every run cleared wave 8; no truncated/lost run is averaged in.
- Full production `game.gd`, towers, combat, summons, projectile timing, VFX and wave loop at `--headless --fixed-fps 60`, simulation speed 3×. External subclasses only call `super` and accumulate observations. No scripted purchases/upgrades during waves; test runes/builds are fixtures. This measures production income, **not net return after acquiring high-grade grafts**.
- A/B support towers are Fire G3 / Ice G3 / Electric G3 near path indices 30% / 55% / 80%. Variant anchors are 8% / 50% / 92%. Candidate cells must be ≤√2 cells from the path; ties are deterministic. Raw files record cell, path index, level, range, full recipe and compiler output. Support positions stay fixed across variants on each seed. These placements differ from the historical probe.
- B carriers occupy the nearest free cells around the front anchor; the two-carrier pairs are truly adjacent: seed 3 `(4,5)/(4,4)`, seed 17 `(1,2)/(1,3)`, seed 42 `(3,8)/(3,9)`. Towers 0–2 are support, carriers start at id 3.
- Separate **96 controlled density fixtures**, **126 isolated status cases**, caps/attribution/recipe-width probes and actual shop operations. Fixture enemies use high HP to prevent overkill and vary input density; production spec/handlers remain unchanged. Fixtures are explicitly separate from the eight-wave game runs.
- `rune_mana` = siphon + marks. `total_mana` also includes passive +3/s, +2/kill and early-call bonuses (20 + 7×15 = 125); G5 crystals are **stones**, separately recorded. Damage is actual HP removed, excluding overkill. Per-wave rune income, duration, damage, kills and per-tower income are in every raw A/B JSON.
- Calibration of the original `--econ mana3 --front --seed 3 --waves 8` reproduced **688.7 rune mana / 2466.7 total**, HP **17**, matching the historical rounded 689 / 2467 / HP 17. See `results/builtin_calibration.json` and its stdout log.

## A. Placement and grade

Means over the three seeds; HP lists are **seed 3 / 17 / 42**. Percent is the mean of each seed's total-mana change versus its matched none control. A shorter clear loses some passive income, so total-mana gain need not equal rune income.

| Placement | Rune | Rune mana | Total mana | vs none | Castle HP (3/17/42) | Damage |
|---|---|---|---|---|---|---|
| front | none | 0.0 | 2,055.8 | +0.0% | 15/18/16 | 5,101.6 |
| front | mana1 | 479.0 | 2,463.0 | +19.8% | 18/19/16 | 5,164.6 |
| front | mana3 | 1,307.4 | 3,196.5 | +55.4% | 19/19/17 | 5,201.1 |
| front | mana5 | 2,414.5 | 4,067.4 | +97.7% | 20/20/20 | 5,231.7 |
| middle | none | 0.0 | 2,055.8 | +0.0% | 15/18/16 | 5,101.6 |
| middle | mana1 | 266.6 | 2,269.3 | +10.5% | 17/19/17 | 5,163.8 |
| middle | mana3 | 766.5 | 2,700.8 | +31.8% | 19/20/18 | 5,205.5 |
| middle | mana5 | 1,255.1 | 3,091.0 | +51.0% | 20/20/20 | 5,231.7 |
| back | none | 0.0 | 2,055.8 | +0.0% | 15/18/16 | 5,101.6 |
| back | mana1 | 95.4 | 2,138.9 | +4.0% | 18/19/18 | 5,182.9 |
| back | mana3 | 259.2 | 2,280.4 | +10.9% | 19/20/20 | 5,228.9 |
| back | mana5 | 381.7 | 2,365.6 | +15.1% | 20/20/20 | 5,231.7 |

Rune mana per wave (three-seed means):

| Placement + rune | W1 | W2 | W3 | W4 | W5 | W6 | W7 | W8 |
|---|---|---|---|---|---|---|---|---|
| front mana1 | 28.0 | 31.6 | 53.8 | 58.0 | 86.4 | 68.9 | 75.4 | 76.9 |
| front mana3 | 59.2 | 80.4 | 124.2 | 144.9 | 259.5 | 191.3 | 220.2 | 227.6 |
| front mana5 | 85.5 | 104.4 | 199.2 | 253.7 | 499.8 | 371.2 | 426.3 | 474.4 |
| middle mana1 | 0.0 | 0.0 | 0.0 | 8.7 | 67.2 | 49.2 | 66.3 | 75.2 |
| middle mana3 | 0.0 | 0.0 | 0.0 | 20.4 | 176.6 | 134.7 | 195.8 | 238.9 |
| middle mana5 | 0.0 | 0.0 | 0.0 | 29.4 | 247.2 | 222.4 | 341.2 | 414.9 |
| back mana1 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 2.5 | 26.3 | 66.6 |
| back mana3 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 6.4 | 76.1 | 176.7 |
| back mana5 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 9.6 | 112.6 | 259.5 |

Every seed-level number and percent is in `results/summary.json` → `A`; full precision and time denominators are in the individual `A_*.json` files. The front/back G3 income ratio is **5.04×** in this layout.

## B. Multiple Mana nodes and carriers

Eight-wave rune mana, means over seeds 3/17/42. `N=2 credit` is mean income of carrier ids **3 / 4**, not income divided equally after the fact. All per-tower and per-node totals for N=1/2/4/6 are retained in `summary.json` and each raw B file.

| Recipe | N=1 | N=2 | N=4 | N=6 | N=2 credit (3 / 4) | N6 / N1 |
|---|---|---|---|---|---|---|
| Mana G3 | 1,307.4 | 2,324.8 | 3,431.6 | 3,834.0 | 1134.2 / 1190.6 | 2.93× |
| Fire G3 + 2 Mana G3 | 2,307.6 | 3,511.8 | 4,060.6 | 4,125.7 | 1574.8 / 1937.0 | 1.79× |
| Fire→Electric chain→Mana | 255.2 | 341.5 | 356.1 | 355.9 | 163.3 / 178.2 | 1.39× |
| Fire G4 trail→Mana | 729.7 | 783.4 | 637.2 | 588.0 | 418.3 / 365.0 | 0.81× |
| Volcano G3 lava_blob→Mana | 1,007.1 | 1,359.3 | 1,486.3 | 1,488.8 | 644.0 / 715.3 | 1.48× |
| Hive G3 beetle_bite→Mana | 1,495.4 | 1,704.8 | 1,829.3 | 1,843.9 | 873.0 / 831.9 | 1.23× |

Exact recipes: `mana3`; `fire3{fire_hit:[mana3,mana3]}`; `fire3{fire_hit:[electric3{chain:[mana3]}]}`; `fire4{fire_trail:[mana3]}`; `volcano3{lava_blob:[mana3]}`; `hive3{beetle_bite:[mana3]}`.

**Naming gaps:** `fire4{burning_ground:[mana3]}` and `volcano3{lava_shot:[mana3]}` are rejected as unknown abilities in this commit (errors saved in `micro.json`). The measured alternatives are the existing **burn trail field** and **lava_blob**. The requested nonexistent recipes themselves have no runtime result. The trail is generated by movement of a burned enemy; it is not a newly invented Fire ground ability.

Growth across waves, N=1 rune mana (means):

| Recipe | W1 | W2 | W3 | W4 | W5 | W6 | W7 | W8 |
|---|---|---|---|---|---|---|---|---|
| Mana G3 | 59.2 | 80.4 | 124.2 | 144.9 | 259.5 | 191.3 | 220.2 | 227.6 |
| Fire G3 + 2 Mana G3 | 85.9 | 109.2 | 198.1 | 238.2 | 492.3 | 348.8 | 417.7 | 417.4 |
| Fire→Electric chain→Mana | 7.9 | 10.5 | 11.7 | 22.5 | 30.2 | 43.5 | 57.2 | 71.7 |
| Fire G4 trail→Mana | 9.0 | 14.5 | 39.0 | 50.4 | 142.3 | 113.8 | 169.8 | 190.8 |
| Volcano G3 lava_blob→Mana | 32.7 | 47.3 | 78.6 | 95.2 | 181.5 | 147.3 | 197.2 | 227.2 |
| Hive G3 beetle_bite→Mana | 38.4 | 52.1 | 92.6 | 119.0 | 289.5 | 226.0 | 303.6 | 374.3 |

| N=1 recipe | W8 / W1 rune mana | W8 / W1 HP damage | W1 mana / HP damage | W8 mana / HP damage |
|---|---|---|---|---|
| Mana G3 | 3.84× | 12.65× | 0.529 | 0.161 |
| Fire G3 + 2 Mana G3 | 4.86× | 12.92× | 0.767 | 0.288 |
| Fire→Electric chain→Mana | 9.07× | 12.92× | 0.071 | 0.050 |
| Fire G4 trail→Mana | 21.19× | 12.92× | 0.080 | 0.132 |
| Volcano G3 lava_blob→Mana | 6.95× | 12.92× | 0.292 | 0.157 |
| Hive G3 beetle_bite→Mana | 9.75× | 12.92× | 0.343 | 0.259 |

Some recipes grow faster than the wave index (nested chain, trail and hive exceed 8× from W1 to W8). This is **input/exposure growth**, not demonstrated economic compounding: each wave increases base enemy HP ×1.22 and the enemy count grows; longer-lived targets also unlock more ticks, jumps and trail cells. In this experiment the tower tree never grows and earned mana is never reinvested. Damage-normalized yield separates this from a resource feedback loop; trail yield does rise as enemies survive longer. Eight waves alone do not prove asymptotic stability.

Fixed recipes are sublinear from 1 to 6 towers in the eight-wave runs: the finite enemy HP pool is shared and faster kills remove mark/field time. Burn ownership also prevents every identical Fire carrier from creating its own trail. This is a design/ownership effect, not a lost arithmetic sum.

### Density and duration controls

Seed 3, 20 simulated seconds, no support towers, high-HP normal enemies, base speed 0.06; positions and field crossings use the real map/curve. Game and VFX are manually stepped in production order, dt=0.05. These are throughput controls, not ordinary waves. Income per carrier and four 5-second windows are in `density.json`.

| Recipe | 1 tower, E=1 | E=4 | E=16 | E=64 | 6 towers, E=64 |
|---|---|---|---|---|---|
| Mana G3 | 92.5 | 92.5 | 92.5 | 92.5 | 567.9 |
| Fire G3 + 2 Mana G3 | 198.4 | 198.5 | 199.0 | 200.9 | 1,177.9 |
| Fire→Electric chain→Mana | 0.0 | 60.0 | 60.0 | 62.2 | 297.0 |
| Fire G4 trail→Mana | 10.2 | 16.3 | 31.1 | 51.9 | 66.1 |
| Volcano G3 lava_blob→Mana | 65.5 | 233.5 | 459.7 | 508.2 | 3,043.0 |
| Hive G3 beetle_bite→Mana | 161.2 | 167.5 | 167.5 | 167.5 | 1,007.9 |

The chain has zero income with one enemy because it has no jump recipient. Area/field income rises with available targets and then throughput/caps limit it. A few two-tower fixtures are mildly superlinear (largest normalized uplift: **4.62% above 2×**, Mana G3, E≥4), consistent with shared marks/timing (inference from the handlers); this is finite synergy, not an accelerating feedback loop. The largest enemy-count multiplier from E=1 to 64 for a nonzero N=1 baseline is **7.76×**, below 64×. Twenty-second windows have no resource reinvestment, so the test cannot establish late-game purchasing balance.

The Mana limits are **soft**, not hard ceilings: for requests X in one second, income is `min(X,C) + 0.25 max(0,X-C)`. Requesting 12 yields **4.875 / 6 / 7.5 / 9 / 11.25** at G1–G5. Two requests from siphon+mark share one node's bucket; the same recipe on another tower gets a separate bucket; buckets reset at integer simulation seconds (`extra.json`). See [scripts/economy.gd:72](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/economy.gd#L72) and [scripts/combat.gd:101](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L101).

### Additional exploit risk: unbounded recipe width

**A blanket “no runaway” claim would be incorrect.** An extra production-compiler/runtime test widened one Fire G3 `fire_hit` from 1 to 64 Mana G3 donors, one hit on one high-HP enemy, no preexisting mark:

| Mana G3 donors | HP damage | Rune mana | Mana per donor |
|---|---|---|---|
| 1 | 19.0 | 7.0 | 7.0 |
| 2 | 22.5 | 14.9 | 7.5 |
| 4 | 25.1 | 31.2 | 7.8 |
| 6 | 26.9 | 48.2 | 8.0 |
| 16 | 35.6 | 146.8 | 9.2 |
| 32 | 49.6 | 352.4 | 11.0 |
| 64 | 77.6 | 940.1 | 14.7 |

From the fourth same-element donor onward, the Damage multiplier stays at 0.125. For n≥3, `D(n)=21.625+0.875n`. Every donor siphons **the whole event's** D at 0.525, into a separate C=6 bucket. Thus `M(n)=n×(4.5+0.13125D(n)) = 7.33828125n + 0.11484375n²` for this first-hit fixture. This is a **measured superlinear recipe-width risk** (64 donors give 134.4× the one-donor mana), not an infinite event recursion or a demonstrated profitable acquisition loop. The 16-application/2-generation budget bounds propagation, not the number of sibling ops inside one payload. It arises at [scripts/rune_lib.gd:360](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/rune_lib.gd#L360) (minimum sibling multiplier), [scripts/combat.gd:93](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L93) (each siphon converts aggregate event damage), and [scripts/economy.gd:81](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/economy.gd#L81) (25% excess). This task does not change these rules.

## C. Shop loops

Actual `buy_rune`, `combine`, `try_build` and `sell_tower` calls, paused game. Purchase counts are independent per rune; amounts are rounded integers. Cap reached on purchase **9** (k=8 before the buy).

| Rune | Prices paid, purchases 1–20 | After successive cleared waves, k:price |
|---|---|---|
| mana | 40, 46, 53, 61, 70, 80, 93, 106, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120 | 10.0:120, 5.0:80, 2.0:53, 1.0:46, 0:40, 0:40 |
| volcano | 60, 69, 79, 91, 105, 121, 139, 160, 180, 180, 180, 180, 180, 180, 180, 180, 180, 180, 180, 180 | 10.0:180, 5.0:121, 2.0:79, 1.0:69, 0:60, 0:60 |

Six towers cost **4, 5, 6, 8, 10, 12** (45 stones total):

| Sale order | Refunds in sale order | Total refund | Net loss |
|---|---|---|---|
| oldest_first | 2, 2, 3, 3, 2, 2 | 14 | 31 |
| newest_first | 6, 5, 4, 3, 2, 2 | 22 | 23 |

- Ten build/sell cycles at zero owned towers each paid 4 and refunded 2: **20 stones lost**, no profit. A further **448** count/paid refund fixtures (owned=1…64; paid=0/1/4/5/12/100/100000) passed. Analytically `refund=floor(0.5 min(paid,rebuild)) < rebuild` for positive rebuild, so every sell→rebuy loses stones; build→sell cannot increase wealth. Oldest/newest changes losses, not the sign.
- Buy Mana G1 twice (40+46), combine (10), socket and sell the chassis: **96 mana spent**, **0 mana returned**, **2 stones refunded**, the **Mana G2 is returned intact to inventory**. No rune-sale API exists; UI/source search found only tower sale. A tower's rune value is not included in its refund.
- Poor/full-inventory purchase failures did not charge or increment purchase count. No shop profit exploit was found in these operations. Inventory overflow, save/load manipulation and huge numeric-overflow counts are outside this measurement.
- Code: [scripts/economy.gd:28](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/economy.gd#L28), [scripts/economy.gd:41](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/economy.gd#L41), [scripts/economy.gd:57](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/economy.gd#L57), [scripts/game.gd:683](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/game.gd#L683), [scripts/game.gd:876](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/game.gd#L876), [scripts/rune_store.gd:99](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/rune_store.gd#L99).

## D. Same-status behavior and credit

Controlled isolated status applications on one high-HP enemy: A at t=0, B at t=0.5; dt=1/60, ten seconds total. Only the named compiled status is applied (host direct damage and unrelated native effects excluded). This makes the status rule measurable without projectile/kill interference. Bleed moves at 0.5 tiles/s. Wet/shred/blind/lit/mark receive five fixed 10-damage test strikes at t=.75/1.75/2.75/3.75/4.75; shred uses armor=.4, the other fixtures armor=0. Independent values below are **analytically computed**, not a modified game run.

Each `pair / independent` cell compares the current runtime against one independent status per application with its own duration/tick clock/source. Utility independent rule: slow factors multiply (floor 0.2), wet multipliers multiply, shred adds, lit multiplies, each mark pays; blind has no implemented combat consequence. These are explicitly hypothetical rules, not current mechanics.

| Status | One A alone | Identical pair / independent | Identical tick events | Different grade pair / independent | Different hosts pair / independent |
|---|---|---|---|---|---|
| burn | 9.000 | 9.000 / 18.000 | 3 | 16.500 / 16.500 | 12.600 / 12.600 |
| poison | 28.000 | 42.000 / 56.000 | 4 | 50.000 / 50.000 | 39.200 / 39.200 |
| slow | 0.000 | 0.000 / 0.000 | 0 | 0.000 / 0.000 | 0.000 / 0.000 |
| cold | 0.000 | 0.000 / 0.000 | 0 | 0.000 / 0.000 | 0.000 / 0.000 |
| bleed | 15.000 | 20.625 / 30.000 | 0 | 26.000 / 26.000 | 21.000 / 21.000 |
| wet | 65.000 | 65.000 / 87.500 | 0 | 65.000 / 87.500 | 65.000 / 87.500 |
| shred | 33.600 | 33.600 / 37.200 | 0 | 36.000 / 36.000 | 36.120 / 36.120 |
| blind | 50.000 | 50.000 / 50.000 | 0 | 50.000 / 50.000 | 50.000 / 50.000 |
| mana_mark | 50.000 | 50.000 / 50.000 | 0 | 50.000 / 50.000 | 50.000 / 50.000 |
| lit | 54.500 | 54.500 / 59.675 | 0 | — | 58.138 / 58.138 |

`One A` and all table values are total HP damage in the fixture; the utility rows' damage comes from the fixed test attacker (tower 9), **not the status applying tower**. Damage-credit sums conserve HP removed. Mana marks change income, not HP damage. `lit` (Light G5 amplification) was measured as an extra status; there is no `heat` status, and no different-grade `lit` because only G5 applies it.

### Duration, strength, tick and ownership rules

- **Identity:** key = `status|op.uid`, with **no tower id** ([scripts/combat.gd:184](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L184)). Compiler UID includes node path, rune id and grade ([scripts/rune_lib.gd:290](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/rune_lib.gd#L290)), so different grades and different graft routes normally coexist. Different complete recipes can still collide when their native status node has the same path/rune/grade: `fire3{burn:[mana3]}` and `fire3{burn:[water1]}` both use `r.fire3.burn`. The retained first burn also retains its graft slots; the second burn's tick payload is not merged. This is recipe-identity behavior requiring a design decision, not evidence of an arithmetic accounting failure.
- **Burn:** same key keeps max(remaining,new duration), max DPS, existing one-second clock and **first tower/op**. G3 pair = DPS 3, expiry ≈3.5 s, three ticks, 9 damage, all to A; reverse order gives all to B. Different grades (G2/G3) tick independently for 7.5+9=16.5. Distinct graft hosts each use depth-scaled DPS 2.1 for 3 s, total 12.6. Paths: [scripts/combat.gd:196](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L196), [scripts/combat.gd:299](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L299).
- **Poison:** same key adds stacks up to grade cap, replaces duration, preserves tick clock and **first tower/op**. Two G3 applications: stacks=2, DPS `7×1.5=10.5`, expiry ≈4.5 s, four ticks, 42 credited entirely to A (one alone 28, independent two=56). G2/G3 are separate 5.5 and 7 DPS instances. Paths: [scripts/combat.gd:256](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L256), [scripts/combat.gd:317](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L317).
- **Bleed:** same key adds intensity up to cap, replaces duration, preserves distance accumulator and **first tower/op**. G3 pair: intensity 2, damage/tile 9.375 after B, expiry ≈4.5 s. Total 20.625 (one=15, independent two=30), all to A. Damage occurs on movement, not a one-second tick. Simultaneous pair: 18.75. Paths: [scripts/combat.gd:269](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L269), [scripts/combat.gd:338](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L338).
- **Slow/chill:** slow replaces same-key strength/duration (G3 30%, 2 s → expires ≈2.5 s after B). Across keys the **strongest slow wins**, floor speed=20%; two identical slows do not multiply. Cold counters share the same key and reset their 4 s lifetime on a hit. Three alternating G3 hits at 0/.1/.2 freeze until t=1.2; the same sequence split G3/G4 leaves counters 2+1, no freeze. Cold itself has no damage/ticks/credit; freeze slots use the threshold-triggering tower. Paths: [scripts/enemy.gd:132](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/enemy.gd#L132), [scripts/combat.gd:223](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L223), [scripts/combat.gd:290](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L290).
- **Wet:** same-key duration overwrite (3 s → expiry ≈3.5); different-grade/host keys coexist but electric checks **a boolean**, so overlapping wet marks do not repeatedly multiply damage. Each affected 10-point strike deals 15 once. No DoT ticks or status-owner damage credit. Burn consumes wet and halves burn duration; that cross-status interaction is read from code, not part of this pair fixture. Paths: [scripts/combat.gd:116](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L116), [scripts/combat.gd:190](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L190), [scripts/combat.gd:203](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L203).
- **Armor shred:** same-key replace, G3 12% for 3 s; different keys **sum** their fractions, armor floored at zero. At .4 armor a single/identical G3 changes a 10 strike to 7.2; G2+G3 during overlap gives 8.0; distinct graft hosts give 8.04. Credit belongs to the damaging tower 9; the status record stores no tower. Paths: [scripts/combat.gd:111](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L111), [scripts/combat.gd:203](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L203).
- **Blind:** same-key overwrite (30%, 1.5 s → expiry ≈2.0). Distinct keys coexist, but the runtime has no blind consumer that changes damage/attacks, so five test strikes remain 50 and there is no status damage credit. This test cannot evaluate enemy attack accuracy, which is unimplemented.
- **Mana mark:** same key overwrites owner/op/duration: G3 pair expiry ≈4.5 s and the last tower B receives **all 8 mana**, versus one=8 and independent marks=16. Different-grade G3/G4 picks the strongest (G4): **10 mana**, all B (independent 18). Two different host routes keep both mark records but equal-strength selection keeps the **first enumerated** mark: **5.6 mana**, all A (independent 11.2). Each node's siphon+mark share a bucket. No extra damage or duplicated mark payment occurs. Paths: [scripts/combat.gd:121](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L121), [scripts/combat.gd:208](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L208).
- **Lit (extra, not heat):** same-key refresh, 15% for 3 s; distinct keys multiply incoming damage. Two grafted 12.75% instances multiply to 1.27125625 while overlapping; source damage stays with attacker 9. Paths: [scripts/combat.gd:114](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L114), [scripts/combat.gd:203](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L203).

The raw application and post-application snapshots include each exact duration, strength, UID, tick timer, retained op, owner, and subsequent tick/credit changes, including reversed order and simultaneous controls (`micro.json`, compact `status_summary.json`). Slow pairs travel 4.625 / 4.638 / 4.681 tiles in the identical / different-grade / different-host cases, versus analytical independently multiplying slows at 4.468 / 4.524 / 4.539 tiles (no slow: 5 tiles). Absolute expiration has at most one dt of scheduling tolerance. Isolated status tests intentionally exclude burn trails and unrelated host damage; full eight-wave B tests include them.

### Clear accounting bugs, separate from stacking design

1. **Poison contagion changes owner to the killer.** Tower 10 applies Poison G4, tower 20 kills the target: the transferred poison stores `tower=20`, and its next 8-damage tick is recorded to 20. With `poison4{contagion:[mana3]}`, the 7 graft damage and **3.675 Mana** also go to 20, under a falsely reassigned `20|r.contagion0.mana3` income bucket. Root cause: `kill()` creates the root context from the **killing** tower ([scripts/combat.gd:140](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L140)) and reuses it instead of `v.tower` for contagion ([scripts/combat.gd:164](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L164)–165). This is lost provenance, not a refresh-vs-stack preference.
2. **Frozen-death shards use the killer's credit.** Tower 10 freezes with Ice G4; tower 20 kills: an adjacent target's **10 shard damage** is credited to 20. With `ice4{ice_shards:[mana3]}`, **14.2 secondary HP damage and 2.205 Mana** are credited to 20; tower 10 receives none. `freeze()` stores only the op, losing the source tower ([scripts/combat.gd:292](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L292)); shard contexts inherit the killer's root at [scripts/combat.gd:153](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L153)–156. The same inherited context affects its graft Mana cap/source. Repros: `micro.json` → `attribution`, `extra.json` → `attribution_with_mana`.

These are **misattribution**, not double-counted HP or lost total money. First-owner burn/poison/bleed credit under an identical-key refresh, last-owner mark replacement and strongest-mark selection are listed as **current design rules**; changing those is a design choice. No arithmetic credit-sum discrepancy occurred in A/B. Crystal graft callbacks also inherit the killer context at [scripts/combat.gd:176](https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/scripts/combat.gd#L176); this is a static related risk, **not reproduced** here.

## Alternatives (proposals only)

| Rule | DPS / economy | Readability | Runaway risk |
|---|---|---|---|
| **Recommended:** per-tower status instances keyed by `(status,tower,node path)`; refreshing one's own instance keeps its clock; retain that source through all descendants. Keep strongest-only slow/wet/mark selection and existing per-node Mana limits. | Identical Fire pair: 9→18 isolated damage; Poison pair: 42→56; bleed pair: 20.625→30 in this fixture. Credit becomes attributable. Cold counters stop pooling across towers unless explicitly kept shared; marks still pay once per damage event with a deterministic source tie-break. | One aggregated icon with source count, expanded source breakdown; consistent across grades and graft routes. | Roughly linear tower contribution; per-node Mana soft caps alone do **not** fix unbounded donor-width growth. Measure/rebalance separately before adoption. |
| One global strongest status per enemy, independent of recipe/grade; refresh duration and explicitly select/retain a winning source. Poison/bleed keep an explicit shared stack ledger with contribution credit. | Lower duplicate-tower DPS; no incentive to vary grades/routes solely to bypass UID collisions. | Simplest HUD; winner/tie rule must be visible and deterministic. | Low for status count; still must handle donor aggregate siphon separately. |
| Independent application stacks with a small global per-enemy cap, each carrying its own owner/timer; strongest-only utility. | Highest DoT uptime/burst until cap; predictable saturation afterwards. | Needs stack count and expiry display; more timers to explain. | Controlled by the global cap; uncapped independent applications can grow strongly with attack rate, density and graft fan-out. |

No alternative was applied. Recommendations about identity/credit do not authorize changing the fixed shop/Mana numbers.

## Verification, commands and limits

Run from `docs/research/econ_stacking/` (see README for import/bootstrap and exact environment):

```sh
python3 probes/reproduce.py --jobs 3 --force
python3 probes/summarize.py
```

- Source SHA-256 manifest and `git diff HEAD` verification: `results/source_integrity.json`. Godot-generated **untracked** UID/import/cache files are expected; tracked game files are unchanged. No push/commit and no access to Claude staging.
- Python reference suite: **130/130 passed**. Isolated reference comparisons: **113 comparable damage cases agree** after normalizing its fixed .1 armor to the zero-armor Godot fixture; **13 shred cases** intentionally have different armor and are not claimed as numerical parity. Independent-stacking analytics live in `second_opinion.py` and raw `second_opinion.json`.
- A/B audit: all 108 completion markers, 8 cleared waves each, per-tower/source income sums, per-tower damage sums, and the total-mana identity checked. Logs are preserved. **70/108** runs emitted **308** production freed-lambda diagnostics from VFX callbacks (`vfx.gd:510`, target references freed after death); they are classified, not silently removed. The headless dummy renderer also emits shutdown allocator/RID/ObjectDB warnings. The baseline and fixtures are **not error-free graphical runs**; no screenshot/visual acceptance is claimed.
- No long-horizon campaign, randomized recipe-tree fuzzing, net acquisition ROI, save/load exploit search, enemy attacks/healing, or real display rendering was measured. Density has one map seed and a controlled 20-second window. The two unknown ability names and `heat` have no supported runtime implementation in this commit. No universal absence-of-exploits claim is made.
