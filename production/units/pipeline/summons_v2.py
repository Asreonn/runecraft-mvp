#!/usr/bin/env python3
"""Summon models v2: golem, volcano, hive, meteor rock + elemental variants (Claude, 2026-12-03).

User (3 Dec): "redesign Hive, Volcano, Meteor and Golem with the new 3D factory; maybe alternative variants — a fire
golem, an electric volcano — if the game can do it." It can: every summon already receives the element of the event
that created it (combat.visual_element -> vfx.summon / vfx.meteor), so a grafted golem on a fire tower is a FIRE golem.
Variants are display only: `scripts/vfx.gd` loads `summons/<kind>_<element>.glb` when it exists, else the base model.

Same voxel language as the structures/towers (work/structure_forge sforge: materials, baked light, natural tones),
on a 2-voxel cell (0.08 u) so the small summons keep readable chunky parts. Footprints match the old GLBs, so game
scales (vfx.gd SUMMON_VIEW_SCALE, GOLEM_VIEW_SCALE, METEOR_VIEW_SCALE) stay valid. Golem front = +X (minis.gd turns +X
toward its target).

  python3 production/units/pipeline/summons_v2.py sheet     # production/exports/summons_v2_sheet.png
  python3 production/units/pipeline/summons_v2.py install   # vox -> optimized GLBs in assets/summons/
"""
from __future__ import annotations

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / "work/structure_forge"))
sys.path.insert(0, str(ROOT / "work/models_cleanup"))
import sforge  # noqa: E402
from kit import box, cut, fbox, octo  # noqa: E402

ELEMENTS = ["fire", "ice", "electric", "poison", "water"]
# body, dark, accent (glow / rune), top (shoulder / rim dressing)
THEME = {
    "base":     {"body": "stone", "dark": "stone_dark", "accent": "teal", "top": "green", "glow": "magic"},
    "fire":     {"body": "stone_dark", "dark": "hide", "accent": "ember", "top": "red", "glow": "light"},
    "ice":      {"body": "marble", "dark": "sky", "accent": "magic", "top": "marble", "glow": "magic"},
    "electric": {"body": "slate", "dark": "iron", "accent": "curse", "top": "purple", "glow": "light"},
    "poison":   {"body": "hide", "dark": "stone_dark", "accent": "green", "top": "purple", "glow": "grass"},
    "water":    {"body": "blue", "dark": "slate", "accent": "sky", "top": "marble", "glow": "magic"},
}
D: dict = {}


def S(id, w, d, idea, *parts, ground="none"):
    flat = []

    def walk(xs):
        for x in xs:
            walk(x) if isinstance(x, list) else flat.append(x)
    walk(parts)
    D[id] = {"id": id, "w": w, "d": d, "sym": "none", "cell": 2, "idea": idea, "anims": {}, "parts": flat,
             "ground": ground}


# ------------------------------------------------------------------ golem (x depth 6, y width 12, z 14; front +X)
def golem(el):
    t = THEME[el]
    b, dk, ac, top = t["body"], t["dark"], t["accent"], t["top"]
    p = [box(1, 4, 2, 4, 0, 3, dk), box(1, 4, 7, 9, 0, 3, dk),                    # legs
         box(1, 4, 2, 9, 4, 4, dk),                                              # hips
         box(0, 5, 1, 10, 5, 10, b),                                             # torso
         box(0, 5, 0, 1, 9, 11, dk), box(0, 5, 10, 11, 9, 11, dk),               # shoulder blocks
         box(1, 4, 0, 1, 5, 8, b), box(1, 4, 10, 11, 5, 8, b),                   # arms
         box(1, 5, 0, 1, 2, 4, dk), box(1, 5, 10, 11, 2, 4, dk),                 # big fists
         box(1, 4, 4, 7, 11, 13, b),                                             # head
         box(5, 5, 4, 7, 7, 9, dk), box(5, 5, 5, 6, 7, 8, ac),                   # chest rune socket + core
         box(4, 4, 4, 4, 12, 12, t["glow"]), box(4, 4, 7, 7, 12, 12, t["glow"]),  # eyes
         box(0, 5, 0, 1, 12, 12, top), box(0, 5, 10, 11, 12, 12, top)]           # shoulder dressing
    if el == "base":
        p += [box(0, 2, 2, 3, 11, 11, "green"), box(0, 0, 3, 8, 6, 7, "green")]  # moss on the back
    if el == "fire":                                                             # flame crown + lava seams
        p += [box(2, 3, 5, 6, 14, 15, "ember"), box(2, 2, 4, 4, 14, 14, "light"), box(2, 2, 7, 7, 14, 14, "light"),
              box(3, 3, 5, 6, 16, 16, "light"), fbox(11, 11, 4, 5, 12, 19, "ember"), fbox(11, 11, 18, 19, 12, 17, "ember"),
              box(0, 0, 4, 7, 6, 9, "ember")]
    if el == "ice":                                                              # crystal spikes on shoulders + back
        p += [box(1, 2, 0, 0, 13, 15, "magic"), box(3, 3, 1, 1, 13, 14, "magic"), box(1, 2, 11, 11, 13, 15, "magic"),
              box(3, 3, 10, 10, 13, 14, "magic"), box(0, 0, 4, 7, 8, 12, "magic"), box(0, 0, 5, 6, 13, 14, "magic")]
    if el == "electric":                                                         # two pylons with sparks
        p += [box(2, 3, 0, 0, 13, 16, "iron"), box(2, 3, 0, 0, 17, 17, "light"), box(2, 3, 11, 11, 13, 16, "iron"),
              box(2, 3, 11, 11, 17, 17, "light"), fbox(11, 11, 3, 3, 12, 18, "curse"), fbox(11, 11, 20, 20, 12, 18, "curse"),
              box(0, 0, 4, 7, 7, 9, "curse")]
    if el == "poison":                                                           # pustules + dripping ooze
        p += [box(0, 0, 3, 4, 7, 8, "green"), box(0, 0, 7, 8, 9, 10, "green"), box(2, 3, 0, 0, 13, 13, "green"),
              box(2, 3, 11, 11, 13, 13, "purple"), box(5, 5, 2, 2, 2, 5, "green"), box(5, 5, 9, 9, 3, 6, "green")]
    if el == "water":                                                            # foam crest + a water ring belt
        p += [box(1, 4, 3, 8, 14, 14, "marble"), box(2, 3, 4, 7, 15, 15, "sky"), box(0, 5, 1, 10, 6, 6, "sky"),
              box(0, 0, 4, 7, 8, 10, "sky")]
    return p


# ------------------------------------------------------------------ volcano (15 x 15, ~10 tall)
def volcano(el):
    t = THEME[el]
    b, dk, ac = ("stone_dark", "hide", "ember") if el == "base" else (t["body"], t["dark"], t["accent"])
    p = [octo(0, 14, 0, 14, 0, 1, dk, 4), octo(2, 12, 2, 12, 2, 4, b, 3), octo(4, 10, 4, 10, 5, 7, b, 2),
         octo(4, 10, 4, 10, 8, 8, dk, 2), cut(5, 9, 5, 9, 6, 8), box(5, 9, 5, 9, 6, 6, ac),
         box(6, 8, 6, 8, 7, 7, "light" if el in ("base", "fire", "electric") else t["glow"]),
         # lava / energy runs down the slopes
         box(7, 7, 10, 10, 5, 7, ac), box(7, 8, 12, 12, 2, 4, ac), box(7, 8, 13, 14, 1, 1, ac),
         box(10, 10, 6, 6, 5, 7, ac), box(12, 12, 5, 6, 2, 4, ac), box(13, 14, 5, 6, 1, 1, ac),
         box(4, 4, 7, 7, 6, 7, ac), box(2, 2, 8, 8, 3, 4, ac),
         box(1, 2, 1, 2, 2, 2, dk), box(12, 13, 11, 12, 2, 2, dk)]
    if el == "fire":
        p += [box(6, 8, 7, 7, 9, 10, "ember"), box(7, 7, 6, 8, 9, 9, "ember"), box(7, 7, 7, 7, 11, 11, "light")]
    if el == "electric":                                                         # conductor spikes + violet magma
        p += [box(5, 5, 5, 5, 9, 12, "light"), box(9, 9, 9, 9, 9, 11, "light"), box(9, 9, 5, 5, 9, 10, "curse"),
              box(5, 5, 9, 9, 9, 10, "curse"), box(3, 3, 11, 11, 5, 7, "purple"), box(11, 11, 3, 3, 5, 7, "purple")]
    if el == "ice":                                                              # cryo volcano: ice spikes
        p += [box(5, 5, 6, 6, 9, 11, "magic"), box(9, 9, 8, 8, 9, 10, "magic"), box(3, 3, 3, 3, 5, 7, "magic"),
              box(11, 11, 11, 11, 5, 6, "magic")]
    if el == "poison":                                                           # bubbling toxic crater
        p += [box(6, 6, 6, 6, 8, 9, "green"), box(8, 8, 8, 8, 8, 9, "grass"), box(7, 7, 8, 8, 9, 10, "purple"),
              box(3, 4, 10, 10, 5, 5, "purple")]
    if el == "water":                                                            # geyser column
        p += [box(7, 7, 7, 7, 9, 11, "sky"), box(6, 8, 7, 7, 12, 12, "marble"), box(7, 7, 6, 8, 12, 12, "marble")]
    return p


# ------------------------------------------------------------------ hive (10 x 10, 11 tall; entrance on +X)
def hive(el):
    t = THEME[el]
    b, dk, ac = ("gold", "bronze", "light") if el == "base" else (t["body"], t["dark"], t["accent"])
    p = [octo(1, 8, 1, 8, 0, 1, dk, 2), octo(0, 9, 0, 9, 2, 3, b, 2), octo(0, 9, 0, 9, 4, 4, dk, 2),
         octo(0, 9, 0, 9, 5, 6, b, 2), octo(1, 8, 1, 8, 7, 7, dk, 2), octo(1, 8, 1, 8, 8, 8, b, 2),
         octo(2, 7, 2, 7, 9, 9, dk, 1), octo(3, 6, 3, 6, 10, 10, b, 1), box(4, 5, 4, 5, 11, 11, dk),
         cut(9, 9, 4, 5, 2, 3), box(8, 8, 4, 5, 2, 3, "slate"), box(9, 9, 3, 6, 1, 1, "wood"),   # entrance + perch
         box(9, 9, 2, 2, 5, 6, ac), box(9, 9, 7, 7, 4, 6, ac), box(2, 2, 0, 0, 3, 5, ac), box(6, 6, 9, 9, 4, 6, ac)]
    if el == "fire":
        p += [box(4, 5, 4, 5, 12, 12, "ember"), box(4, 4, 4, 4, 13, 13, "light")]
    if el == "ice":
        p += [box(0, 0, 3, 3, 1, 3, "magic"), box(0, 0, 6, 6, 1, 2, "magic"), box(3, 3, 9, 9, 1, 3, "magic"),
              box(4, 5, 4, 5, 12, 12, "magic")]
    if el == "electric":
        p += [box(4, 4, 4, 4, 12, 14, "iron"), box(4, 4, 4, 4, 15, 15, "light"), box(9, 9, 8, 8, 2, 3, "light")]
    if el == "poison":
        p += [box(4, 5, 4, 5, 12, 12, "green"), box(9, 9, 1, 1, 1, 3, "green"), box(1, 1, 9, 9, 1, 2, "purple")]
    if el == "water":
        p += [box(4, 5, 4, 5, 12, 12, "sky"), box(9, 9, 1, 1, 1, 4, "sky"), box(1, 1, 9, 9, 1, 3, "sky")]
    return p


# ------------------------------------------------------------------ meteor rock (6 x 6 x 6 cells = 12 fine units)
# A lumpy, irregular rock (never a cube): a rounded core, offset boulders, glowing crack network on every visible face,
# a molten leading face underneath (it falls bottom-first) and element dressing. Fine units = 1 voxel.
def meteor(el):
    t = THEME[el]
    b, dk, ac = ("stone_dark", "hide", "ember") if el == "base" else (t["body"], t["dark"], t["accent"])
    if el == "fire":
        b, dk, ac = "hide", "stone_dark", "ember"
    hot = "light" if el in ("base", "fire", "electric") else t["glow"]
    p = [fbox(2, 9, 2, 9, 1, 10, b), fbox(1, 10, 3, 8, 2, 9, b), fbox(3, 8, 1, 10, 2, 9, b), fbox(3, 8, 3, 8, 0, 11, b),
         # boulders breaking the silhouette
         fbox(0, 3, 6, 9, 4, 7, dk), fbox(8, 11, 1, 4, 5, 8, dk), fbox(5, 8, 8, 11, 7, 10, dk), fbox(2, 5, 0, 2, 6, 8, dk),
         fbox(6, 9, 4, 7, 10, 11, dk), fbox(9, 11, 7, 9, 2, 4, b),
         # pits
         cut(14, 15, 9, 10, 9, 10, fine=True) if False else fbox(3, 4, 3, 4, 11, 11, dk),
         # crack network (zigzags) on +x, +y and top
         fbox(10, 10, 4, 4, 3, 5, ac), fbox(10, 10, 5, 5, 5, 6, ac), fbox(10, 10, 6, 7, 6, 6, ac), fbox(10, 10, 7, 7, 7, 8, ac),
         fbox(4, 4, 10, 10, 2, 4, ac), fbox(5, 5, 10, 10, 4, 5, ac), fbox(5, 6, 10, 10, 6, 6, ac), fbox(7, 7, 10, 10, 6, 8, ac),
         fbox(4, 6, 5, 5, 11, 11, ac), fbox(6, 6, 6, 7, 11, 11, ac), fbox(7, 8, 7, 7, 11, 11, ac),
         fbox(1, 1, 4, 5, 5, 5, ac), fbox(4, 5, 1, 1, 4, 4, ac),
         # molten leading face (underside) + glow seam around it
         fbox(4, 7, 4, 7, 0, 0, hot), fbox(3, 8, 3, 8, 1, 1, ac)]
    if el == "ice":                                          # frozen comet: ice shards
        p += [fbox(9, 10, 9, 10, 8, 12, "magic"), fbox(1, 2, 1, 2, 7, 10, "magic"), fbox(10, 11, 2, 3, 8, 10, "magic")]
    if el == "electric":                                     # charged rock: spark spikes
        p += [fbox(8, 8, 8, 8, 10, 13, "light"), fbox(2, 2, 8, 8, 8, 11, "light"), fbox(10, 10, 2, 2, 7, 10, "curse")]
    if el == "poison":                                       # spore pods
        p += [fbox(8, 9, 8, 9, 9, 10, "green"), fbox(1, 2, 6, 7, 7, 8, "purple"), fbox(5, 6, 0, 0, 7, 8, "green")]
    if el == "water":                                        # foam crust
        p += [fbox(3, 8, 3, 8, 12, 12, "marble"), fbox(9, 10, 3, 6, 9, 10, "marble")]
    return p


BUILDERS = {"golem": (golem, 6, 12, "golem"), "volcano": (volcano, 15, 15, "volcano"), "hive": (hive, 10, 10, "hive"),
            "meteor_rock_v2": (meteor, 6, 6, "meteor rock")}
for kind, (fn, w, d, label) in BUILDERS.items():
    for el in ["base"] + ELEMENTS:
        name = kind if el == "base" else f"{kind}_{el}"
        S(name, w, d, f"{label} ({el})", fn(el))


def sheet():
    out = ROOT / "production/exports/summons_v2_sheet.png"
    bad = {i: [e for e in sforge.check(D[i]) if "thin" not in e and "ground" not in e] for i in D}
    for i, e in bad.items():
        if e:
            print(i, e)
    sforge.sheet([D[i] for i in D], out, px=4, cols=6)
    print(out)


def install():
    import vox_opt as VO  # noqa: E402
    rev = 1
    while (ROOT / f"production/exports/summons_v2/r{rev}").exists():
        rev += 1
    src = ROOT / f"production/exports/summons_v2/r{rev}"
    src.parent.mkdir(parents=True, exist_ok=True)
    sforge.export([D[i] for i in D], src)
    for name in D:
        g, pal, _ = VO.load_vox_grid(src / f"{name}.vox", kind="prop", rot_y_deg=0)
        piv = (g.shape[0] / 2.0, g.shape[1] / 2.0, 0.0)
        qg, qpal = VO.quantize_palette(g, pal, 14.0)
        verts, norms, cols, idx = VO.mesh_voxel_grid(qg, qpal, piv)
        VO.write_glb(ROOT / f"assets/summons/{name}.glb", name, verts, norms, cols, idx)
        print(f"{name:26s} tris={len(idx) // 3:5d} size_u={[round(s * 0.04, 2) for s in g.shape]}")
    (src / "INSTALL.txt").write_text("installed to assets/summons/ by production/units/pipeline/summons_v2.py (Claude, 2026-12-03)\n")


if __name__ == "__main__":
    {"sheet": sheet, "install": install}[sys.argv[1] if len(sys.argv) > 1 else "sheet"]()
