#!/usr/bin/env python3
"""Castle v5 court wings + merchant booths (Claude, 2026-12-09).

User (9 Dec): "opening the temple letters adds a temple-shaped structure that fits the castle; merchants are added to
the castle nicely too — but do NOT mount the structures found in the world onto the castle; these are different".
So these are NEW pieces in castle5's own language (sforge cell = 4 voxels, 0.04 u/voxel, chunky blocks, game palette,
cream stone + marble cornices + stepped royal-blue roofs, Y-symmetric, no cones / thin shafts / stripes):

  castle5_temple   22 x 22 cells (3.52 u): podium with front steps, columned portico, rune door, stepped blue roof,
                   gold brazier with a beating flame (`castle5_temple_flame`). Earned with the temple letters (EV_M2).
  castle5_mine     22 x 22 cells: castle-masonry mine portal cut into a stone mound, marble lintel with blue cap,
                   twin lanterns, rails and an ore cart with blood-red ore. Earned with the mine / blood letters (EV_M4).
  castle5_booth_*  12 x 12 cells (1.92 u): a castle market booth — stone counter on a flagstone pad, four timber posts,
                   a flat awning in the merchant's colour and that merchant's goods: smith (iron awning, anvil + bars),
                   runesmith (teal, floating rune cube `_rune`), packer (gold, chests), keeper (purple, relic `_relic`).
                   The map's travelling merchants set up these booths beside the castle gate.

  python3 production/units/pipeline/castle5_court.py sheet
  python3 production/units/pipeline/castle5_court.py install
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import castle5 as C  # noqa: E402  (castle5's helpers, palette, mesher; its own designs are dropped below)
from castle5 import ROOT, sforge, ysym, blue_tower, wall_window  # noqa: E402
from kit import barrel, box, crate, cut, fbox, lantern, octo  # noqa: E402

C.D = {}
S = C.S


# ------------------------------------------------------------------ temple wing (front = -X, like the castle gate)
# v2 (Claude, 9 Dec 2026; user: "build the temple yourself, one-to-one with the reference; drop our low-detail design"):
# built voxel by voxel after production/references/models/castle5_temple.png — a three-step stylobate on a paved slab,
# a peripteral colonnade of fluted marble columns with bases and capitals, a cream cella with an arched, lit doorway,
# architrave + dentil frieze + cornice, a low gable roof of blue tile courses with white stepped raking cornices, a gold
# sun on the front pediment and two fire braziers at the front corners (moving part `castle5_temple_flame`).
import numpy as np  # noqa: E402

W = 22


def _temple_vox():
    M = {n: sforge.CNAMES.index(n) + 1 for n in sforge.CNAMES}
    X = Y = 88
    v = np.zeros((X, Y, 80), np.uint8)
    g = np.zeros_like(v)

    def B(x0, x1, y0, y1, z0, z1, c, grp=0, mirror=True):
        """Inclusive voxel box; mirrored across the Y midplane (the temple is Y-symmetric)."""
        for (a0, a1) in ([(y0, y1), (Y - 1 - y1, Y - 1 - y0)] if mirror else [(y0, y1)]):
            sl = (slice(x0, x1 + 1), slice(a0, a1 + 1), slice(z0, z1 + 1))
            v[sl] = M[c] if c else 0
            g[sl] = grp if c else 0

    # paved slab with a light flagstone checker
    B(0, 87, 0, 43, 0, 3, "stone")
    for x in range(0, 88, 8):
        for y in range(0, 44, 8):
            if (x // 8 + y // 8) % 2 == 0:
                B(x, min(87, x + 7), y, min(43, y + 7), 3, 3, "marble")
    # stylobate (podium) with a marble top course and a projecting foot course
    B(7, 82, 5, 43, 4, 5, "stone")
    B(8, 81, 6, 43, 6, 11, "stone")
    B(8, 81, 6, 43, 12, 12, "marble")
    # three front steps across the middle
    for x0, top in ((1, 6), (3, 9), (5, 12)):
        B(x0, 7, 16, 43, 4, top, "stone")
        B(x0, x0, 16, 43, top, top, "marble")
    # cella: warm cream walls, marble foot course, a big arched doorway: dark inside, fire light on the floor
    B(22, 72, 20, 43, 13, 50, "stone")
    B(21, 73, 19, 43, 13, 14, "marble")
    B(22, 30, 34, 43, 13, 38, None)
    for z, y0 in ((39, 35), (40, 36), (41, 38), (42, 40)):
        B(22, 30, y0, 43, z, z, None)
    B(31, 31, 34, 43, 13, 42, "slate")
    B(23, 30, 35, 43, 13, 13, "stone_dark")                         # dark threshold (light comes later as VFX)
    B(21, 21, 31, 33, 13, 43, "marble")                             # door frame
    B(21, 21, 34, 43, 43, 44, "marble")
    B(21, 21, 41, 43, 45, 45, "gold")                               # keystone

    # peripteral colonnade: cream shafts with marble bases and capitals (the reference's sandstone order)
    def column(cx, cy):
        B(cx - 5, cx + 4, cy - 5, cy + 4, 13, 13, "stone")
        B(cx - 4, cx + 3, cy - 4, cy + 3, 14, 15, "marble")
        B(cx - 3, cx + 2, cy - 3, cy + 2, 16, 45, "stone")
        for o in (-2, 1):                                            # flutes catch the light
            B(cx - 3, cx - 3, cy + o, cy + o, 18, 43, "marble")
            B(cx + 2, cx + 2, cy + o, cy + o, 18, 43, "marble")
            B(cx + o, cx + o, cy - 3, cy - 3, 18, 43, "marble")
            B(cx + o, cx + o, cy + 2, cy + 2, 18, 43, "marble")
        B(cx - 4, cx + 3, cy - 4, cy + 3, 46, 46, "marble")
        B(cx - 5, cx + 4, cy - 5, cy + 4, 47, 48, "marble")
    for cy in (14, 30):
        column(14, cy)
        column(74, cy)
    for cx in (34, 54):
        column(cx, 14)
    # entablature: architrave, frieze with dentils, cornice
    B(9, 80, 9, 43, 49, 51, "marble")
    B(9, 80, 9, 43, 52, 54, "stone")
    for t in range(9, 81, 4):
        B(t, t + 1, 8, 8, 53, 54, "marble")                          # side dentils
    for t in range(9, 44, 4):
        B(8, 8, t, t + 1, 53, 54, "marble")                          # front dentils
        B(81, 81, t, t + 1, 53, 54, "marble")
    B(7, 82, 7, 43, 55, 56, "marble")
    # low gable roof along X: six thick blue tile courses; at both ends a cream pediment framed by white stepped
    # raking cornices
    top = 0
    for k in range(9):
        yl, z0 = 6 + 6 * k, 57 + 3 * k
        if yl > 42:
            break
        B(10, 79, yl, 43, z0, z0 + 2, "blue")
        for xs in ((6, 9), (80, 83)):
            B(xs[0], xs[1], yl, min(43, yl + 5), z0, z0 + 2, "marble")   # raking cornice
            if yl + 6 <= 43:
                B(8 if xs[0] == 6 else 80, 9 if xs[0] == 6 else 81, yl + 6, 43, z0, z0 + 2, "stone")   # pediment
        top = z0 + 2
    B(10, 79, 40, 43, top + 1, top + 1, "blue")                     # ridge course (white only at the gable ends)
    B(6, 9, 40, 43, top + 1, top + 1, "marble")
    B(80, 83, 40, 43, top + 1, top + 1, "marble")
    # gold sun on the front pediment
    cz, cyc = 64.5, 43.5
    for y in range(Y):
        for z in range(55, 76):
            dy, dz = y - cyc, z - cz
            r = (dy * dy + dz * dz) ** 0.5
            ray = r <= 8.2 and (abs(dy) < 1.1 or abs(dz) < 1.1 or abs(abs(dy) - abs(dz)) < 1.2)
            if r <= 4.4 or ray:
                v[5:8, y, z] = M["gold"]
    # two fire braziers on stone pedestals at the front corners: wide iron bowls, big flames (the moving part)
    B(1, 9, 2, 11, 4, 10, "stone")
    B(0, 10, 1, 12, 11, 11, "marble")
    B(0, 10, 1, 12, 12, 13, "iron")
    B(1, 9, 2, 11, 14, 14, "iron")
    B(2, 8, 3, 10, 14, 14, None)
    # the bowls stay empty (user 9 Dec 2026: "do not draw fire details; leave the bowl empty, VFX later")
    B(2, 8, 3, 10, 13, 13, "slate")
    zs = np.nonzero(v.any(axis=(0, 1)))[0]
    return v[:, :, :zs.max() + 1], g[:, :, :zs.max() + 1]


_tv, _tg = _temple_vox()
C.D["castle5_temple"] = {"id": "castle5_temple", "w": W, "d": W, "sym": "none", "cell": 4,
                         "idea": "Castle temple wing (reference-exact): stepped stylobate, fluted marble colonnade, lit "
                                 "arched door, dentil cornice, blue tiled gable roof with white raking cornices, gold "
                                 "sun pediment, two fire braziers.",
                         "anims": {}, "parts": [], "ground": "none",
                         "vox": _tv, "grp": _tg, "names": ["static"]}


# ------------------------------------------------------------------ mine wing (front = -X)
_mine_half = [
    octo(1, 20, 1, 20, 0, 0, "stone_dark", 3),
    box(2, 19, 2, 19, 0, 0, "stone"),
    # rock mound behind the portal
    octo(7, 20, 3, 18, 1, 6, "stone_dark", 3),
    octo(9, 19, 5, 16, 7, 9, "stone_dark", 2),
    box(11, 17, 7, 14, 10, 10, "grass"),
    # castle-masonry portal on the -X face
    box(4, 7, 6, 15, 1, 9, "stone"),
    cut(3, 8, 9, 12, 1, 6),
    box(8, 8, 9, 12, 1, 6, "slate"),
    box(3, 7, 6, 15, 10, 10, "marble"),
    box(4, 6, 7, 14, 11, 11, "blue"),
    box(5, 5, 8, 13, 12, 12, "blue"),
    box(3, 3, 10, 11, 7, 8, "magic"),                               # rune keystone
    fbox(14, 15, 18, 25, 13, 14, "wood"),                           # timber lintel inside the arch
    # rails + ore cart with blood-red ore
    box(0, 3, 9, 9, 1, 1, "iron"),
    box(1, 2, 9, 12, 2, 3, "iron"),
    box(1, 2, 10, 11, 4, 4, "red"),
    lantern(2, 7, 1),
    barrel(5, 4, 1),
]
S("castle5_mine", W, W,
  "Castle mine wing: a castle-masonry portal with marble lintel and blue cap cut into a stone mound, rune keystone, "
  "rails and an ore cart with blood-red ore — earned with the mine / blood letters.",
  {},
  ysym(_mine_half, W),
  ground="none")


# ------------------------------------------------------------------ merchant booths (front = -X)
B = 12
_AWNING = {"smith": "iron", "runesmith": "teal", "packer": "gold", "keeper": "purple"}


def _booth(kind: str) -> list:
    aw = _AWNING[kind]
    half = [
        octo(0, 11, 0, 11, 0, 0, "stone_dark", 2),
        box(1, 10, 1, 10, 0, 0, "stone"),
        box(2, 3, 2, 9, 1, 2, "stone"),                             # counter (front)
        box(2, 3, 2, 9, 3, 3, "marble"),
        [box(x, x, 2, 2, 1, 6, "wood") for x in (2, 9)],           # four posts (mirrored)
        box(1, 10, 1, 10, 7, 7, aw),                                # flat awning in the merchant's colour
        box(2, 9, 2, 9, 8, 8, aw),
        box(8, 9, 3, 8, 1, 2, "wood"),                              # back shelf
    ]
    goods = {   # the trade's sign stands on the awning, readable from the game camera
        "smith": [box(4, 7, 5, 6, 9, 9, "iron"), box(5, 6, 5, 6, 10, 10, "iron"), box(3, 8, 5, 6, 11, 11, "iron"),
                  box(2, 3, 4, 7, 4, 4, "iron")],
        "runesmith": [box(5, 6, 5, 6, 9, 9, "marble"), box(5, 6, 5, 6, 11, 12, "magic", "rune"), box(2, 3, 4, 7, 4, 4, "magic")],
        "packer": [box(4, 7, 4, 7, 9, 10, "wood"), box(4, 7, 4, 7, 11, 11, "gold"), box(5, 6, 4, 4, 10, 10, "gold"),
                   box(2, 3, 4, 7, 4, 4, "gold")],
        "keeper": [box(5, 6, 5, 6, 9, 9, "marble"), box(5, 6, 5, 6, 11, 12, "purple", "relic"), box(2, 3, 5, 6, 4, 4, "gold")],
    }[kind]
    return ysym(half, B) + list(C._flat(goods))


for _k in _AWNING:
    S(f"castle5_booth_{_k}", B, B,
      f"Castle market booth for the travelling {_k}: stone counter on flagstones, timber posts, {_AWNING[_k]} awning, goods.",
      {"rune": {"spin": 0.9, "bob": [0.05, 1.4]}} if _k == "runesmith" else ({"relic": {"spin": 0.7, "bob": [0.06, 1.1]}} if _k == "keeper" else {}),
      _booth(_k),
      ground="none")


# ------------------------------------------------------------------ village pieces that tie the court to the castle
# User (9 Dec): "they must not be stuck flat onto the castle; make them feel connected — natural decoration, a small path
# toward the castle, maybe small houses".
H = 9
_house_a = [
    octo(0, 8, 0, 8, 0, 0, "stone_dark", 2),
    box(1, 7, 1, 7, 0, 0, "stone"),
    box(2, 6, 2, 6, 1, 4, "stone"),
    box(1, 7, 1, 7, 5, 5, "marble"),
    box(2, 6, 2, 6, 6, 6, "blue"),
    box(3, 5, 3, 5, 7, 7, "blue"),
    box(2, 2, 4, 4, 1, 3, "slate"),                                 # door on −X
    fbox(3, 3, 8, 9, 2, 7, "wood"),
    wall_window(4, 2, 3, "y-"),
    box(5, 5, 6, 6, 8, 9, "stone_dark"),                            # chimney
]
S("castle5_house_a", H, H, "Small castle-town house: cream stone, marble eave, stepped blue roof, door, window, chimney.", {},
  _house_a, ground="none")
_house_b = [
    octo(0, 8, 0, 8, 0, 0, "stone_dark", 2),
    box(1, 7, 1, 7, 0, 0, "stone"),
    box(2, 6, 2, 6, 1, 2, "stone"),
    box(2, 6, 2, 6, 3, 4, "wood"),                                  # timber upper floor
    box(1, 7, 2, 6, 5, 5, "blue"),
    box(2, 6, 3, 5, 6, 6, "blue"),
    box(2, 2, 4, 4, 1, 2, "slate"),
    wall_window(2, 4, 3, "x-"),
    barrel(7, 1, 1),
]
S("castle5_house_b", H, H, "Small castle-town house with a timber upper floor, blue roof and a barrel by the door.", {},
  _house_b, ground="none")
P = 12
S("castle5_path", P, P, "Flagstone path piece along X (laid cell by cell from the castle to a wing): three offset slabs.", {},
  fbox(0, 7, 7, 16, 0, 0, "stone_dark"), fbox(1, 6, 8, 15, 0, 0, "stone"),
  fbox(8, 15, 8, 17, 0, 0, "stone_dark"), fbox(9, 14, 9, 16, 0, 0, "stone"),
  fbox(16, 23, 6, 15, 0, 0, "stone_dark"), fbox(17, 22, 7, 14, 0, 0, "stone"),
  ground="none")
S("castle5_lamp", 4, 4, "Castle lamp post: stone foot, timber post, warm lantern.", {},
  box(1, 2, 1, 2, 0, 0, "stone_dark"),
  fbox(3, 4, 3, 4, 1, 9, "wood"),
  lantern(1, 1, 5),
  ground="none")


def sheet():
    out = ROOT / "production/exports/structures/castle5_court_sheet.png"
    for i in C.D:
        errs = [e for e in sforge.check(C.D[i]) if "thin" not in e]
        print(f"{i:24s} {'OK' if not errs else errs}")
    sforge.sheet([C.D[i] for i in C.D], out, px=3, cols=3)
    print(out)


def install():
    """Same export path as castle5.install (versioned .vox + receipts, atlas GLBs + moving parts in assets/props/v2/)."""
    import castle5
    rev = 1
    while (ROOT / f"production/exports/structures/castle5_court_v{rev}").exists():
        rev += 1
    # castle5.install names its folder castle5_v<rev>; run it on our designs under our own folder name
    orig_root_exports = ROOT / "production/exports/structures"
    tmp_rev = 1
    while (orig_root_exports / f"castle5_v{tmp_rev}").exists():
        tmp_rev += 1
    castle5.install()
    made = orig_root_exports / f"castle5_v{tmp_rev}"
    target = orig_root_exports / f"castle5_court_v{rev}"
    made.rename(target)
    rec = json.loads((target / "receipt.json").read_text())
    rec["schema"] = "runecraft.castle5_court.receipt.v1"
    rec["generator"] = "production/units/pipeline/castle5_court.py"
    rec["revision"] = rev
    rec["export_dir"] = str(target.relative_to(ROOT))
    for it in rec["items"]:
        it["source_vox"] = it["source_vox"].replace(f"castle5_v{tmp_rev}", f"castle5_court_v{rev}")
    (target / "receipt.json").write_text(json.dumps(rec, indent=2) + "\n")
    (target / "INSTALL.txt").write_text(f"installed castle5 court v{rev} to assets/props/v2/ by castle5_court.py (2026-12-09)\n")
    print("installed ->", target)


if __name__ == "__main__":
    {"sheet": sheet, "install": install}[sys.argv[1] if len(sys.argv) > 1 else "sheet"]()
