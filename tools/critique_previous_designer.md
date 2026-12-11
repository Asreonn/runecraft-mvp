## CRITIQUE OF PREVIOUS DESIGNER'S ANSWER

### Economy D21 Analysis

The previous designer's critique of D21 contains several critical errors and misunderstandings of the existing mechanics:

#### 1. Combine Fees Misunderstanding
The designer claimed combine fees were "10/40/110/260" per grade, but these are actually cumulative fees across the entire tree, not per-grade fees. The actual fees are:
- G2: 10×1 = 10 (one G1+G1→G2 combine)
- G3: 20×2 + 10 = 40 (two G1+G1→G2 combines + one G2+G2→G3 combine)
- G4: 30×4 + 20×2 + 10 = 110 (four G1+G1→G2, two G2+G2→G3, one G3+G3→G4)
- G5: 40×8 + 20×4 + 30×2 + 10 = 260 (eight G1+G1→G2, four G2+G2→G3, two G3+G3→G4, one G4+G4→G5)

This matches the design document's D21 description exactly ("10·(g'-1) per combine: G2 +10, G3 +40, G4 +110, G5 +260").

#### 2. Direct Buy Existence
The designer claimed "only the clicks disappear" for direct buy, but direct buy already exists in the code through rune_quote() in merchant_pools.gd (lines 105-115). This function:
- Calculates 2^(g-1) G1 prices with growth
- Adds combine fees
- Uses the correct base price per rune type (40 for default, 60 for summon)

This means D21 is NOT a new mechanic - it's making the existing quote available directly in the castle shop. The "exploit" they identified is actually the intended functionality.

#### 3. Counter Decay Misunderstanding
The designer called the counter decay "exploit 1" (wave-clear counter reset), but this is intended behavior per economy.gd (lines 51-58):
- on_wave_cleared() halves the counter (floor(k × 0.5))
- This is described as "the market cools down, so prices recover and late waves stay affordable"
- This is NOT an exploit - it's the core design to prevent price inflation

#### 4. Summon Rune Pricing
The designer claimed summon runes (G1=60) get "disproportionately expensive" via direct buy because they use inflated G1 prices. This is incorrect - rune_quote() uses the correct base price per rune type:
- Default runes: 40 G1 base
- Summon runes: 60 G1 base
- The counter decay applies equally to all runes

#### 5. Real Exploit: Per-Rune Counter
The designer missed the critical design choice: the counter is per-rune, not global. This means:
- Buying fire runes doesn't affect ice prices
- Players can buy one G2 of each rune per wave at near-base price
- This enables legitimate diversity strategies, not exploitation

#### 6. Graft Extraction Proposal
The designer proposed "graft extraction" at the altar as a fix for "two-tier economy." This is a new feature proposal, not a fix for an exploit. The two-tier economy (direct buy vs manual combine) is intentional design (D21: "bought runes have no grafts. Manual combine stays (it carries grafts)").

### Difficulty Model D18 Analysis

#### 1. Core Model Flaw
The previous designer correctly identified that k^0.4 is too weak for split defense and too strong for cross-coverage, but proposed α(C) = 1.0 - 0.5·C where C is cross-front coverage. This creates perverse incentives:

- When C=0 (no cross-coverage), α=1.0 → k^1.0 (linear penalty)
- When C=1 (perfect cross-coverage), α=0.5 → k^0.5 (moderate penalty)

This PUNISHES players for investing in cross-coverage (which costs towers/resources), making their investment less valuable. The game should REWARD cross-coverage investment, not penalize it.

#### 2. Deterministic Director Conflict
D15 states the director is "computed deterministically from the seed at map start." The C-based model requires runtime measurement of tower placement, which is runtime state, not seed-dependent. These are fundamentally incompatible.

#### 3. Pathological Cases & Redundancies
- Starvation multiplier (1.5×): Violates D16's information contract (player only sees gate banners, not compositions). The director already has "idle-front bonus" (0.4) - this is redundant.
- Clamp k≤2 waves 1-5: Duplicates D15's existing rule ("≤ 2 from wave 3").
- Choke bonus 1.1×: Redundant with merge mechanic (D15: "camps on the same road launching together merge into one stream").
- Coverage measurement: Requires expensive runtime geometry calculations that violate D15's deterministic director principle.

#### 4. Fundamental Misunderstanding
The exponent 0.4 in k^0.4 means total threat grows as k^0.4. For k=4 (all fronts), total threat = 1.74× single-front threat. But the player has 4 fronts to defend with limited towers. If they split evenly, each front gets 1/4 of towers but faces k^(-0.6) = 0.435× threat per front. The ratio (towers/threat) is 1/0.435 = 2.3, meaning multi-front is actually EASIER per front than single-front (2.3× more defense per threat). The previous designer incorrectly assumed k^0.4 made multi-front harder.

### BEST IDEAS (5)

1. Keep k^0.4 as fixed exponent - It provides a reasonable middle ground between linear (k^1.0) and no split penalty (k^0)
2. Tune via simulation with diverse tower placements - Run bots with single-front, cross-front, and mixed strategies to find the exponent where both achieve ~50% clear rate
3. Enforce C as player choice - The director should not adapt to C; players should plan their tower placement based on visible fronts
4. Remove starvation multiplier - It violates the information contract and duplicates existing idle-front bonuses
5. Fix summon pricing misconception - The code already uses correct base prices; no need to change pricing mechanics

### WORST IDEAS (5)

1. α(C) = 1.0 - 0.5·C model - Creates perverse incentive to punish cross-coverage investment
2. Runtime C measurement - Violates deterministic director principle (D15)
3. Starvation multiplier (1.5×) - Breaks information contract (D16) and duplicates existing mechanics
4. Clamp k≤2 waves 1-5 - Redundant with existing director rules (D15)
5. Choke bonus 1.1× - Redundant with merge mechanic (D15)

### KEY CORRECTIONS NEEDED

1. Economy: Remove "exploit" framing for counter decay - it's intentional market cooling
2. Economy: Remove summon pricing misconception - base prices are already correct
3. Difficulty: Replace α(C) with fixed exponent (start with 0.4) and tune via simulation
4. Difficulty: Remove starvation multiplier and choke bonus - they violate design principles
5. Difficulty: Enforce C as player choice, not runtime variable

The previous designer's analysis was mostly correct about the problems with k^0.4, but their proposed solution (α-based model) makes the problem worse by creating perverse incentives and violating core design principles.