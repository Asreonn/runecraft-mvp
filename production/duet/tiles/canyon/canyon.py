"""RuneCraft canyon biome: ground tiles (A), decorations (B), test map.
Run:  python3 canyon.py   (needs `pip install bpy`)."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import tilegen as TG
import decolib as D

TG.add_palette({
    # ground patches only 30 % of the old tone step: no repeating blobs at map zoom (user 18 Dec)
    "cn_patch": ("EAAC66", 0), "cn_patch_2": ("E5A45E", 0),
    "cn_sand": ("E8A862", 0), "cn_sand_2": ("DE9C56", 0), "cn_sand_3": ("F0B470", 0),
    # side of a raised tile: hanging sand, sandstone bands darkening downwards, pale stones (14 Dec)
    "cn_fringe": ("D8944E", 0), "cn_earth": ("E39A5E", 0), "cn_earth_2": ("D4834F", 0),
    "cn_earth_3": ("C46F42", 0), "cn_earth_4": ("B05E3A", 0), "cn_foot": ("9C5034", 0),
    "cn_stone_lt": ("F0C08A", 0), "cn_root": ("A0703F", 0),
    "cn_soil": ("B8693E", 0), "cn_soil_2": ("A65C36", 0),
    "cn_rock": ("7A4630", 0),
    "cn_pack": ("EBCB98", 0), "cn_pack_2": ("E2C08A", 0), "cn_pack_3": ("F2D6A8", 0),
    "cn_stone": ("EED4A6", 0), "cn_stone_2": ("E4C894", 0), "cn_stone_3": ("F6DEB4", 0),
    "cn_stone_4": ("C9A472", 0),
    "cn_water": ("36BFB0", 0), "cn_water_2": ("44CABC", 0), "cn_foam": ("CFF6EE", 0),
    "cn_bank": ("F2D49C", 0), "cn_bank_2": ("E8C88E", 0),
    "cn_band": ("C8643A", 0), "cn_band_2": ("E08A50", 0), "cn_band_3": ("F0C08A", 0),
    "cn_band_4": ("B05434", 0),
    "cn_slab": ("E6C690", 0), "cn_slab_2": ("D4B07A", 0), "cn_slab_3": ("C49E6A", 0),
    "cn_cact": ("5FB04E", 0), "cn_cact_2": ("4E9A40", 0), "cn_cact_fl": ("FFB05A", 0),
    "cn_palm": ("A07446", 0), "cn_palm_2": ("8A6238", 0),
    "cn_frond": ("5AAE4A", 0), "cn_frond_lt": ("78C25E", 0), "cn_frond_dk": ("3E8A38", 0),
    "cn_scrub": ("9AA25A", 0), "cn_scrub_2": ("8A924E", 0), "cn_scrub_lt": ("AEB46A", 0),
    "cn_scrub_dk": ("767C40", 0),
    "cn_reed": ("6FA845", 0), "cn_cattail": ("8A5A32", 0), "cn_lily": ("4E9C3C", 0),
    "cn_fl_orange": ("F0A050", 0), "cn_fl_cream": ("F6E2B8", 0), "cn_fl_yel": ("F7D550", 0), "cn_tuft": ("D8C07A", 0),
    "cn_crack": ("C99258", 0),
})

S = {
    "top": ["cn_sand"],
    "cozy": {"tone2": "cn_patch", "tone3": "cn_patch_2"},
    "soil": ["cn_soil", "cn_soil_2"], "bottom": "cn_rock",
    "path": ["cn_pack", "cn_pack_2", "cn_pack_3"],
    "pave": ["cn_stone", "cn_stone_2", "cn_stone_3", "cn_stone_4"],
    "water": ["cn_water", "cn_water_2"], "foam": "cn_foam",
    "bank": ["cn_bank", "cn_bank_2"],
    "cliff": ["cn_earth"], "cliff_style": "earth",
    "earth": {"fringe": ["cn_fringe", "cn_sand_2"],
              "bands": [(0.25, "cn_earth"), (0.5, "cn_earth_2"), (0.75, "cn_earth_3"), (1.0, "cn_earth_4")],
              "foot": "cn_foot", "root": "cn_root", "root_p": 0.03,
              "stone": ["cn_stone_lt", "cn_stone_4"]},
    "drip": None, "stair": ["cn_slab"],
}
BRIDGE = {"slab": ["cn_slab", "cn_slab_2", "cn_slab_3"]}
ROCK = ["cn_band", "cn_band_2", "cn_band_4"]
BANDS = ["cn_band", "cn_band_2", "cn_band_3", "cn_band_2", "cn_band_4"]


def extras(t):
    """Calm sand: one main tone, soft patches from the tile itself, one small spot of orange and
    cream desert flowers on grass_b. Cracks stay on the paths only."""
    k = t.kind
    if k == "grass_b":
        t.accents(["cn_fl_orange", "cn_fl_cream", "cn_fl_orange"])
    if k.startswith("path"):
        t.cracks("cn_stone_4", 2, kind="path", length=(3, 5))
    if k == "pond":
        t.patches("cn_lily", 3, kind="water", wmin=2, wmax=2, margin=2)
    if k == "bridge":
        TG.bridge_deck(t, "slab", BRIDGE)


FROND = {"base": "cn_frond", "light": "cn_frond_lt", "dark": "cn_frond_dk"}
SCRUB = {"base": "cn_scrub", "alt": "cn_scrub_2", "light": "cn_scrub_lt", "dark": "cn_scrub_dk"}
CACT = ["cn_cact", "cn_cact_2"]


def hoodoo(levels, seed):
    g, pv = D.spire(ROCK, levels, seed)
    D.banded(g, BANDS)
    return g, pv


def mesa(parts, seed):
    g, pv = D.crag(ROCK, parts, seed)
    D.banded(g, BANDS)
    return g, pv


def cactus_cluster():
    g = D.canvas()
    for dx, dy, h in ((0, 0, 9), (-3, 2, 6), (3, -2, 5)):
        D.cbox(g, D.CX + dx, D.CY + dy, 0, 2, 2, h, "cn_cact")
        D.cbox(g, D.CX + dx, D.CY + dy, h, 1, 1, 1, "cn_cact_fl")
    g.vary("cn_cact", ["cn_cact_2"], cell=(1, 1, 2), seed=4, prob=0.4)
    return D.crop(g)


DECOS = [
    ("cactus_arms", lambda: D.cactus(CACT, h=14, flower="cn_cact_fl")),
    ("cactus_cluster", cactus_cluster),
    ("cactus_single", lambda: D.cactus(CACT, h=9, arms=((1, 4, 3, 2),), flower="cn_cact_fl")),
    ("palm", lambda: D.palm(["cn_palm", "cn_palm_2"], FROND, 5, h=18)),
    ("hoodoo_big", lambda: hoodoo([(7, 7, 5), (6, 6, 6), (5, 5, 5), (7, 7, 2), (4, 4, 3)], 6)),
    ("hoodoo_small", lambda: hoodoo([(5, 5, 4), (4, 4, 4), (6, 6, 2)], 7)),
    ("mesa_rock_a", lambda: mesa([(0, 0, 12, 10, 8), (4, 3, 7, 6, 5)], 8)),
    ("mesa_rock_b", lambda: mesa([(0, 0, 9, 9, 10), (-4, 2, 6, 6, 6)], 9)),
    ("rock_arch", lambda: D.arch(ROCK, span=10, h=12, w=4, d=5, seed=10, band=BANDS)),
    ("sandstone_slab_a", lambda: D.stones(["cn_slab", "cn_slab_2"], [(0, 0, 9, 6, 2)], 11)),
    ("sandstone_slab_b", lambda: D.stones(["cn_slab", "cn_slab_2"], [(-2, 0, 6, 5, 3), (3, 1, 4, 4, 2)],
                                          12)),
    ("stone_pair", lambda: D.stones(ROCK, [(-2, 0, 3, 3, 3), (2, 1, 3, 2, 2)], 13)),
    ("scrub_a", lambda: D.bush(SCRUB, [(0, 0, 0, 6, 5, 3), (1, 0, 3, 3, 3, 2)], 14)),
    ("scrub_b", lambda: D.bush(SCRUB, [(-2, 0, 0, 4, 4, 3), (2, 1, 0, 4, 4, 2)], 15)),
    ("oasis_reeds", lambda: D.reeds("cn_reed", "cn_cattail", 7, 2, 4, 8, 16)),
    ("desert_flowers", lambda: D.flowers(["cn_fl_orange", "cn_fl_orange"], "cn_fl_yel", "cn_cact_2",
                                         [(-2, 0, 3), (2, 1, 4)])),
    ("dry_tuft", lambda: D.tufts(["cn_tuft", "cn_scrub_lt", "cn_tuft"], 7, 2, 3, 17)),
]

MAP_DECOS = TG.auto_map_decos({
    "L": ["palm", "hoodoo_big", "mesa_rock_a", "palm", "cactus_arms", "mesa_rock_b"],
    "M": ["cactus_cluster", "hoodoo_small", "scrub_a", "cactus_single", "sandstone_slab_b",
          "scrub_b", "cactus_arms", "stone_pair", "scrub_a"],
    "S": ["desert_flowers", "dry_tuft", "stone_pair", "oasis_reeds", "dry_tuft", "sandstone_slab_a"],
    "P": ["rock_arch", "sandstone_slab_a"],
})

if __name__ == "__main__":
    fails = TG.run_biome("canyon", S, extras, DECOS, MAP_DECOS, HERE,
                         a_only="--a-only" in sys.argv)
    print("SEAM FAILS:", fails)
