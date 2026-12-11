# RuneCraft — tower body style guide (shared brief for every designer and critic)

This is the single style brief for the 28 tower body models (14 Attackers + 14 Supporters). Every producer and
critic model reads it. It records the user's own taste; breaking a **MUST** rule means the design is rejected.

## The game in one paragraph
RuneCraft is a voxel tower defence. The world is a bright, light-stone fantasy map: pale warm stone, moss and
grass greens, blue water, warm gold accents. The camera is fixed at **45° pitch, diagonal yaw** (looking at a corner of
every model) and sits far away: a tower is about **90–120 px tall on screen**. A floating **rune cube** hovers above
each tower's socket; its colour (fire orange, ice cyan, electric yellow, poison green, arcane purple, …) is painted
onto the body's GLOW surfaces by a shader, so the tower glows in the rune's colour.

## Materials (the ONLY colours allowed — pick materials, the pipeline bakes the shading)
Each material has a light / mid / dark tone. The pipeline bakes them onto every surface the same way the game model
will carry them: lit tops, a bright bevel on top edges, mid sides, lighter vertical corners, dark undersides and
ambient occlusion near the ground, plus a very subtle stone grain. So you choose **materials and masses**; you never
paint stripes or details by hand.

| material | look | typical use |
|---|---|---|
| stone | warm limestone #D2C5A8 | main masses |
| marble | white marble #E9E3D5 | caps, crowns, clean premium tops |
| stone_dark | dark sandstone #7C6E5B | plinths, heavy bases, recesses |
| slate | blue-grey slate #626074 | dark contrast masses, roofs of openings |
| gold | #F2C14E | trims, crowns, rims (accent, not everywhere) |
| bronze | #B57C46 | bells, drums, metal machinery |
| wood | #9A6A3C | beams, frames, drums |
| blue | #3E7CC9 | accent masses |
| sky | #5FAEF0 | water, crystals |
| teal | #2FA394 | magic water, crystal variants |
| green | #3F9C45 | moss, living stone |
| purple | #7E4FC9 | arcane |
| red | #C21F2A | danger (executioner, sacrifice) |
| glow | #FF00FF marker | rune-coloured emissive accent (painted by the game) |

**Colour quality (user, 2026-11-25: "the colours are bad, it looks very cheap").** Use a deliberate scheme of
**2–3 materials per body**: one main material (most of the mass), one contrast material (base or head), one small
accent (gold/bronze trim or a colour). Strong value contrast between masses (light marble cap over dark slate, warm
stone over dark sandstone base). No rainbow, no beige-only mush, no evenly mixed colours.

## MUST rules (the user rejected designs for each of these)
1. **4-fold symmetric** in X and Y (mirror X, mirror Y and the diagonal). Towers have no front: no crossbow, shield,
   flag, face or door on only one side.
2. **Chunky, big forms.** Few large masses with big steps; very few small details. Nothing 1 voxel thin: no thin
   shafts, rods, needles, spikes, antennae, wires, chains, ropes.
3. **No thin middle.** The body must not stand on a thin stick; the core mass is wide.
4. **Never cone or stepped-pyramid roofs**, no small hats, caps or tips on top, no onion domes.
5. **No stripes**: no 1-voxel colour bands, plank seams, mortar lines, brick patterns.
6. **Only the palette above**, in big colour blocks.
7. **Not a template.** Every body is its own idea. A shared "square plinth + corner posts + block + ring on top" kit
   for all bodies was rejected as "çok çok kötü". Each body must be recognisable by **silhouette alone**.
8. **The GLOW marker is an accent, not the top.** A socket for the rune (a recessed, glowing cup or ring where the rune
   floats above) plus 1–3 glowing energy surfaces. A big flat glowing square covering the whole top was rejected.
9. **No default plinth.** A square stepped sandstone plinth under a block is the rejected kit; the way the body meets
   the ground (legs, a ring, a basin rim, a jaw, nothing at all) is part of its idea.
10. Bodies do **not** have to look like towers: monument, altar, obelisk, engine, crystal, totem, fountain, gate,
   drum, lantern… whatever tells the body's mechanic at a glance.

## Family language
- **Attackers** (14): vertical, sharp-edged, assertive; taller than wide.
- **Supporters** (14): low, wide, horizontal, calm; rings, platforms, cradles, plates; wider than tall.
  An Attacker and a Supporter must never be confused.

## Grades G1–G5 — one form + a shared grade kit (user, 2026-11-25)
User: "grade upgrades change the silhouette; look at the runes — their grade adds decoration. All towers can get the
same grade decoration. G3 is the best now, G1 is very boring, G5 looks very bad: take the G3s as the base and let every
tower get the same grade add-ons — things flying around it, maybe an effect on the ground."
- A body is **one form**: its identity, the same silhouette at every grade. The designer only makes this form, and it
  must already be premium and cool on its own (it is what G1 shows).
- The grade is told by a **shared kit, identical for all 28 bodies** (added by code, never designed per body):
  G2 four slate ground rune stones at the tile edge (side midpoints) · G3 four cubes orbiting on the diagonal corners
  in the upper half · G4 four more corner ground stones (a ring of eight) and glowing caps · G5 a floating gold crown
  of four blocks around the rune. Leave the outer diagonal corners of the upper half fairly open for the orbiters.
- The form has **one idle part** that moves slowly in game (spins or bobs): a ring, a head, a drum.

## Scale
0.04 world units per voxel; designs are authored on a coarse grid of 4×4×4-voxel cells. Footprint at most
10×10 cells (40×40 voxels, one tile is 50×50). Height: **Attacker** G1 10–14 cells, G5 at most 18 cells.
**Supporter** G1 4–7 cells, never more than 9 cells, and 8–10 cells wide (c3, 2026-11-25: the old shared 8–14 rule
forced every Supporter into a 10×10×9 cube or a little castle).

## What the critics judge (score 1–10)
1. Does the silhouette tell this body's mechanic? Could you name the idea without the label?
2. Is it original and clearly different from a generic tower?
3. Chunky, readable at ~100 px, no thin parts, no clutter?
4. Does the shared grade kit sit well around the form (not buried, not colliding)?
5. Palette and colour blocking; GLOW used as an accent with a clear rune socket?
