"""RuneCraft glacier biome: ground tiles (A), decorations (B), test map.
Run:  python3 glacier.py   (needs `pip install bpy`)."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import tilegen as TG
import decolib as D

TG.add_palette({
    # ground patches only 30 % of the old tone step: no repeating blobs at map zoom (user 18 Dec)
    "gl_patch": ("F0F6FB", 0), "gl_patch_2": ("EAF1F8", 0),
    "gl_snow": ("EEF4FA", 0), "gl_snow_2": ("E2EBF5", 0), "gl_snow_3": ("F6F9FC", 0),
    "gl_soil": ("B9D3E6", 0), "gl_soil_2": ("ADC9DE", 0), "gl_rock": ("9EC4DC", 0),
    # side of a raised tile: hanging snow, packed snow and ice darkening downwards, warm stones (14 Dec)
    "gl_fringe": ("E2EBF5", 0), "gl_earth": ("9AB0C6", 0), "gl_earth_2": ("8299B3", 0),
    "gl_earth_3": ("6E86A2", 0), "gl_foot": ("5B7390", 0),
    "gl_stone": ("9A8F86", 0), "gl_stone_2": ("857A72", 0),
    "gl_slush": ("C6D3E0", 0), "gl_slush_2": ("B8C7D6", 0), "gl_slush_3": ("D2DDE8", 0),
    "gl_trod": ("D4DEE8", 0), "gl_trod_2": ("C8D4E0", 0), "gl_trod_3": ("DEE6EE", 0),
    "gl_trod_4": ("A8B8C8", 0),
    "gl_water": ("3CC4C8", 0), "gl_water_2": ("4ACFD2", 0), "gl_foam": ("E8FBFB", 0),
    "gl_bank": ("CFE6F0", 0), "gl_bank_2": ("BFDCEA", 0),
    "gl_cliff": ("A6D4EA", 0), "gl_cliff_2": ("94C8E2", 0), "gl_cliff_3": ("B8DEF0", 0),
    "gl_shadow": ("D6E2F0", 0), "gl_floe": ("F2FAFF", 0),
    "gl_ice": ("9FD6EE", 0), "gl_ice_2": ("88C8E6", 0), "gl_ice_3": ("B6E2F4", 0),
    "gl_slab": ("BFE6F6", 0), "gl_slab_2": ("A8DAF0", 0), "gl_slab_3": ("D6F0FA", 0),
    "gl_pine": ("3C6E5A", 0), "gl_pine_2": ("356450", 0), "gl_pine_lt": ("4A7E68", 0),
    "gl_pine_dk": ("2C5444", 0),
    "gl_bark": ("6A5040", 0), "gl_bark_2": ("5C4436", 0), "gl_bark_dk": ("4A362A", 0),
    "gl_frock": ("8C96A2", 0), "gl_frock_2": ("7C8692", 0), "gl_frock_3": ("9AA4AE", 0),
    "gl_frost": ("BCE4F6", 0), "gl_frost_2": ("D8F2FC", 0), "gl_tuft": ("C8DCD8", 0),
    "gl_crys": ("8AE6F8", 0.6), "gl_crys_2": ("6CD8F0", 0.6),
})

S = {
    "top": ["gl_snow"],
    "cozy": {"tone2": "gl_patch", "tone3": "gl_patch_2"},
    "soil": ["gl_soil", "gl_soil_2"], "bottom": "gl_rock",
    "path": ["gl_slush", "gl_slush_2", "gl_slush_3"],
    "pave": ["gl_trod", "gl_trod_2", "gl_trod_3", "gl_trod_4"],
    "water": ["gl_water", "gl_water_2"], "foam": "gl_foam",
    "bank": ["gl_bank", "gl_bank_2"],
    "cliff": ["gl_earth"], "cliff_style": "earth",
    "earth": {"fringe": ["gl_fringe", "gl_snow"], "fringe_p": 0.85,
              "bands": [(0.34, "gl_earth"), (0.7, "gl_earth_2"), (1.0, "gl_earth_3")],
              "foot": "gl_foot", "stone": ["gl_stone", "gl_stone_2"], "stone_p": 0.04},
    "drip": None, "stair": ["gl_slab"],
}
BRIDGE = {"slab": ["gl_slab", "gl_slab_2", "gl_slab_3"]}
ICE = ["gl_ice", "gl_ice_2", "gl_ice_3"]
FROCK = ["gl_frock", "gl_frock_2", "gl_frock_3"]


def extras(t):
    """Calm snow: one main tone, soft patches from the tile itself, one small spot of light blue
    frost on grass_b; ice chunks painted on the water."""
    k = t.kind
    if k == "grass_b":
        t.accents(["gl_frost", "gl_frost_2", "gl_frost"])
    if k.startswith("river") or k in ("pond", "bridge"):
        t.patches("gl_floe", 4, kind="water", wmin=2, wmax=3, margin=2)
    if k == "bridge":
        TG.bridge_deck(t, "slab", BRIDGE)


PINE = {"base": "gl_pine", "alt": "gl_pine_2", "light": "gl_pine_lt", "dark": "gl_pine_dk"}
BARK = {"base": "gl_bark", "alt": "gl_bark_2", "dark": "gl_bark_dk"}
CRY = ["gl_crys", "gl_crys_2"]


def ice_bush():
    g = D.canvas()
    for dx, dy, w, h in ((0, 0, 3, 7), (-3, 1, 2, 5), (3, -1, 2, 6), (1, 3, 2, 4), (-2, -3, 2, 4)):
        D.crystal(g, D.CX + dx, D.CY + dy, 0, w, h, CRY)
    return D.crop(g)


def shards():
    g = D.canvas()
    D.crystal(g, D.CX - 2, D.CY, 0, 3, 8, ICE, lean=(-1, 0))
    D.crystal(g, D.CX + 3, D.CY + 1, 0, 3, 5, ICE, lean=(1, 0))
    return D.crop(g)


def drift():
    g = D.canvas()
    for z, w, d in ((0, 14, 8), (1, 11, 6), (2, 7, 4)):
        x0, y0, x1, y1 = D.cbox(g, D.CX, D.CY, z, w, d, 1, "gl_snow")
        D.knock(g, x0, y0, z, x1, y1, z + 1, 1)
    g.vary("gl_snow", ["gl_snow_2"], cell=(3, 3, 1), seed=3, prob=0.4, brick=False)
    return D.crop(g)


DECOS = [
    ("snow_pine_big", lambda: D.pine(PINE, BARK, layers=6, base_w=13, step=2, lh=4, trunk_h=6,
                                     snow="gl_snow", seed=1)),
    ("snow_pine_medium", lambda: D.pine(PINE, BARK, layers=5, base_w=10, step=2, lh=3, trunk_h=5,
                                        snow="gl_snow", seed=2)),
    ("snow_pine_small", lambda: D.pine(PINE, BARK, layers=4, base_w=7, step=2, lh=3, trunk_h=4,
                                       snow="gl_snow", seed=3)),
    ("ice_crystal_bush", ice_bush),
    ("ice_block_a", lambda: D.stones(ICE, [(0, 0, 7, 6, 6)], 4, cap="gl_snow")),
    ("ice_block_b", lambda: D.stones(ICE, [(-2, 0, 5, 5, 4), (3, 1, 4, 4, 3)], 5, cap="gl_snow")),
    ("ice_shard_pair", shards),
    ("ice_spire_small", lambda: D.spire(ICE, [(5, 5, 4), (4, 4, 4), (3, 3, 3), (2, 2, 2)], 6,
                                        cap="gl_snow")),
    ("ice_spire_tall", lambda: D.spire(ICE, [(7, 7, 5), (6, 5, 5), (5, 4, 5), (4, 3, 4), (3, 2, 3),
                                             (2, 2, 2)], 7, lean=(1, 0), cap="gl_snow")),
    ("glacier_chunk_a", lambda: D.crag(ICE, [(0, 0, 10, 9, 9), (5, 3, 6, 6, 5)], 8, cap="gl_snow")),
    ("glacier_chunk_b", lambda: D.crag(ICE, [(0, 0, 8, 8, 7), (-4, 2, 5, 5, 4)], 9, cap="gl_snow")),
    ("frosted_rock", lambda: D.boulder(FROCK, 10, 9, 7, 10, cap="gl_snow")),
    ("snow_drift", drift),
    ("ice_floe_bank", lambda: D.stones(["gl_floe", "gl_slab_3"], [(-3, 0, 5, 4, 1), (2, 1, 4, 4, 1),
                                                                  (0, -3, 3, 3, 1)], 11)),
    ("ice_arch", lambda: D.arch(ICE, span=10, h=12, w=4, d=5, seed=12)),
    ("frost_flowers", lambda: D.flowers(["gl_frost", "gl_frost_2"], "gl_crys", "gl_pine_dk",
                                        [(-2, 0, 4), (2, 1, 3), (0, -2, 3)])),
    ("frosted_tuft", lambda: D.tufts(["gl_tuft", "gl_frost_2", "gl_tuft"], 7, 2, 3, 13)),
    ("frozen_log", lambda: D.log(["gl_bark", "gl_bark_2"], ["gl_frock", "gl_frock_2"], "gl_snow")),
]

MAP_DECOS = TG.auto_map_decos({
    "L": ["snow_pine_big", "ice_spire_tall", "snow_pine_medium", "snow_pine_big", "glacier_chunk_a",
          "snow_pine_medium"],
    "M": ["snow_pine_small", "ice_block_a", "frosted_rock", "ice_crystal_bush", "glacier_chunk_b",
          "ice_spire_small", "snow_pine_small", "ice_block_b", "ice_shard_pair"],
    "S": ["frost_flowers", "frosted_tuft", "snow_drift", "ice_floe_bank", "frosted_tuft"],
    "P": ["frozen_log", "ice_arch"],
})

if __name__ == "__main__":
    fails = TG.run_biome("glacier", S, extras, DECOS, MAP_DECOS, HERE,
                         a_only="--a-only" in sys.argv)
    print("SEAM FAILS:", fails)
