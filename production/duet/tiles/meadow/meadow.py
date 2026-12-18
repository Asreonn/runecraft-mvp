"""RuneCraft meadow biome: ground tiles (A), decorations (B), test map.

Run:  python3 meadow.py      (needs `pip install bpy`)
Output next to this file: meadow_<piece>.glb, meadow_A_sheet.png,
meadow_B_sheet.png, meadow_test_map.png, meadow_report.txt (seam check).
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import tilegen as TG
import decolib as D

TG.add_palette({
    # ground patches only 30 % of the old tone step: no repeating blobs at map zoom (user 18 Dec)
    "md_patch": ("7FC553", 0), "md_patch_2": ("7AC04F", 0),
    "md_grass": ("7CC351", 0), "md_grass_2": ("74BA4B", 0), "md_grass_3": ("86CB59", 0),
    "md_soil": ("9C6C42", 0), "md_soil_2": ("8A5D38", 0), "md_rock": ("6F6A62", 0),
    "md_dirt": ("D9B57E", 0), "md_dirt_2": ("CCA66E", 0), "md_dirt_3": ("E2C290", 0),
    "md_pebble": ("A69C8E", 0), "md_cobble": ("CDBFA6", 0), "md_cobble_2": ("C2B49B", 0), "md_cobble_3": ("D6CAB3", 0),
    "md_cobble_4": ("A89880", 0),
    "md_water": ("3DB2EA", 0), "md_water_2": ("48BEF0", 0), "md_foam": ("C4F0FF", 0),
    # side of a raised tile: hanging grass, earth bands darkening downwards, roots, warm stones (14 Dec)
    "md_fringe": ("6FB247", 0), "md_earth": ("9A6B45", 0), "md_earth_2": ("875C3B", 0),
    "md_earth_3": ("6F4B31", 0), "md_foot": ("5E4029", 0), "md_root": ("B08A5E", 0),
    "md_stone": ("A89478", 0), "md_stone_2": ("8E7B62", 0),
    "md_sand": ("E8D49C", 0), "md_sand_2": ("DCC68C", 0),
    "md_cliff": ("8E8F96", 0), "md_cliff_2": ("7F8089", 0), "md_cliff_3": ("9B9DA4", 0),
    "md_stair": ("B4AEA4", 0), "md_stair_2": ("A39D94", 0),
    "md_plank": ("B57D4A", 0), "md_plank_2": ("A06C3E", 0), "md_beam": ("7A5230", 0),
    "md_tuft": ("98D466", 0), "md_clover": ("5EA640", 0),
    "md_fl_white": ("F4F1E6", 0), "md_fl_cream": ("F6E7BE", 0), "md_fl_red": ("E0524F", 0),
    "md_fl_blue": ("6C8CF0", 0), "md_fl_yellow": ("F7D550", 0),
    "md_lily": ("4E9C3C", 0), "md_reed": ("6FA845", 0), "md_cattail": ("7A5230", 0),
    "md_leaf": ("6CBB52", 0), "md_leaf_2": ("62AF4A", 0), "md_leaf_lt": ("8ACF62", 0),
    "md_leaf_dk": ("4E9640", 0),
    "md_aut": ("F09A3A", 0), "md_aut_2": ("E8842E", 0), "md_aut_lt": ("F7C04A", 0),
    "md_aut_dk": ("C9682A", 0),
    "md_cool": ("4FAE8E", 0), "md_cool_2": ("45A084", 0), "md_cool_lt": ("6CC4A2", 0),
    "md_cool_dk": ("3A8A70", 0),
    "md_bark": ("7A5232", 0), "md_bark_2": ("6A472B", 0), "md_bark_dk": ("5A3B22", 0),
    "md_boulder": ("8C8F98", 0), "md_boulder_2": ("7D808A", 0), "md_boulder_3": ("9A9DA6", 0),
    "md_moss": ("6FAA48", 0),
    "md_ring": ("D9B27A", 0), "md_ring_2": ("B88E58", 0),
    "md_wood": ("C08850", 0), "md_wood_2": ("8E5E34", 0), "md_wood_3": ("6E4626", 0),
    "md_crate": ("D2A068", 0), "md_crate_2": ("9A6A3C", 0), "md_crate_3": ("B8864F", 0),
    "md_sign": ("D9B27A", 0),
})

S = {
    "top": ["md_grass"],
    "cozy": {"tone2": "md_patch", "tone3": "md_patch_2"},
    "soil": ["md_soil", "md_soil_2"], "bottom": "md_soil_2",
    "path": ["md_dirt", "md_dirt_2", "md_dirt_3"],
    "pave": ["md_cobble", "md_cobble_2", "md_cobble_3", "md_cobble_4"],
    "water": ["md_water", "md_water_2"], "foam": "md_foam",
    "bank": ["md_sand", "md_sand_2"],
    "cliff": ["md_earth"], "cliff_style": "earth",
    "earth": {"fringe": ["md_fringe", "md_grass_2"],
              "bands": [(0.34, "md_earth"), (0.7, "md_earth_2"), (1.0, "md_earth_3")],
              "foot": "md_foot", "root": "md_root", "stone": ["md_stone", "md_stone_2"]},
    "drip": None, "peak": ["md_cliff", "md_cliff_2", "md_cliff_3"],
    "stair": ["md_stair", "md_stair_2"],
}
BRIDGE = {"plank": ["md_plank", "md_plank_2"], "beam": "md_beam"}
ROCKS = ["md_boulder", "md_boulder_2", "md_boulder_3"]


def extras(t):
    """Ground tiles stay one flat surface: only colour is painted in (calm: one main tone, soft
    patches from the tile itself, one small flower spot on grass_b). Grass tufts, rocks and plants
    are separate decoration pieces."""
    k = t.kind
    if k == "grass_b":
        t.accents(["md_fl_yellow", "md_fl_white", "md_fl_white"])
    if k == "pond":
        t.patches("md_lily", 3, kind="water", wmin=2, wmax=2, margin=2)
    if k == "bridge":
        TG.bridge_deck(t, "planks", BRIDGE)


GREEN = {"base": "md_leaf", "alt": "md_leaf_2", "light": "md_leaf_lt", "dark": "md_leaf_dk"}
AUT = {"base": "md_aut", "alt": "md_aut_2", "light": "md_aut_lt", "dark": "md_aut_dk"}
COOL = {"base": "md_cool", "alt": "md_cool_2", "light": "md_cool_lt", "dark": "md_cool_dk"}
BARK = {"base": "md_bark", "alt": "md_bark_2", "dark": "md_bark_dk"}

DECOS = []
for var, L, sd in (("", GREEN, 10), ("_autumn", AUT, 20), ("_cool", COOL, 30)):
    for i, kind in enumerate(("big", "tall", "small", "round", "lean")):
        DECOS.append((f"tree_{kind}{var}", lambda kind=kind, L=L, s=sd + i: D.tree(kind, L, BARK, s)))
DECOS += [
    ("bush", lambda: D.bush(GREEN, [(0, 0, 0, 6, 6, 5)], 1)),
    ("bush_cluster", lambda: D.bush(GREEN, [(-3, 0, 0, 6, 6, 4), (3, 1, 0, 5, 5, 5),
                                           (0, 4, 0, 5, 4, 3)], 2, berries="md_fl_red")),
    ("bush_stacked", lambda: D.bush(GREEN, [(0, 0, 0, 8, 8, 4), (0, 0, 4, 6, 6, 3),
                                           (0, 0, 7, 3, 3, 2)], 3)),
    ("boulder", lambda: D.boulder(ROCKS, 11, 10, 8, 4, cap="md_moss")),
    ("rock_outcrop", lambda: D.crag(ROCKS, [(0, 0, 9, 8, 13), (5, 3, 6, 6, 8),
                                           (-5, -2, 6, 5, 6), (2, -5, 4, 4, 4)], 5, cap="md_moss")),
    ("rock_small_a", lambda: D.boulder(ROCKS, 5, 4, 3, 6, second=False)),
    ("rock_small_b", lambda: D.boulder(ROCKS, 4, 5, 4, 7, second=False)),
    ("rock_small_c", lambda: D.stones(ROCKS, [(0, 0, 5, 3, 2), (1, 0, 3, 2, 3)], 8)),
    ("stone_pair", lambda: D.stones(ROCKS, [(-2, 0, 3, 3, 3), (2, 1, 3, 2, 2)], 9)),
    ("stone_cube", lambda: D.stones(ROCKS, [(0, 0, 3, 3, 3)], 10)),
    ("fallen_log", lambda: D.log(["md_bark", "md_bark_2"], ["md_ring", "md_ring_2"], "md_moss")),
    ("grass_tuft", lambda: D.tufts(["md_tuft", "md_grass", "md_grass_3"], 7, 2, 3, 11)),
    ("reeds", lambda: D.reeds("md_reed", "md_cattail", 7, 2, 4, 8, 12)),
    ("flower", lambda: D.flowers(["md_fl_red"], "md_fl_yellow", "md_leaf_dk", [(0, 0, 4)])),
    ("flower_pair", lambda: D.flowers(["md_fl_cream", "md_fl_white"], "md_fl_yellow", "md_leaf_dk",
                                      [(-2, 0, 4), (2, 1, 3)])),
    ("clover_red", lambda: D.patch("md_clover", ["md_fl_red"], seed=13)),
    ("clover_blue", lambda: D.patch("md_clover", ["md_fl_blue"], seed=14)),
    ("clover_white", lambda: D.patch("md_clover", ["md_fl_white"], seed=15)),
    ("tiny_flowers", lambda: D.patch("md_grass_2", ["md_fl_yellow", "md_fl_white"], 6, 6, 16, 9)),
    ("fence", lambda: D.fence(["md_wood", "md_wood_2", "md_wood_3"])),
    ("crate", lambda: D.crate(["md_crate", "md_crate_2", "md_crate_3"])),
    ("trail_marker", lambda: D.marker(["md_wood_2", "md_wood_3"], "md_sign", "rune_cyan")),
]

MAP_DECOS = TG.auto_map_decos({
    "L": ["tree_big", "tree_tall", "tree_big_autumn", "tree_round", "tree_big_cool", "tree_lean"],
    "M": ["tree_small", "bush_cluster", "boulder", "tree_small_autumn", "rock_outcrop",
          "tree_round_cool", "bush_stacked", "bush", "tree_small_cool"],
    "S": ["flower_pair", "grass_tuft", "clover_red", "stone_pair", "tiny_flowers", "reeds",
          "clover_white", "rock_small_a", "flower", "clover_blue", "rock_small_b", "grass_tuft"],
    "P": ["fence", "crate", "trail_marker", "fallen_log"],
})

if __name__ == "__main__":
    a_only = "--a-only" in sys.argv
    fails = TG.run_biome("meadow", S, extras, DECOS, MAP_DECOS, HERE, a_only=a_only)
    print("SEAM FAILS:", fails)
