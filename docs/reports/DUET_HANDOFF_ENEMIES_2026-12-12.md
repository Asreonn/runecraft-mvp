# Duet hand-off: enemy and boss models (12 Dec 2026)

Branch `duet-enemies-2026-12-12`, off `design-decisions-2026-12-11`. Models only: 63 GLB in `assets/units/enemies/` (flat, `<id>.glb`). No gameplay code, scenes or portraits are changed.

**Portraits are for the other agents.** Duet does not render `assets/ui/enemy_<kind>.png` or `render.enemy44/72`; please render them from these models with `tools/render_enemy_icons.gd`.

**Nothing is wired yet.** The game still loads the old `assets/units/enemy_<kind>.glb`. To use the new set, point each kind at `enemies/<kind>_a.glb` (or a random variant), point the bosses at `enemies/<boss>_p1.glb`, and add the clip playback and phase swap described below.

All 16 regular enemy kinds (3 variants each, 48 GLB) and all 5 bosses (3 phases each, 15 GLB), in the block
style asrin approved on Dec 12 from the Bob, Gorm and Gruk samples. Every GLB carries its own animations.

## Style
- Same block language as the tower bodies (`assets/units/bodies`): one voxel is 0.02 m in the game (1 tile = 1 m = 50 voxels), blocks of
  at least 2 voxels, no triangles or diamonds, light baked into the vertex colour `Color`
  (top 1.0, sides 0.86, under 0.62) multiplied by flat materials. Glow materials: `eye_glow`, `ember_hot`, `rage`,
  `torch`, `mud_eye`, `grave_glow`, `violet_glow`, `portal_teal`, `amber_glow`, `sand_glow`.

## Scale and axes (drop-in for `assets/units/enemy_<kind>.glb`)
- The game shows an enemy GLB at raw size x 0.28 x 1.6 x the kind's `scale` (enemy.gd DEFAULT_TYPES). The GLBs are
  exported so that this gives 0.02 m per voxel for the kind scale used here: 1.0 for regular kinds, 1.05 for
  `shielded` (Hilda), 1.15 for bosses. If the game's scale for a kind changes, the model grows or shrinks with it.
- +X is the walking direction (face), Y up in the GLB, origin = ground point under the model.
- Sizes were checked against the current game GLBs; the mud family and Rollo were shrunk to stay near them.

## Roster
| game kind | GLB | name | height in game | variants A / B / C |
|---|---|---|---|---|
| normal | `enemies/bob_<v>.glb` | Bob | 0.68 m (0.84 with tool) | brown tunic + pitchfork / green tunic + spear / blue tunic + torch |
| fast | `enemies/pip_<v>.glb` | Pip | 0.54 m | red hood + sling / green hood + dagger / grey hood + bundle stick |
| brute | `enemies/gorm_<v>.glb` | Gorm | 0.8 m | brown + mallet / red + apron + iron mallet / blue + millstone hammer |
| shielded | `enemies/hilda_<v>.glb` | Hilda | 0.78 m | red dress, iron helm / blue dress, bronze helm / green dress, nose guard |
| support | `enemies/agnes_<v>.glb` | Sister Agnes | 0.64 m | white habit / cream habit, blue veil / green habit |
| mage | `enemies/tobias_<v>.glb` | Drummer Tobias | 0.8 m | red coat + red drum / blue coat + white drum / green coat + oak drum |
| splitter | `enemies/mudlark_<v>.glb` | Mudlark | 0.68 m | brown mud / grey clay / red clay with moss |
| mudling | `enemies/mudling_<v>.glb` | Mudling | 0.48 m | same colours as the Mudlark it came from |
| mudlet | `enemies/mudlet_<v>.glb` | Mudlet | 0.34 m | same colours again |
| necromancer | `enemies/mortimer_<v>.glb` | Mortimer | 0.88 m with staff | grey coat, green glow / black coat, violet glow / brown hood |
| rattle | `enemies/rattle_<v>.glb` | Rattle | 0.42 m | plain bones / rusty helmet / rag cape + bone club |
| portal | `enemies/wanda_<v>.glb` | Wanda | 0.86 m with door | teal / violet / amber glow in the door on her back |
| clockwright | `enemies/otto_<v>.glb` | Otto Gearwhistle | 0.84 m with hat | green coat, bronze / red coat, copper / blue coat, steel |
| piper | `enemies/fergus_<v>.glb` | Fergus | 0.72 m | green-red kilt / blue-green kilt / red-black kilt |
| armadillo | `enemies/rollo_<v>.glb` | Rollo | 0.48 m tall, 0.74 m long | sand shell / grey shell / dark studded shell |
| oiler | `enemies/ollie_<v>.glb` | Ollie | 0.62 m | brown shirt, oak keg / blue, red keg / green, green keg |

Variants keep the body, size and parts of their kind, so all three read as the same enemy; only colours, hat and
held item change. Mudlark, Mudling and Mudlet are one design at three sizes, so a split reads as the same mud.
`<v>` is `a`, `b` or `c`; the game can pick one at random per spawn (a Mudlark's children can keep its letter).

## Bosses (3 phases each)
| replaces (confirm at integration) | file prefix | boss | phase 1 → phase 3 |
|---|---|---|---|
| `enemy_boss_light` | `fenwick` | Old Fenwick | tricorn, banner, cutlass → bandana, eye patch, pistol → wild hair, burning banner, glowing cutlass |
| `enemy_boss_normal` | `morwen` | Lady Morwen | closed helm, kite shield → visor gone, cracked shield → no helm, long hair, violet sword |
| `enemy_boss_escorted` | `grimbald` | Sir Grimbald | great helm, blue tabard → dented helm, torn tabard → bare head, glowing scar, broken ember sword |
| `enemy_boss_warlord` | `gruk` | Warlord Gruk | horned helm, log club → broken horn, war paint → no armour, rune scars, molten club |
| `enemy_boss` | `baron` | Baron Blackthorn | iron armour, crown, mace → crown askew, glowing cracks → floating broken crown, thorns, molten mace |

Files are `enemies/<boss>_p1.glb`, `_p2`, `_p3`. Each phase is the same model breaking down further, so the escalation
reads at a glance.

The game has no boss phases yet (a champion is one model with one HP bar). Proposed rule: swap the model at
66 % and 33 % HP and play `roar` on the new model.

## Nodes (rigid parts, each origin at its joint)
Humanoids: `root` (ground) -> `hips` -> `head`, `arm_l`, `arm_r` -> `weapon`; `root` -> `leg_l`, `leg_r`.
Extra parts that animate: `shield` (Hilda), `basket` (Agnes), `drum`, `stick_l` (Tobias), `door` (Wanda),
`engine`, `hourglass`, `gear` (Otto), `pipes` (Fergus), `keg` (Ollie), `banner`, `pistol` (Fenwick), `crown` (Baron).
Rollo: `root` -> `body` -> `head`, `tail`, `leg_fl`, `leg_fr`, `leg_bl`, `leg_br`.

## Animations (glTF animations in every GLB, 24 fps)
| name | loop | who | what it does |
|---|---|---|---|
| `idle` | yes | all | breathing, small sway (Tobias drums, Otto's gear turns, Fergus's pipes swell) |
| `walk` | yes | all | gait per kind: step, heavy, dash (Pip, Mudlet, Rattle), sway (Mortimer, Wanda), waddle (Otto), boss |
| `hit` | no | all | squash, lean back, arms flinch |
| `death` | no | all | topple and sink; mud kinds splat into a puddle, Rattle falls apart into bones, Rollo rolls onto his back |
| `spawn` | no | all | rises out of the ground with a squash-and-stretch pop |
| `cast` | no | Mortimer, Wanda, Otto | arms up, hold, release (Otto flips his hourglass and spins the gear) |
| `curl` / `roll` / `uncurl` | no / yes / no | Rollo | curls into a ball, rolls (loop), opens up again |
| `roar` | no | bosses | stomp, lean back, arms out (play on each phase change) |

## For the integration (not done by Duet)
- The game moves enemies procedurally today (`scripts/enemy.gd` ANIM gaits, `play_death`) and draws them through
  `scripts/vfx/enemy_batch.gd`; playing these clips needs an AnimationPlayer path in code.
- Portraits (`assets/ui/enemy_<kind>.png`, `render.enemy44/72`) are rendered by the other agents from these models,
  not by Duet.

## Source and previews (not in the repo)
The generator scripts (Blender Python), preview renders, variant and phase sheets, animation strips and GIFs stay
in Duet's project folder `runecraft/enemies/`. Ask Duet for a change and it rebuilds the GLBs there.
