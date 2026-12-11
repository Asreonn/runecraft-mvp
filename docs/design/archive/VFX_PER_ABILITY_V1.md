# VFX per ability v1 — every rune ability gets its own effect (Claude design, 2026-12-03)

User (3 Dec): "VFX engine 2 — did you really make each VFX its own; did you redo every VFX?" Answer: no. VFX engine v2
(Neon, hardened by C1) added the uber dissolve/ramp shader, the mesh/texture kit and ONE template per category
(hit / crit / area G1–G5 / death / spawn) tinted by element ramp. GPU capture at zoom 24
(`tests/artifacts/vfx-v2-host/shots/`) shows the result: normal hits and crits are almost invisible, G1 and G5 areas
look nearly the same, and every element's area is the same disc in another colour. This document is the design for
the real pass: **70 abilities × their own effect**, built on the v2 engine.

## 0. Rules (binding)
- Display only: VFX never changes gameplay, RNG, timing or saves. Combat passes the **ability id** (and grade, crit,
  status stacks where relevant) to `scripts/vfx.gd` as read-only display context; `data/vfx_styles_v1.json` gets an
  `abilities` table keyed by ability id that overrides the family/element template. Missing entry → template (never
  a crash).
- Readable at game zoom 24 and 8 (memory rule: size floors, never body caps). Floors at zoom 24, 1080p:
  normal hit ≥ 0.6 tile across for ≥ 0.18 s; crit ≥ 1.0 tile with the white-gold star and its own sound-matched
  pop; area shows its true radius with a visible rim; status loops stay visible on the smallest enemy.
- Grade reads at a glance: G1 → G5 grows in size, layer count and intensity (G5 ≥ 2× G1 visual mass, extra layer,
  distortion ring on high/ultra only). G1 and G5 side by side must never look the same.
- Each rune family has one **signature language** (below); its 5 abilities are 5 different shapes/motions in that
  language — never the same disc recoloured.
- Toon style, packs as backbone. Allowed sources: our procedural kit (`tools/vfx/{mesh_kit,texture_kit}.py`), our
  existing packs, and the friend's own Gatekeeper textures/meshes (`production/vfx_sources/gatekeeper/`, NOT the
  Asset Store folders) copied into `assets/vfx/gatekeeper/` with a provenance receipt each (GATEKEEPER_BLEND_PLAN).
- Budget: CPU p95 of `tools/vfx_bench.gd` ≤ +1.5 ms vs today on every scenario/quality; low quality keeps the
  ember capacity and drops distortion; dense waves merge repeated hits (existing merge windows).

## 1. Family signatures and the 70 abilities
Format: ability — shape · motion · key layers (timing).

**Fire** — flame tongues that lick upward, embers, scorch. Orange→gold ramp, never red-black.
- fire_hit — upward flame-tongue burst on contact · flicker 0.25 s · flipbook flame + 6 rising embers.
- burn — small flames clinging to the enemy (status loop) · ember drip · size grows with stacks.
- fire_trail — ground strip of flickering tongues along the road · scorch decal fading 1.5 s.
- ember_splash — 8–12 burning droplets arcing to neighbours · small puff where each lands.
- heat_wave — low ground-hugging expanding heat ring · shimmer distortion band + orange rim.

**Ice** — crystalline, angular shards, white flash, frost mist. Cyan/white ramp.
- ice_hit — crystal shatter: 5 angular shards burst + white flash.
- chill — frost motes drifting down around the enemy (status) · faint blue sheen.
- freeze — ice block grows from the ground around the enemy (0.15 s) · cracks and shatters on release.
- ice_shards — shards fly low along the ground to the secondary targets · frost decal where they hit.
- frost_nova — frost ring spreading on the ground with jagged spikes rising at the rim · mist.

**Electric** — jagged arcs re-randomised ~30 Hz, sparks, violet-white flicker.
- electric_hit — spark star + short jagged bolt from above.
- chain — jagged ribbon bolt hopping target to target (one segment per hop, 0.12 s each).
- conductive — static crackle on the enemy (status) · tiny arcs between nearby conductive enemies.
- overload — sparks converge 0.3 s → white burst + violet ring.
- fork_arc — one bolt splitting into 2–3 branches at the fork point.

**Poison** — bubbles, drips, spores, cloud. Green with purple accents.
- poison_tick — bubble pop puffs on the enemy.
- toxic_stack — pips orbiting the enemy's feet, one per stack (count readable).
- heal_suppression — dark-purple crossed sigil over the enemy, a broken heal glyph.
- contagion — spores drifting in arcs to neighbours.
- resistant_toxin — thick dark-green miasma shell around the enemy.

**Water** — splashes, droplets, foam, glossy blue. Blue/white ramp.
- water_hit — splash crown: droplets up, then falling.
- wet — drips + glossy sheen (status).
- hydrostatic_head — a water-column gauge on the enemy whose fill shows the pressure level.
- decompression — geyser burst + radial splash ring ("sıçrama") reaching the true radius.
- pressure_wave — a wave wall travelling along the road with a foam crest.

**Stone** — rock chunks, dust, cracks. Brown/grey.
- stone_hit — rock chunk impact + dust puff.
- armor_shred — grey armour plates flaking off the enemy.
- fragments — rock fragments scattering to nearby enemies.
- fracture_line — a crack ripping along the ground to the target, debris bursting up along it.
- concussion — dust shock ring + bouncing pebbles (stun).

**Light** — beams, rays, prisms, gold/white.
- light_beam — straight beam tower→target, bright core + gold glow.
- dazzle — starburst sparkle on the enemy.
- pierce — beam continuing through targets, a flare at each pierce point.
- prism — beam splitting at a floating prism into tinted sub-beams.
- illuminate — light pillar from above + soft halo on the marked enemy.

**Blood** — droplets, slashes, pulses. Crimson, never gore.
- bleed — droplet drips (status).
- intensity — pulsing heartbeat ring around the enemy.
- open_wound — slash-arc mark.
- rupture — crimson droplet burst + splatter decal.
- arterial_link — crimson tether between linked enemies with a pulse travelling along it.

**Meteor** — falling rock from the sky, fire trail, crater.
- meteor_strike — rock falls with a fire trail → impact flash + crater decal (landing telegraph ring first).
- meteor_area — big impact shockwave + dust ring at the true radius.
- meteor_fragments — burning bits spraying out.
- aftershock — delayed second ring with ground cracks.
- meteor_shower — several small meteors, staggered.

**Volcano** — lobbed glowing lava, black crust, heat.
- lava_blob — glowing blob lobbed on an arc · splat on landing.
- splash — lava droplets splashing around the landing point.
- wide_eruption — eruption column from the ground.
- lava_pool — glowing pool decal with popping bubbles.
- heating_crater — smouldering crater, heat shimmer and rising embers.

**Golem** — stone body, earth, moss.
- golem_punch — fist impact dust + chunk.
- stone_skin — stone plating shimmer over the golem.
- ground_slam — radial ground crack + dust ring + rocks popping up.
- intercept — dash dust trail + a block flash.
- quake_step — footstep tremor rings.

**Hive** — amber/black beetles, buzzing motes.
- beetle_bite — small chomp sparks.
- brood — egg-hatch puff.
- swarm_focus — beetle stream converging on the target.
- swarm_relay — beetles hopping target to target leaving a dotted trail.
- mother_hive — hive pulse aura.

**Mana** — cyan arcane motes, rune sigils, crystals.
- mana_siphon — motes streaming from the enemy to the tower.
- harvest — crystal pop with a rising mana glyph.
- mana_mark — rune sigil floating above the enemy.
- mana_echo — translucent delayed ghost copy of the hit.
- crystallize — crystal growth on the enemy.

**Wind** — pale swirls, streaks, gusts.
- wind_hit — gust swirl puff.
- confluence — streams converging on a point.
- countercurrent — reverse streaks pushing back along the road.
- wind_tunnel — spiral streaks along the road segment.
- vortex — tornado funnel.

## 2. Acceptance
- `tools/vfx/vfx_v2_shot.gd` extended with `--abilities` (every ability at G1 and G5, normal and crit where it applies,
  zoom 24 and 8, three time samples) and a contact sheet per family; Claude reviews the sheets before merge.
- Automated: every ability id in `data/rune_mechanics_v1.json` has an `abilities` entry; no two abilities of a family
  share an identical layer list; G5 visual mass ≥ 2× G1 (measured from the recipe: layer count × size); hit floor sizes
  met; display-only invariants (existing VFX tests) green; full `tests/run.sh` + Python + bench numbers.