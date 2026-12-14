# VFX v3 — real 3D effects built the Gatekeeper way (Claude design, 2026-12-03)
> **SUPERSEDED — 13 Aralık 2026: VFX V4** (`docs/design/vfx/VFX_V4.md`, Astra). Bu belgedeki sprite/flipbook, paket (Binbun, Vefects, Gatekeeper), `vfx_styles_v1`, packfx ve uber parçacık hattı oyundan kaldırıldı; yalnız tarih için duruyor.


User (3 Dec, after C2's per-ability pass): "the VFX became crap; you made 2D VFX in a 3D world, there is no shader work,
the previous ones were much better, nothing to do with the assets I gave you; I want 3D VFX; the ones in
tests/artifacts/vfx-v2-host were definitely better." C2's pass (`docs/design/vfx/rejected_c2_fire_sheet.png`) is
rejected: flat flame cards, flat star/cross crit cards, flat ground rings, Gatekeeper assets unused. The merged engine
v2 (Neon + C1, captures `tests/artifacts/vfx-v2-host/`) stays as the floor — v3 must be visibly better than it.

Reference: the friend's guide `~/Downloads/Gatekeeper./Gatekeeper_Export/VFX_REHBERI.md` and its raw layer data
`vfx_data/vfxmap.json` (every prefab → particle systems: render mode, mesh, materials, modules) + `mattex.json`
(material → textures). The user allowed the friend's OWN assets to be used directly (textures, meshes); never anything
from `Assets/_AssetStore/` (public repo).

## 1. Binding construction rules
1. **Volume first.** Every effect's main body is a 3D mesh layer (ICO sphere, shock-wave band `VFXMesh_07v2`,
   `VFXRing_01`, `VFXOptiCircle_*`, cones/cylinders, `VFXMesh_04/05/06` impact shells, `VFXCurveSpecial_01/02` /
   `VFXCurveCenter02` funnels, `FakeTrail_02`, `Echo_Pulse_Mesh`, `VFXMesh_Meteor_01v2`) with real height. Flat
   ground-plane quads are allowed only as decals under a volumetric effect (telegraphs, scorch), never as the effect.
   No flat camera cards shaped as stars, crosses or rings.
2. **Gatekeeper shader language** on every layer (our uber shader, extended): main mask × scrolling dissolve noise,
   lifetime-driven dissolve threshold, 1D ramp colour, HDR final power (bloom), additive + alpha-blend "apb" dark
   backing layer for contrast on the bright lawn, depth fade where a layer meets the ground, vertex offset noise on
   shells. Add the two missing variants: **motion-vector flipbook** (`FlamesMV`: Flame mask + velocity map → smooth
   fire with few frames) for all flame / smoke / lava, and **random-frame flipbook** (lightning atlas) for electric.
3. **Gatekeeper assets directly:** copy the needed textures (FlamesMV, Embers, Flares, Dots, Noises, HPNoises, Masks,
   RampsVFX) from `production/vfx_sources/gatekeeper/textures/` to `assets/vfx/gatekeeper/` and convert the OBJ meshes
   to GLB there; one receipt line each (source, sha256, "Gatekeeper — friend's permission via the user, 2026-12-03").
4. **Layer stacks copied from real prefabs:** each ability names a Gatekeeper prefab (table below); read its systems in
   `vfxmap.json` and rebuild the same stack (count, mesh vs billboard vs stretched, sizes, timing, embers, apb,
   distortion), recoloured by our element ramp. Grade = Gatekeeper's Evo pattern: G1 = the "Simple"/small stack,
   G5 = the "Big"/"Evo3" stack (more layers, Advanced shader features, distortion on high/ultra).
5. **Embers everywhere** (stretched, velocity + drag + a little noise), normal vs crit hit (crit: more layers, wider,
   white core, triangle-curve spikes), cheap 2-layer finish for normal deaths, layered dissolve cloud for champions.
6. Readability floors and budgets of `VFX_PER_ABILITY_V1.md` §0 still apply (zoom 24 / 8, G5 ≥ 2× G1 visual mass,
   bench p95 ≤ +1.5 ms, display only, missing recipe → template).

## 2. Ability → Gatekeeper reference stack
| Family | Abilities → reference prefab(s) in `vfxmap.json` |
| --- | --- |
| Fire | fire_hit → `(Elite) VFX - Searing_Fireball_Hit` (G1) / `Vice_Fireball_Explosion_PS` (G5); burn → `FG_torches & Capmfires` flame system (MV flipbook on the body); fire_trail → `FirePuddle (PS)` + `VFX - Enemy_FirePuddle`; ember_splash → `Caldeon_FireballProjectile` droplets + `VFX - Caldeon_Projectile_Hit`; heat_wave → `Echo_Pulse (PS)` / `Echo_Pulse_Evo3 (PS)` with fire ramp + distortion |
| Ice | ice_hit → `CrystalGuardian_FarHit_PS`; chill → `Vice_Spawn_PS` mist motes; freeze → `Echo_HarmonicExplosion_Sphere` ICO shell as an ice block (dissolve out = shatter); ice_shards → `CrystalGuard_MissleProjectile`; frost_nova → `Echo_HarmonicExplosion_Explosion (PS)` |
| Electric | electric_hit → `(Elite) VFX - Celenic_Chain_Hit`; chain → `(Elite) LineRenderer - Celenic_Chain_Lightning` + `Swerve_Flux_Lightning_Line`; conductive → `Buzz_Drone` spark systems; overload → `Pandora Lightning Conductor Big Projectile` impact sub-emitter; fork_arc → `Pandora Lightning Conductor Small Projectile` |
| Poison | poison_tick → `Doomed_Spit_Hit_PS`; toxic_stack → `Deadrunner_DeathPoisonArea` (scaled to stacks); corrosion (was `heal_suppression`, renamed 9 Dec) → `VFX - Gnash_Spit_Hit` (purple); contagion → `Doomed_SpitProjectile` arcs; resistant_toxin → `Deadrunner_DeathPoisonArea` shell |
| Water | water_hit → `Essence_HitWave`; wet → `Essence_Wave_Full` thin loop; hydrostatic_head → `Totem` column systems; decompression → `LE_Hand_Explosion_Wave`; pressure_wave → `Essence_Wave_Full` travelling band |
| Stone | stone_hit → `Landslide_Hit_PS`; armor_shred → `Mine_Hit_Sparks_PS` (grey chips); fragments → `Earthshatter_SecondHit_PS`; fracture_line → `Quake_AttackRun (PS)`; concussion → `Quake_FrontAttack_Explosion (PS)` |
| Light | light_beam → `Vanguard Beam` + `Glyphon_Laser`; dazzle → `Prism_Get_PS`; pierce → `Chaos Phase Laser EndPoint`; prism → `Prism_Projectile_Parent_LVL1..5`; illuminate → `VFX - Tarra_ShiningHail_Hit` column |
| Blood | bleed / intensity / open_wound / rupture / arterial_link → `VFX - VoidModel_Claws_Hit` (slash + apb), `Child_Of_Palium_Death_PS` (burst), `Swerve_Flux_Lightning_Line` as a crimson tether |
| Meteor | meteor_strike → `WardEffect - Meteorium` + `VFXMesh_Meteor_01v2` + `Indicator_*` telegraph (from `Pandora Lightning Conductor Big Projectile`); meteor_area → `Cannonade_Explosion_PS`; meteor_fragments → `Earthshatter_SecondHit_PS`; aftershock → `Earthshatter_OriginalHit_PS`; meteor_shower → `ShiningHail_Projectile` |
| Volcano | lava_blob → `HailfireDisk_Projectile`; splash → `VFX - HailfireDisk_Disk_Hit`; wide_eruption → `Bastion_Appear_PS` fire-up layers; lava_pool → `Chaos Fire Puddle`; heating_crater → `Caldeon_FirePuddle` + `FG_torches & Capmfires` embers |
| Golem | golem_punch → `Rattle_MaceAttack_Hit (PS)`; stone_skin → `Pandora Healing Shield Projectile` shell (stone ramp); ground_slam → `Earthshatter_OriginalHit_PS`; intercept → `Quake_AttackRun (PS)`; quake_step → `Landslide_Disk_PS` |
| Hive | beetle_bite → `Mine_Hit_Sparks_PS` (amber); brood → `Duo_Drone_Appear`; swarm_focus / swarm_relay / mother_hive → `SwarmPendant_Resectoid`, `Buzz_Drone` |
| Mana | mana_siphon → `Mediator Harvest Projectile`; harvest → `Harvest_Projectile_collect (PS)`; mana_mark → `Mediator_Harvest_Cast (PS)`; mana_echo → `Echo_ConsonancePulse_Simple (PS)`; crystallize → `CrystalGuardian_FarHit_PS` |
| Wind | wind_hit → `Windsherald_Appear_PS` gust; confluence / countercurrent / wind_tunnel → `Cyclone (PS)` streak layers; vortex → `Cyclone (PS)` funnel (`VFXCurveSpecial_*` + `GL_CenterCurve` fresnel) |

## 3. Process (hard checkpoint)
Fire first. Build the asset import + shader variants + the five Fire abilities, capture with
`tools/vfx/vfx_v2_shot.gd` at zoom 24 and 8 next to the same frames of `tests/artifacts/vfx-v2-host/shots/fire/`, write
`STATUS=REVIEW_FIRE` and stop. Claude compares on the GPU; only after "better than v2" the other 13 families follow.

> **Status update (DECISIONS, Gatekeeper rebuild):** Fire approved; the §0 budgets above are carried forward. This checkpoint text is the original process plan, not the current status — see the VFX phase reports for execution status.
