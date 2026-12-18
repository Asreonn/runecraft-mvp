"""RuneCraft volcanic biome: ground tiles (A), decorations (B), test map.
Run:  python3 volcanic.py   (needs `pip install bpy`)."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import tilegen as TG
import decolib as D

TG.add_palette({
    # ground patches only 30 % of the old tone step: no repeating blobs at map zoom (user 18 Dec)
    "vc_patch": ("4E4C52", 0), "vc_patch_2": ("4A484E", 0),
    "vc_ash": ("4C4A50", 0), "vc_ash_2": ("46444A", 0), "vc_ash_3": ("525056", 0),
    # side of a raised tile: hanging ash, warm basalt darkening downwards, cinder stones (14 Dec)
    "vc_fringe": ("434148", 0), "vc_earth": ("38343A", 0), "vc_earth_2": ("2E2B30", 0),
    "vc_earth_3": ("262327", 0), "vc_foot": ("1E1B1F", 0),
    "vc_stone": ("7A4A36", 0), "vc_stone_2": ("6A4030", 0),
    "vc_basalt": ("2E2C30", 0), "vc_soil": ("4A3C38", 0), "vc_soil_2": ("40342F", 0),
    "vc_rock": ("2A2626", 0),
    "vc_cinder": ("8E4A3A", 0), "vc_cinder_2": ("7E4032", 0), "vc_cinder_3": ("9C5442", 0),
    "vc_cin": ("A65A44", 0), "vc_cin_2": ("96503C", 0), "vc_cin_3": ("B4644C", 0),
    "vc_cin_4": ("5E3028", 0),
    "vc_lava": ("FF6A14", 1.3), "vc_lava_2": ("FF8A24", 1.3), "vc_crust": ("3A2E2C", 0),
    "vc_bank": ("3E3634", 0), "vc_bank_2": ("4A403C", 0),
    "vc_col": ("3A383E", 0), "vc_col_2": ("333137", 0), "vc_col_3": ("444248", 0),
    "vc_crack": ("FF6A1E", 2.4), "vc_ember": ("FF8A2A", 2.6),
    "vc_slab": ("343238", 0), "vc_slab_2": ("2A282E", 0), "vc_slab_3": ("46444A", 0),
    "vc_obs": ("1E1A26", 0), "vc_obs_2": ("2C2240", 0), "vc_obs_3": ("4A3470", 0.3),
    "vc_crys": ("FF5A2A", 2.2), "vc_crys_2": ("FF8040", 2.2),
    "vc_steam": ("D8D4D0", 0), "vc_steam_2": ("C4BEB8", 0),
    "vc_burnt": ("3A2A22", 0), "vc_burnt_2": ("2E201A", 0), "vc_burnt_dk": ("22160F", 0),
    "vc_tuft": ("7A7068", 0),
})

S = {
    "top": ["vc_ash"],
    "cozy": {"tone2": "vc_patch", "tone3": "vc_patch_2"},
    "soil": ["vc_soil", "vc_soil_2"], "bottom": "vc_rock",
    "path": ["vc_cinder", "vc_cinder_2", "vc_cinder_3"],
    "pave": ["vc_cin", "vc_cin_2", "vc_cin_3", "vc_cin_4"],
    "water": ["vc_lava", "vc_lava_2"], "foam": "vc_crust",
    "bank": ["vc_bank", "vc_bank_2"],
    "cliff": ["vc_earth"], "cliff_style": "earth",
    "earth": {"fringe": ["vc_fringe", "vc_ash_2"],
              "bands": [(0.34, "vc_earth"), (0.7, "vc_earth_2"), (1.0, "vc_earth_3")],
              "foot": "vc_foot", "stone": ["vc_stone", "vc_stone_2"]},
    "drip": None, "stair": ["vc_slab"],
}
BRIDGE = {"slab": ["vc_slab", "vc_slab_2", "vc_slab_3"]}
COL = ["vc_col", "vc_col_2", "vc_col_3", "vc_basalt"]
CIND = ["vc_cinder", "vc_cinder_2", "vc_basalt"]


def extras(t):
    """Calm ash: one main tone, soft patches from the tile itself, one small ember vent on
    grass_b (the biome's warm accent)."""
    k = t.kind
    if k == "grass_b":
        t.accents(["vc_ember", "vc_crack", "vc_cinder"], n=(4, 5), r=1.6)
    if k == "bridge":
        TG.bridge_deck(t, "slab", BRIDGE)


BURNT = {"base": "vc_burnt", "alt": "vc_burnt_2", "dark": "vc_burnt_dk"}


def ember_cluster():
    g = D.canvas()
    for dx, dy, w, h in ((0, 0, 3, 2), (-3, 1, 2, 1), (2, -2, 2, 2), (3, 2, 1, 1)):
        D.cbox(g, D.CX + dx, D.CY + dy, 0, w, w, h, "vc_basalt")
        D.cbox(g, D.CX + dx, D.CY + dy, h, max(1, w - 1), max(1, w - 1), 1, "vc_ember")
    return D.crop(g)


def lava_crystal():
    g = D.canvas()
    D.cbox(g, D.CX, D.CY, 0, 8, 7, 2, "vc_basalt")
    D.crystal(g, D.CX, D.CY, 2, 3, 7, ["vc_crys", "vc_crys_2"])
    D.crystal(g, D.CX - 3, D.CY + 1, 2, 2, 4, ["vc_crys", "vc_crys_2"], lean=(-1, 0))
    D.crystal(g, D.CX + 3, D.CY - 1, 2, 2, 5, ["vc_crys", "vc_crys_2"], lean=(1, 0))
    return D.crop(g)


def steam_vent():
    g = D.canvas()
    for z, w in ((0, 10), (1, 8), (2, 6), (3, 4)):
        x0, y0, x1, y1 = D.cbox(g, D.CX, D.CY, z, w, w, 1, "vc_ash" if z < 3 else "vc_basalt")
        D.knock(g, x0, y0, z, x1, y1, z + 1, 1)
    D.cbox(g, D.CX, D.CY, 3, 2, 2, 1, "vc_ember")
    for z, w, dx in ((5, 3, 0), (7, 4, 1), (9, 3, 0), (11, 2, -1)):
        D.cbox(g, D.CX + dx, D.CY, z, w, w, 2, "vc_steam" if z % 4 == 1 else "vc_steam_2")
    return D.crop(g)


DECOS = [
    ("basalt_cluster_tall", lambda: D.columns(COL, [(0, 0, 4, 16), (4, 1, 3, 12), (-3, 2, 3, 10),
                                                    (1, -4, 3, 8), (-2, -3, 2, 6)], 1)),
    ("basalt_cluster", lambda: D.columns(COL, [(0, 0, 4, 10), (3, 2, 3, 7), (-3, 1, 3, 6)], 2)),
    ("basalt_small", lambda: D.columns(COL, [(0, 0, 3, 6), (2, 2, 2, 4)], 3)),
    ("obsidian_spire", lambda: D.spire(["vc_obs", "vc_obs_2", "vc_obs_3"],
                                       [(6, 6, 4), (5, 5, 4), (4, 4, 4), (3, 3, 3), (2, 2, 2)], 4,
                                       lean=(1, 0))),
    ("ash_mound", lambda: D.boulder(["vc_ash", "vc_ash_2", "vc_ash_3"], 11, 10, 4, 5, second=False)),
    ("cinder_rock_a", lambda: D.boulder(CIND, 7, 6, 5, 6, second=False)),
    ("cinder_rock_b", lambda: D.boulder(CIND, 9, 8, 6, 7)),
    ("crag_a", lambda: D.crag(COL, [(0, 0, 9, 8, 14), (5, 3, 6, 6, 8), (-5, -2, 5, 5, 6)], 8)),
    ("crag_b", lambda: D.crag(COL, [(0, 0, 7, 7, 10), (-4, 3, 6, 5, 6)], 9)),
    ("ember_cluster", ember_cluster),
    ("lava_crystal", lava_crystal),
    ("steam_vent", steam_vent),
    ("snag_medium", lambda: D.snag(BURNT, h=16, seed=12, ember="vc_ember")),
    ("snag_small", lambda: D.snag(BURNT, h=10, seed=13, w=2, branches=2)),
    ("slag_pair", lambda: D.stones(["vc_basalt", "vc_slab_3"], [(-2, 0, 4, 3, 2), (2, 1, 3, 3, 3)], 14)),
    ("ember_flowers", lambda: D.flowers(["vc_ember", "vc_crack"], "vc_crys_2", "vc_burnt",
                                        [(-2, 0, 3), (2, 1, 4)])),
    ("ash_tuft", lambda: D.tufts(["vc_tuft", "vc_ash_3", "vc_tuft"], 7, 2, 3, 15)),
]

MAP_DECOS = TG.auto_map_decos({
    "L": ["basalt_cluster_tall", "snag_medium", "crag_a", "obsidian_spire", "basalt_cluster_tall",
          "snag_medium"],
    "M": ["basalt_cluster", "cinder_rock_b", "lava_crystal", "steam_vent", "crag_b", "ash_mound",
          "snag_small", "basalt_small", "cinder_rock_a"],
    "S": ["ember_flowers", "ash_tuft", "slag_pair", "ember_cluster", "ash_tuft", "cinder_rock_a"],
    "P": ["ember_cluster", "slag_pair"],
})

if __name__ == "__main__":
    fails = TG.run_biome("volcanic", S, extras, DECOS, MAP_DECOS, HERE,
                         a_only="--a-only" in sys.argv)
    print("SEAM FAILS:", fails)
