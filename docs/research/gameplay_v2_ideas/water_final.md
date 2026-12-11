<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
# Water Rune Rework — Final Recommendation

## Verdict

**Adopt Tidal Resonance as Water's G1–G5 identity.** Discard the other five proposals — they either duplicate existing families (Erosion→Stone shred, Cavitation→Water backflow, Undertow→push variant), require physics the tile-path system lacks (Hydroplane), or have carrier/event mismatches (Reflection).

---

## Corrected Tidal Resonance (Water G1–G5)

| Grade | Mechanic | Carrier | Core Effect |
|-------|----------|---------|-------------|
| **G1** | `resonance` | `Damage` | On any `Damage` vs wet target, apply `resonance` stack (max 8). Each stack: `+5%` damage taken from **Water**. |
| **G2** | `amplify` | `Damage` | Stacks also grant `+3%` damage taken from **all elements** (team-wide via mark on wet target). |
| **G3** | `threshold` | `ThresholdCounter` | At 8 stacks, auto-release `tidal_surge` (AreaImpact, r=1.5, frac=0.5, element=host). Stacks consumed. |
| **G4** | `harmony` | `Damage` | Allies' `Damage` vs wet targets adds resonance stacks (team-wide). |
| **G5** | `tsunami` | `TravelingWave` | Auto-release creates traveling wave (length=3, width=1.2, frac=0.6, slow 40% 2s). |

### Graft Behaviour

| Role | Behaviour |
|------|-----------|
| **Donor** | Adds `resonance` stack gain to host's `Damage` events vs wet. Host element determines which damage types grant stacks (all at G2). |
| **Host** | Host's damage vs wet gains stacks. If host lacks wet application, creates `imprint` carrier granting stacks on any hit (consumes wet). |
| **Deep Nesting** | Water G1 (donor) → Electric G2 (chain host) → Fire G4 (ember_splash): Chain hits grant stacks on wet targets; ember forks grant stacks per new target; 3rd fork triggers surge. Lineage: `retarget(chain)` → `retarget(fork)` — distinct carriers, no self-recursion. |

### Tactical Profile

| Dimension | Value |
|-----------|-------|
| **Single-target** | Fast stack build → big surge (G3) — boss deletion tool. |
| **Multi-target** | Team-wide stacks (G4) + traveling wave (G5) clears waves. |
| **Supporter Tower** | **High value**: team-wide amp (G2/G4) makes all damage towers on all fronts stronger. |
| **Element Synergy** | `wet_conducts` (Electric) → more chain hits = more stacks. `wet_freezes_faster` (Ice) → freeze = more hits = more stacks. `burn` (Fire) → ember forks = controlled release triggers. |
| **Performance** | Stack as integer on target (max 8). Decay via timer wheel (1 per 1.5s). Team-wide (G4) filters to wet targets only. No recursion, no new entities. |

### Spec Compliance

- Uses only existing carriers: `Damage`, `ThresholdCounter` (like Electric charge), `retarget`/`fork`, `AreaImpact`, `TravelingWave`, `ApplyStatus`.
- Uses existing status kinds: `wet`, new `resonance` as `mark`/`load` (like Electric charge, Cold threshold).
- No formulas in JSON — `tidal_surge` damage computed at runtime from hit × stacks, `TravelingWave` params are constants.
- Durations/radii/counts are fixed constants per grade (no scaling formulas).

---

## Why This Water Identity Works

| Differentiator | Water (Tidal Resonance) | Ice | Stone | Electric | Fire |
|----------------|-------------------------|-----|-------|----------|------|
| **Core Loop** | Wet counter → team amp → wave release | Threshold freeze control | Shred debuff amp | Charge → overload chain | Ember fork propagation |
| **Control Type** | **Amplification** (enables others) | Hard CC (freeze/root) | Armor shred (damage amp) | Chain damage spread | Area denial / DoT |
| **Team Play** | **G2/G4 explicit team-wide** | Self-contained | Self-contained | Chain helps allies indirectly | Ember helps allies indirectly |
| **Supporter Fit** | **Best in class** | Moderate (slow aura) | Low | Low | Low |

Water becomes the **"force multiplier" rune** — the one you put on a supporter tower to make every other tower on every front hit harder. This fits V2's four-road parallel design: one supporter on the castle front amplifies damage towers on all three lane fronts.

---

## Dropped Proposals (Summary)

| Proposal | Fatal Issue |
|----------|-------------|
| **Erosion** | Duplicates Stone `shred`; invents "armor" and max-HP damage (not in Damage family); death-spread duplicates Poison contagion. |
| **Undertow** | Push sign-flip (task forbade push variants); anchor merge & tower-DPS formula unsupported in graft model. |
| **Cavitation** | Backflow reskinned (delayed burst already G4); bubble-merge micro; grade-math in fuse violates "no scaling formulas" rule. |
| **Reflection** | Core idea novel (only defensive family) but carrier model doesn't support enemy-projectile interception; G1 needs field Water lacks. |
| **Hydroplane** | Requires continuous velocity/steering physics; tile-path system has no steering; `wet_trail` field missing; uncontrolled = random, not decision. |

---

## Implementation Notes

1. **Add `resonance` status** to `rune_mechanics_v1.json` → `statuses` with `kind: "mark"`, `max_stacks: 8`, `decay_per_sec: 0.667` (1 per 1.5s).
2. **G1–G2** use `ApplyStatus` on `Damage` carrier with `condition: "target_has_status:wet"`.
3. **G3** uses `ThresholdCounter` carrier (threshold=8) → `AreaImpact` op.
4. **G4** uses `Damage` carrier with `source: "ally"` filter + `condition: "target_has_status:wet"`.
5. **G5** swaps `AreaImpact` for `TravelingWave` op in the threshold release.

No new op families, no new carriers, no physics, no recursion.
