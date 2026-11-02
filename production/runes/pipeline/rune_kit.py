#!/usr/bin/env python3
"""RuneCraft rune kit v3: a shared cubic CAGE per grade with a glowing glyph floating inside.

  python3 production/runes/pipeline/rune_kit.py        # parts + baked review models into production/runes/generated/

Reusable parts (generated/parts/), every one recoloured per rune through palette slots:
  frame_g1/g2/g3/g5.vox  outer cage (G4 reuses frame_g3)       22^3 edge bars, 2 voxels thick
  core_cube.vox          14^3 glowing core cube inside the cage, 12x12 glyph recess on 4 sides + top
  halo_square.vox        32x32 square ring around the equator (G4+), rotates
  glyph_<rune>.vox       12x1x12 two-tone glyph plate, fills a core-cube recess (5 per rune)
  cage_mini/cage_big     donor cages 9^3 (G1-G3) / 11^3 (G4-G5)
  gem_mini/gem_big       glowing gem floating inside a donor cage
  spark.vox              3^3 cube: G5 orbit sparks and nested-graft moons
Baked (generated/baked/): <rune>_g<n>.vox and donor_<rune>_g<n>.vox for MagicaVoxel review /
optional static use. They are assembled from the parts by code, never hand-edited.

Slots: 1 top faces, 2 frame body, 3 dark trim, 4 glow (glyph outer, gems), 5 deep (bottom
faces), 6 glyph core. Minimum feature size is 2 voxels. VOX axes: +X east, +Y north, +Z up.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np

RUNES = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RUNES.parent / "tileset" / "pipeline"))
from voxcore.vox_io import Instance, Scene, bottom_translation, write_vox  # noqa: E402

GRAMMAR = json.loads((RUNES / "spec" / "rune_visual_grammar.json").read_text())
OUT = RUNES / "generated"
TOP, BODY, TRIM, GLOW, DEEP, CORE = 1, 2, 3, 4, 5, 6

# ------------------------------------------------------------------ glyphs 12x12: '#' glow, 'o' core
GLYPHS = {
    "ates": [".....#......",
             ".....##.....",
             "....###.....",
             "....####.#..",
             "...#####.##.",
             "..###o#####.",
             "..##ooo####.",
             ".###ooo####.",
             ".##ooooo###.",
             ".##ooooo###.",
             "..##ooo###..",
             "...######..."],
    "buz": [".....##.....",
            ".##..##..##.",
            ".###.##.###.",
            "..###oo###..",
            "...##oo##...",
            "####oooo####",
            "####oooo####",
            "...##oo##...",
            "..###oo###..",
            ".###.##.###.",
            ".##..##..##.",
            ".....##....."],
    "elektrik": ["......####..",
                 ".....####...",
                 "....#oo##...",
                 "...#oo##....",
                 "..#oooo####.",
                 ".#########..",
                 "....##oo#...",
                 "...##oo#....",
                 "...#oo#.....",
                 "..#oo#......",
                 "..#o#.......",
                 ".##........."],
    "zehir": ["....####....",
              ".....##.....",
              ".....##.....",
              "....####....",
              "...######...",
              "..##oooo##..",
              ".##oooooo##.",
              ".#oo#ooooo#.",
              ".#ooooo#oo#.",
              ".##oooooo##.",
              "..##oooo##..",
              "...######..."],
    "su": [".....##.....",
           ".....##.....",
           "....####....",
           "....####....",
           "...######...",
           "..###o####..",
           ".###oo#####.",
           ".##oo######.",
           ".##o#######.",
           ".##########.",
           "..########..",
           "....####...."],
    "tas": ["............",
            "...######...",
            "..#oooo###..",
            ".#oooo#####.",
            ".#ooo###.##.",
            "##oo####.###",
            "##o####.####",
            "######.#####",
            "#####.######",
            ".####.#####.",
            "..########..",
            "............"],
    "isik": [".....##.....",
             ".....##.....",
             "..##....##..",
             "..#.####.#..",
             "...#oooo#...",
             "##.#oooo#.##",
             "##.#oooo#.##",
             "...#oooo#...",
             "..#.####.#..",
             "..##....##..",
             ".....##.....",
             ".....##....."],
    "kan": ["....#.......",
            "...###......",
            "...###...#..",
            "..#####.###.",
            "..##o##.###.",
            ".##oo###.#..",
            ".#oo#####...",
            ".#o######...",
            ".#########..",
            "..#######...",
            "...#####....",
            "............"],
    "meteor": ["..........##",
               "........####",
               ".......###..",
               ".....####...",
               "...#####....",
               "..######....",
               ".##oo###....",
               ".#oooo##....",
               ".#oooo##....",
               ".##oo###....",
               "..######....",
               "............"],
    "volkan": ["...#.##.#...",
               ".....oo.....",
               "....#oo#....",
               "....#oo#....",
               "...##oo##...",
               "...#oooo#...",
               "..##oooo##..",
               "..#oooooo#..",
               ".##oooooo##.",
               ".#oooooooo#.",
               "############",
               "############"],
    "golem": ["............",
              ".##########.",
              "############",
              "##oo####oo##",
              "##oo####oo##",
              "############",
              ".####..####.",
              ".##########.",
              ".##......##.",
              ".##########.",
              "..########..",
              "............"],
    "kovan": [".##......##.",
              "####....####",
              "#oo##..##oo#",
              ".####..####.",
              "....####....",
              "...######...",
              "...oooooo...",
              "...######...",
              "...oooooo...",
              "...######...",
              "....####....",
              ".....##....."],
}
GLYPH = 12
OUTER, HALO, BAR = 22, 32, 2
CORE_CUBE = 14     # glowing core cube inside the cage; glyph plates fill a 12x12 recess on 5 faces


def box(v, x0, x1, y0, y1, z0, z1, slot):
    v[max(x0, 0):max(x1, 0), max(y0, 0):max(y1, 0), max(z0, 0):max(z1, 0)] = slot


def shade(v):
    """Top faces light, bottom faces deep; glow/core/trim voxels keep their slot."""
    occ = v > 0
    above = np.zeros_like(occ); above[:, :, :-1] = occ[:, :, 1:]
    below = np.zeros_like(occ); below[:, :, 1:] = occ[:, :, :-1]
    plain = v == BODY
    v[plain & ~below] = DEEP
    v[plain & ~above] = TOP
    return v


def cage(n, bar, slot=BODY):
    """The 12 edge bars of an n^3 cube."""
    v = np.zeros((n, n, n), np.uint8)
    e = [(0, bar), (n - bar, n)]
    for (a0, a1) in e:
        for (b0, b1) in e:
            box(v, a0, a1, b0, b1, 0, n, slot)        # vertical edges
            box(v, a0, a1, 0, n, b0, b1, slot)        # edges along Y
            box(v, 0, n, a0, a1, b0, b1, slot)        # edges along X
    return v


def frame(grade):
    """Outer cage for a grade, centred in its volume (spires add height at G5)."""
    pad = 6 if grade >= 5 else 1
    n = OUTER + 2
    v = np.zeros((n, n, OUTER + 2 * pad), np.uint8)
    o, oz = 1, pad
    v[o:o + OUTER, o:o + OUTER, oz:oz + OUTER] = cage(OUTER, BAR)
    if grade >= 2:   # corner knuckles: 4^3, one voxel proud on every side
        for x0 in (o - 1, o + OUTER - 3):
            for y0 in (o - 1, o + OUTER - 3):
                for z0 in (oz - 1, oz + OUTER - 3):
                    box(v, x0, x0 + 4, y0, y0 + 4, z0, z0 + 4, TRIM)
                    if grade >= 3:   # awakened: glowing 2^3 gem on each knuckle's outer corner
                        gx = x0 if x0 < o else x0 + 2
                        gy = y0 if y0 < o else y0 + 2
                        gz = z0 if z0 < oz else z0 + 2
                        box(v, gx, gx + 2, gy, gy + 2, gz, gz + 2, GLOW)
    if grade >= 5:   # stepped spires above and below
        c = n // 2
        zt, zb = oz + OUTER, oz
        for (h, w, slot) in ((0, 4, TRIM), (2, 2, TRIM), (4, 1, GLOW)):
            box(v, c - w, c + w, c - w, c + w, zt + h, zt + h + 2, slot)
            box(v, c - w, c + w, c - w, c + w, zb - h - 2, zb - h, slot)
    return shade(v)


def halo_square():
    """G4+: flat square ring around the cage's equator, rotates slowly in game."""
    v = np.zeros((HALO, HALO, BAR), np.uint8)
    box(v, 0, HALO, 0, HALO, 0, BAR, TRIM)
    box(v, BAR, HALO - BAR, BAR, HALO - BAR, 0, BAR, 0)
    for x in (0, HALO - 3):            # glowing 3x3 corner nodes
        for y in (0, HALO - 3):
            box(v, x, x + 3, y, y + 3, 0, BAR, GLOW)
    return v


def glyph_plate(rid):
    """12x1x12 plate: '#' glow, 'o' core, '.' core-cube body, so it fills the recess flush."""
    rows = GLYPHS[rid]
    assert len(rows) == GLYPH and all(len(r) == GLYPH for r in rows), rid
    g = np.full((GLYPH, 1, GLYPH), BODY, np.uint8)       # x = column, y = thickness, z = up
    for r, row in enumerate(rows):
        for col, ch in enumerate(row):
            if ch != ".":
                g[col, 0, GLYPH - 1 - r] = GLOW if ch == "#" else CORE
    return g


def core_cube():
    """Shared core cube with a 1-voxel 12x12 recess centred on the 4 sides and the top."""
    n, m = CORE_CUBE, (CORE_CUBE - GLYPH) // 2
    v = np.full((n, n, n), BODY, np.uint8)
    v[:, :, 0] = DEEP
    v[:, :, n - 1] = TOP
    r = slice(m, m + GLYPH)
    v[0, r, r] = 0; v[n - 1, r, r] = 0; v[r, 0, r] = 0; v[r, n - 1, r] = 0; v[r, r, n - 1] = 0
    return v


def place_glyphs(cube, plate):
    """Fill the five recesses (same placement the Godot composer uses)."""
    n, m = cube.shape[0], (cube.shape[0] - GLYPH) // 2
    p = plate[:, 0, :]                                   # [u, z]
    r = slice(m, m + GLYPH)
    cube[r, 0, r] = p                # south (-Y), u = +x
    cube[n - 1, r, r] = p            # east (+X), u = +y
    cube[r, n - 1, r] = p[::-1]      # north (+Y), u = -x
    cube[0, r, r] = p[::-1]          # west (-X), u = -y
    cube[r, r, n - 1] = p            # top: glyph up = +Y (north)
    return cube


def donor_cage(big):
    return shade(cage(11 if big else 9, BAR))


def gem(big):
    n = 5 if big else 3
    v = np.full((n, n, n), GLOW, np.uint8)
    v[n // 2, n // 2, n - 1] = CORE
    if big:
        v[1:4, 1:4, 1:4] = CORE
    return v


def spark():
    v = np.full((3, 3, 3), GLOW, np.uint8)
    v[1, 1, 2] = CORE
    return v


# ------------------------------------------------------------------ baking (same placement as the composer)
def paste_centre(world, part, centre):
    s = np.array(part.shape)
    lo = np.round(np.asarray(centre) - s / 2).astype(int)
    sl = tuple(slice(lo[i], lo[i] + s[i]) for i in range(3))
    world[sl] = np.where(part > 0, part, world[sl])


def crop(w):
    nz = np.argwhere(w)
    lo, hi = nz.min(0), nz.max(0) + 1
    return w[lo[0]:hi[0], lo[1]:hi[1], lo[2]:hi[2]]


def baked(rid, grade):
    f = frame(3 if grade == 4 else grade)
    w = np.zeros((HALO + 8, HALO + 8, f.shape[2] + 8), np.uint8)
    c = np.array(w.shape) / 2
    paste_centre(w, f, c)
    if grade >= 4:
        paste_centre(w, halo_square(), c)
    paste_centre(w, place_glyphs(core_cube(), glyph_plate(rid)), c)
    if grade >= 5:   # four orbit sparks, frozen
        for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
            paste_centre(w, spark(), c + np.array([dx * 13, dy * 13, 13]))
    return crop(w)


def baked_donor(rid, grade):
    big = grade >= 4
    v = donor_cage(big)
    paste_centre(v, gem(big), np.array(v.shape) / 2)
    return v


# ------------------------------------------------------------------ writing
def hex_rgba(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def palette_for(rid):
    pal = [(75, 75, 75, 255)] * 255
    for k, h in GRAMMAR["runes"][rid]["palette"].items():
        pal[int(k) - 1] = hex_rgba(h)
    return pal


def scene_for(vol, name, rid, note):
    return Scene(models=[vol], instances=[Instance(0, bottom_translation(vol.shape), name=name)],
                 palette=palette_for(rid), layers=[{"_name": "rune"}], notes=[note])


def build_all():
    parts = {}
    for g in (1, 2, 3, 5):
        parts[f"parts/frame_g{g}.vox"] = scene_for(frame(g), f"frame_g{g}", "ates", f"shared outer cage G{g} (G4 uses frame_g3)")
    parts["parts/core_cube.vox"] = scene_for(core_cube(), "core_cube", "ates", "shared core cube 14^3 with 5 glyph recesses")
    parts["parts/halo_square.vox"] = scene_for(halo_square(), "halo_square", "ates", "G4+ square halo around the equator, rotates")
    parts["parts/cage_mini.vox"] = scene_for(donor_cage(False), "cage_mini", "ates", "donor cage 9^3, G1-G3")
    parts["parts/cage_big.vox"] = scene_for(donor_cage(True), "cage_big", "ates", "donor cage 11^3, G4-G5")
    parts["parts/gem_mini.vox"] = scene_for(gem(False), "gem_mini", "ates", "donor gem 3^3")
    parts["parts/gem_big.vox"] = scene_for(gem(True), "gem_big", "ates", "donor gem 5^3")
    parts["parts/spark.vox"] = scene_for(spark(), "spark", "ates", "G5 spark / nested-graft moon")
    for rid in GRAMMAR["runes"]:
        parts[f"parts/glyph_{rid}.vox"] = scene_for(glyph_plate(rid), f"glyph_{rid}", rid, f"{rid} glyph plate 12x1x12 (fills a core-cube recess)")
        for g in range(1, 6):
            parts[f"baked/{rid}_g{g}.vox"] = scene_for(baked(rid, g), f"{rid}_g{g}", rid, f"baked from parts: rune {rid} G{g}")
        for g in (1, 4):
            parts[f"baked/donor_{rid}_g{g}.vox"] = scene_for(baked_donor(rid, g), f"donor_{rid}_g{g}", rid, f"baked donor {rid} (G{g}+)")
    return parts


def main():
    parts = build_all()
    for rel, sc in parts.items():
        write_vox(OUT / rel, sc, overwrite=True)   # own staging output tree only
    index = {rel: {"shape": list(sc.models[0].shape), "voxels": int(np.count_nonzero(sc.models[0]))} for rel, sc in parts.items()}
    (OUT / "kit_index.json").write_text(json.dumps(index, indent=1) + "\n")
    print(f"wrote {len(parts)} files to {OUT}")


if __name__ == "__main__":
    main()
