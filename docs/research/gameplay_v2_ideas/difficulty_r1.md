<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
Now I have all the context. Let me provide a thorough critique.

---

## Critique of Difficulty Model (D18) and Economy D21

### 1. Difficulty Model — `T(w) = T₀·g^(w-1)·m^(map-1)` and `k^0.4` total threat

#### The core issue
**`k^0.4` total threat growth is too weak when towers must split, but too strong when cross-front coverage exists.** It assumes a fixed "splitting penalty" exponent that doesn't adapt to the player's actual defensive topology.

#### Current model breakdown
| k (fronts) | Per-front threat multiplier | Total threat multiplier | Implied split penalty |
|------------|----------------------------|------------------------|----------------------|
| 1          | 1.000                      | 1.000                  | baseline             |
| 2          | 0.660                      | **1.320**              | 32% more total       |
| 3          | 0.517                      | **1.550**              | 55% more total       |
| 4          | 0.435                      | **1.741**              | 74% more total       |

**Why this fails:**
1. **No towers covering 2 fronts (early game)**: Player must build separate towers per front → effective DPS is split `k` ways. Total threat should scale ~`k^1.0` (linear), not `k^0.4`.
2. **Long-range + supporters covering 2 fronts (mid/late game)**: A single long-range tower (range 6–8) or supporter network (e.g., Electric chain, Light pierce, Fire ember splash, Ice shards) can engage 2 fronts. Effective DPS split is `~k^0.5` to `~k^0.7`. Total threat should scale ~`k^0.5`–`k^0.7`.
3. **Four fronts simultaneously (max)**: `k=4` gives only 1.74× total threat, but the player must defend 4 gates. Even with perfect cross-coverage, APM and target-switching overhead is real.

#### Proposed defensible model: **Hybrid with coverage awareness**

```
T_total(w, k, C) = T₀ · g^(w-1) · m^(map-1) · k^α(C)
```

Where `C ∈ [0, 1]` is the **cross-front coverage fraction** measured at wave start:
- `C = 0` → no tower covers ≥2 fronts (early game)
- `C = 1` → every front has at least one tower that also covers another front

**α(C) = 1.0 - 0.5·C**  (linear interpolation between 1.0 and 0.5)

**Why these bounds?**
- `α=1.0` (C=0): Player builds `k` independent tower groups → total DPS must scale with `k` to maintain per-front DPS. Total threat ~`k^1.0`.
- `α=0.5` (C=1): Perfect cross-coverage (each tower covers 2 fronts). Effective DPS per front is `total_DPS / √k` → total threat ~`k^0.5` matches.

**Per-front threat:**
```
T_front = T_total / k = T₀ · g^(w-1) · m^(map-1) · k^(α(C) - 1)
```

This gives per-front multiplier: `k^(α-1)` = `k^0` (C=0) to `k^(-0.5)` (C=1).

#### How to measure `C` at wave start
```gdscript
func compute_cross_front_coverage() -> float:
    var fronts = get_active_fronts()  # Array of {gate_id, road_id, approach_cells[]}
    var towers = get_player_towers()
    
    var coverage_pairs = 0
    var total_fronts = fronts.size()
    
    for tower in towers:
        var covered_fronts = 0
        for front in fronts:
            if tower.can_reach_any(front.approach_cells):
                covered_fronts += 1
        if covered_fronts >= 2:
            # Each pair of fronts this tower covers contributes
            coverage_pairs += covered_fronts * (covered_fronts - 1) / 2
    
    # Maximum possible pairs for total_fronts
    var max_pairs = total_fronts * (total_fronts - 1) / 2
    return max_pairs > 0 ? coverage_pairs / max_pairs : 0.0
```

#### Simulation parameters to fit
| Parameter | What to measure | Target |
|-----------|-----------------|--------|
| `g` (wave growth) | Wave-clear rate vs. wave index across 100 seeds | Wave 16 threat ≈ old wave 25 threat; 50% clear rate at wave 12 |
| `m` (map growth) | Clear rate per map (1→2→3) | Each map ~15% harder than previous |
| `α` bounds | Win rate vs. `C` at fixed `k` | `α(0)=1.0`, `α(1)=0.5` gives flat win rate across C |
| Camp `threat_class` multipliers | Per-camp clear rate by archetype | Outpost 0.75, Camp 1.0, Town 1.3, Fortress 1.7 |

**Run paired-seed simulations:**
- Same map, same camps, vary only `C` by forcing tower placement (bot builds single-front vs. cross-front)
- Measure: wave reached, mana spent, towers built, leaks per front

#### Pathological cases & fixes

| Case | Problem | Fix |
|------|---------|-----|
| **All 4 fronts at wave 3** (max parallelism early) | `T_total = T₀·g²·4^0.4 ≈ 2.5×T₀` but player has ~2 towers | Clamp `k ≤ 2` for waves 1–5 (D15 start: "waves 1–2 single front; ≤2 from wave 3") |
| **One front starved (0 towers)** | That front leaks 100% while others overkill | Add **front starvation multiplier**: if a front has < 0.5× avg DPS, its threat ×1.5 (director routes extra enemies there) |
| **Two camps on same road merge (D15)** | One stream, but combined HP ×2; single choke point | Merged stream threat = `sum(camp_threats) × 1.1` (10% choke bonus); direction hint: place splash/area towers at junction |
| **Peaceful road (D9)** | 3 hostile roads max, but `k` counts all 4 | `k` = hostile fronts only; peaceful road never in director schedule |

---

### 2. Economy D21 — Direct Grade Price with Purchase Counter Decay

#### D21 restated
```
Direct grade G price = Σ_{i=0}^{2^(g-1)-1} G1_price(purchase_counter + i) + combine_fees(g)
combine_fees: G2=10, G3=40, G4=110, G5=260
Buying advances purchase_counter by 2^(g-1)
Purchase counter decays: counter ← floor(counter * 0.5) each cleared wave
G1_price = base_mana * min(growth^counter, max_mult)  (base=40, growth=1.09, max_mult=2.5)
```

#### Exploit analysis

**Exploit 1: "Wave-clear counter reset" — buy high grades after a clear**
- After wave clear, `counter → floor(counter * 0.5)`
- Player delays purchases until after clear, then buys G4/G5 at lower effective prices
- *Impact*: Saves ~15–25% mana on high-grade purchases in mid-game (waves 8–12)
- *Is it an exploit?* **Marginal**. The player still pays the same total mana over the run; they just time purchases. The decay is *designed* to prevent infinite price escalation.

**Exploit 2: "Partial counter decay manipulation"**
- `counter = 5` → after clear → `floor(5*0.5) = 2`
- `counter = 4` → after clear → `floor(4*0.5) = 2`
- Player can *avoid* buying to keep counter at 4 (decays to 2) vs 5 (decays to 2) — no difference
- But `counter = 3` → `1`, `counter = 2` → `1`
- **Breakpoints at odd numbers**: Delaying 1 purchase before clear can save 1 counter step
- *Impact*: ~40 mana (one G1 price step) per wave clear. Negligible.

**Exploit 3: "Combine vs. Direct arbitrage"**
- D21 says: *"Price = exact cost of assembling by hand... No discount, no exploit: only the clicks disappear."*
- **But**: Manual combine *preserves grafts*. Direct buy *gives no grafts*.
- If grafts have value (they do — mana siphon, chain, freeze, etc.), direct buy is *strictly worse* unless player has no donor runes.
- *Reverse exploit*: Player might **avoid direct buy** even when convenient, to preserve graft potential. This is a *design tension*, not an exploit.

**Exploit 4: "Summon rune price discrepancy"**
- Summon runes (Meteor, Volcano, Golem, Hive): G1 = 60 mana (vs 40 default)
- Direct G2 summon = 2×G1_prices + 10 fee
- If purchase_counter is high, G1 prices are inflated → direct G2 summon cost inflates *quadratically* with counter
- *Impact*: At counter=10 (price≈40×1.09¹⁰≈95), G2 summon = 2×95+10=200 vs manual 2×60+10=130 at counter=0
- **Fix**: Summon rune direct price should use *summon base price* (60) for the G1 component, not the inflated default price.

**Exploit 5: "Purchase counter doesn't decay during prep" (D2: no countdown)**
- Old system: prep income limited by countdown → player couldn't idle forever
- New system: prep is unlimited, no mana regen (D6)
- But purchase counter only decays *on wave clear*
- Player can: enter prep → buy nothing → start wave → clear → counter decays → repeat
- This is *intended* — the decay is the only price control. No exploit.

**Exploit 6: "Merchant price premium (1.25×) vs direct buy"**
- Merchant sells G1 at 1.25× current shop price
- Direct G2 = 2×G1_shop + 10
- If merchant has G2, price = 1.25 × (2×G1_shop + 10) = 2.5×G1_shop + 12.5
- Direct buy is always cheaper than merchant for same grade
- *Intended*: Merchants are for *access* (runes not yet unlocked), not price.

#### Real issue: **Graft value not priced in**
The economy treats runes as fungible by grade, but grafts make them **non-fungible**.
- A G3 Fire with `ember_splash` grafted is worth far more than a clean G3 Fire
- Direct buy gives *zero grafts* → player must manually combine to get grafts
- This creates a **two-tier economy**: "clean runes" (direct buy) vs "grafted runes" (manual)
- *Not an exploit*, but a **design gap**: No way to buy pre-grafted runes, no way to extract grafts from direct-bought runes.

#### Recommended fixes

1. **Summon rune pricing**: Use summon base (60) for the G1 price ladder in direct buy:
   ```gdscript
   func get_direct_grade_price(rune_id: String, grade: int) -> int:
       var base = 60 if is_summon(rune_id) else 40
       var total = 0
       for i in range(2^(grade-1)):
           total += base * min(pow(1.09, purchase_counter + i), 2.5)
       total += combine_fees[grade]
       return total
   ```

2. **Expose graft value** (optional, for transparency): Show "equivalent graft value" in shop tooltip:
   - "Direct G3 Fire: 380 mana (manual combine + grafts: ~380 mana + 1–2 graft slots)"

3. **Counter decay smoothing** (if exploit 2 matters): `counter = floor(counter * 0.5 + 0.5)` — rounds up, removes odd/even breakpoint. Not needed unless telemetry shows gaming.

4. **Add "graft extraction" at altar** (long-term): Pay mana stones to strip a graft from a rune, preserving it as a "graft scroll" for later use. Solves the two-tier economy.

---

### Summary

| Area | Verdict | Action |
|------|---------|--------|
| `k^0.4` total threat | **Too weak for split defense, too strong for cross-coverage** | Replace with `k^α(C)`, `α(C)=1.0-0.5·C` measured at wave start |
| Per-front `k^(-0.6)` | **Inconsistent with α** | Derive from `α-1` → `k^0` to `k^(-0.5)` |
| Pathological: 4 fronts early | **Clamp `k≤2` waves 1–5** | Enforce in director (D15) |
| Pathological: starved front | **Director routes extra threat** | Add starvation multiplier 1.5× |
| Pathological: same-road merge | **Choke bonus 1.1×** | Apply in camp threat calc |
| D21 direct buy price | **Mostly sound, 2 flaws** | Fix summon base price; consider graft extraction later |
| Counter decay exploit | **Negligible** | No change needed |
| Graft value ignored | **Design gap, not exploit** | Document; plan altar extraction for v3 |

The hybrid difficulty model with measured `C` is simulatable, tunable, and matches the actual game topology (D11 castle compound, long-range bodies, supporter networks). Run the paired-seed bots to fit `g`, `m`, and verify `α(C)` bounds.
