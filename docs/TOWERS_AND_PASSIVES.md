# Tower classes, tower rarity and passive runes — design v1 (2026-11-02)
> **SUPERSEDED:** Superseded by VN3 bodies (18 Nov) and VN3-2b passive removal. Kept solely to explain pre-v12 save validation/refund (`scripts/towers.gd` predicates). No live producer may create passives. Do not delete.

Agreed with the user (TODO §O–Q). This document is the implementation contract.

## Principles
- **Runes decide WHAT a tower does; the tower class decides HOW it delivers it.**
  - Every class works with every rune and every graft, like Path of Exile 2, where any class can use any skill.
  - Classes never touch the rune compiler (`rune_lib.compile_recipe`). They change delivery (targets, rate, range,
    shape) and multiply numbers at runtime.
- **Passive runes** are a second item type, like Path of Exile support gems. They go into a tower's passive slots.
  - Each one boosts one MECHANIC FAMILY wherever it appears in the tower's compiled recipe: in the main rune and in
    every graft, at any depth.
  - A passive rune that finds nothing to boost in a tower says so in the UI ("no effect in this tower"). It is still
    allowed.
- **Deterministic numbers.**
  - Passive runes have 5 tiers with fixed values. There are no random ranges.
  - A tower's rarity rolls its stats once, inside fixed ranges, from a seed. The seed is the run seed plus the
    tower's serial, so save / load and replays give the same tower.
- **No new art in v1.** Passive runes must still look different from normal runes in the inventory (see UI). UI
  pieces reuse the existing Penpot textures: slot5_*, act_*, chips and grade_g1..g5 lights. No procedural UI art.
- **Data-driven.** All numbers live in `data/towers_v1.json`. GDScript reads them; there is no class- or
  passive-specific code beyond one handler per delivery shape and per modifier kind.

## Tower classes (`towers_v1.json` "classes")

| id | Name EN / TR | Delivery | Base modifiers |
|---|---|---|---|
| `sharpshooter` | Sharpshooter / Keskin Nişancı | one target, as today | attack speed ×1.25, range +1.5 tiles |
| `volley` | Volley / Yaylım | each attack hits up to 3 different targets in range, nearest to the castle first; each target is its own root event at power ×0.5 | — |
| `siege` | Siege / Mancınık | slow, heavy shots. Each hit also splashes: generic AreaImpact r 0.6, frac 0.4, carrying the hit's payload | attack speed ×0.55, power ×1.8 |
| `nova` | Nova / Nova | each attack fires one root event at every enemy in range (max 8) | range ×0.6, power ×0.45 |
| `focus` | Focus / Odak | continuous beam on one target. Power ramps 0.4 → 1.4 over 3 s on the same target and resets when the target changes. | attack speed ×2.5 |
| `trapper` | Trapper / Tuzakçı | lays a rune trap on the path cell just ahead of the front enemy in range. Max 3 live traps, life 10 s. The first enemy stepping on a trap fires one root event there. | attack speed ×0.7 |

Notes on the classes:
- The current tower is `sharpshooter` with rarity `common` and no rolls. It is the default for old saves and for
  every existing test.
- **Summon and meteor runes** (volcano, golem, hive, meteor) keep their own delivery. Classes give them only the
  multipliers: attack speed scales summon attack periods (like `game.pace`), power scales root power, range scales
  the summon trigger range. The class card says so.
- Attack speed multiplies with `game.pace("attack_speed")`; power multiplies the root event power with
  `game.pace("hit_damage")` (`tower.root_ctx()`).

## Tower rarity (Balatro-like)

| rarity | tier light | passive slots | roll ranges, uniform, rounded to 0.01 |
|---|---|---|---|
| common | grey (grade_g1) | 0 | attack ×1.00, power ×1.00, range +0 |
| uncommon | green (g2) | 1 | attack ×1.00–1.08, power ×1.00–1.08, range +0–0.5 |
| rare | blue (g3) | 1 | attack ×1.05–1.15, power ×1.05–1.15, range +0–0.75 |
| epic | purple (g4) | 2 | attack ×1.10–1.22, power ×1.10–1.22, range +0.25–1.0 |
| legendary | gold (g5) | 2 | attack ×1.18–1.30, power ×1.18–1.30, range +0.5–1.25 |

**Getting towers.** Building a tower (B / Build) now builds the class chosen in the Shop.
- The Shop gets a "Towers" row: the 6 classes, the current one highlighted.
- Rarity is rolled from pack weights 60 / 25 / 10 / 4 / 1 %, also seeded.
- Chests and merchants come later (TODO Q5).
- The stone price stays the existing `economy.tower_cost()`.

## Passive runes (`towers_v1.json` "passives"): 5 tiers, fixed values

| id | Name EN / TR | Family it boosts | T1 / T2 / T3 / T4 / T5 |
|---|---|---|---|
| `swift_decay` | Swift Decay / Çürüme Hızı | DoT statuses (burn, poison, bleed): tick interval ÷ (1+x); duration unchanged; tick grafts fire more often | x = 0.15 / 0.25 / 0.35 / 0.45 / 0.60 |
| `chain_master` | Chain Master / Zincir Ustası | ChainTransfer hops and Pierce n | +1 / +1 / +1 / +2 / +2 targets; propagator power ×1.00 / 1.05 / 1.10 / 1.10 / 1.15 |
| `lingering` | Lingering / Kalıcı Etki | control: slow pct and dur, freeze dur, stun dur, ForceMove dist | ×1.10 / 1.20 / 1.30 / 1.40 / 1.50 |
| `breaking_point` | Breaking Point / Kırılma Noktası | thresholds: cold_threshold, charge max, poison max_stacks, bleed max_int, all −1 (min 1); threshold events' damage ×(1+y) | y = 0 / 0.10 / 0.20 / 0.30 / 0.40 |
| `expanse` | Expanse / Genişleme | AreaImpact r, ground-field r (+x); SpawnFragments n (+k) | x = 0.10 / 0.20 / 0.30 / 0.40 / 0.50; k = 0 / 0 / 1 / 1 / 2 |
| `soul_tether` | Soul Tether / Ruh Bağı | summon life (main summon and mini summons) | ×1.15 / 1.30 / 1.45 / 1.60 / 1.75 |
| `echo` | Echo / Yankı | every N-th attack, the tower's grafted ops (depth > 0) run twice | N = 6 / 5 / 5 / 4 / 3 |
| `blood_oath` | Blood Oath / Kan Yemini | each kill by this tower: root power +p, cap c. Kept for the run and saved. | p = 0.2 / 0.3 / 0.4 / 0.5 / 0.6 %; c = 20 / 30 / 40 / 50 / 60 % |
| `momentum` | Momentum / İvme | firing at the same target ramps attack speed up to ×m over 4 s; resets on a new target | m = 1.3 / 1.45 / 1.6 / 1.8 / 2.0 |
| `harvest` | Harvest / Hasat | mana per kill by this tower | +0.5 / 1 / 1.5 / 2 / 2.5 |

**How a passive applies.** `towers.gd apply(compiled, passives, cls) -> compiled'` is a pure function. It works on a
deep copy of the tower's compiled program, walks every op (slots included) and changes the params of the families
it targets.
- `rune_lib.compile_recipe` and its Python twin stay byte-identical: compiler parity is untouched.
- The tower runs the modified copy.
- Runtime passives (`echo`, `blood_oath`, `momentum`, `harvest`, `swift_decay` tick interval) are read by
  tower / combat code from the tower's passive list.
- Two copies of the same passive in one tower do not stack: the higher tier wins.

**Items.** A passive rune in the inventory is `{"passive": id, "tier": 1..5}`, next to normal rune nodes `{rune,
grade, grafts}`.
- Two equal passives of the same tier combine into the next tier, through the same drag-drop combine as runes.
- The Shop sells a passive pack (mana; price in `towers_v1.json`). It gives a random passive id; its tier comes from
  the pack weights 70 / 22 / 6 / 1.5 / 0.5 %. The seeded RNG makes it deterministic.
- Passive runes cannot be grafted and cannot be socketed as a tower's rune.
- Normal runes cannot go into passive slots.

## UI (no new art)

**Inventory slot of a passive rune:**
- the tier light (grade_g*);
- a dark inner square (slot5_locked look), so it never reads as a rune cube;
- a 2–3 letter abbreviation of its name, bold, centred.

The tooltip shows name, tier, the value at this tier and "boosts: <family>".

**World menu of the selected tower** (`ui/tower_ring.gd`):
- a row of passive slots (slot5_* textures) under the three medallions, one per slot of the tower's rarity;
- slots are drop targets for passive runes from the inventory; dragging out returns the passive to the inventory;
- the plate shows class name and rarity colour, e.g. "Volley · Rare";
- a passive with no effect in this tower shows the slot5_invalid rim and the tooltip says why.

The **tower card** (bottom left) shows class, rarity and the rolled stats as one compact line.

## Save / load
- Save format v4: the tower gets `class`, `rarity`, `rolls` and `passives`; inventory items may be passive items;
  blood_oath progress is saved.
- v3 saves load as sharpshooter / common / no passives.
- `check()` rejects unknown class / passive ids and bad tiers.

## Sandbox
An experiment's tower accepts `"class"`, `"rarity"` (rolled with the experiment seed) and
`"passives": [["chain_master", 3], ...]`. The report lists them per tower.

## Tests
- every class delivery (targets per attack, rates);
- every passive's effect on compiled params or on its runtime counter;
- passives work inside grafts;
- "no effect" detection;
- determinism of rolls and packs;
- combining passive items;
- save v4 round trip and v3 compatibility;
- UI: drag a passive into a ring slot and out again.

## Implementation decisions (v1)

- A bare tower / migrated save uses `rolls: {}` to preserve the exact old sharpshooter balance. Explicit builds
  (including the Shop's initially selected Sharpshooter) get the authored class modifiers and seeded rarity rolls.
  This distinguishes the historical default from the +25% attack / +1.5 range class in the table above.
- The passive pack costs **40 mana**; passive combines cost **4 / 8 / 12 / 16 mana** for source tiers 1–4.
  These provisional prices live in `towers_v1.json`.
- Bleed is movement-driven in the existing runtime, rather than a timed DoT. Swift Decay accelerates its damage
  and move-graft distance clock by the same factor; its duration stays unchanged. Burn / poison retain per-tick
  damage and get shorter tick intervals. Global `scale.hit_damage` still follows its existing root-event contract
  (it does not scale DoT / field DPS).
- Echo counts one volley / nova / summon attack, rather than each target. It repeats each graft subtree once,
  including nested slots, shares the original application budget, and respects existing mini / off-carrier
  cooldowns. Ramp state and Echo's attack counter are transient between saves; Blood Oath is persistent.
- Momentum follows the primary/front target for multi-target delivery and the native summon target for summons.
  A focus beam uses the original rune's attack period divided by its class attack multiplier.
- Blood Oath progress is retained when removed; the currently equipped tier caps its active bonus. Harvest credits
  the killing tower (including that tower's delayed statuses, fields and mini summons), in addition to normal income.
- Ground fields keep their historical one-cell coverage with no supports. Expanse adds radius coverage to expanded
  fields / trails only. Mini-summon cooldowns extend with Soul Tether so their extended life does not overlap itself.
- Save v4 persists tower serials and the next build / pack serials, including after sales. Validation also accepts
  a tower entry omitting *all* v4 tower fields as a neutral legacy entry (the existing robustness fixture uses this
  shape); partially specified or unknown v4 tower data is rejected. Unplaceable passive items remain in the saved
  recovery list, like unplaceable runes.

## Display names (chosen 2026-11-02 from gpt-6-luna proposals, `docs/research/names_v1/NAMES_PROPOSALS_gpt6luna.md`; ids unchanged)

| id | EN | TR |
|---|---|---|
| sharpshooter | Deadeye | Uzakgöz |
| volley | Barrage | Yaylım |
| siege | Bombard | Kuşatma |
| nova | Pulse | Dalga |
| focus | Sear | Kavur |
| trapper | Snare | Kapan |
| swift_decay | Agony | Sızı |
| chain_master | Ricochet | Sekme |
| lingering | Stasis | Mühür |
| breaking_point | Fracture | Çatlak |
| expanse | Bloom | Yayılma |
| soul_tether | Undying | Dirim |
| echo | Echo | Yankı |
| blood_oath | Blood Oath | Kan Yemini |
| momentum | Overclock | Hararet |
| harvest | Soul Siphon | Ruh Hasadı |

## Passive v1 implementation audit (2026-11-02)

No price, drop weight, tier value or strength changed in this audit.

- Agony accelerates burn/poison clocks without shortening duration. Bleed is a movement
  effect: its damage per tile and movement-graft clock both multiply by `1+x`; an immobile
  enemy receives no native bleed damage. The table's “tick interval” wording includes this
  distance-based clock and does not mean bleed acquired a timed damage tick.
- Echo's repeated graft operations retain the original node ICD, generation cap and shared
  event budget. Expansion now precedes cooldown admission; the prior order admitted two
  mini summons from one node on an Echo event. Suitability is structural (`depth > 0`), not
  a guarantee that a delayed carrier will fire or that a repeat removes additional HP.
- Fracture reduces poison's maximum stacks as well as its threshold. Earlier threshold
  grafts can therefore trade against lower sustained poison damage. This is the authored
  rule and remains unchanged pending a design decision.

Evidence and finite reproduction tools: `tests/test_passive_v1.gd`,
`tools/passive_v1_controlled.gd`, `tools/passive_v1_experiments.py`.
