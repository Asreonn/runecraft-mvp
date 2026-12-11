# RuneCraft — tower body prompts (28 bodies, one prompt each)

Claude, 11 December 2026. User: "one prompt per tower; they do not have to look like towers, different shapes, but
symmetric in all four directions". Use the **shared brief** with every body prompt; the body prompt adds only the
identity. Prompts are written in English for generators; the notes are for the human/agent running them.

---

## Shared brief (paste before every body prompt)

> **Asset:** one tower *body* for RuneCraft, a voxel tower-defence game seen from a fixed 45° camera on diagonal
> corners (the camera turns in 90° steps, so every side is seen). A crafted rune (a glowing cube, not part of this
> model) floats above the body; the body is its pedestal and tells the player what the tower *does*.
>
> **Shape freedom:** it does NOT have to look like a tower. Any object, machine, shrine, sculpture, creature-like
> totem or architecture is fine, as long as the silhouette says the mechanic at a glance and differs from every
> other body in the set.
>
> **Symmetry (hard rule):** four-fold rotational symmetry around the vertical axis (C4): rotating the model by 90°
> must give the same model. All four sides are equally finished; no front, no back, no one-sided props. Mirror
> symmetry across both diagonals is preferred.
>
> **Voxel grid and size:** 0.04 world units per voxel; one map tile is 50 × 50 voxels. Footprint ≤ 44 × 44 voxels,
> centred (3-voxel margin to the tile edge). Ground plane at z = 0, nothing below it. The rune floats at **z ≈ 61**
> above the centre, so the body's top (its *cradle*, a shallow cup, ring or fork that holds the rune) ends at
> **z 50–54**. Total height never above 56 voxels.
>
> **Style:** chunky voxel forge style — big readable forms built from blocks at least 2 voxels thick; detail never
> thinner than 2 voxels; flat game-palette colour blocks with baked light (top faces lighter, under-sides darker);
> lively but not neon. Materials: warm grey and cream stone, dark iron, oak, gold trim, one accent colour per body.
> **Never:** cone roofs, hats, pointy spires, stripes, thin poles or wires, text, letters, floating debris, single
> pixels of noise, parts that only make sense from one side.
>
> **Grades:** deliver five versions G1–G5 of the same object. G1 is the plain, compact core (≈ 30 × 30 footprint).
> Each grade adds mass and finish, never a different object: G2 trim and a second tier, G3 adds four small *gem
> sockets* at the four corners (x, y = ±21 voxels from centre, z ≈ 6), G4 a crowning *halo ring* around the cradle,
> G5 the full 44 × 44 footprint, gold inlay and the richest silhouette. The gems and halo are separate parts
> (they bob / turn in game); leave their sockets empty in the main model.
>
> **Moving part:** one *idle part* turns slowly around the vertical axis at z ≈ 28 (a ring, rotor, drum, blades,
> shutter … whatever fits the body). Model it as a separate part, centred on the axis, C4-symmetric too.
>
> **Deliverables:** for each grade: main body, idle part, gems ×1 (same gem at four corners) for G3–G5, halo for
> G4–G5; plus a 4-view contact sheet (the four diagonal 45° corners) to prove the symmetry.
>
> **Accent colour by rarity** (gems, inlays, glow on the cradle): common `#8B909C`, uncommon `#58C153`,
> rare `#3B95EA`, epic `#A35EE9`, legendary `#E9A12B`. The rune's own element colour is added by the game; keep the
> body's accent to its rarity.

Attackers fire from the cradle; their silhouettes lean *inward / upward* (they aim). Supporters never attack; their
silhouettes are lower and *spread outward* (they radiate to towers around them).

---

## Attackers (14)

### 1. Hunter / Avcı — uncommon — `focus`
Mechanic: repeated hits on the same target keep getting stronger.
> **Body:** a "converging cage": a stepped square plinth from which four thick curved ribs rise from the four
> corners and lean inward, meeting just under the cradle like a closed hand or a hunting trap. Between the ribs, a
> lower ring of four short lenses points outward. The convergence says *everything focuses on one point*.
> Idle part: a single lens-ring that turns inside the cage. Accent: uncommon green on the rib tips.

### 2. Ricochet / Sekme — rare — `bounce`
Mechanic: every shot bounces on to new targets.
> **Body:** a round drum core surrounded by four angled deflector shields on short pillars, each shield tilted
> 30° upward and turned 45° so light would bounce from one to the next around the drum (a pinwheel of plates, C4).
> Polished steel faces with blue rims. Idle part: the ring of four shields turns.

### 3. Prism / Prizma — rare — `split`
Mechanic: each shot is shared between its targets.
> **Body:** a large faceted crystal block (octahedron cut into a stepped voxel diamond) held in a square stone
> collar; the crystal splits at its top into four smaller crystal points that fan out to the four sides, with the
> rune cradle in the middle. Clear-blue glass blocks with darker blue edges. Idle part: a ring of four floating
> crystal shards.

### 4. Bell / Çan — epic — `echo`
Mechanic: every Nth attack echoes once.
> **Body:** an open bell pavilion: four stout pillars joined by four round arches, a large bronze bell hanging in
> the middle, and stacked *echo collars* (three thick rings of decreasing size) above the arches forming the cradle.
> No roof. Bronze bell, cream stone pillars, violet epic inlay. Idle part: the bell's clapper ring turns slowly.

### 5. Piercer / Delici — uncommon — `pierce`
Mechanic: shots pierce through several aligned targets.
> **Body:** a "spear star": a heavy cubic core on a low plinth with four broad lance heads projecting horizontally
> out of the four faces (wide, flat, chunky blades — not thin spikes), a fifth lance pointing up as the cradle stem.
> Dark iron blades with green uncommon edge. Idle part: a ring of four short blades between the lances.

### 6. Marker / İşaretçi — common — `mark`
Mechanic: the target it marks takes extra damage from every tower.
> **Body:** a squat signal obelisk: a wide square base, a chunky tapered block with a large sigil plate on each of
> the four faces (the same simple target-mark symbol on all four), topped by a lantern box with four open windows
> that holds the rune. Grey stone, plain iron. Idle part: a lantern shutter ring.

### 7. Resonance / Rezonans — epic — `aura`
Mechanic: nearby towers attack faster; the strongest aura wins.
> **Body:** a resonance pool: a round stepped basin of three concentric terraces, with four tall tuning-fork arches
> (each fork two chunky prongs) standing on the outer terrace, leaning slightly outward; the cradle is a disc above
> the pool's centre. Pale stone with violet glow in the terrace grooves. Idle part: a flat ring floating above the
> pool.

### 8. Harvest / Hasat — uncommon — `death_wave`
Mechanic: when an enemy dies in range it sends out a one-time death wave.
> **Body:** a harvest crown: a thick wooden-and-iron drum with four large curved sickle blades mounted around it
> (blade backs out, edges along the rotation, chunky), over a ring of bundled sheaves at the base. Cradle: a cup of
> four short blade tips. Oak, dark iron, green inlay. Idle part: the four-blade crown turns.

### 9. Trapper / Tuzakçı — uncommon — `traps`
Mechanic: it lays traps on path tiles automatically.
> **Body:** a low, wide trap fort: a square platform with a raised centre, four hinged trap jaws (open, chunky
> teeth blocks) on the four sides and four coiled spring drums at the corners; a crank-wheel cradle on top. Oak and
> iron, green accent on the jaws' hinges. Idle part: the crank wheel.

### 10. Sentinel / Nöbetçi — common — `proximity`
Mechanic: it deals more damage the closer the enemy is to the castle.
> **Body:** the closest to a classic guard tower, but chunky and roofless: a square keep block with a thick shield
> plate on each face, crenel blocks at the top corners (flat, never pointed) and a round open top holding the rune.
> Cream stone, iron shields with a castle-blue boss. Idle part: a ring of four small shields.

### 11. Rhythm / Ritim — common — `rhythm`
Mechanic: every 4th attack hits with a power multiplier.
> **Body:** a drum tower of three stacked war drums of decreasing size, each drum ringed with rope-coloured bands
> (bands as solid blocks, not stripes), with four big drumsticks/beaters resting against the top drum from the four
> sides; the top drum skin is the cradle. Oak, leather tan, red-brown. Idle part: the middle drum turns.

### 12. Current / Akıntı — common — `slow_tile`
Mechanic: the tile it hits gets a short, capped slow.
> **Body:** a tiered fountain: a wide square basin, a second smaller round basin, and four stone spouts (chunky
> fish- or wave-shaped blocks) pouring into the lower basin from the four sides; the top basin holds the rune.
> Water as flat blue voxel surfaces. Grey stone, blue water. Idle part: a slow water-wheel ring under the top basin.

### 13. Disruptor / Bozucu — rare — `disrupt`
Mechanic: it cuts healing and breaks armour, never stacking on one target.
> **Body:** a broken rune ring: a dark monolith core on a cracked plinth, surrounded by four large rune-stone
> segments of a shattered ring, each segment tilted outward as if blown apart (the four identical), with jagged but
> chunky break faces. Dark slate, blue-white glowing cracks. Idle part: the four segments orbit slowly.

### 14. Executioner / Cellat — legendary — `execute`
Mechanic: it finishes weakened targets (stronger below 40 % HP).
> **Body:** an execution gate: four massive axe blades used as buttresses, standing on their hafts at the four
> diagonals and leaning inward to form a heavy crown over a square black-iron block; the cradle is a gold-rimmed
> socket where the blades meet. Black iron, gold trim, deep red inlay on G4–G5. Idle part: a heavy ring of four
> short blades. The richest, most imposing silhouette of the set.

---

## Supporters (14) — lower, wider, radiating; never aimed

### 15. Core / Çekirdek — common
Supports a tight cluster of towers.
> **Body:** a hearth heart: a low rounded block (stepped dome made of voxels, not a cone) with a glowing core
> showing through four arched openings on the four sides; the top is a flat cup cradle. Warm stone, amber glow.
> Idle part: a ring of four ember stones.

### 16. Horizon / Ufuk — common
Supports towers over a wide area.
> **Body:** a wide flat dais (close to 44 × 44 even at G2) with four short lantern posts at the rim mid-sides and a
> low central pedestal; the spread silhouette says *wide reach*. Pale stone, brass lanterns. Idle part: a flat ring
> just above the dais.

### 17. Lodestone / Yön Taşı — common
Supports within a cone (the game draws the cone; the body stays symmetric).
> **Body:** a lodestone boulder: a chunky dark magnetic rock on a square base, with four curved iron horns
> (magnet arcs) set into its four sides pointing up and out, and iron filings as small clustered blocks on the base.
> Dark grey-blue rock, red and silver horn tips. Idle part: a compass-ring with four needles.

### 18. Pulse / Nabız — common
Supports in bursts.
> **Body:** a stacked pulse beacon: three flat discs of decreasing size separated by short thick columns, like a
> heartbeat drawn in 3D; the gaps glow. Cream stone discs, rose glow. Idle part: the middle disc.

### 19. Field Resonator / Alan Rezonatörü — uncommon
Links to towers that reach the road.
> **Body:** a dish with four crystal pylons: a shallow round dish on a square plinth, four chunky crystal pylons at
> the corners leaning outward, the rune cradle floating above the dish centre on a short stem. Stone dish, green
> crystals. Idle part: a ring linking the four pylons' tips.

### 20. Ring Seal / Çember Mührü — uncommon
Supports the attackers inside a ring.
> **Body:** a horizontal stone ring (wide annulus) held up on four squat legs, with seal glyph blocks on its top
> surface (the same glyph four times), the cradle on a central column inside the ring. Grey stone, gold glyphs,
> green accent. Idle part: an inner ring.

### 21. Twins / İkiz — uncommon
Covers a pair of towers.
> **Body:** an hourglass of twins: two identical stepped blocks, one standing and one inverted on top of it,
> touching at a narrow (still ≥ 6 voxels) waist; four small paired orbs flank the waist. The doubling is vertical,
> so the four-fold symmetry stays. Cream and teal. Idle part: a ring at the waist.

### 22. Accumulator / Biriktirici — uncommon
Its support grows over time.
> **Body:** a charge vessel: a fat round tank on a square base, ringed by four stacked coil rings that look like
> they fill up (lower rings brighter); the tank lid is the cradle. Copper coils, stone base, green glow. Each grade
> adds one coil ring. Idle part: the top coil.

### 23. Crossing / Kavşak — rare
Acts where ranges overlap.
> **Body:** a crossroads shrine: a plus-shaped plinth (four arms of equal length) with a low arch over each arm,
> the four arches meeting at a central block that holds the rune. Paving-stone texture as flat blocks. Grey stone,
> blue accent. Idle part: a ring above the crossing.

### 24. Tracker / İz Sürücü — rare
Follows a target for its support.
> **Body:** a four-eyed lantern: a square lantern house with one large round lens "eye" on each face, a stepped base
> and a flat crown; the eyes are blue glass rings with dark pupils. Iron and blue glass. Idle part: a ring of four
> small lenses that turns, as if searching.

### 25. Weaver / Bağ Dokuyucu — rare
Links towers into a chain that small gaps extend.
> **Body:** a loom frame: four chunky posts at the corners joined by thick beams (no thin threads) forming a lattice
> cube, with four large spools on the beams and a central shuttle block holding the rune. Oak, blue yarn as solid
> blocks. Idle part: the spool ring.

### 26. Sacrifice Monolith / Fedakârlık Monoliti — epic
Strengthens the attackers near it, this one included.
> **Body:** an altar monolith: a tall slab-stack (four identical slabs leaning on a central pillar, one per side)
> rising from a stepped altar with a shallow offering bowl as cradle. Dark stone, blood-red runes as inset blocks,
> violet epic glow. Idle part: a ring of four floating offering stones.

### 27. Threshold / Eşik — epic
Helps against low-health targets.
> **Body:** a tetrapylon: four doorway arches facing the four directions, joined into one square gatehouse with an
> open centre; a step leads into every door; the rune sits in the open top. Cream stone, gold keystones, violet
> inlay. Idle part: a ring turning inside the gatehouse.

### 28. Constellation / Takımyıldız — legendary
Supports in a triangle (the game draws the triangle; the body stays four-fold).
> **Body:** a star dais: a round stepped platform engraved with star blocks, four small star pillars at the rim
> (each topped by a chunky star stone) and a central astrolabe cradle of three crossed rings (crossed so the whole
> reads C4). Night-blue stone, gold stars, legendary gold glow. Idle part: the astrolabe rings. The most elaborate
> supporter.

---

## Checklist for the person running the prompts

- Four diagonal views identical? (C4) — reject otherwise.
- Footprint ≤ 44 × 44, top 50–54, nothing above 56, nothing under z 0.
- No detail thinner than 2 voxels, no cones, spires, stripes, poles or text.
- G1–G5 are the same object growing; gems at the four corners from G3; halo from G4.
- Idle part, gems and halo delivered as separate parts.
- The 28 silhouettes are distinguishable at game zoom (contact sheet of all G3 bodies side by side).
