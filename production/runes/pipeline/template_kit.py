#!/usr/bin/env python3
"""Rune kit v4.1, built on the user's G1 template (production/vox/user/runeG1Template.vox).

  python3 production/runes/pipeline/template_kit.py

G1 is the template geometry, voxel for voxel. It is only zoned into colour slots. Each grade
is ONE shared static shape; the 12 runes differ only by palette (data/rune_colors_v4.json:
three key colours per rune, every other tone derived in small steps like the user's tower).
G4: big corners + a second outer frame; G5: corner crowns, framed faces, stepped face plugs.
(No orbiting parts: the user wants the cube itself to evolve.)

Outputs (production/runes/generated/):
  shapes/shape_g<n>.vox   shared static grade shapes (Ateş palette as preview)
  runes/<rune>_g<n>.vox   palette swaps of those shapes
Slots: 1-3 frame top/body/bottom, 4-6 core top/body/bottom, 7-11 cross-groove ramp
(arm end -> hot centre), 12 groove rim bleed, 13 gem, 14 gem hot.
G1-G2: the glow ramp is "dormant" (pulled towards the core); G3+: full glow.
"""
from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

import numpy as np

RUNES = Path(__file__).resolve().parents[1]
PROJECT = RUNES.parents[1]
sys.path.insert(0, str(RUNES.parent / "tileset" / "pipeline"))
from voxcore.vox_io import Instance, Scene, bottom_translation, read_vox, write_vox  # noqa: E402

TEMPLATE = PROJECT / "production" / "vox" / "user" / "runeG1Template.vox"
TEMPLATE_SHA = "2fd14c3c45be36db60d80e7d4f5f98b00c6948b66bac9e6fa389c3307f0c0891"
COLORS = json.loads((PROJECT / "data" / "rune_colors_v4.json").read_text())
OUT = RUNES / "generated"
FT, FB, FD, CT, CB, CD = 1, 2, 3, 4, 5, 6
RAMP = [7, 8, 9, 10, 11]          # groove: arm end ... hot centre
RIM, GEM, GEM_HOT = 12, 13, 14
PAD = 6
N = 25 + 2 * PAD
LO, HI, MID = 3, 21, 12           # template core cube spans [3, 21]; face crosses centre on 12


def load_template():
    raw = TEMPLATE.read_bytes()
    if hashlib.sha256(raw).hexdigest() != TEMPLATE_SHA:
        raise SystemExit(f"template hash changed: {TEMPLATE} (re-check before regenerating)")
    occ = read_vox(TEMPLATE)["models"][0] > 0
    assert occ.shape == (25, 25, 25)
    return occ


def zone(occ):
    """Template occupancy -> slot volume (geometry unchanged)."""
    idx = np.indices(occ.shape)
    outside = sum(((a < LO + 1) | (a > HI - 1)).astype(int) for a in idx)    # coords outside [4, 20]
    cornerish = sum(((a <= 5) | (a >= 19)).astype(int) for a in idx)         # inside a 6^3 corner block
    frame = occ & ((outside >= 2) | ((outside >= 1) & (cornerish >= 2)))
    core = occ & ~frame
    inbox = np.ones_like(occ)
    for a in idx:
        inbox &= (a >= LO) & (a <= HI)
    groove = inbox & ~occ
    v = np.where(frame, FB, np.where(core, CB, 0)).astype(np.uint8)
    above = np.zeros_like(occ); above[:, :, :-1] = occ[:, :, 1:]
    below = np.zeros_like(occ); below[:, :, 1:] = occ[:, :, :-1]
    v[frame & ~above] = FT
    v[frame & ~below] = FD
    v[core & ~above] = CT
    v[core & ~below] = CD
    # groove floor (behind the groove along the face normal) gets the ramp by distance from the
    # cross centre; groove walls on the face layer get a light rim bleed
    for ax in range(3):                                   # face normal axis
        others = [a for i, a in enumerate(idx) if i != ax]
        d = np.maximum(abs(others[0] - MID), abs(others[1] - MID))
        ramp_i = np.clip(4 - d, 0, 4)                     # d 0 -> hot centre ... d >= 4 -> arm end
        for level, inward in ((LO, 1), (HI, -1)):
            cells = groove & (idx[ax] == level)
            floor = np.roll(cells, inward, axis=ax) & core
            for i, slot in enumerate(RAMP):
                v[floor & (ramp_i == i)] = slot
            walls = np.zeros_like(occ)
            for o in range(3):
                if o != ax:
                    walls |= np.roll(cells, 1, axis=o) | np.roll(cells, -1, axis=o)
            v[walls & core & (idx[ax] == level)] = RIM
    return v


def box(v, x0, x1, y0, y1, z0, z1, slot):
    """Template coordinates (canvas = template + PAD); half-open."""
    v[x0 + PAD:x1 + PAD, y0 + PAD:y1 + PAD, z0 + PAD:z1 + PAD] = slot


def shape(grade, base):
    v = np.zeros((N, N, N), np.uint8)
    v[PAD:PAD + 25, PAD:PAD + 25, PAD:PAD + 25] = base
    if grade >= 2:   # corner blocks grow one voxel outward; 2^3 gem on each outermost corner
        ends = ((-1, 6), (19, 26))
        for (x0, x1) in ends:
            for (y0, y1) in ends:
                for (z0, z1) in ends:
                    sub = v[x0 + PAD:x1 + PAD, y0 + PAD:y1 + PAD, z0 + PAD:z1 + PAD]
                    sub[sub == 0] = FB
                    gx = x0 if x0 < 0 else x1 - 2
                    gy = y0 if y0 < 0 else y1 - 2
                    gz = z0 if z0 < 0 else z1 - 2
                    box(v, gx, gx + 2, gy, gy + 2, gz, gz + 2, GEM)
    if grade >= 3:   # 3x3 plug at the centre of every face cross, one voxel proud, hot centre
        c0, c1 = MID - 1, MID + 2
        for ax in range(3):
            for lvl in (LO - 1, HI + 1):
                sl = [slice(c0, c1)] * 3
                sl[ax] = slice(lvl, lvl + 1)
                box(v, sl[0].start, sl[0].stop, sl[1].start, sl[1].stop, sl[2].start, sl[2].stop, GEM)
                sl = [slice(MID, MID + 1)] * 3
                sl[ax] = slice(lvl, lvl + 1)
                box(v, sl[0].start, sl[0].stop, sl[1].start, sl[1].stop, sl[2].start, sl[2].stop, GEM_HOT)
    if grade >= 4:   # big 8^3 corners + a second, outer frame along all 12 edges
        big = ((-2, 6), (19, 27))
        for (x0, x1) in big:
            for (y0, y1) in big:
                for (z0, z1) in big:
                    sub = v[x0 + PAD:x1 + PAD, y0 + PAD:y1 + PAD, z0 + PAD:z1 + PAD]
                    sub[(sub == 0) | (sub == GEM)] = FB
        lo2, hi2, a0, a1 = (-2, 0), (25, 27), 6, 19
        for (p0, p1) in (lo2, hi2):
            for (q0, q1) in (lo2, hi2):
                box(v, a0, a1, p0, p1, q0, q1, FB)       # edges along X
                box(v, p0, p1, a0, a1, q0, q1, FB)       # edges along Y
                box(v, p0, p1, q0, q1, a0, a1, FB)       # edges along Z
        for (x0, x1) in big:                             # glowing 2^3 tips on the outer corners
            for (y0, y1) in big:
                for (z0, z1) in big:
                    gx = x0 if x0 < 0 else x1 - 2
                    gy = y0 if y0 < 0 else y1 - 2
                    gz = z0 if z0 < 0 else z1 - 2
                    box(v, gx, gx + 2, gy, gy + 2, gz, gz + 2, GEM)
    if grade >= 5:   # corners grow again with 3^3 glowing tips; framed faces; stepped face plugs
        huge = ((-3, 6), (19, 28))
        for (x0, x1) in huge:
            for (y0, y1) in huge:
                for (z0, z1) in huge:
                    sub = v[x0 + PAD:x1 + PAD, y0 + PAD:y1 + PAD, z0 + PAD:z1 + PAD]
                    sub[(sub == 0) | (sub == GEM)] = FB
                    gx = x0 if x0 < 0 else x1 - 3
                    gy = y0 if y0 < 0 else y1 - 3
                    gz = z0 if z0 < 0 else z1 - 3
                    box(v, gx, gx + 3, gy, gy + 3, gz, gz + 3, GEM)
                    box(v, gx + (0 if x0 < 0 else 2), gx + (1 if x0 < 0 else 3), gy + (0 if y0 < 0 else 2), gy + (1 if y0 < 0 else 3),
                        gz + (0 if z0 < 0 else 2), gz + (1 if z0 < 0 else 3), GEM_HOT)
        for ax in range(3):
            for lvl in (LO - 1, HI + 1):
                def face_box(u0, u1, w0, w1, slot, lvl=lvl, ax=ax):
                    rng = [None, None, None]
                    other = [i for i in range(3) if i != ax]
                    rng[other[0]] = (u0, u1)
                    rng[other[1]] = (w0, w1)
                    rng[ax] = (lvl, lvl + 1)
                    box(v, *rng[0], *rng[1], *rng[2], slot)
                face_box(6, 19, 6, 8, RAMP[0]); face_box(6, 19, 17, 19, RAMP[0])   # raised glowing face frame
                face_box(6, 8, 6, 19, RAMP[0]); face_box(17, 19, 6, 19, RAMP[0])
                for (u, w) in ((6, 6), (17, 6), (6, 17), (17, 17)):
                    face_box(u, u + 2, w, w + 2, GEM)
                face_box(MID - 2, MID + 3, MID - 2, MID + 3, GEM)           # 5x5 plug
                out = lvl - 1 if lvl < MID else lvl + 1
                rng = [None, None, None]
                other = [i for i in range(3) if i != ax]
                rng[other[0]] = (MID - 1, MID + 2); rng[other[1]] = (MID - 1, MID + 2); rng[ax] = (out, out + 1)
                box(v, *rng[0], *rng[1], *rng[2], GEM)                      # 3x3 step
                rng[other[0]] = (MID, MID + 1); rng[other[1]] = (MID, MID + 1)
                box(v, *rng[0], *rng[1], *rng[2], GEM_HOT)
    occ = v > 0
    above = np.zeros_like(occ); above[:, :, :-1] = occ[:, :, 1:]
    below = np.zeros_like(occ); below[:, :, 1:] = occ[:, :, :-1]
    v[(v == FB) & ~above] = FT
    v[(v == FB) & ~below] = FD
    return v


def orbit_crystal():
    """4^3 crystal with its 8 corners removed; hot top centre."""
    v = np.full((4, 4, 4), GEM, np.uint8)
    for x in (0, 3):
        for y in (0, 3):
            for z in (0, 3):
                v[x, y, z] = 0
    v[1:3, 1:3, 3] = GEM_HOT
    return v


def crop(v):
    nz = np.argwhere(v)
    lo, hi = nz.min(0), nz.max(0) + 1
    return v[lo[0]:hi[0], lo[1]:hi[1], lo[2]:hi[2]]


# ------------------------------------------------------------------ palette: key colours -> small steps
def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)], float)


def lerp(a, b, t):
    return a + (b - a) * t


def palette(rid, grade):
    c = COLORS["runes"][rid]
    step = COLORS["step"]
    frame, core, glow = rgb(c["frame"]), rgb(c["core"]), rgb(c["glow"])
    white = np.array([255.0, 255, 255])
    if grade <= 2:   # dormant: the whole glow ramp sits close to the core colour
        glow = lerp(core, glow, COLORS["dormant_glow_mix"])
    hot = lerp(glow, white, 0.35)
    tones = {
        FT: lerp(frame, white, step), FB: frame, FD: frame * (1 - step),
        CT: lerp(core, white, step * 0.8), CB: core, CD: core * (1 - step),
        RAMP[0]: lerp(core, glow, 0.45), RAMP[1]: lerp(core, glow, 0.6), RAMP[2]: lerp(core, glow, 0.75),
        RAMP[3]: lerp(core, glow, 0.9), RAMP[4]: hot,
        RIM: lerp(core, glow, 0.22),
        GEM: lerp(core, glow, 0.7) if grade >= 3 else lerp(frame, glow, 0.45), GEM_HOT: hot,
    }
    pal = [(75, 75, 75, 255)] * 255
    for k, col in tones.items():
        pal[k - 1] = tuple(int(round(min(255, max(0, x)))) for x in col) + (255,)
    return pal


def scene(vol, name, pal, note):
    return Scene(models=[vol], instances=[Instance(0, bottom_translation(vol.shape), name=name)],
                 palette=pal, layers=[{"_name": "rune"}], notes=[note])


def build():
    base = zone(load_template())
    return {g: shape(g, base) for g in range(1, 6)}


def main():
    shapes = build()
    index = {}
    for g, vol in shapes.items():
        c = crop(vol)
        rel = f"shapes/shape_g{g}.vox"
        write_vox(OUT / rel, scene(c, f"shape_g{g}", palette("ates", g), f"shared static rune shape G{g} from runeG1Template"), overwrite=True)
        index[rel] = {"shape": list(c.shape), "voxels": int(np.count_nonzero(c))}
        for rid in COLORS["runes"]:
            rel = f"runes/{rid}_g{g}.vox"
            write_vox(OUT / rel, scene(c, f"{rid}_g{g}", palette(rid, g), f"{rid} G{g}: shape_g{g} + {rid} palette"), overwrite=True)
            index[rel] = {"shape": list(c.shape), "voxels": int(np.count_nonzero(c))}
    (OUT / "kit_index.json").write_text(json.dumps(index, indent=1) + "\n")
    g1 = shapes[1][PAD:PAD + 25, PAD:PAD + 25, PAD:PAD + 25] > 0
    assert np.array_equal(g1, load_template()) and np.count_nonzero(shapes[1]) == np.count_nonzero(g1), "G1 must equal the template"
    print(f"wrote {len(index)} files to {OUT}; G1 geometry == template")


if __name__ == "__main__":
    main()
