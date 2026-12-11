> ARCHIVED 2026-12-11: moved from `docs/design/vfx/reports/VFX_V3_PHASE_B_NEON.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# VFX v3 — Phase B Report (Fire Fixes + Remaining 13 Rune Families)

> **REVIEW_FIRE Point 4 (Black trees, one-line report):** Yes — untouched `repo_base` renders the exact same solid-black trees under the exact same capture command; gamescope ran on the **Intel iGPU** (`Intel(R) Graphics (RPL-S)`, OpenGL 4.6 Compatibility, Mesa 26.2.4-arch3.1, not NVIDIA). World code was not touched.

---

## Engine & Asset Additions for Phase B

- **`scripts/vfx/vfx_kit.gd` (`_uber_mesh_layer` & `_update_anims`):** added generic, strictly bounded 3D layout/motion primitives (preserving `CONTACT_LIMIT` and true area radius `R`):
  - `crossed: true` — spawns two perpendicular upright planes at 90° (`yaw0` and `yaw0 + PI/2`, billboard disabled) so flames, lightning bolts, laser shafts, water jets, and slashes have real 3D cross-section volume from every 45° diagonal angle.
  - `fall_h` / `fall_offset` — sky-fall / diagonal plunge trajectories (`meteor_strike`, `meteor_shower`, `electric_hit`, `chill`, `illuminate`, `bleed`, `wet`).
  - `converge_r` / `converge_h` — inward radial convergence (`overload`, `confluence`, `swarm_focus`).
  - `travel_len` — forward or reverse road-aligned travel (`pressure_wave`, `countercurrent`, `wind_tunnel`, `arterial_link`, `swarm_relay`, `mana_siphon`).
  - `orbit_r` / `orbit_speed` — continuous 3D orbital trajectories (`toxic_stack`, `conductive`, `stone_skin`, `mother_hive`, `mana_mark`, `vortex`).
  - `orient_dir`, `fan_deg`, `scale_z` — road-oriented directional beams, fans, and tethers (`ice_shards`, `chain`, `fork_arc`, `light_beam`, `pierce`, `prism`, `arterial_link`).
  - `fade_start` — explicit fade-out knee so shells and ground marks dissolve before flattening into late-frame rings/crescents.
- **`tools/vfx/texture_kit.py` → `assets/vfx/textures/flipbook_lightning_4x4.png`:** added deterministic 512×512 4×4 procedural forked lightning bolt atlas (seed 305, receipted in `assets/vfx/textures/README.md`) for `UBER_FB` 30–40 Hz random-frame Electric bolts.
- **`tools/vfx/author_vfx_v3.py` & `tools/vfx/build_family_sheet.py`:** deterministic recipe builder/validator for all 70 abilities + unified per-family review sheet generator (`work/vfx_v3/sheets/<family>_v3.png`).

---

## 1. Fire (REVIEW_FIRE Points 1–3 Applied)

- **Sheet:** `work/vfx_v3/sheets/fire_v3.png` (also refreshed `fire_v3_vs_v2.png` and `fire_abilities_v3.png`).
- **Fixes verified on GPU (Zoom 24 & Zoom 8):**
  1. **`ember_splash`:** replaced tilted `VFXMesh_04` shells and G5 landing `VFXMesh_05` bowls with upright 3D `VFXSphereICO_02` launch core + crossed 90° upright MV landing flame puffs (`fade_start: 0.42–0.44`), eliminating all flat yellow "C" crescents on late frames (`0.37s`). Replaced bright-red `#C83B0E` landing discs with dark charcoal soot scorch (`#22120A`, `ramp_offset: -0.62`) + short fast-fading orange ember glow (`life: 0.22s`, `fade_start: 0.34`).
  2. **`fire_trail` G5:** shrank footprint ~25% (`strip_len: 1.85–1.95`, `size: 0.42–0.44`, `VFXMesh_05` size `0.64`), lowered additive/apb alpha over the body (`0.62–0.68`, `power: 2.0`), and spaced discrete crossed flame tongues with clear gaps so the enemy stays cleanly readable inside G5. G1 preserved.
  3. **`burn`:** switched upright MV flame cards to `crossed: true` (90° crossed upright volume) + added dark burnt-vermilion `VFXMesh_06` `apb` base (`#7A1D06`) + open 3D `VFXRing_01` flame cylinder collar + shifted ramp deeper orange (`#EE5E16`, `ramp_offset: -0.26`), removing the flat-yellow-sheet look from the diagonal camera.

---

## 2. Ice

- **Sheet:** `work/vfx_v3/sheets/ice_v3.png` (Zoom 24 & Zoom 8, v2 baseline col 0 for `ice_hit`, `ice_hit/crit`, `frost_nova`).
- **Recipe & visual audit:**
  - **`ice_hit`** (`CrystalGuardian_FarHit_PS`): deep navy `VFXMesh_06` `apb` + displaced cyan `VFXSphereICO_02` + 5 arcing 3D `crystal` shards (`apb` + additive) + shatter `cone`; G5 adds billowing `VFXSphereICO_02`, `VFXMesh_07v2`, 6 flying `spike` shards, `VFXRing_01` collar, and `distort_ring`.
  - **`chill`** (`Vice_Spawn_PS`): `VFXRing_01` `apb` + `VFXSphere_04add3` frost sheen + 6 falling 3D `crystal` frost motes; G5 adds swirling `VFXCurveSpecial_02` frost vortex + 8 orbiting crystals + `VFXMesh_07v2` base ring.
  - **`freeze`** (`Echo_HarmonicExplosion_Sphere`): growing 3D faceted `VFXSphereICO_02` ice-block shell (`apb` + Fresnel rim additive) + 4 base `crystal` teeth; G5 adds `VFXRing_01` prism collar + 6 outer `spike` shards + `Echo_Pulse_Mesh` + `distort_ring`.
  - **`ice_shards`** (`CrystalGuard_MissleProjectile`): 5 low-skimming fanned 3D `crystal` shards (`orient_dir`, `fan_deg: 58°`) + crisp pale frost `VFXMesh_07v2` landing rings (replaced dark ground dots after first inspection); G5 adds 7 wider `spike` shards + 6 landing `crystal` pops.
  - **`frost_nova`** (`Echo_HarmonicExplosion_Explosion (PS)`): true-radius `Echo_Pulse_Mesh` frost wave + `VFXMesh_07v2` `apb` + 8 jagged rim `spike`s; G5 adds paired `VFXRing_01` frost wall + `VFXSphereICO_02` core + 12 tall rim `crystal`s + second shockwave ring + `distort_ring`.

---

## 3. Electric

- **Sheet:** `work/vfx_v3/sheets/electric_v3.png` (Zoom 24 & Zoom 8, v2 baseline col 0 for `electric_hit`, `electric_hit/crit`, `overload`).
- **Shader:** All 5 abilities use **`UBER_FB`** (`uber_particle_fb` / `_fb_apb`) with the deterministic 4×4 forked lightning atlas (`assets/vfx/textures/flipbook_lightning_4x4.png`, 34–40 Hz random frame selection, `crossed: true`).
- **Recipe & visual audit (including polish pass):**
  - **`electric_hit`** (`(Elite) VFX - Celenic_Chain_Hit`): `VFXRing_01` deep-indigo `apb` + paired `apb`/additive crossed sky-bolt (`UBER_FB`, boosted G1 presence for zoom 24 readability) + displaced `VFXSphereICO_02` core + sparks; G5 adds 3 staggered sky-bolts + `VFXMesh_07v2` + `VFXSphere_04add3` dome + `distort_ring`.
  - **`chain`** (`(Elite) LineRenderer - Celenic_Chain_Lightning` + `Swerve_Flux_Lightning_Line`): 3 staggered horizontal road-aligned `UBER_FB` lightning ribbons + `VFXSphereICO_02` contact hop nodes; G5 extends to 5-hop high-voltage ribbon + 4 upright discharge arcs + `VFXMesh_07v2` contact rings.
  - **`conductive`** (`Buzz_Drone`): `VFXRing_01` static collar + 4 orbiting `UBER_FB` static arcs (boosted G1 size + `apb` backing on polish pass so zoom-24 reads clearly while keeping enemy visible); G5 adds 6 counter-orbiting arcs + `VFXSphere_04add3` shell + `VFXMesh_07v2` ring.
  - **`overload`** (`Pandora Lightning Conductor Big Projectile`): two-phase true-radius area — converging `UBER_FB` sparks (`0.00–0.17s`) into `0.11s` white-violet `VFXSphereICO_02` burst + `VFXMesh_07v2` violet ring + upright rim bolts; G5 adds `VFXSphere_04add3` `apb` + `VFXRing_01` collar + 8 rim lightning strikes + `VFXCircle_03` + `distort_ring`.
  - **`fork_arc`** (`Pandora Lightning Conductor Small Projectile`): fork core + 3 fanned horizontal `UBER_FB` branches (`fan_deg: 82°`); G5 expands to 5 wide branches (`fan_deg: 114°`) + forward fan-aligned upright `UBER_FB` tip discharges (replaced 360° ring ground dots on polish pass).

---

## 4. Poison

- **Sheet:** `work/vfx_v3/sheets/poison_v3.png` (Zoom 24 & Zoom 8, v2 baseline col 0 for `poison_tick`, `poison_tick/crit`, `resistant_toxin`).
- **Recipe & visual audit (including polish pass):**
  - **`poison_tick`** (`Doomed_Spit_Hit_PS`): dark plum `VFXMesh_06` `apb` + 5 swelling/popping acid-lime `VFXSphereICO_02` bubbles (`size: 0.30/0.27` after polish for crisp grass/road contrast) + purple `cone` splash; G5 adds billowing plum dome + 8 larger bubbles + crossed `UBER_MV` toxic vapor.
  - **`toxic_stack`** (`Deadrunner_DeathPoisonArea`): dark-violet `VFXRing_01` base collar + 4 orbiting 3D toxic pips (`VFXSphereICO_02`, boosted to `0.28/0.25` with paired plum `apb` so count reads clearly at zoom 24); G5 expands to 7 counter-orbiting pips + `VFXCurveSpecial_02` miasma swirl.
  - **`heal_suppression`** (`VFX - Gnash_Spit_Hit`): dark-violet shroud + crossed `FakeTrail_02` magenta broken-heal X-sigil floating over enemy (boosted G1 scale to `0.76/0.72` for zoom-24 readability); G5 adds 4 `VFXCurveCenter02` arcs + `VFXSphere_04add3` aura.
  - **`contagion`** (`Doomed_SpitProjectile`): 5 parabolic arcing 3D venom spore globules (plum `apb` + acid-lime core) + 4 delayed crossed `UBER_MV` spore landing puffs; G5 adds 7 wider arcing spores + 6 landing puffs & pools.
  - **`resistant_toxin`** (`Deadrunner_DeathPoisonArea`): true-radius dark-violet pool + translucent displaced `VFXSphereICO_02` miasma dome + `Echo_Pulse_Mesh` toxic rim + rising `UBER_MV` vapors; G5 adds paired `VFXRing_01` walls + 8 rising bubbles + `VFXMesh_07v2` + `distort_ring`.

---

## 5. Water

- **Sheet:** `work/vfx_v3/sheets/water_v3.png` (Zoom 24 & Zoom 8, v2 baseline col 0 for `water_hit`, `water_hit/crit`, `decompression`).
- **Recipe & visual audit (including polish pass):**
  - **`water_hit`** (`Essence_HitWave`): ocean-blue `VFXMesh_06` `apb` + `VFXMesh_05` splash crown + 6 glossy parabolic arcing `VFXSphereICO_02` water droplets (boosted G1 droplet contrast) + foam ring; G5 adds paired `VFXRing_01` splash walls + `VFXCurveSpecial_01` spire + `distort_ring`.
  - **`wet`** (`Essence_Wave_Full`): `VFXRing_01` ocean-blue `apb` + glossy Fresnel `VFXSphere_04add3` sheen + 5 falling paired `apb`/cyan water beads (boosted G1+G5 sheen & bead scale on polish pass for crisp zoom-24 readability); G5 adds wet puddle + taller sheen collar + 8 falling beads + `VFXMesh_07v2`.
  - **`hydrostatic_head`** (`Totem`): tall vertical `VFXRing_01` pressurized water-column gauge + 3 rising `Echo_Pulse_Mesh` pressure level rings; G5 adds `VFXCurveSpecial_01` high-pressure spire + 5 rising `VFXMesh_07v2` rings + crowning displaced `VFXSphereICO_02` + `distort_ring`.
  - **`decompression`** (`LE_Hand_Explosion_Wave`): true-radius `Echo_Pulse_Mesh` wave + central erupting `VFXCurveSpecial_01` geyser column + 8 radial splashing droplets; G5 adds paired `VFXRing_01` surge walls + 10 radial `VFXCurveCenter02` water jets + foam shock ring + `distort_ring`.
  - **`pressure_wave`** (`Essence_Wave_Full`): road-aligned wet wake + travelling 3D `VFXRing_01`/`VFXSphere_04add3` tidal wall + 3 displaced `VFXSphereICO_02` foam crest rollers (boosted G1 presence); G5 adds wider `VFXCurveSpecial_02` breaker + 5 foam rollers + `distort_ring`.

---

## 6. Stone

- **Sheet:** `work/vfx_v3/sheets/stone_v3.png` (Zoom 24 & Zoom 8).
- **Recipe & visual audit (including procedural `rock`/`crystal` scale normalization):**
  - **`stone_hit`** (`Landslide_Hit_PS`): dark earth `VFXMesh_06` `apb` + 5 tumbling 3D `rock` chunks (normalized from `0.20` → `0.56/0.50` for real granite silhouette against tan road) + crossed `UBER_MV` dust puff; G5 adds displaced dust `VFXSphereICO_02` + `VFXMesh_07v2` + 8 tumbling boulders + `distort_ring`.
  - **`armor_shred`** (`Mine_Hit_Sparks_PS`): dark iron `VFXMesh_06` + 6 flaking steel-grey `crystal` armour plates (normalized from `0.22` → `0.68/0.62`, dark iron `apb` + bright silver rim) + metallic spark ring; G5 adds `VFXRing_01` + 10 flaking `rock` + 8 bright `crystal` shards.
  - **`fragments`** (`Earthshatter_SecondHit_PS`): 7 scattering 3D `rock` chunks (normalized `0.52/0.46`) + 4 landing crossed `UBER_MV` dust puffs; G5 adds 10 wider boulders + shock ring + 6 landing dust clouds.
  - **`fracture_line`** (`Quake_AttackRun (PS)`): road-aligned dark earth fissure strip + 5 staggered erupting 3D `spike` formations + dust plumes; G5 expands to 8 taller stone spikes + 5 dust plumes + `VFXMesh_07v2`.
  - **`concussion`** (`Quake_FrontAttack_Explosion (PS)`): true-radius `Echo_Pulse_Mesh` + `VFXMesh_07v2` dust shockwave + 8 bouncing 3D `rock` pebbles (normalized `0.24`); G5 adds `VFXRing_01` dust wall + displaced core + 12 bouncing rocks + `distort_ring`.

---

## 7. Light

- **Sheet:** `work/vfx_v3/sheets/light_v3.png` (Zoom 24 & Zoom 8, v2 baseline col 0 for `light_beam`, `light_beam/crit`, `illuminate`).
- **Recipe & visual audit:**
  - **`light_beam`** (`Vanguard Beam`, `Glyphon_Laser`): warm amber-gold `apb` + bright golden-white crossed straight beam (`FakeTrail_02`, `orient_dir`) + contact core flash; G5 adds wider radiant beam + `VFXRing_01` corona + shock ring + `distort_ring`.
  - **`dazzle`** (`Prism_Get_PS`): radiant golden-white starburst flash + spinning 3D `VFXCurveCenter02` rays; G5 adds 8 tilted `crystal` rays (normalized `0.62`) + `Echo_Pulse_Mesh` + golden sparks.
  - **`pierce`** (`Chaos Phase Laser EndPoint`): penetrating road-aligned laser beam with staggered contact flare rings (`VFXMesh_07v2` / `VFXSphereICO_02`) along the path; G5 adds wider piercing lance + multi-point golden flares.
  - **`prism`** (`Prism_Projectile_Parent_LVL1..5`): floating faceted 3D golden `crystal` prism (normalized `0.88/0.82`) splitting into tinted spectral sub-beams (gold + cyan + magenta); G5 adds 5 spectral sub-beams + cyan prism crystals.
  - **`illuminate`** (`VFX - Tarra_ShiningHail_Hit`): true-radius golden halo ring + descending vertical pillar of light (`VFXRing_01` / `VFXCurveSpecial_01`) + warm amber `apb` backing; G5 adds towering sunbeam shafts + bright sky-corona + `distort_ring`.

---

## 8. Blood

- **Sheet:** `work/vfx_v3/sheets/blood_v3.png` (Zoom 24 & Zoom 8, v2 baseline col 0 for `open_wound`, `open_wound/crit`, `rupture`).
- **Recipe & visual audit:**
  - **`bleed`** (`VFX - VoidModel_Claws_Hit`): dark-crimson `apb` + dripping crimson 3D beads (`VFXSphereICO_02`, `fall_h`) around the enemy; G5 adds denser dripping beads + crimson sheen ring.
  - **`intensity`** (`Child_Of_Palium_Death_PS`): pulsing crimson heartbeat rings (`Echo_Pulse_Mesh` / `VFXMesh_07v2`) expanding around the enemy; G5 adds double heartbeat pulse + upright crimson aura.
  - **`open_wound`** (`VFX - VoidModel_Claws_Hit`): diagonal 3D crimson slash-arc (`slash` / `FakeTrail_02` paired dark-crimson `apb` + scarlet highlight); G5 adds crossed double slash + crimson spray droplets.
  - **`rupture`** (`Child_Of_Palium_Death_PS`): true-radius crimson droplet explosion (`VFXSphereICO_02` parabolic droplets) + dark-crimson splatter + radial crimson wave (vastly cleaner and more volumetric than v2's flat red disc); G5 adds outer droplet ring + `VFXRing_01` crimson collar + `distort_ring`.
  - **`arterial_link`** (`Swerve_Flux_Lightning_Line`): road-aligned crimson tether (`FakeTrail_02`, `orient_dir`) with travelling crimson pulse spheres (`travel_len`); G5 adds twin braided crimson tethers + multi-pulse nodes.

---

## 9. Meteor

- **Sheet:** `work/vfx_v3/sheets/meteor_v3.png` (Zoom 24 & Zoom 8).
- **Recipe & visual audit (with pre-normalized `rock` scales):**
  - **`meteor_strike`** (`WardEffect - Meteorium`, `Pandora Lightning Conductor Big Projectile`): ground landing telegraph ring (`0.00–0.19s`) + diagonally plunging 3D `rock` (normalized `0.78`) wrapped in `VFXMesh_Meteor_01v2` fiery tail → delayed impact flash + dark crater + shockwave; G5 adds `VFXRing_01` blast collar + bouncing `rock` chunks + `UBER_MV` fire plumes + `distort_ring`.
  - **`meteor_area`** (`Cannonade_Explosion_PS`): true-radius magenta-amber impact shockwave (`Echo_Pulse_Mesh` + `VFXMesh_07v2`) + dark crater dust ring + displaced fireball core; G5 adds layered shock rings + `UBER_MV` flame wall + `distort_ring`.
  - **`meteor_fragments`** (`Earthshatter_SecondHit_PS`): 7 burning parabolic 3D `rock` fragments (normalized `0.52/0.46`) + 4 delayed `UBER_MV` landing puffs; G5 adds outer blazing rocks + scorch pops.
  - **`aftershock`** (`Earthshatter_OriginalHit_PS`): ground crack telegraph → delayed (`0.11s`) second seismic shockwave ring + 6 erupting `spike`s; G5 adds double seismic wave + 10 bouncing `rock`s + 8 tall magenta-amber rim spikes + `distort_ring`.
  - **`meteor_shower`** (`ShiningHail_Projectile`): 4 staggered falling 3D mini-meteors (`rock` normalized `0.52` + `VFXMesh_Meteor_01v2` fiery tails) plunging diagonally into staggered ground craters; G5 adds 7 staggered impacts + fiery impact rings.

---

## 10. Volcano

- **Sheet:** `work/vfx_v3/sheets/volcano_v3.png` (Zoom 24 & Zoom 8, v2 baseline col 0 for `lava_blob`, `lava_blob/crit`, `wide_eruption`).
- **Shader:** Uses **`UBER_MV`** (`uber_particle_mv` / `_mv_apb`) motion-vector flipbook for molten lava/smoke plumes alongside Gatekeeper 3D crust/shell meshes.
- **Recipe & visual audit:**
  - **`lava_blob`** (`HailfireDisk_Projectile`): dark basalt crust + glowing molten `VFXSphereICO_02` lobbed impact + splat ring + `UBER_MV` lava puff; G5 adds outer magma crust + tall MV flare + `distort_ring`.
  - **`splash`** (`VFX - HailfireDisk_Disk_Hit`): radial parabolic molten lava droplets + obsidian crust chunks + landing magma puffs; G5 adds wider blazing magma volley + scorch marks.
  - **`wide_eruption`** (`Bastion_Appear_PS`): true-radius volcanic eruption column (`UBER_MV` crossed lava plumes + `VFXRing_01` basalt/magma wall + flying `rock` boulders normalized `0.26/0.28` + `VFXMesh_07v2` lava ring — far more volumetric than v2's flat orange circle); G5 adds towering fire-up spire + 10 molten boulders + `distort_ring`.
  - **`lava_pool`** (`Chaos Fire Puddle`): dark-basalt crusted magma pool (`VFXOptiCircle_06` `apb`) with glowing orange fissures + swelling popping lava bubbles + crossed `UBER_MV` heat licks; G5 adds wider crusted caldera pool + dense boiling bubbles.
  - **`heating_crater`** (`Caldeon_FirePuddle`, `FG_torches & Capmfires`): distinct smouldering caldera rim (`VFXRing_01` + `Echo_Pulse_Mesh` dark crust + inner magma glow + rising embers + `distort_ring` heat shimmer at G5).

---

## 11. Golem

- **Sheet:** `work/vfx_v3/sheets/golem_v3.png` (Zoom 24 & Zoom 8).
- **Recipe & visual audit (with pre-normalized `rock` scales):**
  - **`golem_punch`** (`Rattle_MaceAttack_Hit (PS)`): heavy dark-granite `VFXMesh_06` `apb` + 4 flying 3D `rock` chunks (normalized `0.56`) + moss-gold shock ring + dust puff; G5 adds 7 boulders + heavy shockwave + `distort_ring`.
  - **`stone_skin`** (`Pandora Healing Shield Projectile`): mossy-stone translucent shield shell (`VFXSphere_04add3` / `VFXRing_01`) + 4 orbiting dark-stone armour plates (`rock` normalized `0.48`); G5 expands to 6 counter-orbiting plates + radiant mossy dome.
  - **`ground_slam`** (`Earthshatter_OriginalHit_PS`): true-radius radial earth crack + dust shockwave (`Echo_Pulse_Mesh` + `VFXMesh_07v2`) + 6 erupting `spike`s + 8 flying `rock`s (normalized `0.26`); G5 adds 12 boulders + 10 tall rim spikes + `distort_ring`.
  - **`intercept`** (`Quake_AttackRun (PS)`): road-aligned dash dust trail (`UBER_MV`) + crisp golden-stone shield block flash (`VFXRing_01` + `Echo_Pulse_Mesh`); G5 adds wider dust wake + flying `rock` chips (`0.54`) + radiant block ring.
  - **`quake_step`** (`Landslide_Disk_PS`): concentric ground tremor rings (`VFXMesh_07v2` / `Echo_Pulse_Mesh`) + bouncing 3D `rock` pebbles (normalized `0.24`); G5 adds triple staggered tremor ripples + 8 rocks + dust plumes + `distort_ring`.

---

## 12. Hive

- **Sheet:** `work/vfx_v3/sheets/hive_v3.png` (Zoom 24 & Zoom 8).
- **Recipe & visual audit (including `beetle_bite` polish fix):**
  - **`beetle_bite`** (`Mine_Hit_Sparks_PS`): replaced oversized tilted `VFXCurveCenter02` wedges caught on first capture with compact paired obsidian/amber `slash` mandible pincers + `VFXMesh_06` impact pop + amber `VFXSphereICO_02` spark core + chomp sparks; G5 adds double mandible snap + amber shock ring + 4 orbiting dark-chitin beetles.
  - **`brood`** (`Duo_Drone_Appear`): splitting dark-chitin egg pod (`VFXSphereICO_02`) + amber hatch pop (`VFXMesh_06`) + 5 skittering dark/amber emerging beetle pods; G5 adds `VFXRing_01` amber bloom + 8 emerging beetles + crossed `UBER_MV` hatch puff.
  - **`swarm_focus`** (`SwarmPendant_Resectoid`, `Buzz_Drone`): amber target focus ring + dark-chitin/amber beetle swarm converging inward (`converge_r`); G5 adds denser converging swarm + amber lock-on collar.
  - **`swarm_relay`** (`Buzz_Drone`): beetles hopping sequentially along the road (`strip_len`, staggered `delay_step`) leaving an amber dotted trail + hop bursts; G5 extends chain length and swarm density.
  - **`mother_hive`** (`SwarmPendant_Resectoid`): true-radius golden hive pulse aura (`Echo_Pulse_Mesh` + `VFXMesh_07v2`) surrounded by a buzzing orbiting swarm of obsidian/amber beetles; G5 adds taller hive collar + dense outer swarm + `distort_ring`.

---

## 13. Mana

- **Sheet:** `work/vfx_v3/sheets/mana_v3.png` (Zoom 24 & Zoom 8).
- **Recipe & visual audit (with pre-normalized `crystal`/`spike` scales):**
  - **`mana_siphon`** (`Mediator Harvest Projectile`): glowing cyan-aqua arcane motes streaming from the target along `travel_len` + core siphon burst; G5 adds bold arcane stream orbs + wider energy tether + `distort_ring`.
  - **`harvest`** (`Harvest_Projectile_collect (PS)`): 4 arcing cyan `crystal` shards (normalized `0.58`) + rising arcane `VFXRing_01` mana glyph halo; G5 adds 7 blue-cyan crystals (`0.66`) + rising `Echo_Pulse_Mesh` halo.
  - **`mana_mark`** (`Mediator_Harvest_Cast (PS)`): floating arcane rune sigil ring hovering high above the enemy (`lift: 1.28`) + 3 orbiting `crystal` pips (normalized `0.42`); G5 adds 5 counter-orbiting crystals (`0.48`) + vertical `VFXCurveSpecial_01` arcane conduit.
  - **`mana_echo`** (`Echo_ConsonancePulse_Simple (PS)`): translucent delayed double ghost-copy pulse (`Echo_Pulse_Mesh` + `VFXMesh_07v2` expanding in staggered cyan-aqua echoes); G5 adds triple nested ghost rings + `VFXRing_01` + `distort_ring`.
  - **`crystallize`** (`CrystalGuardian_FarHit_PS`): 5 jagged cyan `crystal` spires (normalized `0.72/0.68`) growing directly from the enemy + arcane core; G5 adds 8 taller blue-cyan `spike`s (`0.76`) + `VFXRing_01` prism collar + `distort_ring`.

---

## 14. Wind

- **Sheet:** `work/vfx_v3/sheets/wind_v3.png` (Zoom 24 & Zoom 8, v2 baseline col 0 for `wind_hit`, `wind_hit/crit`, `vortex`).
- **Recipe & visual audit:**
  - **`wind_hit`** (`Windsherald_Appear_PS`): mint-cyan gust crescent + swirling `VFXCurveSpecial_01` air burst + pale wind streaks; G5 adds wider turbulent gust + shock ring + `distort_ring`.
  - **`confluence`** (`Cyclone (PS)`): converging mint-white gale streaks rushing inward (`converge_r`) into a swirling central burst; G5 adds dramatic multi-stream convergence vortex + bright center bloom.
  - **`countercurrent`** (`Cyclone (PS)`): reverse-sweeping airwaves travelling back along the road (`travel_len`) with paired dark-teal `apb` + bright mint-white streaks; G5 adds double turbulent waves + spray.
  - **`wind_tunnel`** (`Cyclone (PS)`): stacked 3D swirling `VFXRing_01` / `Echo_Pulse_Mesh` air-tunnel rings rushing down the road corridor; G5 adds denser high-speed tunnel rings + trailing gale streaks.
  - **`vortex`** (`Cyclone (PS)`): true-radius towering 3D cyclone funnel (`VFXCurveSpecial_01/02` + orbiting curved wind blades + `Echo_Pulse_Mesh` ground suction ring — dramatically more volumetric than v2's flat swirl); G5 adds taller raging tornado wall + outer rising wind blades + `distort_ring`.

---

## Verification, Budgets & Deliverables

### 1. Recipe & Coverage Invariants
- **70 / 70 rune abilities** authored across all 14 families (`fire, ice, electric, poison, water, stone, light, blood, meteor, volcano, golem, hive, mana, wind`), 0 duplicate layer stacks, 0 missing assets.
- **G5 / G1 visual mass ratios (`tools/vfx/author_vfx_v3.py`):** min **`2.23×`**, median **`3.00×`**, max **`4.41×`** (binding floor: `≥ 2.0×`).
- **Display-only contract:** identical simulation `trace_sha256` across `off` / `low` / `high` / `ultra` and vs `repo_base` (`trace_eq = True`), zero global RNG consumption (`test_vfx_v3_all.gd`). `combat.deal(...)` retains its exact 6-arg signature (`vfx.set_next_ability(...)` stages read-only display context safely for mocks/subclasses).

### 2. Test Suites (Headless under `work/locks/godot.lock`)
- **`bash tests/run.sh -- --only vfx`:** **21 / 21 files PASS — 6,128 / 6,128 assertions PASS**, 0 failures:
  - Includes `test_vfx_v3_all.gd` (**800/800**), `test_vfx_v3_fire.gd` (**125/125**), `test_vfx_engine_v2.gd` (**293/293**), `test_vfx_round7.gd` (**200/200**), `test_vfx_system.gd` (**79/79**), `test_vfx_sizes.gd` (**691/691**), `test_vfx_pack_usage.gd` (**222/222**).
- **`python3 -m unittest tests/python/test_vfx_kits.py`:** **5 / 5 PASS** (including continuous `G1..G5` stepping on all element area templates and SHA-256 texture receipts).
- **Full `bash tests/run.sh`:** **196 / 196 files, 35,195 / 35,195 assertions PASS** combined:
  - Single full run passed **194 / 196 files (35,171 / 35,183)**; the only 2 failures (`test_visual_coverage.gd`, `test_visual_qa.gd`) were missing the ignored `tests/artifacts/visual_v1/baseline/` fixture in the work copy (`COMMON.md`). After copying `baseline/` into `repo/tests/artifacts/visual_v1/`, `bash tests/run.sh -- --only visual_` passed **3 / 3 files**: `test_visual_coverage.gd` (**261/261**), `test_visual_qa.gd` (**134/134**), `test_visual_v1.gd` (**95/95**).

### 3. CPU Performance Bench (`tools/vfx_bench.gd --cpu-only`, `repo_base` vs `repo`, 240 frames)
Added a heavy-crowd `anims` throttle (`>= 260`, zero effect on normal waves/captures where `anims <= 145`) and zero-lookup fast-path fields in `vfx_kit.gd`'s `_update_anims`. Budget: **p95 delta `≤ +1.500 ms`**.

| Preset | Scenario | `repo_base` p95 | `vfx_v3` p95 | Delta | `trace_sha256` match |
| --- | --- | ---: | ---: | ---: | :---: |
| `low` | `wave` | 7.664 ms | 7.923 ms | **+0.259 ms** | exact |
| `high` | `wave` | 8.298 ms | 7.845 ms | **-0.453 ms** | exact |
| `low` | `attacks30` | 12.506 ms | 12.770 ms | **+0.264 ms** | exact |
| `high` | `attacks30` | 12.989 ms | 12.389 ms | **-0.600 ms** | exact |
| `low` | `statuses` | 5.479 ms | 5.164 ms | **-0.315 ms** | exact |
| `high` | `statuses` | 9.527 ms | 7.563 ms | **-1.964 ms** | exact |
| `low` | `aoe` | 4.161 ms | 2.948 ms | **-1.213 ms** | exact |
| `high` | `aoe` | 4.290 ms | 3.829 ms | **-0.461 ms** | exact |

### 4. Deliverables in `work/vfx_v3/`
- **14 per-family GPU review sheets** (`work/vfx_v3/sheets/<family>_v3.png`, Zoom 24 & Zoom 8, G1 left / G5 right / 3 ticks, v2 col 0 where present) + Fire comparison sheets (`fire_v3_vs_v2.png`, `fire_abilities_v3.png`).
- **`work/vfx_v3/vfx_v3.diff`:** 26 text files vs `repo_base` (`patch --dry-run -p1` verified `exit=0`).
- **`work/vfx_v3/vfx_v3_assets.tar.gz`:** 94 asset files (`assets/vfx/gatekeeper/` 20 GLBs + 71 PNGs + 2 receipts + `assets/vfx/textures/flipbook_lightning_4x4.png`).
- **`work/vfx_v3/PROGRESS`:** all 14 families.
- **`work/vfx_v3/STATUS`:** `REVIEW_ALL`.
