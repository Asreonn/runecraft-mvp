# Rune Mechanics v2 — depth and width scaling (2026-11-01)
> **SUPERSEDED IN PART:** Dated measurements (2026-11-01) under models v1/v2 — current coefficients are RuneKit vNext + BA18 (DECISIONS). Do not implement from the tables below; they are kept as measurement history.

Unlimited grafts and nested donors stay. What changes is how much **numeric power** a graft adds; whether a
mechanic **happens** is kept separate. Rules: `docs/DECISIONS.md` decision 12, `docs/RUNE_MECHANICS.md` §5.
Both engines implement the same rules (`scripts/rune_lib.gd` + `scripts/combat.gd`, Python
`rules/python/resolver.py` + `sim.py`). `coefficients.model = "v1"` in
`data/rune_mechanics_v1.json` restores the old model in both, for measurements only.

## Rules

| | v1 (before) | v2 (now) |
|---|---|---|
| Depth | damage-class numbers ×0.7 per graft level | **×0.72** per level (damage, DoT, field damage, propagator power / fraction, Mana siphon / mark); control ×0.85 unchanged |
| Width | only same-element `Damage` at one depth: ×1, 0.5, 0.25, then **0.125 forever** (a floor → unbounded sum) | every op list (one event or one sub-event slot): grafted ops grouped by **effect family**, strongest first, rank r × **0.75^r**, **no floor** → a family stays below 4× its strongest graft |
| Families | — | damage + element · burn · poison · bleed · charge burst · ice shards · ground-field kind · push · Mana siphon · chain · pierce · area · fragments · multi-impact |
| Not width-scaled | — | host (depth 0) ops; utility statuses (slow, wet, shred, blind, lit, stun, Mana mark) — strongest wins at runtime |
| Activation | — | hop / pierce / fragment counts, durations and radii are never scaled |
| Generations | fixed `max_generation = 2`: a propagator at recipe depth ≥ 3 never ran | a propagator of depth d runs while `gen < 2 + (d − 1)`, hard cap 8; emergent spreading still gets 2 |
| Budget | 16 applications per root event; empty recursion continued after it was spent | propagation stops as soon as it is spent |
| Order | each hop's nested sub-event ran right after the hop | every target of a propagator receives the carried payload first, nested sub-events run afterwards (deep, weak grafts cannot starve the strong first hops) |

Unchanged: per-tower DoT instances, strongest-wins utility statuses, death effects credited to their owner (decision
10), Mana income caps per producing node, event coefficients per carrier, G1–G5 stats.

## Measured (Python reference, `docs/archive/reports/mechanics_v2_measure.md`, 8 enemies with 10⁷ HP, one tower, 14 s)

**Width** — DPS with n identical donors on one ability, v1 → v2:

| Recipe | n = 1 | 4 | 16 | 64 |
|---|---|---|---|---|
| `fire3{fire_hit:[fire1 × n]}` | 14.9 → 15.0 | 18.1 → 21.4 | 23.5 → 26.0 | **45.1 → 26.1** |
| `fire3{fire_hit:[poison3 × n]}` (DoT) | 18.6 → 18.8 | 40.3 → 31.7 | 127 → 40.8 | **475 → 41.1** |
| `fire3{fire_hit:[electric3 × n]}` (chains) | 29.2 → 29.6 | 60.1 → 57.5 | 79.8 → 59.8 | **159 → 58.7** |
| `fire3{fire_hit:[water3 × n]}` (push) | 15.0 → 15.2 | 18.4 → 21.7 | 27.9 → 28.6 | **56.0 → 28.8** |
| `fire3{burn:[electric1 × n]}` (tick) | 13.3 → 13.4 | 15.0 → 16.9 | 18.0 → 19.4 | **29.9 → 19.5** |

**Mana per hit** from `fire3{fire_hit:[mana3 × n]}` (raw siphon, before the per-node caps):

| n | 1 | 2 | 4 | 8 | 16 | 32 | 64 |
|---|---|---|---|---|---|---|---|
| v1 | 8.0 | 18.9 | 42.2 | 96.2 | 239 | 667 | **2087 (261×)** |
| v2 | 8.3 | 18.6 | 37.4 | 59.0 | 69.3 | 70.5 | **70.5 (8.5×)** |

The open "recipe width × Mana siphon" question is closed by this rule; no per-tower Mana cap is needed.

**Depth** — nested donors, d = 1 → 8 (`…{ability:[donor{ability:[donor …]}]}`):

| Recipe chain | v1 | v2 |
|---|---|---|
| electric chain in chain (`fire3{fire_hit:[electric3{chain:[…]}]}`) | from d = 4 the inner chains are **blocked** (32 blocked runs), hops stop at 48 | 0 blocked; hops 48 → 80; DPS 30.9 → 31.0 at d = 8 |
| light pierce → nested chains | blocked from d = 3 (20) | 0 blocked; hops 30 → 110 |
| stone fragments → nested chains | blocked from d = 3 (14) | 0 blocked; hops 21 → 65 |
| burn tick → nested chains | 55 blocked at d ≥ 4 | 27 (only the status-spreads-once rule, intended) |
| fire hit → fire hit (pure damage) | DPS keeps rising (16.5 at d = 8) | 13.1 at d = 8 (depth ×0.72 and width on one event) |
| poison contagion / frozen-death shards nested | contagions 5 → 10, shards 2 → 1 | contagions 5 → 10, shards 3 → 3 |

Deep mechanics now run, but at depth-scaled power. When the event budget (16) is full, further hops stop: chains
saturate at 80 hops for d ≥ 5 in this setup. That is the budget doing its job, not the generation rule.

## Tests

- **Adding a weaker donor never lowers the total**: `tests/python/test_monotone_v2.py` adds a G1 donor of every compatible
  rune to every open ability of 11 base recipes. 403 additions, **0 drops > 2 %**, worst 0.00 % (v1: also 0).
- Python `test_mechanics.py` **136/136**. The 24-node stress recipe now reaches generation 3; its bound is the hard
  cap.
- Godot `tests/test_mechanics_v2.gd`: v2 selected, 64 Mana donors < 4× one, strongest keeps full value, 64
  same-element damage donors < 4× one, host never scaled, depth ×0.72, utility slow not width-scaled, generation
  allowance, no re-spread. Suite **1475/1475**.
- Compiler parity Godot ↔ Python on 142 recipes (all scenarios + every measurement recipe): **142/142** identical
  programs (two locked-receiver errors differ only in message text).
- Godot suite after the parity fix below: **1477/1477**.
- **Combat parity** (Codex c2, local snapshot ebacc10; `docs/research/parity/REPORT_ebacc10.md`):
  - Python 136/136, Godot 1475/1475, monotone 403 / 0 drops.
  - Damage parity is unchanged: grid 55/110, replay 78/110. The rest are the documented grid / continuous
    differences.
  - With `model = "v1"`, every historical metric of all 147 cases comes back in all three engines. That rules out
    side effects from the world / fog work.
  - **No bug was introduced by v2.**
- **C1, an older port bug found by c2 and fixed.** Godot sorted a hit's payload with an unstable sort. With five
  Water donors, a Wet could run before the hit's own Burn and douse it: 3 statuses instead of Python's 6, and a
  burn cut from 3 s to 1.5 s. It now uses a stable sort by (priority, compiled order), and
  `tests/test_mechanics_v2.gd` checks 6 statuses and a full 3 s burn.
- **Godot-side old / new measurement** (c2, 226 configurations per engine,
  `docs/research/mechanics_v2/MEASURE_GODOT_v2.md`):
  - 64 fire donors: grid DPS 44.2 → **25.2** (replay 44.0 → 25.0).
  - 64 Mana donors: raw siphon income 18,779 → **635** in both Godot modes.
  - Deep branches can still hit the 16-application budget before reaching the leaf, so extra depth does not
    guarantee leaf activation.

## Economy after v2 (Godot, classic map, seed 3, 8 waves; `docs/archive/reports/mana_economy.md`)

Single Mana runes are not grafts, so the approved baseline is unchanged: front Mana G1 / G3 / G5 = 244 / 689 / 1256
rune mana, exactly as before. The grafted variant `fire3{fire_hit:[mana5]}` moves by depth 0.70 → 0.72:
1053 → 1064 rune mana in front, 273 → 267 at the back.
