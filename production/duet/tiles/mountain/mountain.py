"""RuneCraft mountain biome: ground tiles (A), decorations (B), test map.
Run:  python3 mountain.py   (needs `pip install bpy`)."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import tilegen as TG
import decolib as D

TG.add_palette({
    # ground patches only 30 % of the old tone step: no repeating blobs at map zoom (user 18 Dec)
    "mt_patch": ("8E9688", 0), "mt_patch_2": ("8A9284", 0),
    "mt_grass": ("8C9486", 0), "mt_grass_2": ("858D7F", 0), "mt_grass_3": ("939B8D", 0),
    "mt_soil": ("8A6A4C", 0), "mt_soil_2": ("7A5D42", 0),
    # side of a raised tile: hanging grass, earth bands darkening downwards, roots, warm stones (14 Dec)
    "mt_fringe": ("7F8A76", 0), "mt_earth": ("857F77", 0), "mt_earth_2": ("726D66", 0),
    "mt_earth_3": ("605B56", 0), "mt_foot": ("4F4B47", 0), "mt_root": ("9A9080", 0),
    "mt_stone": ("A8987F", 0), "mt_stone_2": ("8F8069", 0),
    "mt_gravel": ("A9A6A0", 0), "mt_gravel_2": ("9C9993", 0), "mt_gravel_3": ("B4B1AB", 0),
    "mt_flag": ("B9B7B2", 0), "mt_flag_2": ("ADABA6", 0), "mt_flag_3": ("C5C3BE", 0),
    "mt_flag_4": ("8F8D88", 0),
    "mt_water": ("4CA9D8", 0), "mt_water_2": ("58B6E2", 0), "mt_foam": ("E6F6FF", 0),
    "mt_bank": ("B5A68C", 0), "mt_bank_2": ("A8987E", 0),
    "mt_cliff": ("85868C", 0), "mt_cliff_2": ("76777E", 0), "mt_cliff_3": ("929399", 0),
    "mt_moss": ("6E9E50", 0),
    "mt_plank": ("A87648", 0), "mt_plank_2": ("94663C", 0), "mt_beam": ("6E4A2C", 0),
    "mt_rope": ("D8C79A", 0),
    "mt_pine": ("3F7A4E", 0), "mt_pine_2": ("386E46", 0), "mt_pine_lt": ("4F8C5C", 0),
    "mt_pine_dk": ("2E5C3A", 0),
    "mt_jun": ("56906A", 0), "mt_jun_2": ("4C845E", 0), "mt_jun_lt": ("66A078", 0),
    "mt_jun_dk": ("3E6E4E", 0),
    "mt_bark": ("6A4A32", 0), "mt_bark_2": ("5C3F2A", 0), "mt_bark_dk": ("4A3222", 0),
    "mt_boulder": ("8E8F96", 0), "mt_boulder_2": ("7E7F87", 0), "mt_boulder_3": ("9C9DA4", 0),
    "mt_alpine": ("F2EDD8", 0), "mt_alpine_2": ("EEDD94", 0), "mt_tuft": ("A2C878", 0),
    "mt_fl_white": ("F2F0EA", 0), "mt_fl_yel": ("F0E3A0", 0),
})

S = {
    "top": ["mt_grass"],
    "cozy": {"tone2": "mt_patch", "tone3": "mt_patch_2"},
    "soil": ["mt_soil", "mt_soil_2"], "bottom": "mt_soil_2",
    "path": ["mt_gravel", "mt_gravel_2", "mt_gravel_3"],
    "pave": ["mt_flag", "mt_flag_2", "mt_flag_3", "mt_flag_4"],
    "water": ["mt_water", "mt_water_2"], "foam": "mt_foam",
    "bank": ["mt_bank", "mt_bank_2"],
    "cliff": ["mt_earth"], "cliff_style": "earth",
    "earth": {"fringe": ["mt_fringe", "mt_grass_2"],
              "bands": [(0.34, "mt_earth"), (0.7, "mt_earth_2"), (1.0, "mt_earth_3")],
              "foot": "mt_foot", "root": "mt_root", "stone": ["mt_stone", "mt_stone_2"]},
    "drip": None, "stair": ["mt_flag"],
}
BRIDGE = {"plank": ["mt_plank", "mt_plank_2"], "beam": "mt_beam", "rope": "mt_rope"}
ROCKS = ["mt_boulder", "mt_boulder_2", "mt_boulder_3"]


def extras(t):
    """Calm ground: one main tone, soft patches from the tile itself, one small spot of white and
    pale yellow alpine flowers on grass_b. Stones are separate decoration pieces."""
    k = t.kind
    if k == "grass_b":
        t.accents(["mt_fl_white", "mt_fl_yel", "mt_fl_white"])
    if k == "pond":
        t.patches("mt_foam", 2, kind="water", wmin=1, wmax=2, margin=2)
    if k == "bridge":
        TG.bridge_deck(t, "rope", BRIDGE)


PINE = {"base": "mt_pine", "alt": "mt_pine_2", "light": "mt_pine_lt", "dark": "mt_pine_dk"}
JUN = {"base": "mt_jun", "alt": "mt_jun_2", "light": "mt_jun_lt", "dark": "mt_jun_dk"}
BARK = {"base": "mt_bark", "alt": "mt_bark_2", "dark": "mt_bark_dk"}

def cairn():
    """Stacked flat stones, each a little smaller and offset."""
    g = D.canvas()
    z = 0
    for i, (w, d, dx, dy) in enumerate(((8, 7, 0, 0), (7, 6, 1, 0), (6, 5, 0, 1), (5, 4, 1, 0),
                                       (4, 3, 0, 0), (3, 3, 0, 1))):
        x0, y0, x1, y1 = D.cbox(g, D.CX + dx, D.CY + dy, z, w, d, 2, ROCKS[i % 3])
        g.set(x0, y0, z + 1, None)
        g.set(x1 - 1, y1 - 1, z + 1, None)
        z += 2
    return D.crop(g)


DECOS = [
    ("pine_big_a", lambda: D.pine(PINE, BARK, layers=6, base_w=13, step=2, lh=4, trunk_h=7, seed=1)),
    ("pine_big_b", lambda: D.pine(PINE, BARK, layers=6, base_w=12, step=2, lh=4, trunk_h=8, seed=2,
                                  top_w=2)),
    ("pine_medium_a", lambda: D.pine(PINE, BARK, layers=5, base_w=10, step=2, lh=3, trunk_h=5, seed=3)),
    ("pine_medium_b", lambda: D.pine(PINE, BARK, layers=4, base_w=9, step=2, lh=4, trunk_h=6, seed=4)),
    ("pine_small_a", lambda: D.pine(PINE, BARK, layers=4, base_w=7, step=2, lh=3, trunk_h=4, seed=5)),
    ("pine_small_b", lambda: D.pine(PINE, BARK, layers=3, base_w=6, step=2, lh=3, trunk_h=4, seed=6)),
    ("juniper_a", lambda: D.bush(JUN, [(0, 0, 0, 7, 6, 4), (1, 0, 4, 4, 4, 2)], 7)),
    ("juniper_b", lambda: D.bush(JUN, [(-2, 0, 0, 5, 5, 3), (2, 1, 0, 5, 5, 4)], 8)),
    ("boulder_a", lambda: D.boulder(ROCKS, 11, 10, 8, 9, cap="mt_moss")),
    ("boulder_b", lambda: D.boulder(ROCKS, 9, 8, 6, 10)),
    ("crag_a", lambda: D.crag(ROCKS, [(0, 0, 9, 8, 16), (5, 3, 6, 6, 9), (-5, -2, 6, 5, 7)], 11)),
    ("crag_b", lambda: D.crag(ROCKS, [(0, 0, 7, 7, 12), (-4, 3, 6, 5, 8), (4, -3, 5, 5, 5)], 12)),
    ("cairn", lambda: cairn()),
    ("stone_pair", lambda: D.stones(ROCKS, [(-2, 0, 3, 3, 3), (2, 1, 3, 2, 2)], 14)),
    ("bank_stones", lambda: D.stones(ROCKS, [(-3, 0, 4, 3, 2), (1, 1, 3, 3, 2), (4, -1, 3, 2, 1)], 15,
                                     cap="mt_moss")),
    ("heather", lambda: D.patch("mt_jun_dk", ["mt_alpine", "mt_alpine_2"], 6, 5, 16, 9)),
    ("grass_tuft", lambda: D.tufts(["mt_tuft", "mt_grass", "mt_grass_3"], 7, 2, 3, 17)),
    ("fallen_log", lambda: D.log(["mt_bark", "mt_bark_2"], ["mt_plank", "mt_plank_2"], "mt_moss")),
]

MAP_DECOS = TG.auto_map_decos({
    "L": ["pine_big_a", "pine_big_b", "pine_medium_a", "crag_a", "pine_big_b", "pine_medium_b"],
    "M": ["pine_small_a", "juniper_a", "boulder_a", "pine_small_b", "crag_b", "juniper_b",
          "boulder_b", "pine_medium_b", "cairn"],
    "S": ["heather", "grass_tuft", "stone_pair", "bank_stones", "heather", "grass_tuft"],
    "P": ["fallen_log", "cairn"],
})

if __name__ == "__main__":
    fails = TG.run_biome("mountain", S, extras, DECOS, MAP_DECOS, HERE,
                         a_only="--a-only" in sys.argv)
    print("SEAM FAILS:", fails)
