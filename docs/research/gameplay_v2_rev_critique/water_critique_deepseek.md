[0m
> build · deepseek-v4.1-flash-free
I'll start by reading both documents.
[0m✱ [0mGlob "*.md" [90m8 matches[0m
> build · deepseek-v4.1-flash-free
[0m→ [0mRead WATER_REWORK_CANDIDATES.md 
[0m→ [0mRead RUNE_IDENTITY_AUDIT.md 
> build · deepseek-v4.1-flash-free
[0m⚙ [0mexecute {"code":"const r = await Promise.all([\n  tools.search({ query: \"read file\", limit: 20 }),\n]);\nreturn r;"} 
> build · deepseek-v4.1-flash-free
[0m⚙ [0mexecute {"code":"const g = async (pattern, include) => {\n  try { return await tools.search({ query: \"grep\" }); } catch (e) { return String(e); }\n};\nreturn \"skip\";"} 
> build · deepseek-v4.1-flash-free
[0m✱ [0mGrep "lineage|supporter|tick_rate|0\.72|graft fee|GraftFee" [90min . · 34 matches[0m
[0m✱ [0mGrep "wet|water_hit|waterlog|puddle" [90min . · 40 matches[0m
> build · deepseek-v4.1-flash-free
Read both. Findings below, ordered by severity, not by document order.

---

## 0. Three cross-cutting defects that hit A *and* B

1. **Both delete Water's only control op and leave `kind: control` intact.** `push` is the sole displacement tool; after A or B, Water has zero control output (`wet` is an *enabler*, not control). That falsifies `RUNE_IDENTITY_AUDIT §1` row 5 and silently breaks the supporter matcher (`PLAYER_POLICY_SPEC` line 38 routes "Ice/Water/Light/Stone **enablers**") and the Crafting Evaluator's carrier/donor table. Re-kind Water to `support`/`debuff` in the same commit or the audit is internally inconsistent.
2. **Both regress Blood.** `RUNE_IDENTITY_AUDIT` lists `forced_bleed` as *"movement-driven DoT with Wind/Water/push"* — a named Blood identity pillar. Removing `push` deletes that synergy; neither doc prices it. Grade-preserving ≠ behaviour-preserving.
3. **Both are stealth buffs to the dominant build.** `wet_conducts` (Electric ×1.5 dmg, ×1.5 chain range) and `wet_freezes_faster` (Cold threshold −1) are in the interaction graph, not the ID table. Any rework that *increases wet uptime or duration* is an Electric/Ice buff. The audit checks ID overlap and misses interaction-graph overlap — that's the actual distinctness test.

---

## 1. Candidate B — Hydrostatic / Waterlog

| Attack | Verdict |
|---|---|
| **Infinite freeze refresh** | **Real, and the guard is written wrong.** `abyssal_tide` extends *all* statuses +1.0 s on a 1.5 s ICD → net **+0.67 s/s** until the `+50% over base` cap. So it isn't infinite — it **saturates permanently at 1.5× base duration**. The cap becomes the steady state; the ICD is decoration. Two problems: (a) "base duration" is undefined for reapplied/refresh-by-applier statuses (chill from a 2 APS host, `resonance`-style counters, aura statuses), so the cap never binds where it matters; (b) extending chill + wet while `wet_freezes_faster` is active roughly **doubles Ice freeze threshold reach and holds it ~1.5× longer** — B is an Ice buff wearing a Water label. Correct guard is **absolute remaining ≤ base duration** (a refresh, not a re-roller), evaluated against the *status definition*, not the current instance. |
| **DoT tick multiplication** | **Worse than it looks: it's a global DoT-economy multiplier.** `tick_rate_mult 1.25` is not a "tempo" stat — it's +25 % DPS on *every* DoT on the board, stacking multiplicatively with `burn` %, `toxic_stack`, `intensity`, `heat_wave`. That is structurally identical to Light `lit` (+15 % team amp), the thing Candidate D was rejected for — except B's is **stronger in a DoT meta and harder to see**. B fails its own distinctness claim. Compounded with G5: **1.25 × 1.5 = 1.875× total DoT damage per application** from a 2-slot investment, gated only by Water's own free G2. Also a parity hazard: `interval /= 1.25` drifts and frame-quantizes, so Godot and the Python sandbox disagree — which is exactly what Stage F is supposed to measure. Needs an integer accumulator (`accum += dt*mult; while accum >= interval: tick()`) and a multiplier snapshotted at application. |
| **Graft recursion** | **Low, but `pressure_crush` reaches a permanent-max steady state.** Tick acceleration emits no hit → no recursion. `pressure_crush` is a `StatusScaledDamage` *hit* graftable into high-frequency hosts; its own statuses feed its own multiplier, bounded by cap 5 → stable at ×2.0 but at **~100 % uptime** once `abyssal_tide` holds statuses. Functionally identical to removing the cap. |
| **Supporter dominance** | **B's worst structural flaw, and the doc calls it "Exceptional."** One supporter body projects `wet` + `waterlog` onto 2–4 carries (coverage per `PLAYER_POLICY_SPEC` V8) → **+25 % of three carries' DoT output for one cheap body with no attack investment**. Its value scales with *other towers' sunk cost*, not its own. Result: mandatory in every DoT comp, worthless in every non-DoT comp — the worst shape (binary meta presence). D was penalised for team amp; B is a stronger team amp that hides behind "only DoTs." |
| **Haste suppression** | **Binary hard-counter double-dipped into one slot.** Ice pays its entire identity for slow; `waterlog` gets full `mage`-archetype negation *plus* a DoT amp. Binary counters trivialise one camp profile and add zero decision depth. If kept: make it `×0.5 haste`, and make it the G3's *only* effect. |
| **Perf** | The "O(1) per enemy" claim is **false for G5**: every hit iterates all statuses on all enemies in `r 1.0` = O(statuses × enemies_in_radius) per hit, and duration writes invalidate any expiry-sorted cache → O(n log n) reinsert. ~15 k status writes/s on the 300-enemy bench. |

**Numbers that must be re-derived before Stage F:** the `pressure_crush` cap is a *purchasable* multiplier, not an earned one — 5 cheapest status appliers at depth 1 (flat 20 mana under `N17`) reach ×2.0 and it double-dips the same axis as `N25 Elemental Covenant`. It also isn't single-target-restricted despite the "boss payoff" framing.

---

## 2. Candidate A — Basin Share

| Attack | Verdict |
|---|---|
| **Graft recursion** | **This is a divergence bug, not a recursion risk.** `30 % to every other enemy in pool`, cap 8 → gain factor **0.3 × 7 = 2.1 > 1**. If shared damage is re-shareable at all, the series diverges — and a *per-chain* "lineage guard" still fails when two towers' chains cross (A→B from tower 1, B→A from tower 2). The guard must be a **global `non_shareable` flag on the damage event**, ignored by every share op, per frame. The doc says "lineage-guarded" without specifying this; as written it is exploitable. |
| **Infinite freeze refresh** | **Yes, and cleaner than B's.** `deluge` makes a merged pool a *persistent wet emitter with zero attacks*. `wet` never lapses → `wet_freezes_faster` threshold −1 is permanently on with no uptime cost, and there's no expiry window for the enemy. 5 s duration doesn't help (re-applied every hit; merge duration-refresh semantics are unspecified — a player will find it). Worse: `wet_douses_burn` clears wet, puddle re-applies → **A is a free hard-counter to Fire** (burn dur ×0.5 forever) plus a 2-writes-per-burn-tick loop. |
| **Supporter dominance** | **Internal contradiction.** `basin_share` shares *this tower's* damage; a supporter deals ~0 → **G3 is dead on supporters**. Only G4 survives, and G4's entire payoff belongs to Electric/Ice. So A's supporter is: *pay for a Water supporter, get value only if you already own Electric or Ice.* Binary dependency again. |
| **O(N²) perf** | **The doc is afraid of the wrong thing.** The share loop is **O(k), k ≤ 12** — bounded, not quadratic. Merge detection is bounded by `cap 12` pools. The genuine costs are (a) **pool-membership lookup per damage event** — if done by spatial query it's O(enemies) per event, 50 hits/s × 300 = 15 k/s; (b) **merge cache invalidation** thrashing membership every merge; (c) **VFX/damage-number instantiation** — 550 share events/s each spawning a number is the actual frame killer. Fix with a global per-frame share *budget* and coalesced visuals, not a per-pool cap. |
| **Single-target** | Not "weak" — **structurally zero**. 1 enemy in a pool ⇒ G3 shares to 0, G4 shares to 0, G5 merges nothing ⇒ a G5 Water tower deals exactly G1 damage vs a boss. Fails the single-boss benchmark by construction on ≥2 of 7 profiles. |
| **Cap semantics** | `cap 8` bounds *targets*, not *output*: 0.3 × 8 = **2.4× injection**, i.e. 3.4× total per hit — a G5-scale multiplier sitting on a G3. Fix: share a **fixed total budget** (30 % of the hit, split among targets), so output is invariant to pool size and swarms stop being free damage. |

**Verdict: B > A.** A is structurally dead on single-target and feeds the 85 % Electric/Poison build; B is a balance liability (DoT multiplier + binary counter + supporter dominance) but at least has a coherent single-target identity. Neither is shippable as written.

---

## 3. Candidate E — Hydrostatic Head (new)

**Fiction:** pressure grows with time submerged; it is *lost* when the medium is lost. Nothing else in the 14 families has a **revocable ramp** — Volcano ramps irrevocably, Blood `intensity` stacks per hit, `lit` is flat, `resonance` is per-hit. E is also **hit-rate agnostic**, the only amp that serves slow heavy towers.

- **G1 `water_hit`** — unchanged (8→120). *(constraint ✓)*
- **G2 `wet`** — unchanged (3–4 s, `control_resist_down 0.2`, all 3 interactions) + one O(1) field: `head` (int 0–5). **The interaction graph is untouched** — E cannot buff Ice/Electric, unlike A and B.
- **G3 `head_pressure`** *(replaces `push`)* — while continuously `wet`, `+1 head` per **0.5 s** (cap 5). Damage vs that enemy `×(1 + 0.05·head)` → **×1.25 at cap**. **Head → 0 the instant `wet` drops** (expiry, cleanse, or `wet_douses_burn`).
- **G4 `decompression`** *(replaces `backflow`)* — while `head = 5`, Water hits gain **+35 %** and splash **35 %** to enemies in `r 0.7`. Splash is flagged `non_decompressive` (cannot itself trigger) → **no cascade**. No ICD needed: the gate *is* 2.5 s of continuous wet.
- **G5 `pressure_wave`** *(replaces `wave`)* — Decompression radius `0.7 → 1.2`; wet enemies splashed gain `+1 head` (helps the *cluster* reach cap on the next event, never this one).

**Why the ramp can't be farmed:** head is *time-derived*, not hit-derived — no refresh op exists, so there is nothing to spam. `+50 %-over-base` pathologies are impossible because E never touches durations. `wet_douses_burn` now has a **legible cost** (burning a wet enemy zeroes its pressure), which converts a hidden interaction into a readable build decision — Fire+Water is deliberately anti-synergistic and the player can see it.

### 7-axis evaluation

| Axis | Result |
|---|---|
| **Native** | Strong single-target: ×1.25 sustained + ×1.6/35 % splash at cap. Weak vs `distributed` (needs 2.5 s of contact per target — fast lanes cap head at `min(5, wet_duration)`, i.e. **route-dependent self-balance**, a skill dimension no other amp has). |
| **Host** | Good. Grafted onto Fire/Poison: applies `wet` via donor, host damage gets ×1.25. **Cannot multiply the host's DoT rate** (unlike B) — the host's own damage only. |
| **Donor** | Good and *honest*: coefficient scales with `0.72^depth`, and it cannot grant value without a Water source to maintain `wet` — so it can't be stapled onto arbitrary hosts for free. |
| **Nested** | **Clean by construction.** Head accrual emits no event; Decompression is flagged non-decompressive and non-shareable. Zero recursion surface — no lineage guard needed anywhere. |
| **Single / Boss** | Strong — the primary use case. Time-based means heavy hitters get full value; no hit-rate tax. |
| **Multi / Swarm** | Moderate. One-hop `r 1.2` only, no chain, no hop scaling — deliberately weaker than `wave`/Meteor to avoid the propagation niche. |
| **Supporter** | **Structurally bounded — this is E's main win.** A supporter can only *sustain* `wet`; head accrues at 1/s **regardless of how many carries it covers**, and the amp is +25 % on direct damage, revocable. Value cannot scale with carry count the way B's 1.25× DoT rate does. Best case: supporter keeps 3 carries' targets wet → +25 % each, lost on any lapse. |
| **Perf** | O(1)/enemy: one int, one float, one timer. Only spatial op is the Decompression radius, rate-limited to ≤1 per enemy per 2.5 s → ≤120 queries/s at 300 enemies. **Cheapest of all five candidates.** |
| **Migration** | G3→G3 (amp, control→debuff: same role inversion A/B accept), G4→G4 (**`backflow` Replay → AoE splash is behaviour-preserving in the multi-target sense — better fidelity than A or B**), G5→G5 (`wave` AreaImpact → gated splash, same shape). |

**Residual risks to bench, not assume:**
- `+35 %/+35 %` at cap may be over-tuned vs `wave frac 0.4`; benchmark at equal cost before locking.
- Fast-lane maps make `head` unreachable (>3 s contact) → E may need a per-grade `head` accrual floor or it becomes a single-lane rune.
- ID hygiene: `head_pressure`, `decompression`, `pressure_wave` are free; **do not** reuse `pressure_crush` (B) or `confluence` (Wind G2).

**Recommendation:** bench **E vs B**, drop A. E preserves the audited interaction graph exactly, is the only candidate with zero recursion surface *and* zero supporter amplification, and is the only one that gives `wet`'s *duration* a reason to scale — which finally makes Water's G2 grade worth investing in.
