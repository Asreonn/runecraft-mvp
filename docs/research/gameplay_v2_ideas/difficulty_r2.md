<!-- openrouter/openrouter/free -->
Now let me read the locale file and the rune mechanics spec:
Now I have all the data I need. Let me verify one more thing about the direct buy quote already existing in code:
## Critique of Previous Designer's Answer

### Executive Summary
The previous designer's analysis correctly identified problems with the difficulty model but proposed solutions that make those problems worse. Their economy analysis contained significant misunderstandings of existing mechanics. The core issue: their proposed α(C) model creates perverse incentives and violates the deterministic director principle.

---

### ECONOMY D21 — Where the Previous Designer Went Wrong

| Claim | Verdict | Evidence |
|-------|---------|----------|
| Combine fees "10/40/110/260" are per-grade fees | **Wrong** | These are cumulative fees across the tree. G3 needs 40 mana: 2×G2 combines (10+10) + 1×G3 combine (20) = 40. Matches D21 exactly. |
| Direct buy = "only clicks disappear" | **Wrong** | `rune_quote()` in `merchant_pools.gd` already implements the exact D21 formula (2^(g-1) G1 prices + combine fees + growth). |
| Counter decay = "exploit" | **Wrong** | `on_wave_cleared()` in economy.gd intentionally halves the counter (`floor(k × 0.5)`). This is the core market cooling mechanism. |
| Summon runes get "disproportionately expensive" | **Wrong** | `rune_quote()` uses the correct base price per rune type (40 default, 60 summon). No inflation issue. |
| Per-rune counter is missed design | **Correct** | The counter IS per-rune (`rune_buys[rid]`), enabling legitimate diversity strategies. |
| Graft extraction as "fix" | **Wrong framing** | Two-tier economy (direct buy = no grafts, manual = carries grafts) is intentional (D21). This is a feature proposal, not an exploit fix. |

**Where the previous designer was RIGHT:**
- The counter decay enables legitimate price management after clears
- Direct buy and manual combine represent a real tradeoff (convenience vs grafts)
- The code already implements what D21 describes — making the quote available in castle shop

---

### DIFFICULTY D18 — Where the Previous Designer Went Wrong

| Claim | Verdict | Evidence |
|-------|---------|----------|
| k^0.4 total threat model | **Partially correct but incomplete** | k^0.4 = 1.74× total for k=4. But per-front ratio is 1/0.435 = 2.3× more defense per threat vs single-front. Multi-front is actually EASIER per front. |
| α(C) = 1.0 - 0.5·C model | **Wrong — creates perverse incentives** | Punishes players for investing in cross-coverage. C is a player choice, not a runtime variable. |
| C = cross-front coverage measurement | **Wrong approach** | Requires runtime geometry that violates D15's deterministic director principle |
| Starvation multiplier 1.5× | **Wrong — violates info contract** | Player only sees gate banners (D16), not compositions. Duplicates idle-front bonus (D15). |
| Clamp k≤2 waves 1-5 | **Redundant** | D15 already says "waves 1–2 single front; ≤ 2 from wave 3" |
| Choke bonus 1.1× for merged camps | **Redundant** | D15 already merges same-road camps into one stream |
| Coverage measurement code | **Violates D15** | Runtime calculation incompatible with deterministic director |

**Where the previous designer was RIGHT:**
- k^0.4 needs simulation tuning (paired-seed bots)
- Cross-coverage exists and affects effective DPS (D11)
- The exponent choice matters for balance
- Pathological cases deserve attention

---

### BEST IDEAS (5)

1. **Keep k^0.4 as fixed exponent** — Provides reasonable middle ground between linear split penalty and no penalty
2. **Tune via simulation with diverse tower placements** — Bot strategies: single-front, cross-front, mixed; find exponent where both ~50% clear rate
3. **Enforce C as player choice** — Director should NOT adapt to C; players plan tower placement based on visible fronts
4. **Remove starvation multiplier** — Violates D16 info contract; duplicates D15 idle-front bonus
5. **Fix summon pricing misconception** — Code already uses correct base prices (40 default, 60 summon); no change needed

### WORST IDEAS (5)

1. **α(C) = 1.0 - 0.5·C model** — Creates perverse incentive to punish cross-coverage investment
2. **Runtime C measurement** — Violates deterministic director (D15); runtime state ≠ seed-dependent
3. **Starvation multiplier 1.5×** — Breaks information contract (D16); duplicates existing mechanics
4. **Clamp k≤2 waves 1-5** — Redundant with existing director rules (D15)
5. **Choke bonus 1.1×** — Redundant with merge mechanic (D15)

---

### KEY CORRECTIONS NEEDED

| Area | Correction |
|------|-----------|
| **Economy** | Remove "exploit" framing for counter decay — it's intentional market cooling |
| **Economy** | Remove summon pricing misconception — base prices already correct in code |
| **Difficulty** | Replace α(C) with fixed exponent (start 0.4); tune via simulation |
| **Difficulty** | Remove starvation multiplier and choke bonus — violate design principles |
| **Difficulty** | Enforce C as player choice, not runtime variable |

The previous designer correctly diagnosed the problems with k^0.4 but proposed a solution (α-based model) that makes the problems worse by creating perverse incentives and violating core design principles. The correct approach is to keep k^0.4 as a fixed exponent and tune it via simulation with diverse player strategies.
