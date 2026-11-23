#!/usr/bin/env python3
"""RuneCraft structures, camps and merchant stalls v2 (VN3, Claude, 2026-11-19).

User: "update the general models to our design preferences too — the structures, a new trader model (there is none
yet), camps included". Same language as the approved tower bodies (production/units/pipeline/tower_bodies_v2.py):
big 4x4x4-voxel blocks, the game's palette in big colour blocks, tone variation + baked corner shade, no cones,
no stepped-pyramid roofs, no round shapes, no thin stripes or hats. Footprints follow the pieces they replace
(world size from their export receipts), so scripts/structure_dressing.gd layouts keep working.

  python3 production/units/pipeline/structures_v2.py

Writes production/units/generated_structures_v2/<name>.vox and GLBs to production/exports/claude_structures_v2/r<N>/.
Nothing is copied to assets/ (that needs the user's approval). Z up, +X front, 0.04 unit/voxel.
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE.parents[1] / "tileset" / "pipeline"))
import tower_bodies_v2 as TB  # noqa: E402  (palette, surface_life, top_band, box, colours)
from voxcore.vox_io import Instance, Scene, bottom_translation, write_vox  # noqa: E402

UNITS = HERE.parent
PROJECT = UNITS.parents[1]
OUT = UNITS / "generated_structures_v2"
GLB = PROJECT / "production" / "exports" / "claude_structures_v2"
C = 4
S, L, GR, D = TB.S, TB.L, TB.GR, TB.D
WOOD, WOOD_D, METAL = TB.WOOD, TB.WOOD_D, TB.METAL
GREEN, GREEN_D, GOLD, BLUE, RED, WHITE = TB.GREEN, TB.GREEN_D, TB.GOLD, TB.BLUE, TB.RED, TB.WHITE
SKY, TRUNK = TB.SKY, TB.TRUNK
FIRE = TB.GOLD_D       # warm orange-gold block for flames (no particles in the model)


def vol(cx, cy, cz):
    return np.zeros((cx * C, cy * C, cz * C), np.uint8)


def cb(v, x0, x1, y0, y1, z0, z1, c):
    """Fill grid cells (4 voxels) [x0,x1) x [y0,y1) x [z0,z1)."""
    TB.box(v, x0 * C, x1 * C, y0 * C, y1 * C, z0 * C, z1 * C, c)


def finish(v, stone=(S,), band=None):
    TB.top_band(v, stone=stone, band=band if band is not None else (21 if 20 in stone else L))
    return TB.surface_life(v)


# ---------------------------------------------------------------- structures

def runestone():                       # 0.88 x 2.16 x 0.88 → 6x6x14 cells (0.96 x 0.96 x 2.24)
    v = vol(6, 6, 14)
    cb(v, 0, 6, 0, 6, 0, 1, S)
    cb(v, 1, 5, 1, 5, 1, 12, S)
    cb(v, 0, 6, 0, 6, 12, 13, S)                       # heavy cap slab
    for (x0, x1, y0, y1) in ((1, 5, 0, 1), (1, 5, 5, 6), (0, 1, 1, 5), (5, 6, 1, 5)):
        cb(v, x0, x1, y0, y1, 4, 10, D)                # dark face panel on every side
    for (x0, x1, y0, y1) in ((2, 4, 0, 1), (2, 4, 5, 6), (0, 1, 2, 4), (5, 6, 2, 4)):
        cb(v, x0, x1, y0, y1, 5, 9, SKY)               # big glowing rune slot
    return finish(v)


def altar():                           # 2.24 x 1.36 x 2.24 → 14x14x8 cells
    v = vol(14, 14, 8)
    cb(v, 0, 14, 0, 14, 0, 1, S)
    cb(v, 1, 13, 1, 13, 1, 2, S)
    cb(v, 2, 12, 2, 12, 2, 3, S)
    cb(v, 4, 10, 4, 10, 3, 6, S)                       # altar table
    cb(v, 3, 11, 3, 11, 6, 7, GOLD)                    # gold table top
    cb(v, 5, 9, 5, 9, 6, 7, SKY)                       # glowing offering stone
    cb(v, 0, 14, 6, 8, 1, 2, RED)                      # red carpet blocks on the steps (+X and -X)
    return finish(v)


def altar_pillar(broken=False):        # 0.48 x 1.28 x 0.48 → 3x3x8 cells
    v = vol(3, 3, 8)
    cb(v, 0, 3, 0, 3, 0, 1, S)
    cb(v, 0, 3, 0, 3, 1, 6 if broken else 7, S)
    if not broken:
        cb(v, 0, 3, 0, 3, 7, 8, GOLD)
    else:
        cb(v, 0, 2, 0, 2, 6, 7, S)                     # broken top: one remaining block
    return finish(v)


def caravan_wagon():                   # 2.24 x 1.2 x 1.28 → 14x8x8 cells (length +X)
    v = vol(14, 8, 8)
    for x0 in (1, 10):                                 # four square block wheels
        cb(v, x0, x0 + 3, 0, 1, 0, 3, WOOD_D)
        cb(v, x0, x0 + 3, 7, 8, 0, 3, WOOD_D)
    cb(v, 0, 14, 1, 7, 2, 4, WOOD)                     # wagon bed
    cb(v, 1, 13, 1, 7, 4, 5, WOOD_D)
    cb(v, 1, 3, 1, 7, 5, 7, WOOD)                      # front board
    cb(v, 3, 13, 1, 7, 5, 7, BLUE)                     # cloth sides
    cb(v, 2, 14, 0, 8, 7, 8, BLUE)                     # flat cloth canopy (no cone)
    cb(v, 3, 13, 2, 6, 5, 6, GOLD)                     # goods showing at the back
    return finish(v)


def caravan_cargo():                   # 1.32 x 0.48 x 0.8 → 8x5x3 cells
    v = vol(8, 5, 3)
    cb(v, 0, 4, 0, 5, 0, 2, WOOD)
    cb(v, 4, 8, 0, 4, 0, 1, WOOD_D)
    cb(v, 1, 3, 1, 4, 2, 3, GOLD)
    return finish(v)


def cave():                            # 2.48 x 1.6 x 2.88 → 16x18x10 cells (mouth on +X)
    v = vol(16, 18, 10)
    cb(v, 0, 16, 0, 18, 0, 2, S)
    cb(v, 1, 15, 1, 17, 2, 5, S)
    cb(v, 2, 13, 3, 15, 5, 8, S)
    cb(v, 4, 11, 5, 13, 8, 10, S)
    cb(v, 3, 9, 0, 6, 2, 4, GREEN)                     # moss blocks
    cb(v, 5, 10, 12, 18, 2, 3, GREEN)
    cb(v, 5, 9, 5, 11, 7, 8, GREEN)
    cb(v, 11, 16, 6, 12, 0, 6, D)                      # the dark mouth, 24 wide, 24 tall
    cb(v, 15, 16, 5, 13, 6, 7, S)                      # lintel
    return finish(v)


def tribe_hut():                       # 1.32 x 1.08 x 1.28 → 8x8x7 cells (no round yurt)
    v = vol(8, 8, 7)
    cb(v, 1, 7, 1, 7, 0, 4, WOOD)
    cb(v, 7, 8, 3, 5, 0, 3, WOOD_D)                    # door block on +X
    cb(v, 0, 8, 0, 8, 4, 5, RED)                       # flat overhanging hide roof
    cb(v, 2, 6, 2, 6, 5, 6, RED)
    cb(v, 3, 5, 3, 5, 6, 7, WOOD_D)                    # smoke-hole block
    return finish(v, stone=())


def tribe_totem():                     # 0.36 x 1.84 x 0.8 → 3x5x12 cells
    v = vol(3, 5, 12)
    cb(v, 0, 3, 1, 4, 0, 10, WOOD)
    cb(v, 0, 3, 1, 4, 3, 5, RED)
    cb(v, 0, 3, 1, 4, 6, 8, GREEN)
    cb(v, 0, 3, 0, 5, 9, 10, WOOD_D)                   # wings
    cb(v, 0, 3, 1, 4, 10, 12, GOLD)                    # head block
    return finish(v, stone=())


def seraph_standard():                 # 0.24 x 2.08 x 1.12 → 2x7x13 cells
    v = vol(2, 7, 13)
    cb(v, 0, 2, 0, 2, 0, 13, WOOD_D)                   # pole
    cb(v, 0, 1, 2, 7, 6, 12, WHITE)                    # banner
    cb(v, 0, 1, 3, 6, 8, 10, GOLD)                     # emblem block
    return finish(v, stone=())


# ---------------------------------------------------------------- enemy camps (enemy red)

def camp_fire():                       # 0.64 x 0.44 x 0.64 → 4x4x3 cells
    v = vol(4, 4, 3)
    cb(v, 0, 4, 0, 4, 0, 1, S)
    cb(v, 1, 3, 1, 3, 0, 1, D)
    cb(v, 1, 3, 1, 3, 1, 2, WOOD_D)                    # logs
    cb(v, 1, 3, 1, 3, 2, 3, FIRE)                      # flame block
    return finish(v)


def camp_gate():                       # 0.56 x 1.84 x 2.64 → 4x16x12 cells
    v = vol(4, 16, 12)
    cb(v, 0, 4, 0, 3, 0, 12, WOOD_D)                   # two thick posts
    cb(v, 0, 4, 13, 16, 0, 12, WOOD_D)
    cb(v, 1, 3, 0, 16, 9, 11, WOOD)                    # cross beam
    for y in (1, 14):
        cb(v, 1, 3, y, y + 1, 12, 12, RED)
    cb(v, 1, 3, 6, 10, 7, 9, RED)                      # red war banner block on the beam
    return finish(v, stone=())


def camp_tent(big=False):              # a: 1.12 x 0.76 x 0.96 → 7x6x5 ; b: 1.36 x 1.52 x 1.36 → 9x9x10
    if big:
        v = vol(9, 9, 10)
        cb(v, 1, 8, 1, 8, 0, 6, RED)
        cb(v, 0, 9, 0, 9, 6, 7, WOOD_D)                # flat overhanging top
        cb(v, 3, 6, 3, 6, 7, 10, WOOD_D)               # chieftain pole block
        cb(v, 2, 7, 2, 7, 9, 10, RED)                  # war flag slab
        cb(v, 8, 9, 3, 6, 0, 4, D)                     # door on +X
    else:
        v = vol(7, 6, 5)
        cb(v, 0, 7, 0, 6, 0, 3, RED)
        cb(v, 0, 7, 1, 5, 3, 4, RED)
        cb(v, 0, 7, 2, 4, 4, 5, WOOD_D)                # ridge beam (flat, not a cone)
        cb(v, 6, 7, 2, 4, 0, 2, D)
    return finish(v, stone=())


# ---------------------------------------------------------------- merchant stall (new; one per merchant type)

STALL_COLOURS = {"rune_trader": TB.BLUE, "tower_architect": TB.GOLD_D, "relic_dealer": TB.GOLD, "gambler": TB.RED}


def merchant_stall(kind):              # one tile (2 x 2 units) → 12x12x12 cells (1.92 x 1.92 x 1.92)
    v = vol(12, 12, 12)
    c = STALL_COLOURS[kind]
    cb(v, 0, 12, 0, 12, 0, 1, WOOD_D)                  # wooden floor
    cb(v, 7, 11, 1, 11, 1, 4, WOOD)                    # counter along the front (+X)
    cb(v, 7, 11, 1, 11, 4, 5, WOOD_D)
    for x0, y0 in ((0, 0), (0, 10), (10, 0), (10, 10)):
        cb(v, x0, x0 + 2, y0, y0 + 2, 1, 10, WOOD_D)   # four posts
    cb(v, 0, 12, 0, 12, 10, 11, c)                     # flat canopy in the merchant's colour
    cb(v, 1, 11, 1, 11, 11, 12, c)
    cb(v, 1, 5, 1, 5, 1, 4, WOOD)                      # crates at the back
    cb(v, 1, 4, 7, 11, 1, 3, WOOD)
    cb(v, 8, 10, 3, 5, 5, 6, SKY if kind == "rune_trader" else GOLD)     # goods on the counter
    cb(v, 8, 10, 7, 9, 5, 6, c)
    return finish(v, stone=())


MODELS = {
    "poi_runestone": runestone, "poi_altar": altar, "poi_altar_pillar_a": altar_pillar,
    "poi_altar_pillar_b": lambda: altar_pillar(True), "poi_caravan_wagon": caravan_wagon,
    "poi_caravan_cargo": caravan_cargo, "poi_cave": cave, "poi_tribe_yurt": tribe_hut, "poi_tribe_totem": tribe_totem,
    "poi_seraph_standard": seraph_standard, "camp_fire": camp_fire, "camp_gate": camp_gate,
    "camp_tent_a": camp_tent, "camp_tent_b": lambda: camp_tent(True),
}
MODELS.update({f"merchant_stall_{k}": (lambda k=k: merchant_stall(k)) for k in STALL_COLOURS})


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    rev = 1
    while (GLB / f"r{rev}").exists():
        rev += 1
    dest = GLB / f"r{rev}"
    dest.mkdir(parents=True)
    for name, fn in MODELS.items():
        v = fn()
        sc = Scene(models=[v], instances=[Instance(0, bottom_translation(v.shape), name=name)],
                   palette=TB.palette(), layers=[{"_name": name}], notes=[f"RuneCraft structures v2 {name} (Claude)"])
        path = OUT / f"{name}.vox"
        write_vox(path, sc, overwrite=True)
        subprocess.run([sys.executable, str(PROJECT / "production/tools/export/vox_to_glb.py"), str(path), str(dest / f"{name}.glb"),
                        "--kind", "prop"], check=True, capture_output=True)
        print(name, v.shape, int(np.count_nonzero(v)))
    print("GLBs ->", dest)




# ================================================================ v2 compositions (2026-11-19)
# User: "'few details' was for towers — this is a STRUCTURE; these are very bad; they can be made of several parts,
# e.g. a temple: a few columns, a worship area...". Each structure becomes ONE composed scene on its whole footprint
# (2x2 tiles = 100x100 voxels), built on a 2-voxel grid (finer than the towers' 4) out of several recognisable parts.
# Still: game palette, no cones / pyramid roofs, no round shapes, no thin 1-voxel stripes.

def g2(v, x0, x1, y0, y1, z0, z1, c):
    """Fill 2-voxel cells [x0,x1) x [y0,y1) x [z0,z1)."""
    TB.box(v, x0 * 2, x1 * 2, y0 * 2, y1 * 2, z0 * 2, z1 * 2, c)


def column(v, cx, cy, z0, h, c=S, cap=L, broken=0):
    """A thick column centred on 2-cell (cx, cy): 5x5-cell base, 3x3-cell shaft (6 voxels), 5x5-cell capital."""
    g2(v, cx - 3, cx + 2, cy - 3, cy + 2, z0, z0 + 1, cap)              # base
    top = z0 + 1 + h - broken
    g2(v, cx - 2, cx + 1, cy - 2, cy + 1, z0 + 1, top, c)                # shaft
    if not broken:
        g2(v, cx - 3, cx + 2, cy - 3, cy + 2, top, top + 2, cap)        # capital (2 cells tall)
    else:
        g2(v, cx - 2, cx + 1, cy - 2, cy, top, top + 1, c)              # jagged break
    return top + 2


def temple():
    """Altar → a small open temple seen from the 45° camera: light stepped platform with front stairs, six thick
    columns (one broken) joined by an architrave frame, a raised central altar with a glowing crystal, two braziers,
    a red carpet up the stairs."""
    v = np.zeros((100, 100, 90), np.uint8)
    g2(v, 1, 49, 1, 49, 0, 1, GR)                                        # dark foundation edge
    g2(v, 2, 48, 2, 48, 1, 2, S)
    g2(v, 4, 46, 4, 46, 2, 3, L)                                         # light temple floor
    g2(v, 46, 50, 18, 32, 0, 1, S)                                       # front stairs (+X)
    g2(v, 46, 48, 18, 32, 1, 2, S)
    g2(v, 20, 50, 21, 29, 2, 3, RED)                                     # red carpet to the altar
    g2(v, 46, 48, 21, 29, 1, 2, RED)
    for cx in (11, 25, 39):
        for cy in (10, 40):
            column(v, cx, cy, 3, 20, broken=7 if (cx, cy) == (39, 10) else 0)
    # architrave frame on the columns (2 cells thick), the front-right span missing above the broken column
    z = 3 + 1 + 20
    g2(v, 8, 28, 7, 13, z + 2, z + 4, L)
    g2(v, 8, 42, 37, 43, z + 2, z + 4, L)
    g2(v, 8, 14, 7, 43, z + 2, z + 4, L)
    g2(v, 22, 28, 7, 43, z + 2, z + 4, L)
    # raised altar in the middle with gold top and a big glowing crystal
    g2(v, 18, 32, 17, 33, 3, 5, S)
    g2(v, 20, 30, 19, 31, 5, 8, S)
    g2(v, 19, 31, 18, 32, 8, 9, GOLD)
    g2(v, 22, 28, 22, 28, 9, 15, SKY)
    # braziers flanking the stairs
    for cy in (14, 36):
        g2(v, 41, 45, cy - 2, cy + 2, 3, 7, WOOD_D)
        g2(v, 40, 46, cy - 3, cy + 3, 7, 8, METAL)
        g2(v, 41, 45, cy - 2, cy + 2, 8, 10, FIRE)
    return finish(v, stone=(S,))


# reference-set colours (tower_bodies_v2 palette 20-31)
RS, RS_L, RS_D, MOSS, MOSS_D, RW, RW_D, PURP, PURP_L, CYAN, RRED, RGOLD = range(20, 32)


def ground_patch(v, n, chamfer=2, c=MOSS):
    """User 2026-11-19: no ground slab (the game has ground). Scatter a few grass tufts instead (2x2x1 cells)."""
    for (x, y) in ((1, 1), (n - 3, 2), (2, n - 3), (n - 4, n - 4), (n // 2, 1), (1, n // 2)):
        g2(v, x, x + 2, y, y + 2, 1, 2, c)
        g2(v, x, x + 1, y, y + 1, 2, 3, MOSS_D)
    return
    for k in range(chamfer):
        for (x, y) in ((k, 0), (0, k), (n - 1 - k, 0), (n - 1, k), (k, n - 1), (0, n - 1 - k), (n - 1 - k, n - 1), (n - 1, n - 1 - k)):
            g2(v, x, x + 1, y, y + 1, 0, 1, 0)


def boulder(v, x0, y0, w, d, h, c=RS, moss=True):
    """A blocky boulder: a block with a smaller top step and moss on top."""
    g2(v, x0, x0 + w, y0, y0 + d, 1, 1 + h, c)
    if w > 2 and d > 2:
        g2(v, x0 + 1, x0 + w - 1, y0 + 1, y0 + d - 1, 1 + h, 2 + h, c)
        if moss:
            g2(v, x0 + 1, x0 + w - 1, y0 + 1, y0 + d - 1, 2 + h, 3 + h, MOSS)


def spiral(v, x_face, y0, z0, w, h, c):
    """A blocky square spiral glyph (2-voxel lines) on the +X face plane x_face (cells)."""
    pts = []
    x_lo, x_hi, z_lo, z_hi = y0, y0 + w - 1, z0, z0 + h - 1
    while x_lo <= x_hi and z_lo <= z_hi:
        pts += [(y, z_hi) for y in range(x_lo, x_hi + 1)]
        pts += [(x_hi, z) for z in range(z_hi - 1, z_lo - 1, -1)]
        if z_lo < z_hi:
            pts += [(y, z_lo) for y in range(x_hi - 1, x_lo - 1, -1)]
        if x_lo < x_hi:
            pts += [(x_lo, z) for z in range(z_lo + 1, z_hi - 1)]
        x_lo += 2; x_hi -= 2; z_lo += 2; z_hi -= 2
    for (y, z) in pts:
        g2(v, x_face, x_face + 1, y, y + 1, z, z + 1, c)


def runestone2():
    """Rün Taşı (reference set): mossy patch, a tall stepped-top slab with a glowing cyan spiral rune on the front,
    boulders around it, two floating cyan crystals and a cyan puddle. One tile (25x25 cells of 2 voxels)."""
    v = np.zeros((50, 50, 70), np.uint8)
    ground_patch(v, 25)
    g2(v, 9, 15, 6, 19, 1, 19, RS)                                       # main slab (front face at x=15)
    g2(v, 9, 15, 7, 18, 19, 22, RS)                                      # stepped top
    g2(v, 10, 14, 8, 17, 22, 24, RS)
    g2(v, 11, 13, 10, 15, 24, 25, RS_L)
    g2(v, 10, 13, 8, 17, 24, 25, MOSS)                                   # moss on the top
    g2(v, 15, 16, 8, 17, 4, 18, RS_D)                                    # dark face panel
    spiral(v, 15, 9, 5, 7, 12, CYAN)                                     # the glowing rune
    boulder(v, 2, 2, 5, 5, 4)
    boulder(v, 17, 18, 5, 5, 3)
    boulder(v, 2, 18, 4, 4, 2)
    boulder(v, 18, 3, 3, 3, 2, moss=False)
    g2(v, 18, 22, 9, 13, 1, 2, CYAN)                                     # cyan puddle in front
    for (x, y, z) in ((4, 11, 14), (20, 15, 12)):                        # floating crystals
        g2(v, x, x + 2, y, y + 2, z, z + 3, CYAN)
        g2(v, x, x + 2, y, y + 2, z + 3, z + 4, RS_L)
    idle_part("runestone2", v, lambda w: (orbit_stones(w, 25, 16, 9, 4, CYAN),), [0.0, 0.06, 1.2, 0.6])
    return finish(v, stone=(RS,))


def bush(v, x, y, n=2, c=None):
    g2(v, x, x + n, y, y + n, 1, 1 + n, c if c is not None else MOSS)


def pillar(v, x0, y0, w, h, c=RS, broken=0, cap=True):
    g2(v, x0 - 1, x0 + w + 1, y0 - 1, y0 + w + 1, 1, 2, c)            # base
    top = 2 + h - broken
    g2(v, x0, x0 + w, y0, y0 + w, 2, top, c)
    if cap and not broken:
        g2(v, x0 - 1, x0 + w + 1, y0 - 1, y0 + w + 1, top, top + 2, RS_L)
        return top + 2
    if broken:
        g2(v, x0, x0 + w - 1, y0, y0 + w // 2, top, top + 1, c)
    return top


def banner_x(v, x_face, y0, z_top, w=4, h=10, c=PURP, emblem=RGOLD):
    """A hanging banner on a +X face (x_face cells), with a gold emblem block."""
    g2(v, x_face, x_face + 1, y0, y0 + w, z_top - h, z_top, c)
    g2(v, x_face, x_face + 1, y0 + 1, y0 + w - 1, z_top - h - 1, z_top - h, c)    # stepped point
    g2(v, x_face, x_face + 1, y0 + 1, y0 + w - 1, z_top - h // 2 - 2, z_top - h // 2 + 1, emblem)


def gable_tent(v, x0, x1, y0, y1, h, c, ridge=RW_D):
    """Blocky A-frame tent along X: each step 1 cell in from both Y sides (a voxel gable, not a cone)."""
    z = 1
    a, b = y0, y1
    while a < b and z <= h:
        g2(v, x0, x1, a, b, z, z + 1, c)
        a += 1; b -= 1; z += 1
    g2(v, x0 - 1, x1 + 1, (y0 + y1) // 2 - 1, (y0 + y1) // 2 + 1, z, z + 1, ridge)


def stakes(v, x0, x1, y, h=4):
    for x in range(x0, x1, 2):
        g2(v, x, x + 1, y, y + 1, 1, 1 + h, RW)
        g2(v, x, x + 1, y, y + 1, 1 + h, 2 + h, RS_L)                   # sharpened tip (light)


def campfire(v, x, y):
    g2(v, x, x + 5, y, y + 5, 1, 2, RS)
    g2(v, x + 1, x + 4, y + 1, y + 4, 1, 2, RW_D)
    g2(v, x + 1, x + 4, y + 1, y + 4, 2, 3, FIRE)
    g2(v, x + 2, x + 3, y + 2, y + 3, 3, 5, RGOLD)


def crystal(v, x, y, h, c=PURP_L, base=1):
    g2(v, x, x + 2, y, y + 2, base, base + h, c)
    g2(v, x, x + 1, y, y + 1, base + h, base + h + 1, c)


def altar2():
    """Kutsal Sunak: stone floor + front steps, two pillars with purple banners, a stepped stone arch, a floating
    golden crystal over a glowing altar disc, bushes and stones."""
    v = np.zeros((100, 100, 90), np.uint8)
    ground_patch(v, 50)
    g2(v, 12, 38, 8, 42, 1, 2, RS_L)                                      # floor
    g2(v, 38, 44, 16, 34, 1, 2, RS)                                       # steps toward +X
    g2(v, 38, 41, 16, 34, 2, 3, RS)
    for y0 in (8, 36):
        pillar(v, 22, y0, 6, 24, c=RS)
        banner_x(v, 28, y0 + 1, 24)
    g2(v, 21, 29, 7, 43, 27, 30, RS)                                      # lintel
    g2(v, 21, 29, 11, 39, 30, 32, RS_L)                                   # stepped arch top
    g2(v, 21, 29, 16, 34, 32, 34, RS)
    g2(v, 22, 28, 20, 30, 34, 35, MOSS)
    g2(v, 18, 32, 18, 32, 2, 3, RGOLD)                                    # glowing altar disc
    g2(v, 20, 30, 20, 30, 3, 4, RS_L)
    for (x, y) in ((6, 6), (40, 40), (6, 42), (42, 6)):
        bush(v, x, y, 3)
    boulder(v, 4, 20, 4, 4, 2)
    g2(v, 23, 27, 23, 27, 4, 9, 0)                                        # clear the old crystal
    g2(v, 21, 29, 21, 29, 4, 6, RS_L)                                     # stepped pedestal
    g2(v, 22, 28, 22, 28, 6, 7, RS)
    idle_part("altar2", v, lambda w: (diamond(w, 25, 25, 9, 4, RGOLD), orbit_stones(w, 50, 13, 9, 4, RGOLD)), [0.0, 0.08, 1.4, 0.5])
    return finish(v, stone=(RS,))


def cave2():
    """Gizemli Mağara / Portal: a stepped rock mound with moss tops, a dark mouth glowing purple inside, purple
    crystals at the entrance."""
    v = np.zeros((100, 100, 80), np.uint8)
    ground_patch(v, 50)
    g2(v, 4, 40, 4, 46, 1, 8, RS)
    g2(v, 6, 36, 6, 44, 8, 15, RS)
    g2(v, 9, 32, 9, 40, 15, 21, RS_D)
    g2(v, 12, 28, 13, 36, 21, 25, RS)
    for (x0, x1, y0, y1, z) in ((6, 20, 6, 20, 15), (24, 36, 30, 44, 15), (12, 28, 13, 36, 25), (4, 12, 30, 46, 8)):
        g2(v, x0, x1, y0, y1, z, z + 1, MOSS)
    g2(v, 34, 41, 17, 33, 1, 14, D)                                       # mouth
    g2(v, 33, 41, 19, 31, 2, 12, PURP)                                    # purple glow inside
    g2(v, 34, 41, 21, 29, 3, 10, PURP_L)
    g2(v, 36, 42, 15, 17, 1, 15, RS_D)                                    # mouth frame stones
    g2(v, 36, 42, 33, 35, 1, 15, RS_D)
    g2(v, 36, 42, 15, 35, 14, 17, RS)
    for (x, y, h) in ((42, 12, 5), (44, 15, 3), (42, 36, 6), (45, 34, 3), (38, 24, 4)):
        crystal(v, x, y, h)
    boulder(v, 42, 40, 5, 5, 3)
    boulder(v, 43, 4, 4, 4, 2)
    idle_part("cave2", v, lambda w: [crystal(w, x, y, h, PURP_L, base=b) for (x, y, h, b) in ((44, 24, 3, 8), (46, 20, 2, 11), (44, 29, 2, 12))], [0.0, 0.08, 1.3, 0.0])
    return finish(v, stone=(RS, RS_D))


def ritual2():
    """Kadim Ritüel Alanı: a stone plaza with a glowing purple spiral, four stone pillars (one broken), a floating
    purple crystal, scattered blocks and bushes."""
    v = np.zeros((100, 100, 80), np.uint8)
    ground_patch(v, 50)
    g2(v, 10, 40, 10, 40, 1, 2, RS_L)                                     # plaza
    g2(v, 14, 36, 14, 36, 1, 2, RS)
    g2(v, 14, 36, 14, 36, 2, 2, PURP)
    for ring_i, c in enumerate((PURP_L, RS, PURP_L, RS)):                 # concentric square spiral (blocky)
        k = 2 + ring_i * 3
        g2(v, 14 + k, 36 - k, 14 + k, 36 - k, 1, 2, c)
    g2(v, 24, 26, 24, 26, 1, 2, PURP_L)
    for (x, y, br) in ((6, 6, 0), (38, 6, 8), (6, 38, 0), (38, 38, 0)):
        pillar(v, x, y, 5, 20, broken=br)
    g2(v, 23, 27, 23, 27, 20, 27, PURP_L)                                 # floating crystal
    g2(v, 24, 26, 24, 26, 27, 29, PURP_L)
    g2(v, 24, 26, 24, 26, 18, 20, PURP_L)
    for (x, y) in ((16, 4), (30, 44), (44, 22), (3, 24)):
        boulder(v, x, y, 3, 3, 1, moss=False)
    for (x, y) in ((44, 44), (2, 44), (44, 2)):
        bush(v, x, y, 3)
    idle_part("ritual2", v, lambda w: (g2(w, 23, 27, 23, 27, 20, 27, PURP_L), g2(w, 24, 26, 24, 26, 27, 29, PURP_L), g2(w, 24, 26, 24, 26, 18, 20, PURP_L), orbit_stones(w, 50, 16, 9, 4, RS_L, 3)), [0.0, 0.1, 1.1, 0.4])
    return finish(v, stone=(RS,))


def caravan2(banner=PURP):
    """Gezgin Tüccar Kervanı (also the merchant): a wooden wagon with blocky wheels, a stepped cloth canopy with a
    purple band, a lantern on the shaft, a banner pole and crates."""
    v = np.zeros((100, 100, 90), np.uint8)
    ground_patch(v, 50)
    for x0 in (12, 30):                                                   # wheels (blocky, hub)
        for y0 in (12, 36):
            g2(v, x0, x0 + 6, y0, y0 + 2, 1, 7, RW_D)
            g2(v, x0 + 2, x0 + 4, y0, y0 + 2, 3, 5, RGOLD)
    g2(v, 10, 38, 14, 36, 6, 9, RW)                                       # bed
    g2(v, 12, 36, 14, 36, 9, 14, RW)
    for z, inset in ((14, 0), (17, 1), (19, 3), (20, 5)):                 # stepped canopy (blocky arch)
        g2(v, 12, 36, 13 + inset, 37 - inset, z, z + 3 if z == 14 else z + 2, RS_L)
    g2(v, 21, 27, 13, 37, 14, 22, banner)                                 # purple band across the canopy
    g2(v, 38, 48, 23, 27, 6, 8, RW_D)                                     # draw shaft
    g2(v, 44, 46, 23, 27, 8, 18, RW_D)                                    # lantern post
    g2(v, 43, 47, 22, 28, 18, 22, RGOLD)                                  # lantern
    g2(v, 4, 6, 4, 6, 1, 26, RW_D)                                        # banner pole
    banner_x(v, 6, 4, 25, w=6, h=11, c=banner)
    g2(v, 2, 9, 30, 38, 1, 6, RW)                                         # crates
    g2(v, 3, 8, 31, 37, 6, 9, RW_D)
    g2(v, 40, 46, 38, 44, 1, 5, RW)
    return finish(v, stone=())


def enemy_camp2():
    """Düşman Kampı: two red gable tents with white horn blocks, a stake palisade, a campfire, a skull banner, crates."""
    v = np.zeros((100, 100, 80), np.uint8)
    ground_patch(v, 50)
    gable_tent(v, 20, 38, 22, 44, 11, RRED)
    gable_tent(v, 8, 20, 6, 22, 8, RRED)
    for (x, y, z) in ((19, 31, 13), (37, 31, 13)):                        # horns on the big tent's ridge
        g2(v, x, x + 2, y, y + 2, z, z + 3, RS_L)
        g2(v, x, x + 2, y + 1, y + 3, z + 3, z + 4, RS_L)
    g2(v, 38, 39, 30, 36, 1, 7, D)                                        # door
    stakes(v, 4, 30, 2, h=5)
    stakes(v, 2, 4, 2, h=5)
    campfire(v, 40, 12)
    g2(v, 46, 47, 40, 41, 1, 18, RW_D)                                    # skull banner pole
    g2(v, 46, 47, 41, 47, 10, 17, RRED)
    g2(v, 46, 47, 43, 45, 12, 15, RS_L)                                   # skull block
    g2(v, 30, 36, 2, 8, 1, 5, RW)
    g2(v, 31, 35, 3, 7, 5, 7, RW_D)
    return finish(v, stone=())


def tribe2():
    """Kabile Yerleşimi: two big blocky hide tents (A-frame, cream with a red band), a horned totem, a red banner,
    stakes and bushes."""
    v = np.zeros((100, 100, 90), np.uint8)
    ground_patch(v, 50)
    gable_tent(v, 6, 24, 20, 44, 12, RS_L)
    g2(v, 6, 24, 20, 23, 1, 4, RRED); g2(v, 6, 24, 41, 44, 1, 4, RRED)   # red hem
    gable_tent(v, 30, 42, 30, 46, 8, RS_L)
    g2(v, 24, 25, 30, 34, 1, 7, D)
    g2(v, 28, 32, 10, 14, 1, 24, RW)                                      # totem pole
    g2(v, 27, 33, 9, 15, 24, 30, RW_D)                                    # face block
    g2(v, 33, 34, 10, 12, 26, 28, RS_L); g2(v, 33, 34, 12, 14, 26, 28, RS_L)   # eyes
    g2(v, 27, 29, 7, 9, 28, 34, RS_L); g2(v, 31, 33, 15, 17, 28, 34, RS_L)     # horns
    g2(v, 44, 45, 6, 7, 1, 20, RW_D)
    g2(v, 44, 45, 7, 13, 12, 19, RRED)
    stakes(v, 2, 18, 3, h=4)
    for (x, y) in ((44, 44), (2, 46), (38, 2)):
        bush(v, x, y, 3)
    return finish(v, stone=())


def mine2():
    """Maden / Terk Edilmiş Ocak: rock mound, a timber-framed tunnel, rails coming out, a cart with gold ore, a
    lantern and purple crystals."""
    v = np.zeros((100, 100, 80), np.uint8)
    ground_patch(v, 50)
    g2(v, 2, 30, 4, 46, 1, 10, RS)
    g2(v, 4, 26, 6, 44, 10, 18, RS_D)
    g2(v, 8, 22, 10, 40, 18, 23, RS)
    for (x0, x1, y0, y1, z) in ((4, 14, 6, 18, 18), (8, 22, 28, 40, 23), (2, 10, 32, 46, 10)):
        g2(v, x0, x1, y0, y1, z, z + 1, MOSS)
    g2(v, 26, 31, 18, 32, 1, 15, D)                                       # tunnel
    g2(v, 28, 32, 16, 18, 1, 16, RW_D); g2(v, 28, 32, 32, 34, 1, 16, RW_D)   # timber posts
    g2(v, 28, 32, 14, 36, 16, 19, RW_D)                                   # lintel
    for x in range(30, 50, 3):                                            # sleepers
        g2(v, x, x + 2, 20, 30, 1, 2, RW_D)
    g2(v, 28, 50, 21, 22, 2, 3, METAL); g2(v, 28, 50, 28, 29, 2, 3, METAL)   # rails
    g2(v, 36, 44, 20, 30, 3, 8, RW)                                       # cart
    g2(v, 37, 43, 21, 29, 8, 10, RGOLD)                                   # gold ore
    g2(v, 34, 35, 34, 35, 1, 18, RW_D)
    g2(v, 33, 36, 33, 36, 18, 21, RGOLD)                                  # lantern
    for (x, y, h) in ((40, 6, 5), (43, 9, 3), (44, 40, 4)):
        crystal(v, x, y, h)
    return finish(v, stone=(RS, RS_D))


def ruin2():
    """Harabe / Antik Kalıntı: two stone arches (one broken), stone stairs, purple banners, scattered blocks, moss."""
    v = np.zeros((100, 100, 80), np.uint8)
    ground_patch(v, 50)
    for (x, y) in ((10, 8), (10, 20)):                                    # arch 1 (whole)
        pillar(v, x, y, 5, 22)
    g2(v, 9, 16, 7, 26, 26, 30, RS)
    g2(v, 9, 16, 9, 24, 30, 32, MOSS)
    pillar(v, 26, 28, 5, 18)                                              # arch 2 (broken)
    pillar(v, 26, 40, 5, 22, broken=9)
    g2(v, 25, 32, 27, 34, 22, 25, RS)
    banner_x(v, 16, 9, 24, w=4, h=10)
    banner_x(v, 32, 29, 20, w=4, h=9)
    g2(v, 18, 30, 8, 18, 1, 2, RS_L)                                      # stairs
    g2(v, 18, 26, 8, 18, 2, 3, RS_L)
    g2(v, 18, 22, 8, 18, 3, 4, RS_L)
    for (x, y) in ((38, 6), (40, 18), (6, 40), (18, 44)):
        boulder(v, x, y, 4, 3, 1)
    for (x, y) in ((44, 44), (2, 2), (44, 30)):
        bush(v, x, y, 3)
    idle_part("ruin2", v, lambda w: orbit_stones(w, 50, 18, 14, 4, RS, 3), [0.0, 0.05, 0.9, 0.3])
    return finish(v, stone=(RS,))


# ---------------------------------------------------------------- v3 (2nd reference, 2026-11-19)
# "redo the enemy camp and tribe from scratch, make the merchants, bigger structures, clearer shapes and details
# (e.g. the altar's centre must read as what it is), some details can come from texture".

def surface_texture(v, stone=(RS, RS_D), wood=(RW, RW_D), joint=None):
    """Texture only on exposed side faces: stone gets brick joints (course every 4 voxels, joints every 8,
    staggered), wood gets plank seams every 4 voxels. Colours stay in the palette (darker shade of the block)."""
    occ = v > 0
    side = np.zeros_like(occ)
    for ax, sh in ((0, 1), (0, -1), (1, 1), (1, -1)):
        side |= occ & ~np.roll(occ, sh, axis=ax)
    X, Y, Z = np.meshgrid(np.arange(v.shape[0]), np.arange(v.shape[1]), np.arange(v.shape[2]), indexing="ij")
    course = (Z // 4) % 2
    joint_mask = ((Z % 4) == 0) | (((X + Y + course * 4) % 8) == 0)
    for c in stone:
        v[side & (v == c) & joint_mask & (Z > 1)] = (joint if joint is not None else (RS_D if c != RS_D else GR))
    for c in wood:
        v[side & (v == c) & ((Z % 4) == 0)] = RW_D if c != RW_D else 5


def diamond(v, cx, cy, z0, r, c):
    """A blocky crystal (octahedron of 2-voxel cells): widths 2..2r..2, clearly a gem, never a roof."""
    z = z0
    for k in list(range(1, r + 1)) + list(range(r - 1, 0, -1)):
        g2(v, cx - k, cx + k, cy - k, cy + k, z, z + 1, c)
        z += 1
    return z


STALL = {  # awning colours (two wide bands), banner colour, emblem colour
    "rune_trader": (BLUE, WHITE, BLUE, CYAN),
    "tower_architect": (RRED, WHITE, RRED, RGOLD),
    "relic_dealer": (PURP, PURP_L, PURP, RGOLD),
    "gambler": (RRED, WHITE, RRED, WHITE),
}


def emblem(v, x_face, y0, z0, kind, c):
    """5x5-cell pixel emblem on a +X face (2-voxel pixels): diamond / tower / book / die."""
    px = {"rune_trader": ["..#..", ".###.", "#####", ".###.", "..#.."],
          "tower_architect": ["#.#.#", "#####", ".###.", ".###.", ".###."],
          "relic_dealer": ["#####", "##.##", "##.##", "##.##", "#####"],
          "gambler": ["#####", "#.#.#", "#####", "#.#.#", "#####"]}[kind]
    for r, row in enumerate(px):
        for col, ch in enumerate(row):
            if ch == "#":
                g2(v, x_face, x_face + 1, y0 + col, y0 + col + 1, z0 + 4 - r, z0 + 5 - r, c)


def stall(kind):
    """Merchant stall (one tile, 25x25 cells of 2 voxels): deck, counter on +X with the merchant's goods, four
    posts, a two-band striped awning with a stepped front edge, a back shelf, a banner with the merchant's emblem,
    a hanging lantern."""
    a1, a2, ban, emb = STALL[kind]
    v = np.zeros((50, 50, 90), np.uint8)
    g2(v, 1, 24, 1, 24, 0, 1, RW_D)                                       # deck
    g2(v, 16, 22, 3, 22, 1, 6, RW)                                        # counter
    g2(v, 15, 23, 2, 23, 6, 7, RW_D)
    for (x, y) in ((1, 1), (1, 22), (14, 1), (14, 22)):
        g2(v, x, x + 2, y, y + 2, 1, 18, RW_D)                            # posts
    for y in range(0, 25, 3):                                             # awning over the back: wide bands
        c = a1 if (y // 3) % 2 == 0 else a2
        g2(v, 0, 16, y, min(25, y + 3), 18, 19, c)
        g2(v, 2, 13, y, min(25, y + 3), 19, 20, c)
        g2(v, 15, 17, y, min(25, y + 2), 16, 18, c)                       # stepped front edge (scallops)
    g2(v, 2, 6, 3, 22, 1, 13, RW)                                         # back shelf
    g2(v, 2, 6, 3, 22, 6, 7, RW_D)
    g2(v, 2, 3, 2, 3, 1, 34, RW_D)                                        # banner pole (back left)
    g2(v, 3, 4, 2, 9, 22, 33, ban)
    g2(v, 3, 4, 3, 8, 21, 22, ban)
    emblem(v, 4, 3, 25, kind, emb)
    g2(v, 22, 23, 22, 23, 1, 12, RW_D)                                    # lantern post at the front corner
    g2(v, 21, 24, 21, 24, 12, 15, RGOLD)                                  # lantern
    goods = {
        "rune_trader": [((17, 5), CYAN), ((17, 9), BLUE), ((17, 13), PURP_L), ((17, 17), CYAN), ((3, 6), CYAN), ((3, 14), PURP_L)],
        "tower_architect": [((17, 5), RS), ((17, 11), RS), ((17, 17), RW), ((3, 6), RS), ((3, 14), RRED)],
        "relic_dealer": [((17, 5), PURP), ((17, 9), RRED), ((17, 13), BLUE), ((17, 17), RGOLD), ((3, 6), PURP_L), ((3, 14), RGOLD)],
        "gambler": [((17, 5), WHITE), ((17, 12), RRED), ((17, 18), WHITE), ((3, 8), RRED)],
    }[kind]
    for (x, y), c in goods:
        z = 7 if x > 10 else 7
        if kind == "rune_trader":                                         # potion bottles: body + light cap
            g2(v, x, x + 2, y, y + 2, z, z + 3, c); g2(v, x, x + 1, y, y + 1, z + 3, z + 4, WHITE)
        elif kind == "tower_architect":                                   # miniature towers (flat tops)
            g2(v, x, x + 3, y, y + 3, z, z + 4, c); g2(v, x - 1, x + 4, y - 1, y + 4, z + 4, z + 5, RS_L)
        elif kind == "relic_dealer":                                      # book stacks + a gem
            g2(v, x, x + 3, y, y + 3, z, z + 1, c); g2(v, x, x + 3, y, y + 2, z + 1, z + 2, RW); g2(v, x + 1, x + 2, y + 1, y + 2, z + 2, z + 3, RGOLD)
        else:                                                             # big dice with pips
            g2(v, x, x + 3, y, y + 3, z, z + 3, c)
            g2(v, x + 3, x + 3, y, y, z, z, c)
            pip = RRED if c == WHITE else WHITE
            g2(v, x + 1, x + 2, y + 1, y + 2, z + 3, z + 3, pip)
            TB.box(v, (x + 1) * 2, (x + 2) * 2, (y + 1) * 2, (y + 2) * 2, (z + 3) * 2 - 1, (z + 3) * 2, pip)
    surface_texture(v)
    return finish(v, stone=())


def stake_fence(v, x0, x1, y0, y1, h=9):
    """A palisade of sharpened stakes (2x2 cells each, light tip) along a straight run."""
    if x1 - x0 >= y1 - y0:
        pts = [(x, y0) for x in range(x0, x1, 3)]
    else:
        pts = [(x0, y) for y in range(y0, y1, 3)]
    for k, (x, y) in enumerate(pts):
        hh = h - (k % 3 == 1)
        g2(v, x, x + 3, y, y + 3, 1, 1 + hh, RW if k % 2 == 0 else RW_D)
        g2(v, x + 1, x + 2, y + 1, y + 2, 1 + hh, 3 + hh, RS_L)             # sharpened tip


def skull_banner(v, x, y, z_top, h=8):
    g2(v, x, x + 1, y, y + 1, 1, z_top + 1, RW_D)
    g2(v, x, x + 1, y + 1, y + 6, z_top - h, z_top, RRED)
    g2(v, x, x + 1, y + 2, y + 5, z_top - 5, z_top - 2, WHITE)          # skull
    g2(v, x, x + 1, y + 3, y + 4, z_top - 4, z_top - 3, D)


def watchtower(v, x0, y0, w=8, h=18):
    for (x, y) in ((x0, y0), (x0 + w - 2, y0), (x0, y0 + w - 2), (x0 + w - 2, y0 + w - 2)):
        g2(v, x, x + 2, y, y + 2, 1, h, RW_D)
    g2(v, x0 - 1, x0 + w + 1, y0 - 1, y0 + w + 1, h, h + 1, RW)          # platform
    for (a0, a1, b0, b1) in ((x0 - 1, x0 + w + 1, y0 - 1, y0), (x0 - 1, x0 + w + 1, y0 + w, y0 + w + 1),
                             (x0 - 1, x0, y0 - 1, y0 + w + 1), (x0 + w, x0 + w + 1, y0 - 1, y0 + w + 1)):
        g2(v, a0, a1, b0, b1, h + 1, h + 3, RW)                           # railing
    g2(v, x0 + 2, x0 + w - 2, y0 + 2, y0 + w - 2, h // 2, h // 2 + 1, RW)  # cross brace
    skull_banner(v, x0 + w // 2, y0 + w // 2 - 3, h + 10, h=6)


def barricade(v, x0, y0, length=10):
    """Cheval de frise: a log with crossed stakes, along Y."""
    g2(v, x0, x0 + 3, y0, y0 + length, 3, 5, RW_D)                       # the log
    for y in range(y0, y0 + length, 4):                                   # crossed stakes, 2 cells thick
        g2(v, x0 - 3, x0 + 6, y, y + 2, 1, 3, RW)
        g2(v, x0 - 5, x0 - 3, y, y + 2, 3, 7, RW); g2(v, x0 + 6, x0 + 8, y, y + 2, 3, 7, RW)
        g2(v, x0 - 5, x0 - 3, y, y + 2, 7, 9, RS_L); g2(v, x0 + 6, x0 + 8, y, y + 2, 7, 9, RS_L)


def enemy_camp3():
    """Düşman Kampı (yol üzerinde), from scratch: stake palisade on three sides (open to the road, +X), a big red
    tent, a watchtower with a skull banner, a campfire, a spiked barricade, crates and barrels."""
    v = np.zeros((100, 100, 90), np.uint8)
    stake_fence(v, 2, 47, 1, 4, h=11)
    stake_fence(v, 2, 47, 46, 49, h=11)
    stake_fence(v, 1, 4, 4, 46, h=11)
    gable_tent(v, 10, 28, 16, 34, 9, RRED)                               # big red tent
    g2(v, 10, 28, 16, 18, 1, 3, RRED); g2(v, 10, 28, 32, 34, 1, 3, RRED)
    g2(v, 28, 29, 22, 28, 1, 6, D)                                       # door toward the fire
    watchtower(v, 34, 6, 8, 18)
    campfire(v, 34, 26)
    g2(v, 33, 40, 25, 32, 1, 2, RS)                                      # bigger stone ring
    barricade(v, 44, 20, 12)
    skull_banner(v, 30, 38, 16)
    g2(v, 6, 10, 38, 44, 1, 5, RW); g2(v, 6, 10, 38, 44, 5, 6, RW_D)     # crates
    g2(v, 12, 15, 40, 43, 1, 5, RW_D)                                    # barrel
    surface_texture(v)
    return finish(v, stone=(RS,))


def camp_watchtower3():
    v = np.zeros((40, 40, 80), np.uint8)
    watchtower(v, 6, 6, 8, 18)
    surface_texture(v)
    return finish(v, stone=())


def camp_tent3():
    v = np.zeros((50, 50, 50), np.uint8)
    gable_tent(v, 3, 21, 3, 21, 9, RRED)
    g2(v, 21, 22, 9, 15, 1, 6, D)
    skull_banner(v, 22, 2, 14, h=6)
    return finish(v, stone=())


def camp_barricade3():
    v = np.zeros((40, 60, 30), np.uint8)
    barricade(v, 8, 3, 24)
    return finish(v, stone=())


def tipi(v, x0, y0, w, h, c, band, poles=RW_D):
    """Hide tent: square footprint narrowing by one cell per side every 2 cells, crossed poles above (a tent,
    read by its poles and band — not a roof on a building)."""
    z = 1
    k = 0
    while w - 2 * k >= 2 and z < 1 + h:
        g2(v, x0 + k, x0 + w - k, y0 + k, y0 + w - k, z, z + 2, c)
        z += 2
        k += 1
    g2(v, x0, x0 + w, y0, y0 + w, 2, 3, band)                            # decorated band
    m = x0 + w // 2
    for dx, dy in ((-1, -1), (0, 0), (-1, 0), (0, -1)):
        g2(v, m + dx, m + dx + 1, y0 + w // 2 + dy, y0 + w // 2 + dy + 1, z - 2, z + 6, poles)
    g2(v, m - 2, m + 2, y0 + w // 2 - 2, y0 + w // 2 + 2, z + 4, z + 5, poles)   # pole crown
    g2(v, x0 + w - 1, x0 + w, y0 + w // 2 - 1, y0 + w // 2 + 1, 1, 4, D)    # door on +X


def tribe3():
    """Kabile Yerleşimi, from scratch: two hide tipis with crossed poles and red bands, a totem with an ox skull,
    a spear rack, a small wooden hut, a campfire with rising smoke (idle), logs and crates."""
    v = np.zeros((100, 100, 100), np.uint8)
    tipi(v, 4, 18, 16, 16, WHITE, RRED)
    tipi(v, 26, 30, 12, 12, WHITE, PURP)
    g2(v, 24, 28, 10, 14, 1, 26, RW)                                     # totem
    g2(v, 24, 28, 10, 14, 8, 10, RRED); g2(v, 24, 28, 10, 14, 15, 17, MOSS)
    g2(v, 23, 29, 9, 15, 26, 30, WHITE)                                  # ox skull
    g2(v, 29, 30, 10, 12, 27, 28, D); g2(v, 29, 30, 12, 14, 27, 28, D)   # eye sockets
    g2(v, 21, 23, 9, 11, 29, 33, WHITE); g2(v, 29, 31, 13, 15, 29, 33, WHITE)   # horns
    for y in (2, 5, 8):                                                  # spear rack
        g2(v, 4, 5, y, y + 1, 1, 16, RW_D)
        g2(v, 4, 5, y, y + 1, 16, 18, RS_L)
    g2(v, 3, 6, 1, 10, 6, 7, RW)
    g2(v, 34, 46, 4, 16, 1, 9, RW)                                       # wooden hut
    g2(v, 33, 47, 3, 17, 9, 10, RW_D)                                    # flat roof
    g2(v, 46, 47, 8, 12, 1, 6, D)
    campfire(v, 34, 20)
    g2(v, 30, 34, 44, 47, 1, 3, RW_D); g2(v, 36, 40, 44, 47, 1, 3, RW_D)    # logs
    g2(v, 42, 46, 40, 44, 1, 5, RW)                                      # crate
    idle_part("tribe3", v, lambda w: [g2(w, 35 + d, 37 + d, 21 + d, 23 + d, 8 + 3 * k, 10 + 3 * k, RS_L) for k, d in enumerate((0, 1, 0))], [0.0, 0.08, 0.8, 0.2])
    surface_texture(v)
    return finish(v, stone=())


# ---------------------------------------------------------------- camp v4: pieces spread on both sides of the road
# User 2026-11-19: "the enemy camp spreads to the right and left of the road; bigger means more voxels, not in-game
# scale". Each piece fills one whole tile (25x25 cells of 2 voxels); its front (door / ladder) faces the road from the
# X = 0 side (scripts/camp_dressing.gd turns VOX X = 0 toward the road).

def torch(v, x, y, z_top):
    g2(v, x, x + 1, y, y + 1, 1, z_top, RW_D)
    g2(v, x, x + 1, y, y + 1, z_top, z_top + 2, FIRE)
    g2(v, x, x + 1, y, y + 1, z_top + 2, z_top + 3, RGOLD)


def stake_row_y(v, x0, y0, y1, h, depth=3):
    """A row of thick sharpened stakes along Y (3x`depth` cells each), heights varying by a pattern."""
    for k, y in enumerate(range(y0, y1, 3)):
        hh = h + (0, 2, -1, 1)[k % 4]
        g2(v, x0, x0 + depth, y, min(y1, y + 3), 1, 1 + hh, RW if k % 2 == 0 else RW_D)
        g2(v, x0 + 1, x0 + depth - 1, y + 1, min(y1, y + 2), 1 + hh, 3 + hh, RS_L)


def camp4_gate():
    """Across the road: two heavy posts with torches, a beam with a skull plaque and spikes; the road stays open."""
    v = np.zeros((50, 50, 90), np.uint8)
    for y0 in (0, 21):
        g2(v, 9, 16, y0, y0 + 4, 1, 22, RW_D)                             # posts (14x8 voxels)
        g2(v, 8, 17, y0 - 1 if y0 else 0, y0 + 5, 1, 3, RS)              # stone footing
        torch(v, 8, y0 + 1 if y0 else 1, 18)
    g2(v, 8, 17, 0, 25, 22, 25, RW)                                       # beam
    g2(v, 9, 16, 2, 23, 25, 26, RW_D)
    for y in range(1, 24, 3):
        g2(v, 11, 14, y, y + 1, 26, 28, RW); g2(v, 12, 13, y, y + 1, 28, 29, RS_L)   # spikes on the beam
    g2(v, 7, 8, 8, 17, 15, 22, RRED)                                      # skull plaque (on the road side)
    g2(v, 6, 7, 10, 15, 16, 21, WHITE)
    g2(v, 6, 7, 11, 12, 18, 19, D); g2(v, 6, 7, 13, 14, 18, 19, D)
    surface_texture(v)
    return finish(v, stone=(RS,))


def camp4_wall():
    """A palisade segment: two staggered rows of stakes, a cross beam and a shield hung on it."""
    v = np.zeros((50, 50, 70), np.uint8)
    stake_row_y(v, 12, 0, 25, 13)
    stake_row_y(v, 15, 1, 24, 10, depth=2)
    g2(v, 11, 12, 0, 25, 7, 9, RW_D)                                      # beam on the road side
    g2(v, 10, 11, 9, 16, 8, 14, RRED)                                     # hung red shield
    g2(v, 9, 10, 11, 14, 10, 12, RGOLD)
    surface_texture(v)
    return finish(v, stone=())


def camp4_tower():
    """Watchtower: four thick posts, braces, a railed platform with a skull banner, a ladder facing the road."""
    v = np.zeros((50, 50, 110), np.uint8)
    for (x, y) in ((6, 6), (16, 6), (6, 16), (16, 16)):
        g2(v, x, x + 3, y, y + 3, 1, 26, RW_D)
    for z in (9, 17):                                                     # braces
        g2(v, 6, 19, 7, 8, z, z + 1, RW); g2(v, 6, 19, 17, 18, z, z + 1, RW)
        g2(v, 7, 8, 6, 19, z, z + 1, RW); g2(v, 17, 18, 6, 19, z, z + 1, RW)
    g2(v, 4, 21, 4, 21, 26, 28, RW)                                       # platform
    for (a0, a1, b0, b1) in ((4, 21, 4, 5), (4, 21, 20, 21), (20, 21, 4, 21)):
        g2(v, a0, a1, b0, b1, 28, 31, RW)                                 # railing (open on the road side)
    for y in (9, 13):                                                     # ladder on the road side (x = 0..)
        g2(v, 3, 4, y, y + 1, 1, 27, RW)
    for z in range(3, 26, 3):
        g2(v, 3, 4, 9, 14, z, z + 1, RW_D)
    g2(v, 12, 13, 12, 13, 28, 46, RW_D)                                   # banner pole
    g2(v, 12, 13, 13, 19, 37, 45, RRED)
    g2(v, 12, 13, 14, 18, 39, 43, WHITE)
    g2(v, 12, 13, 15, 16, 40, 41, D); g2(v, 12, 13, 16, 17, 40, 41, D)
    torch(v, 20, 20, 30)
    surface_texture(v)
    return finish(v, stone=())


def camp4_tent(big=True):
    """Red war tent (door toward the road): A-frame, darker hem, side guy-stakes, crates and a banner outside."""
    v = np.zeros((50, 50, 70), np.uint8)
    if big:
        gable_tent(v, 4, 22, 2, 23, 11, RRED)
        g2(v, 4, 22, 2, 4, 1, 3, PURP); g2(v, 4, 22, 21, 23, 1, 3, PURP)   # hem
        g2(v, 3, 4, 10, 15, 1, 8, D)                                      # door
        g2(v, 2, 3, 9, 16, 8, 9, RW_D)
        skull_banner(v, 1, 0, 18, h=7)
        g2(v, 18, 23, 19, 24, 1, 5, RW); g2(v, 18, 23, 19, 24, 5, 6, RW_D)   # crates behind
    else:
        gable_tent(v, 8, 20, 6, 19, 8, RRED)
        g2(v, 7, 8, 10, 15, 1, 6, D)
        g2(v, 2, 6, 3, 9, 1, 2, RW)                                       # bedroll / mat
        for y in (16, 19, 22):                                            # weapon rack
            g2(v, 3, 4, y, y + 1, 1, 10, RW_D); g2(v, 3, 4, y, y + 1, 10, 12, RS_L)
        g2(v, 3, 4, 15, 23, 6, 7, RW)
    surface_texture(v)
    return finish(v, stone=())


def camp4_fire():
    """The camp fire: stone ring, flames, a cooking spit, log seats, a barrel, crates and a skull totem."""
    v = np.zeros((50, 50, 70), np.uint8)
    g2(v, 8, 17, 8, 17, 1, 2, RS)
    g2(v, 9, 16, 9, 16, 1, 2, RW_D)
    g2(v, 10, 15, 10, 15, 2, 4, FIRE)
    g2(v, 11, 14, 11, 14, 4, 6, RGOLD)
    g2(v, 7, 8, 12, 13, 1, 9, RW_D); g2(v, 17, 18, 12, 13, 1, 9, RW_D); g2(v, 7, 18, 12, 13, 9, 10, RW)   # spit
    g2(v, 10, 15, 11, 14, 7, 9, RRED)                                     # roast on the spit
    for (x0, x1, y0, y1) in ((2, 5, 7, 18), (20, 23, 7, 18), (7, 18, 2, 5), (7, 18, 20, 23)):
        g2(v, x0, x1, y0, y1, 1, 3, RW)                                   # log seats
    g2(v, 20, 24, 20, 24, 1, 6, RW_D)                                     # barrel
    g2(v, 1, 5, 20, 24, 1, 5, RW)
    g2(v, 22, 23, 1, 2, 1, 14, RW_D)                                      # skull totem
    g2(v, 21, 24, 0, 3, 14, 17, WHITE)
    g2(v, 21, 22, 0, 1, 15, 16, D)
    idle_part("camp4_fire", v, lambda w: [g2(w, 11 + d, 13 + d, 11 + d, 13 + d, 10 + 3 * k, 12 + 3 * k, RS_L) for k, d in enumerate((0, 1, 0))], [0.0, 0.08, 0.8, 0.2])
    surface_texture(v)
    return finish(v, stone=(RS,))


def camp4_barricade():
    v = np.zeros((50, 50, 40), np.uint8)
    barricade(v, 10, 1, 23)
    return finish(v, stone=())


def caravan3(banner=PURP):
    """Gezgin Tüccar Kervanı on the caravan POI's 2x1 footprint (50x25 cells, length along X): blocky wheels with
    gold hubs, wagon bed, stepped cloth canopy with a purple band, a draw shaft with a lantern post, a banner pole,
    crates and barrels at the tail, grass tufts."""
    v = np.zeros((100, 50, 90), np.uint8)
    for x0 in (10, 30):
        for y0 in (2, 21):
            g2(v, x0, x0 + 7, y0, y0 + 2, 1, 8, RW_D)
            g2(v, x0 + 2, x0 + 5, y0, y0 + 2, 3, 6, RGOLD)
    g2(v, 8, 40, 4, 21, 7, 10, RW)
    g2(v, 10, 38, 4, 21, 10, 15, RW)
    for z, inset in ((15, 0), (18, 1), (20, 3), (21, 5)):
        g2(v, 10, 38, 3 + inset, 22 - inset, z, z + 3 if z == 15 else z + 2, RS_L)
    g2(v, 21, 27, 3, 22, 15, 23, banner)
    g2(v, 40, 49, 11, 14, 7, 9, RW_D)
    g2(v, 46, 48, 11, 14, 9, 19, RW_D)
    g2(v, 45, 49, 10, 15, 19, 23, RGOLD)
    g2(v, 2, 4, 2, 4, 1, 28, RW_D)
    banner_x(v, 4, 2, 27, w=6, h=11, c=banner)
    g2(v, 1, 7, 14, 22, 1, 6, RW); g2(v, 2, 6, 15, 21, 6, 9, RW_D)
    g2(v, 2, 6, 6, 10, 1, 7, RW_D)
    for (x, y) in ((44, 1), (44, 20), (20, 0)):
        g2(v, x, x + 2, y, y + 2, 1, 2, MOSS)
    surface_texture(v)
    return finish(v, stone=())


IDLE2: dict = {}      # name -> (idle mask, [lift, bob amplitude, bob speed, turn speed]) (model units, rad/s)


def idle_part(name, v, build, motion):
    """Build the idle part into its own layer; it is exported apart and animated in the game."""
    w = np.zeros_like(v)
    build(w)
    v[w > 0] = w[w > 0]
    IDLE2[name] = (w > 0, motion)


def orbit_stones(w, n_cells, z, r, count=4, c=None, size=2):
    """`count` small stones on a square orbit of half-size r (cells) around the model centre at height z."""
    cx = n_cells // 2
    spots = [(cx + r, cx), (cx - r - size, cx - size), (cx - size, cx + r), (cx, cx - r - size)][:count]
    for (x, y) in spots:
        g2(w, x, x + size, y, y + size, z, z + size, c if c is not None else RS_L)


MODELS2 = {"temple": temple, "runestone2": runestone2, "altar2": altar2, "cave2": cave2, "ritual2": ritual2,
           "caravan2": caravan2, "enemy_camp2": enemy_camp2, "tribe2": tribe2, "mine2": mine2, "ruin2": ruin2,
           "enemy_camp3": enemy_camp3, "camp_watchtower3": camp_watchtower3, "camp_tent3": camp_tent3,
           "camp_barricade3": camp_barricade3, "tribe3": tribe3}
MODELS2.update({f"stall_{k}": (lambda k=k: stall(k)) for k in STALL})
MODELS2.update({"caravan3": caravan3})
MODELS2.update({"camp4_gate": camp4_gate, "camp4_wall": camp4_wall, "camp4_tower": camp4_tower,
                "camp4_tent_big": camp4_tent, "camp4_tent_small": lambda: camp4_tent(False), "camp4_fire": camp4_fire,
                "camp4_barricade": camp4_barricade})



# ---------------------------------------------------------------- Castle (VN3, user 2026-11-19)
# "Redesign the base castle after the earlier models": the structure language of this file — light stone with brick
# joints, moss, purple banners with gold emblems, cyan rune light; crenellated (merlon) tops, never pyramid/cone roofs.
# 76x76 voxels (38x38 cells, the old castle's footprint), gate on -X (scripts/world_builder.gd turns it to the road).

def merlons(v, x0, x1, y0, y1, z, c=RS_L, step=2):
    """A merlon ring on the rim of [x0,x1) x [y0,y1) (cells) at height z: 1-cell teeth every `step` cells, 2 tall."""
    for x in range(x0, x1, step):
        g2(v, x, x + 1, y0, y0 + 1, z, z + 2, c); g2(v, x, x + 1, y1 - 1, y1, z, z + 2, c)
    for y in range(y0, y1, step):
        g2(v, x0, x0 + 1, y, y + 1, z, z + 2, c); g2(v, x1 - 1, x1, y, y + 1, z, z + 2, c)


def castle_tower(v, x0, y0, w, h):
    """A square corner tower: body, a 1-cell overhanging gallery, merlons, a dark arrow slit on every face."""
    g2(v, x0, x0 + w, y0, y0 + w, 1, h, RS_L)
    g2(v, x0 - 1, x0 + w + 1, y0 - 1, y0 + w + 1, h, h + 2, RS)            # gallery (overhang)
    g2(v, x0, x0 + w, y0, y0 + w, h + 2, h + 3, RS_L)                          # roof floor
    merlons(v, x0 - 1, x0 + w + 1, y0 - 1, y0 + w + 1, h + 2)
    m = x0 + w // 2 - 1
    n = y0 + w // 2 - 1
    for (a0, a1, b0, b1) in ((x0 - 1, x0, n, n + 2), (x0 + w, x0 + w + 1, n, n + 2), (m, m + 2, y0 - 1, y0), (m, m + 2, y0 + w, y0 + w + 1)):
        g2(v, a0, a1, b0, b1, h - 6, h - 2, D)                               # arrow slits (2 cells wide)
    g2(v, x0, x0 + w, y0, y0 + w, 1, 3, MOSS_D)                              # mossy foot
    g2(v, x0 + 1, x0 + w - 1, y0 + 1, y0 + w - 1, 1, 3, RS_L)


def castle2():
    """The player's castle: stone plinth, crenellated curtain walls, four corner towers with galleries, a gatehouse
    with a wooden gate and a cyan rune above it on -X, a tall central keep with purple banners, and a big cyan rune
    crystal floating over the keep (idle part: it turns and bobs)."""
    v = np.zeros((76, 76, 100), np.uint8)
    g2(v, 1, 37, 1, 37, 0, 1, RS_D)                                          # plinth
    g2(v, 2, 36, 2, 36, 0, 1, RS_L)
    g2(v, 4, 34, 4, 34, 1, 2, RS)                                          # courtyard floor
    # curtain walls (3 cells thick) with merlons
    for (a0, a1, b0, b1) in ((4, 34, 4, 7), (4, 34, 31, 34), (4, 7, 4, 34), (31, 34, 4, 34)):
        g2(v, a0, a1, b0, b1, 1, 12, RS_L)
        g2(v, a0, a1, b0, b1, 12, 13, RS)
    merlons(v, 4, 34, 4, 34, 13)
    merlons(v, 7, 31, 7, 31, 13, step=4)
    # four corner towers
    for (x, y) in ((2, 2), (28, 2), (2, 28), (28, 28)):
        castle_tower(v, x, y, 8, 19)
    # gatehouse on -X: two gate towers, a wooden gate under a stone lintel, a cyan rune above it
    for y in (12, 22):
        castle_tower(v, 1, y, 5, 16)
    g2(v, 1, 7, 16, 23, 1, 14, RS_L)                                           # gate block between the towers
    g2(v, 1, 2, 17, 22, 1, 9, RW_D)                                          # the wooden gate (-X face)
    g2(v, 1, 2, 19, 20, 1, 9, RW)                                            # middle seam (2 voxels wide)
    g2(v, 0, 2, 16, 23, 9, 11, RS)                                         # lintel
    g2(v, 0, 1, 18, 21, 11, 13, CYAN)                                        # rune glyph above the gate
    merlons(v, 1, 7, 16, 23, 14)
    # central keep
    g2(v, 12, 26, 12, 26, 1, 28, RS_L)
    g2(v, 11, 27, 11, 27, 28, 30, RS)                                      # gallery
    g2(v, 12, 26, 12, 26, 30, 31, RS_L)
    merlons(v, 11, 27, 11, 27, 30)
    for (a0, a1, b0, b1) in ((11, 12, 17, 21), (26, 27, 17, 21), (17, 21, 11, 12), (17, 21, 26, 27)):
        g2(v, a0, a1, b0, b1, 18, 24, D)                                     # tall keep windows
        g2(v, a0, a1, b0, b1, 23, 24, CYAN)                                  # rune light inside
    # purple banners with a gold emblem on the keep's four faces, under the gallery
    for (a0, a1, b0, b1) in ((11, 12, 13, 16), (11, 12, 22, 25), (26, 27, 13, 16), (26, 27, 22, 25),
                             (13, 16, 11, 12), (22, 25, 11, 12), (13, 16, 26, 27), (22, 25, 26, 27)):
        g2(v, a0, a1, b0, b1, 16, 27, PURP)
        cx0, cx1 = (a0, a1) if a1 - a0 == 1 else (a0 + 1, a1 - 1)
        cy0, cy1 = (b0, b1) if b1 - b0 == 1 else (b0 + 1, b1 - 1)
        g2(v, cx0, cx1, cy0, cy1, 20, 22, RGOLD)
        g2(v, cx0, cx1, cy0, cy1, 15, 16, PURP)                              # stepped banner tip
    # crystal cradle on the keep roof: four gold posts around the socket
    for (x, y) in ((15, 15), (22, 15), (15, 22), (22, 22)):
        g2(v, x, x + 1, y, y + 1, 31, 34, RGOLD)
    g2(v, 16, 22, 16, 22, 31, 32, CYAN)                                      # glowing socket floor
    # moss on wall tops and the plinth, a few bushes in the courtyard corners
    for (x, y) in ((9, 4), (24, 4), (4, 10), (31, 22), (12, 31), (26, 31)):
        g2(v, x, x + 3, y, y + 2, 12, 13, MOSS)
    for (x, y) in ((8, 8), (28, 8), (8, 28), (28, 28)):
        g2(v, x, x + 2, y, y + 2, 2, 4, MOSS)
    # torches flanking the gate
    for y in (14, 24):
        g2(v, 0, 1, y, y + 1, 7, 9, RW_D)
        g2(v, 0, 1, y, y + 1, 9, 10, FIRE)
    idle_part("castle2", v, lambda w: (diamond(w, 19, 19, 34, 3, CYAN),), [0.0, 0.08, 1.0, 0.5])
    surface_texture(v, stone=(RS_L,), joint=RS)
    return finish(v, stone=())


def stall_castle():
    """The castle's own merchant: a stone stall built like the castle — stone counter and pillars with light caps,
    purple-and-white awning, a purple banner with a gold crown, runes (cyan crystals) and miniature towers on show."""
    v = np.zeros((50, 50, 90), np.uint8)
    g2(v, 1, 24, 1, 24, 0, 1, RS_D)                                       # stone deck
    g2(v, 2, 23, 2, 23, 1, 2, RS)
    g2(v, 16, 22, 3, 22, 1, 6, RS_L)                                        # stone counter
    g2(v, 15, 23, 2, 23, 6, 7, RS)
    for (x, y) in ((1, 1), (1, 21), (14, 1), (14, 21)):
        g2(v, x, x + 3, y, y + 3, 1, 17, RS_L)                              # stone pillars
        g2(v, x - 1 if x > 1 else x, x + 4 if x > 1 else x + 3, y - 1 if y > 1 else y, y + 4 if y > 1 else y + 3, 17, 18, RS)
    for y in range(0, 25, 3):                                             # purple / white awning, stepped front
        c = PURP if (y // 3) % 2 == 0 else WHITE
        g2(v, 0, 17, y, min(25, y + 3), 18, 19, c)
        g2(v, 2, 14, y, min(25, y + 3), 19, 20, c)
        g2(v, 16, 18, y, min(25, y + 2), 16, 18, c)
    merlons(v, 0, 17, 0, 25, 20, c=RS_L, step=3)                          # castle merlons on the awning rim
    g2(v, 2, 6, 3, 22, 1, 13, RS_L)                                         # back wall shelf
    g2(v, 2, 6, 3, 22, 6, 7, RS)
    g2(v, 2, 3, 2, 3, 1, 34, RW_D)                                        # banner pole
    g2(v, 3, 4, 2, 9, 22, 33, PURP)
    g2(v, 3, 4, 3, 8, 21, 22, PURP)
    for r, row in enumerate(["#.#.#", "RSRS#", "RSRS#", ".....", "....."]):   # gold crown emblem
        for col, ch in enumerate(row):
            if ch == "#":
                g2(v, 4, 5, 3 + col, 4 + col, 29 - r, 30 - r, RGOLD)
    for (x, y) in ((17, 5), (17, 13)):                                    # runes: cyan crystals on gold stands
        g2(v, x, x + 3, y, y + 3, 7, 8, RGOLD)
        g2(v, x, x + 3, y, y + 3, 8, 11, CYAN)
    for (x, y) in ((17, 9), (17, 17)):                                    # miniature castle towers
        g2(v, x, x + 3, y, y + 3, 7, 11, RS_L)
        merlons(v, x, x + 3, y, y + 3, 11, c=RS)
    g2(v, 3, 5, 8, 10, 7, 10, CYAN); g2(v, 3, 5, 15, 17, 7, 10, PURP_L)    # shelf goods
    g2(v, 22, 23, 22, 23, 1, 12, RW_D)                                    # lantern
    g2(v, 21, 24, 21, 24, 12, 15, RGOLD)
    surface_texture(v, stone=(RS_L,), joint=RS)
    return finish(v, stone=())


MODELS2.update({"castle2": castle2, "stall_castle": stall_castle})

def main2(names=None):
    OUT.mkdir(parents=True, exist_ok=True)
    rev = 1
    while (GLB / f"c{rev}").exists():
        rev += 1
    dest = GLB / f"c{rev}"
    dest.mkdir(parents=True)
    meta = {}
    for name, fn in MODELS2.items():
        if names and name not in names:
            continue
        IDLE2.pop(name, None)
        v = fn()
        zs = np.nonzero(v.any(axis=(0, 1)))[0]
        lo, hi = int(zs.min()), int(zs.max()) + 1
        v = v[:, :, lo:hi]                                     # no ground slab: drop the empty bottom layers too
        parts = [(name, v)]
        if name in IDLE2:
            mask = IDLE2[name][0][:, :, lo:hi]
            base = v.copy(); base[mask] = 0
            idle = v.copy(); idle[~mask] = 0
            iz = np.nonzero(mask.any(axis=(0, 1)))[0]
            meta[name] = {"idle_y": round(int(iz.min()) * 0.04, 4), "motion": IDLE2[name][1]}
            parts = [(name, base), (f"{name}_idle", idle)]
        for pname, pv in parts:
            sc = Scene(models=[pv], instances=[Instance(0, bottom_translation(v.shape), name=pname)],
                       palette=TB.palette(), layers=[{"_name": pname}], notes=[f"RuneCraft structure composition {pname} (Claude)"])
            path = OUT / f"{pname}.vox"
            write_vox(path, sc, overwrite=True)
            subprocess.run([sys.executable, str(PROJECT / "production/tools/export/vox_to_glb.py"), str(path), str(dest / f"{pname}.glb"),
                            "--kind", "prop"], check=True, capture_output=True)
        print(name, v.shape, int(np.count_nonzero(v)), "+ idle" if name in IDLE2 else "")
    import json
    (dest / "structures_meta.json").write_text(json.dumps({"doc": "idle part height + motion [lift, bob amp, bob speed, turn rad/s] per structure", "models": meta}, indent=1))
    print("GLBs ->", dest)
    return dest


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "compose":
        main2(sys.argv[2:] or None)
    else:
        main()
