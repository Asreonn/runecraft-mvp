<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
## Revised Critique: Difficulty Model (D18) and Economy D21

---

### 1. Difficulty Model — `T(w) = T₀·g^(w-1)·m^(map-1)` and `k^0.4` total threat

#### Current model assessment
| k (fronts) | Per-front threat multiplier | Total threat multiplier | Per-front defense ratio vs k=1 |
|------------|----------------------------|------------------------|-------------------------------|
| 1          | 1.000                      | 1.000                  | 1.00×                         |
| 2          | 0.660                      | 1.320                  | 1.52× more defense per threat |
| 3          | 0.517                      | 1.550                  | 1.93× more defense per threat |
| 4          | 0.435                      | 1.741                  | 2.30× more defense per threat |

**Verdict**: `k^0.4` makes multi-front waves **easier per front** than single-front. A 4-front wave gives the player 2.3× more effective defense capacity per unit of threat. This is the opposite of the intended difficulty curve.

#### Proposed defensible model: **Fixed exponent with simulation tuning**

```
T_total(w, k) = T₀ · g^(w-1) · m^(map-1) · k^β
T_front      = T_total / k = T₀ · g^(w-1) · m^(map-1) · k^(β-1)
```

**Keep `β = 0.4` as starting value** — it's a reasonable middle ground between:
- `β = 1.0` (linear): assumes zero cross-coverage, pure split penalty
- `β = 0.0` (flat): assumes perfect cross-coverage, no penalty

**Do NOT make `β` depend on runtime coverage `C`**. The director is deterministic and seed-driven (D15); coverage is a player choice, not a runtime variable. Adapting threat to coverage creates perverse incentives (punishes investment in long-range/supporter towers) and violates D15.

#### Simulation parameters to fit

Run paired-seed bots with three tower placement strategies:
| Strategy | Description | Expected clear rate target |
|----------|-------------|----------------------------|
| **Single-front** | Build independent tower groups per front | ~50% at wave 12 |
| **Cross-front** | Prioritize long-range (range 6–8) and supporters (Electric chain, Light pierce, Fire splash, Ice shards) covering 2 fronts | ~50% at wave 12 |
| **Mixed** | 1–2 cross-front towers, rest single-front | ~50% at wave 12 |

**Measure per strategy:**
- Wave reached (mean, p10, p90 over 200 seeds)
- Mana spent per wave
- Towers built per front
- Leaks per front (distribution)

**Tune `β`** until all three strategies yield ~50% clear rate at wave 12. If single-front lags, lower `β`. If cross-front dominates, raise `β`.

**Tune `g` (wave growth)**: Target wave 16 threat ≈ old wave 25 threat; 50% clear rate at wave 12 for median strategy.

**Tune `m` (map growth)**: Each map ~15% harder than previous (map 1→2→3).

**Camp `threat_class` multipliers** (from D15):
| Class | Multiplier | Rationale |
|-------|------------|-----------|
| Outpost | 0.75 | Few enemies, weak |
| Camp | 1.00 | Baseline |
| Town | 1.30 | More HP, mixed types |
| Fortress | 1.70 | Heavy HP, elites |

---

#### Pathological cases & correct handling

| Case | Problem | Correct Fix (per D15/D16) |
|------|---------|---------------------------|
| **All 4 fronts at wave 3** | `k=4` early = 1.74× threat with ~2 towers | **Already handled**: D15 clamps "waves 1–2 single front; ≤2 from wave 3". No code change. |
| **One front starved (0 towers)** | That front leaks 100% | **Already handled**: D15 "idle-front bonus" routes extra enemies to active fronts. Player sees gate banners (D16) and must react. No starvation multiplier. |
| **Two camps on same road merge** | One stream, combined HP ×2 at choke | **Already handled**: D15 merges same-road camps into single stream. No choke bonus needed. |
| **Peaceful road (D9)** | 3 hostile max, but `k` counts 4 | **Fix**: `k` = hostile fronts only. Peaceful road never in director schedule. |

---

### 2. Economy D21 — Direct Grade Price with Purchase Counter Decay

#### D21 mechanics (confirmed in code)
```gdscript
# economy.gd / merchant_pools.gd — already implemented
func rune_quote(rid: String, grade: int) -> int:
    var base = 60 if is_summon(rid) else 40  # Summon runes use 60 base
    var total = 0
    for i in range(2^(grade-1)):
        total += base * min(pow(1.09, rune_buys[rid] + i), 2.5)
    total += combine_fees[grade]  # G2=10, G3=40, G4=110, G5=260 (cumulative)
    return total

func on_wave_cleared():
    for rid in rune_buys:
        rune_buys[rid] = floor(rune_buys[rid] * 0.5)  # Per-rune decay
```

#### Analysis: No exploits found

| Alleged "exploit" | Reality |
|-------------------|---------|
| Counter decay = exploit | **Intentional market cooling**. Prevents infinite price escalation. Per-rune counter enables diversity strategy (rotate purchases). |
| "Buy after clear for discount" | **Legitimate timing**. Player delays purchases to benefit from decay — this is the designed mana management loop. |
| Summon runes "disproportionately expensive" | **False**. Code uses correct base (60) for summon G1 ladder. No quadratic inflation. |
| Combine fees "per-grade" | **Misread**. Fees are cumulative across the tree: G3 = 2×G2(10) + 1×G3(20) = 40. Matches D21. |
| Direct buy = "clicks only" | **False tradeoff**. Manual combine preserves grafts (mana siphon, chain, freeze, etc.). Direct buy gives clean rune. This is intentional two-tier economy (D21). |
| Odd/even counter breakpoint | **Negligible**. ~40 mana (one G1 step) per clear. Not worth smoothing. |

#### Real design gap (not exploit)
**Graft value invisible in shop**. Player sees:
- Direct G3 Fire: 380 mana
- Manual G3 Fire: 380 mana + 1–2 graft slots

No UI communicates graft value. **Fix (v3)**: Show "graft potential" in castle shop tooltip:
```
Direct G3 Fire: 380 mana (clean)
Manual G3 Fire: 380 mana + up to 2 grafts
```
Long-term: Altar graft extraction (pay mana stones → graft scroll).

---

### Summary

| Area | Verdict | Action |
|------|---------|--------|
| `k^0.4` total threat | Makes multi-front easier per front (2.3× at k=4) | Keep β=0.4 as starting value; **tune via simulation** with 3 bot strategies |
| Per-front `k^(-0.6)` | Inconsistent with β=0.4 | Derive from β-1: `k^(-0.6)` → use `k^(β-1)` |
| α(C) coverage model | **Rejected** — perverse incentives, violates D15 determinism | Remove; β is fixed, player plans coverage |
| Starvation multiplier | **Rejected** — violates D16 info contract, duplicates D15 idle-front | Remove |
| Choke bonus 1.1× | **Rejected** — redundant with D15 merge | Remove |
| Clamp k≤2 waves 1–5 | **Redundant** — already in D15 director | No change |
| D21 counter decay | **Intentional**, not exploit | No change |
| Summon pricing | **Already correct** in code (base=60) | No change |
| Graft two-tier economy | **Intentional** (D21) | Add tooltip for graft potential; plan altar extraction v3 |

---

### What to measure in simulation (concrete)

```bash
# Run 200 seeds per strategy, 3 strategies × 3 maps = 1800 runs
python tools/sim_difficulty.py \
  --beta 0.4 --g 1.15 --m 1.15 \
  --strategies single_front,cross_front,mixed \
  --seeds 200 \
  --output tests/artifacts/difficulty_tune.json
```

**Acceptance criteria:**
- All three strategies: 45–55% clear rate at wave 12 (map 1)
- Wave 16 threat ≈ 2.5× wave 12 threat
- Map 2 ~15% harder than map 1; map 3 ~15% harder than map 2
- No strategy dominates by >10% clear rate delta

Once β, g, m fit, lock them. Difficulty model is then deterministic, seed-driven, and player-choice-respecting — exactly per D15/D16.
