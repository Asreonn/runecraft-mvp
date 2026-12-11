# Crafting v3 — graft ONE chosen ability of the donor (design, 2026-11-02)
> **SUPERSEDED IN PART:** pick semantics below stay binding (including pickless legacy for old saves). Depth/power now follow BA18 + RuneKit pressure (DECISIONS); the caps listed in rule 4 were removed 9 Nov. Save: v14 writer, v5 nodes load as legacy. Poison G3 / water slot rows below lag the corrosion/water migrations.

User request (TODO §AB6, Turkish, summarized): "When a rune is grafted onto another we currently graft everything.
Instead graft ONE ability of the donor that is open at its grade. Example: Ice freeze ← Fire 'fire trail' → when an
enemy freezes the ground around it burns; graft Ice 'chill' onto that → whoever enters it is also slowed. Dragging
the rune onto the slot opens a small popup asking which ability to graft." Keep the 0.72 depth coefficient and the
event budget; the old price / power balance must be re-measured afterwards. Do not present an ability that does
not exist. Old recipes and saves must keep working.

## 1. Rules

1. **A graft node carries `pick`**, the id of ONE ability of the donor rune that is open at the donor's grade.
   Recipe text: `donor<grade>:<ability>`, e.g. `ice4{freeze:[fire4:fire_trail]}`. Canonical text keeps the pick.
2. **Only the picked ability is exported** (its ops and only the parameters that belong to it, table below), plus
   the donor's own grafts that sit on THAT ability's slot. Grafts the donor carries on other abilities do not travel:
   the craft UI returns those runes to the inventory (it lists them before the player confirms) — nothing is lost
   silently.
3. **Legacy nodes** (no `pick`, all recipes and saves made before v3) keep today's behaviour where they already are:
   every open ability is exported. Compiler parity and every existing test stay valid. **They never enter a new graft
   that way** (user, 2026-11-02): every new graft carries a pick (callers without a picker get the donor's highest open
   ability), and inside the picked branch every pickless node returns to the inventory with its subtree. Returns are
   checked against inventory capacity; if they do not fit, the graft is refused atomically (decision 21).
4. Depth/power: BA18 + RuneKit pressure (DECISIONS). Caps listed here (0.72 depth, event budget, off-carrier ×0.5/ICD, mini caps) were removed 9 Nov. Save: v14 writer, v5 nodes load as legacy. Pick semantics (rules 1–3) stay binding, including pickless legacy.
5. **Godot and Python together** (parser, canonical text, compiler, op text, cost) with parity tests for picked
   recipes; save format v5 (nodes may carry `pick`; v4 loads as legacy).

## 2. What each ability exports when picked

"cold+" means the cold status with the threshold and freeze always included (shards / nova need a freeze to exist).
Parameters not listed are dropped from the exported op (e.g. a picked `burn` leaves no trail).

| Rune | Ability (grade) | Exported when picked |
|---|---|---|
| Fire | fire_hit (1) | Damage fire `hit` |
| | burn (2) | burn status (`dps`, `dur`) — no trail |
| | **fire_trail (3)** | **NEW: ground field at the event position** — kind `fire_field`, radius `trail_r`, duration `trail_dur`, native fire damage `trail_dps` per tick; the donor's grafts on its `trail` slot run on the enemies in the field each field tick (and may use M09 `field_enter` / `field_exit` carriers) |
| Ice | ice_hit (1) | Damage ice `hit` |
| | chill (2) | slow status (`pct`, `dur`) |
| | freeze (3) | cold+ (`per_hit`, `threshold`, `freeze`) |
| | ice_shards (4) | cold+ with `shards`, `shard_dmg` |
| | frost_nova (5) | cold+ with `nova_r` |
| Electric | electric_hit (1) | Damage electric `hit` |
| | chain (2) | ChainTransfer (`hops`, `power`) |
| | overload (4) | charge status (`max`, `burst`, `stun`) |
| Poison | poison_tick (1) | poison status (`dps`, `dur`, stacking) |
| | toxic_stack (2) | poison with `max_stacks` threshold event |
| | heal_suppression (3) | poison with `heal_supp` |
| | contagion (4) | poison with `contagion` |
| Water | water_hit (1) | Damage water `hit` |
| | wet (2) | wet status |
| | push (3) | ForceMove `dist` |
| | wave (5) | AreaImpact `r`, `frac` at the event position |
| Stone | stone_hit (1) | Damage physical `hit` |
| | armor_shred (2) | shred status |
| | fragments (3) | SpawnFragments `n`, `frac` |
| | concussion (5) | stun status (`dur`, `icd`) |
| Light | light_beam (1) | Damage light `hit` |
| | dazzle (2) | blind status |
| | pierce (3) | Pierce `n`, `power` |
| | illuminate (5) | lit status |
| Blood | bleed (1) | bleed status (`per_tile`, `dur`) |
| | intensity (2) | bleed with `max_int`, `int_step` |
| | rupture (4) | bleed with `rupture` |
| Meteor | meteor_strike (1) | mini meteor (call + impact damage), as today's graft |
| | meteor_area (2) | AreaImpact `r`, `frac` at the event position (no meteor call) |
| | meteor_fragments (3) | SpawnFragments |
| | meteor_shower (5) | MultiImpact |
| Volcano | lava_blob (1) | mini volcano (summon + lava damage), as today's graft |
| | splash (2) | AreaImpact at the event position |
| | wide_eruption (3) | mini volcano with `blobs` |
| | **lava_pool (4)** | ground field `lava_pool` at the event position (no volcano) |
| Golem | golem_punch (1) | mini golem (summon + punch) |
| | stone_skin (2) | ModifyIncomingDamage (defence; only meaningful where a summon carries it) |
| | ground_slam (3) | mini golem with slam |
| Hive | beetle_bite (1) | mini hive (summon + bite) |
| | brood (2) | mini hive with `brood` |
| | swarm_focus (3) | mini hive with `focus` |
| Mana | mana_siphon (1) | Damage arcane `hit` + ManaSiphon |
| | mana_mark (3) | mana mark status |
| | crystallize (5) | mana mark with `crystal` |

Only two abilities get a new delivery (fire_trail, lava_pool as a field at the event position). Every other row is a
subset of what the donor already exports today, so nothing that does not exist is invented. Where an ability's
export is meaningless in a slot (e.g. stone_skin on a projectile hit) the existing rules apply (off-carrier ×0.5 /
ICD, or no effect) and the popup says so.

## 3. The user's example

`ice4{freeze:[fire3:fire_trail{trail:[ice2:chill]}]}` — an enemy freezes → a fire field appears at its position for
`trail_dur` seconds → every field tick burns the enemies inside and the chill graft slows them. With M09, a later
ability may choose `field_enter` instead of ticks ("whoever walks in").

## 4. Crafting UI

Drop a donor on an open ability socket of the craft tree → a small popup (existing Penpot stone pieces: panel, slot,
card, grade lights; no new art) lists the donor's abilities: open ones selectable, locked ones greyed with "unlocks
at Gx". Each entry: name, what it does when grafted into THIS slot (op text of the picked export), the host slot's
trigger sentence, the graft fee, and an off-carrier / mini cooldown note when it applies. If the donor carries grafts
on other abilities: "these runes return to your inventory: …". Enter / click confirms, Esc cancels (the donor stays
in the inventory). The inspector and tooltips show `Fire G3 · Fire trail` for picked nodes.

## 5. Tests and measurements

- Parser / canonical round trip with picks; legacy recipes compile byte-identical (compiler parity 2185 unchanged).
- Picked exports per row above (Godot and Python parity); returned runes; save v5 round trip and v4 load.
- The example recipe in the sandbox: fields created on freeze, slow applied inside, budget and ICD respected.
- UI test: drop → popup → pick → recipe; Esc cancels; locked entries not selectable.
- Afterwards (separate step): bot / controlled measurement of the new balance — picked donors export less than
  today's whole-donor grafts, so prices and power are re-measured before any number changes.
