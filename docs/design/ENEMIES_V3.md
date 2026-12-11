# Enemies v3 — named characters, new kinds, area supports (Claude design, 2026-12-03)
> Scope note: implemented (data-keyed behaviours, DECISIONS enemies-v3 section). First-appearance timing is governed by run_v3 BALANCE/data, not the biome schedule in §1.5 below.

User (3 Dec): more enemy variety while the optimisation runs — a splitter that splits twice, a necromancer that stops to
raise small skeletons, a caster whose death opens a portal pair, a time enemy that stops nearby towers, an enemy that
slows tower attack speed (not all of them mages), the healer and the hastener become AREA supports applying positive
statuses with their own visual language, an armadillo that speeds up after its first hit, ground-changing enemies (e.g.
a death puddle that hastens followers). Every enemy gets a character NAME instead of a job title ("Bob" for the plain
one), a bit funny but fitting a medieval story; the commanders (camp champions) get a visual rework.

## 1. Rules
1. **Names, not jobs.** The roster shows a first name (and nothing else in panels — DECISIONS: no helper sub-lines); the
   inspect card's existing description line explains the mechanic. Funny-medieval, short, readable in EN and TR.
2. **Not everyone casts.** Only three of the new kinds are spell users; the rest are tinkerers, musicians, beasts and
   peasants with tools.
3. **One mechanic per kind**, readable from the model and one cue. Numbers below are starting values in `data/` (tuned
   later with the bots), every value scales like today's `scaling` blocks.
4. **Generic engine, data-driven:** death children, periodic summons, death zones, tower debuffs and portals are
   generic enemy behaviours keyed in the kind table, never kind-specific code paths. Python reference where it models
   the same rule (Godot ↔ Python parity as everywhere).
5. **Director:** every new kind gets a threat value and enters camp archetypes so waves mix them (no wave of only
   portal-casters). First appearances: biome 1 late waves for the simple ones, biome 2 for necromancer / clockwright.

## 2. Roster (existing kinds renamed; ids stay for saves)
| id | Name EN / TR | Look | Mechanic |
| --- | --- | --- | --- |
| normal | **Bob** / Bob | peasant levy, pot helmet, pitchfork | — |
| fast | **Pip** / Pip | barefoot scout, red hood, satchel | — |
| brute | **Gorm** / Gorm | huge miller, flour sack on the back | — |
| shielded | **Hilda** / Hilda | tower shield bigger than her | shield (unchanged) |
| support | **Sister Agnes** / Rahibe Agnes | field nurse, lantern, herb basket | **area support (rework, §3)** |
| mage | **Drummer Tobias** / Davulcu Tobias | war drummer (NOT a mage), big drum | **area support (rework, §3)** |
| boss | per camp: **Sir Grimbald**, **Lady Morwen**, **Old Fenwick**, … / same | commander rework (§5) | unchanged mechanics |
| splitter (new) | **Mudlark** / Çamurcuk | walking mud-and-reed man | splits on death: 2 Mudlings, each 2 Mudlets |
| necromancer (new) | **Mortimer** / Mortimer | hunched grave-digger with a shovel-staff (caster) | every 6 s stops 1.0 s, raises 2 Rattles |
| rattle (new, summoned) | **Rattle** / Takırtı | tiny skeleton | fast, fragile; never gives stones |
| portal (new) | **Wanda the Wayfarer** / Gezgin Wanda | pilgrim with a lantern-door on her back (caster) | on death opens a portal pair (§4) |
| clockwright (new) | **Otto Gearwhistle** / Otto Çarkıslık | gnome tinkerer, hourglass engine on his back | every 7 s: towers within 2 tiles stop 1.2 s |
| piper (new) | **Fergus** / Fergus | bagpiper | towers within 2 tiles: −25 % attack speed while he is in range |
| armadillo (new) | **Rollo** / Rollo | armoured armadillo-beast with a rider saddle | first damage: curls and rolls ×1.8 speed for 3 s (once) |
| oiler (new) | **Ollie** / Ollie | barrel-carrier with an oil keg | on death spills an oil slick: followers +35 % speed inside for 4 s |
| mudlings (children) | **Mudling** ×2 / **Mudlet** ×4 | smaller copies | gen 1: hp 0.45 × parent, speed ×1.15; gen 2: hp 0.2, speed ×1.3 |

## 3. Area supports (rework of the healer and the hastener)
- Each runs a constant **aura** (radius 2.0 tiles) instead of a 4-second pulse. Allies inside carry the status while
  inside (+0.5 s linger) — the existing status badge system shows it.
- **Sister Agnes — "Blessed"**: regenerate 2 % max HP/s, +8 % armor. Visual: soft warm-gold ground ring around her (aura
  decal), a small rising gold mote over blessed allies, badge = a gold leaf.
- **Drummer Tobias — "Marching"**: +15 % move speed, +10 % control resist. Visual: rhythmic red-orange pulse ring every
  drum beat (0.6 s), badge = a drum chevron.
- Strongest-wins per status (no stacking from two Agnes), as the current aura rule.

## 4. Generic behaviours (engine)
| Key in kind table | Behaviour |
| --- | --- |
| `on_death_children: {kind, count, generation}` | spawn `count` children at the death position (same route, admission lanes), with `generation+1`; children of gen ≥ 2 spawn none |
| `summon: {kind, count, every, pause}` | every `every` s the enemy stops for `pause` s (speed 0, animation "cast"), then spawns `count` `kind` 0.3 tiles ahead |
| `on_death_zone: {type, radius, duration, value}` | a ground zone (oil slick: `haste`) read by enemies inside like an aura |
| `tower_aura: {type, radius, value}` | `slow_attack`: towers in range get attack speed × (1 − value) |
| `tower_pulse: {type, radius, every, duration}` | `stop`: towers in range are stopped (no attacks, no charge) for `duration` |
| `on_first_hit: {haste, duration}` | one-shot haste when first damaged |
| `on_death_portal: {ahead, duration}` | portal IN at the death position, portal OUT `ahead` tiles further along the route; any enemy reaching IN while it lives is moved to OUT (lanes relocate, no damage, no leak) |
Supporters (player) and status immunity rules apply as for other statuses; time-stop respects tower "control" states.

## 5. Commanders (camp champions) — visual rework only
Each camp archetype's champion becomes a named commander with a silhouette that matches its camp (bandit captain with a
banner pole, knight on foot with a great helm and cape, old hedge-wizard with a twisted staff, ogre chieftain with a
log club…). Same hp/armor/mechanics; bigger, prouder, a cape or banner so they read as commanders at zoom 24.

Commanders by champion type: outpost → **Old Fenwick** / Yaşlı Fenwick (bandit captain, banner pole, cutlass);
camp → **Lady Morwen** / Leydi Morwen (knight-captain, violet cape, kite shield); town → **Sir Grimbald** / Sir Grimbald
(great helm, gold trim, greatsword); fortress → **Warlord Gruk** / Savaş Beyi Gruk (ogre, horned helm, fur mantle, log
club). Models `assets/units/enemy_boss_{light,normal,escorted,warlord}.glb`.

## 6. Models (Claude)
User (3 Dec): "big blocks, no small details, like everything else — towers, structures, decorations"; the first pass
(2-voxel cells, own palette) was rejected. All enemies — the six existing kinds, the new kinds and the commanders — now
use the **tower / structure forge language**: `production/units/pipeline/enemies_v3.py` designs each kind on CELLS
(4 voxels; commanders and the classic boss 6, like the structures), paints only forge MATERIALS, bakes the forge light
(`forge.bake_vox`: top / rim / corner / underside / ground AO / per-cell noise) and installs atlas meshes
(28–104 triangles) as `assets/units/enemy_<kind>.glb`. +X = walking direction (enemy.gd `rotation.y = atan2(-d.z, d.x)`).
Every part is at least one cell (eyes included). Previous installs: `_build/enemy_v12_atlas_backup/`. Review in the
game: `tools/enemy_model_shot.gd` (game camera and light, all four corners); quick sheets
`enemies_v3.py sheet [kinds…]` (fixed 3 Dec: the preview drew far voxels over near ones — a view from below).

**Motion (user 3 Dec: "do not split the models; the whole body moves like today, but each its own way — mud crawls,
others sway, some hop, bosses feel heavy").** `scripts/enemy.gd` ANIM gives every kind a `gait` (step, run, march,
sway, hop, crawl, trot, heavy) and a `death` (tip, tumble, crumple, topple, melt, scatter, roll_over); one pose maths
for the node and the batched path (`scripts/vfx/enemy_batch.gd`). Classic boss = **Baron Blackthorn** (dark iron,
crimson cape, gold crown, great mace) — no longer a copy of Sir Grimbald.

## 7. Work split
- Codex: engine behaviours, kind table + director/camps + threat values, Python where modelled, locale names, tests.
- Claude: names and texts, voxel models (new kinds + commanders), status icons through the 2D factory.
- Neon (after VFX PHASE C): aura rings, oil slick, portal pair, time-stop clock ring, cast pose cue, split burst — in
  the v3 VFX language.

## 8. Tier list, stats and power (user 3 Dec: "without testing, a logical tier list from the mechanics first, then set
## hp / speed / stats from it, then give every enemy a hidden power number; camp level and wave level balance on it")
**Power** is the one hidden number per kind: the director's threat value (`scripts/camp_threat.gd` `THREAT_VALUES`, Bob =
1.0) becomes this table. A wave / camp budget is a power total; camp level and wave level raise the budget, never the
per-kind number. Stats are relative to Bob (hp ×, speed ×, armor flat). Untested starting values — the bots tune
budgets later, the tier order stays the design.

| Tier | Why | Kind | hp × | speed × | armor | stones | **power** |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| **S** — breaks your defence | stops towers | Otto Gearwhistle | 1.5 | 0.80 | 0.15 | 3 | **4.0** |
| S | skips a stretch of road for everyone behind | Wanda the Wayfarer | 1.2 | 0.95 | 0.05 | 2 | **3.2** |
| S | keeps adding bodies | Mortimer | 1.4 | 0.80 | 0.10 | 3 | **3.4** (+ Rattles counted when raised) |
| S | sustains the whole group | Sister Agnes | 1.1 | 0.90 | 0.05 | 2 | **3.0** |
| **A** — forces an answer | slows tower fire in an area | Fergus | 1.3 | 0.90 | 0.10 | 2 | **2.8** |
| A | hastens the group | Drummer Tobias | 1.1 | 0.95 | 0.05 | 2 | **2.6** |
| A | seven bodies from one | Mudlark | 1.6 | 0.90 | 0.05 | 2 | **3.0** (incl. children) |
| A | tank | Gorm | 2.6 | 0.84 | 0.25 | 3 | **2.6** (unchanged) |
| A | shield | Hilda | 1.2 (+1.2 shield) | 0.88 | 0.15 | 1 | **2.2** (unchanged) |
| **B** — spikes | rolls past once hit | Rollo | 1.8 | 0.85 (×1.8 for 3 s) | 0.30 | 2 | **2.2** |
| B | hastens followers after death | Ollie | 0.9 | 1.15 | 0.05 | 1 | **1.4** |
| B | fast | Pip | 0.55 | 1.45 | 0.0 | 1 | **1.15** (unchanged) |
| **C** — filler | the levy | Bob | 1.0 | 1.0 | 0.10 | 1 | **1.0** |
| C | split children | Mudling / Mudlet | 0.45 / 0.20 of parent | 1.15 / 1.3 | 0.05 | 0 | (inside Mudlark) |
| C | summoned | Rattle | 0.25 | 1.30 | 0.0 | 0 | **0.3** |
| Commander | — | camp champions | unchanged | unchanged | unchanged | unchanged | unchanged (boss) |
Composition rule for the director: at most one S-tier kind per wave until biome 2, at most two after; S/A kinds never
make more than 35 % of a wave's power.
