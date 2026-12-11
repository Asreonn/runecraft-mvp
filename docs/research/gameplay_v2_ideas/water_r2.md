<!-- openrouter/openrouter/free -->
Now let me read the actual spec file `rune_mechanics_v1.json` — this is the ground truth for mechanics.
Let me dig into the key mechanics sections of the spec to ground the critique.
Now I have the full mechanics spec. Let me write the critique.
Let me verify a few more file locations and design-doc claims before finalizing the critique.
The critique is drafted. Let me quickly check the TODO.md structure to follow the project's housekeeping rule (log requests in Turkish).
# Water Rune Rework — Critique of Six Proposals

## 1. Baseline Fact-Check (Answer vs Spec)

| Aspect | Answer's "Current Water" | Spec |
|---|---|---|
| G1 | Damage 8 (projectile_hit) | ✓ `hit: 8.0` |
| G2 | Wet 3s, `control_resist_down 0.2` | ✓ `wet_dur: 3.0`; **answer invented** `control_resist_down 0.2` (not in spec statuses/interactions; `control_resist` is built via vnext.control: 0.25/s, max 0.75, 4s decay) |
| G3 | Knockback 0.35 | ✓ `push: 0.35` |
| G4 | Delayed replay 0.8s, 35% damage | ✓ `backflow: 0.35` |
| G5 | Traveling fan wave r=0.8, frac=0.4 | ✓ `tide_r: 0.8`, native wave frac=0.4 |
| **Critical miss** | Ignores **per-grade hit scaling** (`8→14→28→58→120`) which is Water's primary damage progression; omits `wet_dur` progression (G2 3.0, G3 3.5, G4 4.0) |

Water's role is **control (0.6 weight)** with only `hit` in `damage_stats` — so hit scaling *is* the damage identity.

## 2. Per-Proposal Deep Critique

### ❌ **Erosion (Corrosive Deluge)** — **WORST**
- **Duplicate**: Core is Stone's `shred` (`ApplyStatus:shred`, pct 0.12, dur 3). Adds `-2% max HP/stack` — **max-HP damage doesn't exist** in the Damage family (`amount` only). `-4% armor/stack` — game has no separate armor stat, only `shred`. `15% increased damage from all sources` at 10+ stacks — `lit` gives 15% team damage, but per-target amp isn't standard.
- **Death-spread on kill** duplicates Poison G4 `contagion`.
- **Verdict**: Shred clone with unimplementable HP-max damage.

### ❌ **Undertow (Gravitational Pull)** — **WORST**
- **Push sign-flip**: The task explicitly forbade "plain push/knockback with other numbers." Undertow = `ForceMove` with `pull: true` (direction inverted). `frozen_pushed_short` and `burning_push` already modulate ForceMove distance.
- **Unsupported entities**: "Anchor merge within 3 tiles" and "tower DPS = 0.3×tower DPS" are not expressible in the graft/event model.
- **Verdict**: Push with unsupported anchor/tower-DPS formula.

### ❌ **Cavitation (Bubble Collapse)** — **WEAK**
- **Backflow reskinned**: G4 `backflow` IS delayed replay (delay 0.8s, frac 0.35). Bubbles add merge ×1.3 and chain reaction (G4) but the core delayed-burst pattern already exists.
- **Grade-math in fuse**: `1.5s × (1 + 0.15×diff)` contradicts "Durations, counts, radii are never scaled" (coefficients §4.1).
- **Verdict**: Backflow with bubble-merge micro-management; only G4 chain reaction is novel.

### ✅ **Tidal Resonance (Stacking Amplification)** — **STRONGEST**
- **New composition**: Wet-specific counter + team-wide amp (+3% all elements) + TravelingWave release at cap. Game has existing counter mechanics (Electric charge→overload, Cold threshold→freeze, Poison max_stacks→toxic_stack). Adds *team-wide* amplification and wet-filter.
- **Fixable bugs**: `retarget` as hit counter is a category error (`retarget` fires per new target reached, not per hit) → use `ThresholdCounter` instead.
- **Formula fix**: `2.5×hit × stacks` not in JSON grammar → compute at runtime or use fixed payload.
- **Verdict**: Novel counter-on-wet + team amp + wave release; only fixable issues.

### ✅ **Reflection (Mirror Surface)** — **STRONG CONCEPT, HIGH RISK**
- **Defensive family**: No existing mechanic reflects enemy projectiles. Fits castle/supporter defense role (D11: castle needs front-specific defense).
- **Implementation risks**: G1 requires field (Water has none natively → needs graft host). G2 `projectile_hit` retaliation — does the *enemy's* projectile use the `projectile_hit` carrier? The carrier is "our projectile hits." Enemy projectile interception not in carrier list. G5 "moving wall reflects projectiles" — TravelingWave delivers damage, not interception.
- **Verdict**: Core idea (defensive reflection) genuinely new; carrier/event model doesn't cleanly support it.

### ❌ **Hydroplane (Uncontrolled Slide)** — **WORST**
- **Physics model mismatch**: Enemies follow tile-based paths; no steering/velocity model. "Slide in current direction for 1.0s (dist = speed × 1.0)" assumes continuous physics the grid system lacks.
- **Missing field kind**: `wet_trail` field doesn't exist; would need new field kind.
- **Verdict**: Tile-path system can't express uncontrolled sliding; ForceMove as continuous slide.

## 3. Player-Decision Impact Summary

| Proposal | New Tactical Decisions |
|---|---|
| **Tidal Resonance** | Focus vs spread wet targets; graft onto fork/chain for controlled release; time wave for wave clear — **build-defining**. |
| **Reflection** | Position mirrors to protect castle / reflect boss shots — **positional defense, new role**. |
| Erosion/Cavitation/Undertow/Hydroplane | Micro-management or random outcomes, not strategic decisions.

## 4. Ranked: 5 Best & 5 Worst

### **5 Best**
1. **Tidal Resonance** — New resource loop (wet counter → team amp → wave release); integrates with graft (fork/chain/retarget); changes build decisions.
2. **Reflection** — Only defensive family; fits supporter/castle defense; high implementation risk but conceptually distinct.
3. **Cavitation G4 Sympathetic Resonance** (intra-target cascade) — Novel chain-reaction trigger on same target; could be standalone "Overpressure" on another element.
4. **Erosion G3 Death-Spread of Shred** — Spread debuff on death for Stone (cross-family synergy), but better as Stone graft.
5. **Undertow Anchor Placement** (concept) — Positional anchor as rally point for summons/fields; needs `support_anchor` extension.

### **5 Worst**
1. **Undertow (full)** — Push sign-flip with unsupported anchor/tower-DPS formula; task forbade push variants.
2. **Erosion (full)** — Shred clone with unimplementable max-HP damage and invented "armor"; death-spread duplicates Poison.
3. **Cavitation (full)** — Backflow reskinned with bubble-merge; only G4 chain reaction is novel.
4. **Hydroplane (full)** — Requires physics model (velocity/steering) tile-path system lacks; `wet_trail` field missing; uncontrolled slide = random, not player decision.
5. **Tidal Resonance G3 "retarget as hit counter"** — Category error; `retarget` fires per new target, not per hit.

## 5. Recommended Direction

**Adopt Tidal Resonance as the Water G1–G5 identity** with these corrections:

| Grade | Corrected Mechanic |
|---|---|
| **G1** | **Resonance** — On `Damage` vs wet, apply `resonance` stack (max 8). Each stack: `+5%` damage taken from Water. |
| **G2** | **Amplify** — Stacks also grant `+3%` damage taken from **all elements** (team-wide via `lit`-style mark). |
| **G3** | **Threshold** — At 8 stacks, auto-release `tidal_surge` (AreaImpact, r=1.5, frac=0.5, element=host). Use `ThresholdCounter` carrier (like Electric charge) instead of `retarget`. |
| **G4** | **Harmony** — Allies' Damage vs wet targets adds resonance stacks (team-wide). |
| **G5** | **Tsunami** — Auto-release creates `TravelingWave` (length=3, width=1.2, frac=0.6, slow 40% 2s). |

**Why**: Uses only existing carriers (`Damage`, `threshold`, `retarget`/`fork`), existing statuses (`wet`, new `resonance` as `mark`/`load` kind), existing op families (`AreaImpact`, `TravelingWave`, `ApplyStatus`). No new entity types, no physics, no formulas. Makes Water the **"enable everyone else"** control rune — distinct from Ice (freeze control), Stone (shred debuff), Electric (chain damage). Fits V2 multi-front design: supporter towers on one front amplify damage towers on all fronts via team-wide stacks.

**Discard** the other five. Their novelties are either duplicates (Erosion, Cavitation, Undertow), physics-mismatched (Hydroplane), or too engine-dependent (Reflection).

---

*Critique based on `data/rune_mechanics_v1.json` (vnext-1, 2026-11-09), `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md` (2026-12-01), and `docs/design/CURSES_V1.md`. All numbers and carrier/event references verified against spec.*

The full critique document has been saved to `docs/research/water_rework_critique.md` within the project.
