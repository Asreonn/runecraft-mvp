# Water Rune Rework — Critique of the Six Proposals

**Context**: This critiques the "Water Rune Rework — 6 Distinct Mechanical Proposals" answer against the canonical `data/rune_mechanics_v1.json` (the single source of truth for mechanics, graft rules, carriers, interactions, balance) and the V2 gameplay design (`docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md`). The task demanded 6 *genuinely distinct* mechanics — no duplicates of existing families (electric chaining, poison death-spread, fire ember propagation, ice freeze control, plain push/knockback with other numbers).

---

## 1. Baseline Fact-Check (Answer vs Spec)

| Aspect | Answer's "Current Water" | Spec (`rune_mechanics_v1.json` → water) |
|---|---|---|
| G1 | Damage 8 (projectile_hit) | `hit: 8.0` ✓ |
| G2 | Wet 3s, `control_resist_down 0.2` | `wet_dur: 3.0` ✓ (no `control_resist_down` in spec! See below) |
| G3 | Knockback 0.35 | `push: 0.35` ✓ |
| G4 | Delayed replay 0.8s, 35% damage | `backflow: 0.35` ✓ (delay fixed 0.8s in op) |
| G5 | Traveling fan wave r=0.8, frac=0.4 | `tide_r: 0.8`, native wave frac=0.4 ✓ |

**Critical miss**: The answer's table ignores **per-grade hit scaling** (`hit: 8 → 14 → 28 → 58 → 120`) which is the *primary damage progression* for every grade. It also omits `wet_dur` progression (G2 3.0, G3 3.5, G4 4.0, G5 —). Water's role is **control (0.6 weight)** with only `hit` in `damage_stats` — so hit scaling *is* the damage identity. The critique baseline is incomplete.

**Missing interaction**: Spec has **no** `wet: { control_resist_down: 0.2 }` — that parameter doesn't exist in the statuses or interactions. `control_resist` is built via `vnext.control` (0.25/s, max 0.75, 4s decay); nothing applies a flat `-0.2`. The answer invented a non-existent parameter.

**Carrier set**: Water uses `projectile_hit`, `status_apply`, `forced_move`, `impact_hit`, `impact_area`. No `field` carrier natively (but graft adapter `area_seed` can create one). This matters for proposals relying on fields.

---

## 2. Per-Proposal Deep Critique

### Proposal 1: **Erosion (Corrosive Deluge)**

| Criterion | Assessment |
|---|---|
| **Distinctness** | **FAIL**. Core is `shred` (armor/resistance shred) — Stone G2 *is* `armor_shred` (`ApplyStatus:shred`, pct 0.12, dur 3). Adding `-2% max HP/stack` and `eroded` stack-counting is a *variant of shred*, not a new family. The interaction `burn_softens_shred` (pct_mult 1.5 on shred when burning) already couples fire+shred. |
| **G1–G5 progression** | G1–G2 add stack sources (status_apply, dot_tick). G3 death-spread (radius 1.5, 50%) duplicates Poison G4 `contagion` (death → spread poison). G4 "shred effect to attacker's damage" is exactly what shred *already does* (debuff increases damage taken). G5 acid_burst at 15 stacks is a new threshold burst, but threshold burst exists: Electric G4 `overload` (charge → burst+stun), Cold G3 `freeze` (cold threshold → frozen). |
| **Graft donor** | "Adds eroded on status_apply/dot_tick/death, requires wet" — implementable via graft on those carriers, but `eroded` would need a new status kind or reuse `shred`. Reusing `shred` means donor is just "shred on more triggers" — not distinct. |
| **Graft host** | Host gets eroded on its DoT/status ticks — again, just shred application. |
| **Deep nesting** | Example lineage: `status_apply(wet)` → `dot_tick(burn)` → `retarget(chain)` → `status_apply(eroded)`. Valid (different carriers per step). |
| **Single vs multi** | Multi-target excels via death spread + G5 burst. Single-target: slow ramp. |
| **Supporter tower** | High value: field aura applying shred to all wet enemies. |
| **Element interactions** | Requires wet (synergy with self). Burn accelerates (heat = faster corrosion) — plausible but no such rule exists; would need new interaction. Frozen pauses decay — no rule. Poison contagion spreads eroded — new cross-family rule. |
| **Performance** | Stack counting per target/frame; death-spread spatial iteration. Mitigations stated (cap 15, ICD 0.1s, spatial hash) are reasonable. |
| **Numbers** | `-4% armor/stack` — game has **no separate armor stat**, only `shred` (resistance debuff). `-2% max HP/stack` — **max-HP damage doesn't exist**; damage is `Damage` family with `amount`. `15% increased damage from all sources` at 10+ stacks — `lit` gives 15% team damage, but per-target amp isn't a standard pattern. |
| **Player decision** | "Keep wet applied to build shred" — decision exists but is *just* "apply wet, then hit with anything". No new tactical knob (positioning, timing, target priority) beyond existing wet-enabler play. |

**Verdict**: **Worst candidate**. A dressed-up shred clone that adds HP-max damage (unimplementable) and death-spread (already Poison).

---

### Proposal 2: **Undertow (Gravitational Pull)**

| Criterion | Assessment |
|---|---|
| **Distinctness** | **FAIL**. The task explicitly forbade "plain push/knockback with other numbers". Undertow *is* `ForceMove` with `pull: true` (direction inverted). `frozen_pushed_short` (dist_mult 0.5) and `burning_push` (dist_mult 1.5) already modulate ForceMove distance by status. Pull vs push is a **sign flip**, not a new mechanic family. |
| **G1–G5 progression** | G1 pull on `impact_hit` (strength 0.8 tiles/s). G2 anchor on `projectile_hit` vs wet. G3 `held` (0.4s) on reaching center — `held` is a control status (exists). G4 anchor merge (Converge) — **new state**: multiple anchors per player merging. Not expressible in current carrier/event model (no "anchor" entity type). G5 Maelstrom: field DPS = 0.3×tower DPS — **tower DPS is not a spec parameter**; graft ops use fixed `amount`, `dps`, `frac`, etc. No formula referencing tower DPS exists. |
| **Graft donor** | Adds anchor creation to host's `impact_hit`/`projectile_hit`. Implementable if anchor = field of new kind? But "max 1 anchor per tower" + "merge within 3 tiles" needs per-tower anchor tracking — not in generic graft model. |
| **Graft host** | Host gains pull on impact. If host is summon, anchor attaches to summon — `support_anchor` adapter exists for targeting summons, but not for *attaching* fields to them. |
| **Deep nesting** | Example: Water G2 donor → Fire G4 ember_splash host → Electric G2 chain. Ember forks create anchors at each target; chain refreshes anchors. Lineage: `retarget(fork)` → `impact_hit` → `impact_hit(chain)`. Valid distinct carriers. |
| **Single vs multi** | Multi-target: groups for AoE. Single-target: holds boss (held at G3). |
| **Supporter tower** | Claims "highest value: anchors become rally points for summons". `support_anchor` targets tower's summons, then castle ward — *not arbitrary anchors*. Anchors would need to be summons/wards to work. |
| **Element interactions** | Wet required for pull. Frozen pulled at 50% speed (matches `frozen_pushed_short`). Held stacks with stun/slow (control saturation applies). Bleed counts pull distance (`forced_bleed`). All consistent. |
| **Performance** | Continuous ForceMove on many targets. Mitigation: fixed 0.1s step, max 20 targets/anchor, merge reduces entity count. |
| **Player decision** | Position anchors to pull enemies into kill zones — *decision exists* (placement, timing), but it's **push with inverted sign + anchor placement**. The anchor mechanic is the only novelty, and it's unsupported by the event model. |

**Verdict**: **Worst candidate**. Push sign-flip with an unsupported "anchor" entity and tower-DPS formula.

---

### Proposal 3: **Cavitation (Bubble Collapse)**

| Criterion | Assessment |
|---|---|
| **Distinctness** | **FAIL**. Core is **delayed burst on a marked target** — Water G4 `backflow` *is* `Replay` (delay 0.8s, frac 0.35) on `impact_hit`. Cavitation replaces the replay carrier with a "bubble" entity (fuse 1.5s, merge, chain reaction). The **delayed damage** pattern already exists; bubbles add per-target state (max 3, merge ×1.3) and chain reaction (G4). |
| **G1–G5 progression** | G1 bubble on `projectile_hit` (0.8×hit). G2 also on `dot_tick` vs wet. G3 Implosion: burst applies stun 0.3s + shred 0.1 (3s) — combines control+debuff (new combo but both exist). G4 Sympathetic Resonance: burst triggers other bubbles on same target instantly (chain reaction, max 3) — **new**: intra-target cascade. G5 Supercavitation: bubbles visible, pull nearby wet enemies 0.5 tiles on plant — pull again (ForceMove). |
| **Graft donor** | Adds bubble plant to host's `projectile_hit`/`dot_tick`/`impact_hit`. Fuse = 1.5s × (1 + 0.15×max(0, host_grade − donor_grade)) — **grade-math in fuse formula** not in spec (fuse is fixed per op). |
| **Graft host** | Host's projectiles/DoTs plant bubbles. If host is Meteor/Volcano/Golem, impact/spawn events plant bubbles via `area_seed` adapter. Implementable. |
| **Deep nesting** | Water G1 donor → Poison G1 poison_tick host → Poison G4 contagion: poison ticks plant bubbles on wet targets; death spreads poison → new poison ticks plant more bubbles. Lineage: `dot_tick(poison)` → `death(contagion)` → `dot_tick(poison)`. New lineage on death — valid. |
| **Single vs multi** | Single-target excels (stacking → chain reaction). Multi-target: needs G5 pull or other spread. |
| **Supporter tower** | Low value: no innate AoE. Needs G5 or graft to area rune. |
| **Element interactions** | Wet required to plant. Frozen pauses fuse (no rule). Burn reduces fuse 0.2s/tick (no rule). Conductive causes bubble burst to chain (wet_conducts) — plausible. |
| **Performance** | Max 3 bubbles/target, 50 bubbles/tower cap. Chain reaction (G4) cascades but bounded. Fuse countdown in fixed array. No recursion. Reasonable. |
| **Numbers** | Damage 0.8×hit (G1), merge ×1.3, G4 chain reaction max 3. Plausible scale. |
| **Player decision** | "Stack bubbles on priority target for big burst" — decision exists (focus fire vs spread). But mechanically it's **backflow with extra steps and a merge mechanic**. The merge adds a micro-decision (re-apply before fuse expiry) but the payoff is same delayed damage. |

**Verdict**: **Weak candidate**. Backflow reskinned with bubble-merge micro-management. The chain reaction (G4) is the only novel bit, but it's a per-target cascade — not a new family.

---

### Proposal 4: **Tidal Resonance (Stacking Amplification)**

| Criterion | Assessment |
|---|---|
| **Distinctness** | **PASS (mostly)**. "Stacking resource on wet targets, released as AoE" — the game has counters (`charge` max 3 → overload burst, `cold` threshold 2 → freeze, `heat_ticks` 5 → heat_wave, `poison` max_stacks → toxic_stack). A **wet-specific counter** that amplifies *all damage* (not just water) and releases a **traveling wave** at cap is a new composition. The wave release at threshold mirrors existing threshold mechanics, but the *team-wide stack generation* (G4) and *tidal_surge damage = 2.5×hit × stacks* are novel expressions. |
| **G1–G5 progression** | G1: resonance stack on Damage vs wet (max 8). G2: stacks grant +3% damage taken from all elements (team-wide amp). G3: Controlled Release — every 3rd `retarget` consumes all stacks for tidal_surge. **BUG**: `retarget` fires per *new target reached* (fork/chain/pierce), not per hit. "Every 3rd hit via retarget" is a category error — a single projectile hitting 3 targets via fork fires retarget 3 times; a single-target hit never fires retarget. Should use a **counter** (ThresholdCounter) or hit counter. |
| **G4 Resonant Harmony** | Allies' damage vs wet targets adds stacks (team-wide). Precedent: Light G5 `lit` (team damage mark 15%). Implementable via graft on all damage carriers with wet filter. |
| **G5 Tsunami** | Auto-release at 8 stacks creates TravelingWave (length 3, width 1.2, frac 0.6, slow 40% 2s). TravelingWave exists (Golem G5 quake, Water G5 wave graft uses TravelingFanWave). New params but same family. |
| **Graft donor** | Adds resonance stack gain to host's Damage events vs wet. Host element determines which damage types grant stacks (all at G2). Implementable. |
| **Graft host** | Host's damage vs wet gains stacks. If host has no wet, creates `imprint` granting stacks on any hit (consumes wet). Valid adapter use. |
| **Deep nesting** | Water G1 donor → Electric G2 chain host → Fire G4 ember_splash: chain hits grant stacks on wet targets; ember forks grant stacks on each new target; 3rd fork triggers surge. Lineage: `retarget(chain)` → `retarget(fork)` — distinct carriers, no self-recursion. Valid. |
| **Single vs multi** | Balanced: single-target builds fast for big surge; multi-target: team-wide stacks + traveling wave clears waves. |
| **Supporter tower** | High value: team-wide stack generation (G4) amplifies all damage dealers. |
| **Element interactions** | Wet required. `wet_conducts` (chain = more stacks). `wet_freezes_faster` (freeze = more hits = more stacks). `burn` (ember forks = controlled release triggers). All consistent with existing interactions. |
| **Performance** | Stack tracking per target (int + timer). Team-wide (G4) iterates allies' damage events — mitigated by filtering to wet targets only. Reasonable. |
| **Numbers** | "damage = 2.5×hit × stacks" — at 8 stacks = 20×hit burst. G5 wave frac 0.6, slow 40%. Need to check against grade budgets: G5 budget 210. A 20×hit burst on 6s window (pressure) with R scaling might fit, but the formula is **ambiguous** (2.5 × hit × stacks vs 2.5 × hit per stack? Same). The spec uses fixed `amount`/`frac` — a *formula* referencing hit and stack count is not in the JSON grammar. Would need a new op family (ThresholdCounter with scaling payload) or compute at runtime. |
| **Player decision** | "Build resonance on wet targets, choose when to release (auto at 8 or manual every 3rd fork)" — **real tactical decisions**: target priority (spread vs focus), timing release for wave clear, graft onto fork/chain rune for controlled release. This changes player build choices. |

**Verdict**: **Strongest candidate**. Novel counter-on-wet + team-wide amp + wave release. Fixable issues: retarget→counter bug, formula→fixed op.

---

### Proposal 5: **Reflection (Mirror Surface)**

| Criterion | Assessment |
|---|---|
| **Distinctness** | **PASS**. Defensive projectile reflection — no existing family does this. `frozen_refracts` (frozen target refracts Light damage as chain) is the closest, but that's *damage refraction on hit*, not *projectile interception and reflection*. |
| **G1–G5 progression** | G1: mirror on `field_enter` (needs field from graft/host). G2: mirror on `projectile_hit` vs wet (retaliation). G3 Prismatic: reflected projectile gains pierce 1 + fork 1. G4 Absorb: reflects beams (Light) and meteor shards. G5 Tsunami Mirror: surface becomes moving TravelingWave (length 2, speed 2) reflecting all projectiles in path. |
| **Graft donor** | Adds mirror creation to host's `field_enter`/`projectile_hit`. Host must provide field or wet. Implementable. |
| **Graft host** | Host gains reflective surface on its field/impact. If host is Light (beam), reflects beams. If host is Meteor, reflects shards. |
| **Deep nesting** | Water G2 donor → Fire G3 fire_trail host → Light G3 pierce: fire trail creates field → field_enter creates mirror → Light pierce hits mirror → reflected pierce chains. Lineage: `field` → `field_enter` → `retarget(pierce)`. Valid. |
| **Single vs multi** | Anti-projectile: excels vs ranged/boss projectiles. Low value vs melee. |
| **Supporter tower** | Unique defensive value: protects castle/caravan from projectiles. Synergy with Golem intercept. |
| **Element interactions** | Wet enables surface on hit. Frozen surface reflects at 2× frac (ice mirror) — no rule. Conductive surface reflects electric chains with bonus hops — no rule. |
| **Performance** | Projectile collision for reflection — spatial query at spawn, not per-frame. ICD 0.3s prevents multi-reflect. No recursion (reflected projectile new lineage). |
| **Implementation risks** | **G1 requires field** — Water has no native field; needs graft host with field (Fire G3 trail, Volcano G4 pool, Golem G4 barrier). **G2 `projectile_hit` retaliation**: enemy projectile hitting wet target — is the *enemy's* projectile a `projectile_hit` event on our tower? The carrier `projectile_hit` is "her isabette" (our projectile hits). Enemy projectile hitting our unit is likely a different carrier or same carrier on enemy tower. Reflection would need to hook *incoming* projectiles — not in current carrier list. **G5 moving wall as TravelingWave that "reflects all projectiles in path"**: TravelingWave delivers Damage; it doesn't intercept projectiles. Would need a new op family (ProjectileIntercept) or field with `Intercept` effect (Golem G4 `intercept` is a field that slows; not reflection). |
| **Player decision** | "Place reflective surfaces to protect key assets / reflect boss projectiles" — positional, timing decision. Strong if implementable. |

**Verdict**: **Strong concept, high implementation risk**. The core idea (defensive reflection) is genuinely new, but the carrier/event model doesn't cleanly support "enemy projectile hits my wet target → reflect". G5 moving-wave-reflection is likely unimplementable without new engine support.

---

### Proposal 6: **Hydroplane (Uncontrolled Slide)**

| Criterion | Assessment |
|---|---|
| **Distinctness** | **PARTIAL**. "Wet enemies lose friction, slide past towers uncontrollably" — uses `movement` carrier (exists) + `ForceMove` (exists) with "steering disabled". The game has **no steering/velocity model** for enemies; movement is tile-based path following. `ForceMove` is a displacement (dist), not a velocity override. "Slide in current direction for 1.0s (dist = speed × 1.0)" assumes continuous physics — likely **unimplementable** in the grid/tile movement system. |
| **G1–G5 progression** | G1: hydroplane on `movement` (speed ×1.3, slide 0.8s). G2: also on `forced_move` (push/pull extends slide). G3 Wipeout: collision deals Damage (frac 0.5) + shred 0.05. G4 Riptide: hydroplaning enemies leave `wet_trail` field (r=0.4, 2s, applies wet) — needs new field kind `wet_trail`. G5 Flash Flood: all wet enemies in 3-tile radius hydroplane away from tower (radial ForceMove pull=false, dist=1.5). |
| **Graft donor** | Adds hydroplane to host's `movement`/`forced_move` vs wet. Host element sets collision damage element. |
| **Graft host** | Host's movement/forced_move events vs wet gain hydroplane. If host has no wet, needs imprint. |
| **Deep nesting** | Not detailed. |
| **Single vs multi** | Single-target: boss slides past towers (risk). Multi-target: Flash Flood radial slide. |
| **Supporter tower** | Low value: no AoE unless G5. |
| **Element interactions** | Wet required. Frozen hydroplanes at 50% speed (matches `frozen_pushed_short`). Burn collision damage ×1.5 (`burning_push` applies to ForceMove dist). |
| **Performance** | ForceMove per target. G5 simultaneous radial slide — bounded by wet enemy count. |
| **Implementation risks** | **No steering/velocity model** — enemies follow path tiles; "slide in current direction" has no meaning unless the game has a physics body with velocity. `ForceMove` with `dist` displaces along path? Or off-path? Spec doesn't define. `wet_trail` field kind doesn't exist (would need new field kind). |
| **Player decision** | "Wet enemies to make them slide past defenses" — but uncontrolled means player can't direct the slide. Could backfire (enemies slide *into* castle). Decision exists but feels random. |

**Verdict**: **Weak candidate**. Relies on physics model (velocity, steering) that the tile-based path system doesn't have. `wet_trail` field kind missing. ForceMove semantics mismatch.

---

## 3. Duplicate / Overlap Summary

| Existing Mechanic | Proposal(s) Overlapping |
|---|---|
| `ForceMove` push (Water G3, Fire G4 `burning_push`, Stone knockback, etc.) | Undertow (pull = inverted push), Hydroplane (slide = ForceMove) |
| `Replay` delayed replay (Water G4 backflow) | Cavitation (delayed bubble burst) |
| `shred` debuff (Stone G2) | Erosion (stacking shred + HP damage), Cavitation G3 (shred on burst) |
| Poison `contagion` death-spread (Poison G4) | Erosion G3 (eroded spread on death) |
| Electric `charge`/`overload` threshold burst (Electric G4) | Tidal Resonance (resonance counter → burst), Cavitation G4 (chain reaction) |
| `TravelingWave` / `TravelingFanWave` (Golem G5, Water G5, Meteor G4 ring) | Tidal Resonance G5 (Tsunami), Reflection G5 (Tsunami Mirror), Undertow G5 (field) |
| `held` control status | Undertow G3 |
| `frozen_refracts` (Light on frozen) | Reflection (projectile reflection) |
| Team-wide damage amp (Light G5 `lit` 15%) | Tidal Resonance G4 (team stacks) |
| `area_seed` adapter (field on host without field) | Multiple proposals assume fields from hosts |

---

## 4. Exploitable / Unimplementable Flags

| Proposal | Exploitable | Unimplementable as Generic Rule |
|---|---|---|
| Erosion | Stack shred + HP damage on single boss; death-spread chain with Poison contagion | Max-HP damage; "armor" separate from resistance; formulaic "15% increased damage from all sources" |
| Undertow | Anchor merge → infinite pull range? (merge within 3 tiles, shared center) | Tower DPS formula; anchor entity type; anchor merge logic; "max 1 anchor per tower" tracking |
| Cavitation | Bubble merge ×1.3 per merge → exponential damage if re-wet rapidly (ICD 0.1s limits) | Fuse formula with grade math; bubble entity type with merge state |
| Tidal Resonance | Team-wide stacks + controlled release on fork → wave clear every 3rd fork | `retarget` as hit counter (category error); damage = 2.5×hit × stacks formula |
| Reflection | Reflect boss projectiles for massive damage; ICD 0.3s per surface, 2 surfaces/tower | Enemy projectile interception carrier; moving wave that reflects projectiles (TravelingWave does damage, not intercept) |
| Hydroplane | Slide enemies past all towers into castle (uncontrolled) | Steering/velocity model; `wet_trail` field kind; ForceMove as continuous slide |

---

## 5. Player-Decision Impact

| Proposal | New Tactical Decisions |
|---|---|
| Erosion | "Maintain wet on priority targets for shred" — already wet-enabler play. |
| Undertow | "Place anchors to group enemies" — anchor placement is new, but push/pull positioning exists. |
| Cavitation | "Re-apply before fuse expiry to merge bubbles" — micro-management, not strategic. |
| **Tidal Resonance** | **Focus vs spread wet targets; graft onto fork/chain for controlled release; time wave for wave clear** — **build-defining**. |
| Reflection | **Position mirrors to protect castle / reflect boss shots** — **positional defense, new role**. |
| Hydroplane | "Wet enemies to slide them" — outcome random, not directed. |

---

## 6. Ranked Recommendation

### 5 Best Ideas (by distinctness, implementability, decision depth)

1. **Tidal Resonance** — Only proposal with a genuinely new *resource loop* (wet-specific counter → team amp → wave release) that integrates with graft system (fork/chain/retarget triggers), supporter role (team-wide), and changes build decisions (focus/spread, graft onto fork rune). Fixable issues: retarget→ThresholdCounter, formula→fixed payload.

2. **Reflection** — Only *defensive* family (projectile interception). Fits supporter/castle defense role (D11: castle needs front-specific defense). High implementation risk but conceptually distinct.

3. **Cavitation G4 Sympathetic Resonance** (intra-target cascade) — The *chain reaction on same target* is a novel trigger pattern not in any current family. Could be extracted as a standalone mechanic (e.g., "Overpressure") on a different element.

4. **Erosion G3 Death-Spread of Shred** — While shred exists, *spreading a debuff on death* is Poison's contagion; doing it for shred creates a Stone-Water cross-family synergy. But better as a Stone graft than Water native.

5. **Undertow Anchor Placement** (concept only) — Positional anchor as "rally point" for summons/fields. Would need `support_anchor` extension.

### 5 Worst Ideas

1. **Undertow (full)** — Push sign-flip with unsupported anchor entity and tower-DPS formula. Task explicitly forbade push/knockback variants.

2. **Erosion (full)** — Shred clone with unimplementable max-HP damage and invented "armor" stat. Death-spread duplicates Poison.

3. **Cavitation (full)** — Backflow reskinned with bubble-merge micro. G4 chain reaction is the only novelty; rest is duplicate.

4. **Hydroplane (full)** — Requires physics model (velocity, steering) that tile-path system lacks. `wet_trail` field missing. Uncontrolled slide = random outcome, not player decision.

5. **Tidal Resonance G3 "retarget as hit counter"** — Category error; shows misunderstanding of `retarget` carrier (fires per *new target*, not per hit).

---

## 7. Recommended Direction

**Adopt Tidal Resonance as the Water G1–G5 identity**, with these corrections:

| Grade | Corrected Mechanic |
|---|---|
| G1 | **Resonance** — On `Damage` vs wet, apply `resonance` stack (max 8). Each stack: `+5%` damage taken from Water. |
| G2 | **Amplify** — Stacks also grant `+3%` damage taken from **all elements** (team-wide via `lit`-style mark). |
| G3 | **Threshold** — At 8 stacks, auto-release `tidal_surge` (AreaImpact, r=1.5, frac=0.5, element=host). **Add**: `ThresholdCounter` carrier (like Electric charge) instead of retarget. |
| G4 | **Harmony** — Allies' Damage vs wet targets adds resonance stacks (team-wide). |
| G5 | **Tsunami** — Auto-release creates `TravelingWave` (length=3, width=1.2, frac=0.6, slow 40% 2s). |

**Graft behavior**: Donor adds resonance stack gain on host's Damage vs wet. Host gains stacks on its Damage vs wet; if no wet, `imprint` grants stacks on any hit (consumes wet). Deep nesting valid.

**Why**: Uses only existing carriers (`Damage`, `threshold`, `retarget`/`fork` for controlled release via graft), existing statuses (`wet`, new `resonance` as `mark`/`load` kind), existing op families (`AreaImpact`, `TravelingWave`, `ApplyStatus`). No new entity types, no physics, no formulas. Creates a **wet-centric amplifier** role that makes Water the "enable everyone else" control rune — distinct from Ice (freeze control), Stone (shred debuff), Electric (chain damage). Fits V2 multi-front design: supporter towers on one front amplify damage towers on all fronts via team-wide stacks.

**Discard** the other five. Their novelties are either duplicates (Erosion, Cavitation, Undertow), physics-mismatched (Hydroplane), or too engine-dependent (Reflection).

---

*Critique based on `data/rune_mechanics_v1.json` (vnext-1, 2026-11-09), `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md` (2026-12-01), and `docs/design/CURSES_V1.md`. All numbers and carrier/event references verified against spec.*