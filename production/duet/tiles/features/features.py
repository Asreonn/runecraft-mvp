"""RuneCraft shared terrain features (TILESET_PROMPTS.md section 6).

Biome-neutral map points: crystal ridges, mana crystal, rune spring, pedestals,
collars, ruined foundations, stone gate (closed/open), sandstone pier, raft,
long rock ridge and a current stone.  Same voxel (0.125 m) as the tiles.

Pivots (base centre, z = 0):
  * land pieces      -> ground (grass) surface
  * stone gate        -> path surface (1 voxel below grass); posts stand on the
                         0.5 m grass margins, the 2 m passage is the path band
  * pier, raft, current stone -> water surface (2 voxels below grass)

Run:  python3 features.py   (needs `pip install bpy`).
Writes GLBs, features_sheet.png, features_demo.png and features_report.txt.
"""
import os, sys, math, random
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "meadow"))
import tilegen as TG
import decolib as D
import voxlib as V
import bpy

TG.add_palette({
    "ft_rock": ("8A8E92", 0), "ft_rock_2": ("7E8286", 0), "ft_rock_3": ("989CA0", 0),
    "ft_dark": ("5E6268", 0), "ft_moss": ("6E9E4A", 0), "ft_moss_2": ("5E8E3E", 0),
    "ft_cream": ("E2D5B4", 0), "ft_cream_2": ("D2C4A2", 0), "ft_cream_3": ("ECE2C6", 0),
    "ft_crys": ("46DCEC", 1.2), "ft_crys_2": ("9AF2FA", 1.2),
    "ft_glow": ("3E9CFF", 1.4), "ft_glow_2": ("6AB8FF", 1.4), "ft_rune": ("7CE4FF", 2.4),
    "ft_bas": ("38363E", 0), "ft_bas_2": ("2E2C34", 0), "ft_bas_3": ("46444C", 0),
    "ft_ember": ("FF8A2A", 2.6), "ft_ember_2": ("FFB648", 2.6),
    "ft_frost": ("9CB2C2", 0), "ft_frost_2": ("8CA4B6", 0), "ft_frost_3": ("B0C4D2", 0),
    "ft_ice": ("BDEBF5", 0.25), "ft_ice_2": ("A2DCEB", 0.25), "ft_ice_3": ("DDF6FB", 0.25),
    "ft_sand": ("D9A86A", 0), "ft_sand_2": ("C8985A", 0), "ft_sand_3": ("E6B87C", 0),
    "ft_wood": ("8C5C36", 0), "ft_wood_2": ("7A4E2C", 0), "ft_wood_3": ("9C6A42", 0),
    "ft_rope": ("CDAE74", 0), "ft_iron": ("4A4E56", 0), "ft_foam": ("F2F7FA", 0),
})

ROCK = ["ft_rock", "ft_rock_2", "ft_rock_3"]
CREAM = ["ft_cream", "ft_cream_2", "ft_cream_3"]
BAS = ["ft_bas", "ft_bas_2", "ft_bas_3"]
FROST = ["ft_frost", "ft_frost_2", "ft_frost_3"]
SAND = ["ft_sand", "ft_sand_2", "ft_sand_3"]
WOOD = ["ft_wood", "ft_wood_2", "ft_wood_3"]
CRYS = ["ft_crys", "ft_crys_2"]
ICE = ["ft_ice", "ft_ice_2"]
CX, CY = D.CX, D.CY


def moss_top(g, mats, rnd, prob=0.45):
    """Moss on the top voxel of columns made of `mats`."""
    ids = [g.mid(m) for m in mats]
    xs, ys = g.v.shape[:2]
    for x in range(xs):
        for y in range(ys):
            col = g.v[x, y]
            nz = col.nonzero()[0]
            if len(nz) and col[nz.max()] in ids and rnd.random() < prob:
                g.v[x, y, nz.max()] = g.mid(rnd.choice(("ft_moss", "ft_moss_2")))


# ------------------------------------------------------------ crystals ----
def crystal_ridge(parts, crystals, seed):
    rnd = random.Random(seed)
    g = D.canvas()
    for dx, dy, w, d, h in parts:
        D.rock_body(g, CX + dx, CY + dy, 0, w, d, h, ROCK, rnd)
    g.vary("ft_rock", ROCK[1:], cell=(3, 3, 2), seed=seed, prob=0.45)
    for dx, dy, z0, w, h, lean in crystals:
        D.crystal(g, CX + dx, CY + dy, z0, w, h, CRYS, lean=lean)
    return D.crop(g, pivot=(CX, CY))


def crystal_ridge_a():
    return crystal_ridge(
        [(-6, 0, 7, 6, 3), (0, 1, 8, 7, 4), (6, -1, 7, 6, 3), (10, 0, 4, 4, 2)],
        [(-5, 0, 2, 3, 6, (-1, 0)), (0, 1, 3, 4, 8, (0, 0)), (5, -1, 2, 3, 5, (1, 0)),
         (2, 3, 3, 2, 3, (0, 1))], seed=11)


def crystal_ridge_b():
    return crystal_ridge(
        [(-4, -2, 7, 6, 3), (2, 1, 8, 7, 5), (6, 5, 5, 5, 2)],
        [(-3, -2, 2, 3, 5, (-1, 0)), (2, 1, 4, 4, 9, (0, 0)), (5, 4, 1, 2, 3, (1, 1))],
        seed=12)


def mana_crystal():
    rnd = random.Random(13)
    g = D.canvas()
    D.rock_body(g, CX, CY, 0, 9, 9, 3, ROCK, rnd)
    D.rock_body(g, CX + 3, CY - 3, 0, 4, 4, 2, ROCK, rnd)
    g.vary("ft_rock", ROCK[1:], cell=(3, 3, 2), seed=13, prob=0.45)
    D.crystal(g, CX, CY, 3, 5, 11, CRYS)
    D.crystal(g, CX - 3, CY + 2, 2, 2, 4, CRYS, lean=(-1, 0))
    D.crystal(g, CX + 3, CY + 2, 2, 2, 3, CRYS, lean=(1, 1))
    # glowing seam at the base of the big crystal
    g.ring(CX - 3, CY - 3, 3, CX + 4, CY + 4, 4, "ft_rune")
    D.cbox(g, CX, CY, 3, 5, 5, 1, "ft_crys")
    return D.crop(g, pivot=(CX, CY))


def rune_spring():
    g = D.canvas()
    x0, y0, x1, y1 = CX - 6, CY - 6, CX + 6, CY + 6
    g.box(x0, y0, 0, x1, y1, 1, "ft_rock_2")                 # floor
    g.ring(x0, y0, 1, x1, y1, 3, "ft_rock", t=2)            # basin wall
    D.knock(g, x0, y0, 1, x1, y1, 3, 1)
    g.box(x0 + 2, y0 + 2, 1, x1 - 2, y1 - 2, 2, "ft_glow")   # water
    for x, y in ((CX - 1, CY), (CX + 1, CY + 1), (CX, CY - 2)):
        g.set(x, y, 1, "ft_glow_2")
    # rune marks on the rim: centre of each side
    for x, y in ((CX - 1, y0), (CX, y0), (CX - 1, y1 - 1), (CX, y1 - 1),
                 (x0, CY - 1), (x0, CY), (x1 - 1, CY - 1), (x1 - 1, CY)):
        g.set(x, y, 2, "ft_rune")
    g.vary("ft_rock", ROCK[1:], cell=(3, 3, 2), seed=14, prob=0.45)
    # spout stone
    g.box(CX - 2, y1, 0, CX + 2, y1 + 2, 5, "ft_rock_3")
    g.set(CX - 1, y1, 4, "ft_rune")
    g.set(CX, y1, 4, "ft_rune")
    return D.crop(g, pivot=(CX, CY))


# ----------------------------------------------------------- pedestals ----
def basalt_pedestal():
    g = D.canvas()
    D.cbox(g, CX, CY, 0, 10, 10, 1, "ft_bas_2")
    for dx, dy, h in ((-2, -2, 6), (1, -2, 7), (-2, 1, 7), (1, 1, 6)):
        g.box(CX + dx, CY + dy, 1, CX + dx + 3, CY + dy + 3, 1 + h, "ft_bas")
    g.vary("ft_bas", BAS[1:], cell=(3, 3, 2), seed=21, prob=0.5)
    D.cbox(g, CX, CY, 8, 9, 9, 1, "ft_bas_3")
    g.set(CX - 4, CY + 4, 8, None)
    g.set(CX + 4, CY - 4, 8, None)
    return D.crop(g, pivot=(CX, CY))


def frost_pedestal():
    g = D.canvas()
    D.cbox(g, CX, CY, 0, 10, 10, 2, "ft_frost_2")
    x0, y0, x1, y1 = D.cbox(g, CX, CY, 2, 7, 7, 5, "ft_frost")
    D.knock(g, x0, y0, 2, x1, y1, 7, 1)
    g.vary("ft_frost", FROST[1:], cell=(3, 3, 2), seed=22, prob=0.5)
    D.cbox(g, CX, CY, 7, 9, 9, 1, "ft_frost_3")
    D.cbox(g, CX, CY, 8, 8, 8, 1, "ft_ice_3")                 # snow-ice cap
    # icicles hanging off the cap edge
    for x, y, h in ((CX - 4, CY - 2, 2), (CX - 4, CY + 2, 1), (CX + 2, CY - 5, 2),
                    (CX - 1, CY - 5, 1), (CX + 4, CY + 1, 2)):
        g.box(x, y, 7 - h, x + 1, y + 1, 7, "ft_ice")
    return D.crop(g, pivot=(CX, CY))


def collar(stone, ring, seed, ember=True):
    rnd = random.Random(seed)
    g = D.canvas()
    D.rock_body(g, CX, CY, 0, 6, 6, 6, stone, rnd)
    g.vary(stone[0], stone[1:], cell=(2, 2, 2), seed=seed, prob=0.5)
    n = 10
    for i in range(n):
        a = 2 * math.pi * i / n + rnd.uniform(-0.15, 0.15)
        x = CX + int(round(7 * math.cos(a)))
        y = CY + int(round(7 * math.sin(a)))
        if ember:
            w = rnd.choice((1, 2, 2))
            D.cbox(g, x, y, 0, w, w, 1, "ft_bas_2")
            D.cbox(g, x, y, 1, w, w, 1, rnd.choice(("ft_ember", "ft_ember_2")))
        else:
            h = rnd.choice((3, 4, 5, 6))
            D.cbox(g, x, y, 0, 2, 2, h - 2, rnd.choice(ICE))
            D.cbox(g, x, y, h - 2, 1, 1, 2, "ft_ice_3")
    if ember:
        for x, y in ((CX - 1, CY - 3), (CX + 3, CY), (CX - 3, CY + 1)):
            g.set(x, y, 0, "ft_ember")
    return D.crop(g, pivot=(CX, CY))


def ember_collar():
    return collar(BAS, None, 23, ember=True)


def frost_collar():
    return collar(FROST, None, 24, ember=False)


# ------------------------------------------------------------- ruins ------
def ruin(walls, rubble, seed):
    """walls: (x0, y0, x1, y1, heights per segment of 3) relative to centre."""
    rnd = random.Random(seed)
    g = D.canvas()
    for x0, y0, x1, y1, hs in walls:
        horiz = (x1 - x0) >= (y1 - y0)
        L = (x1 - x0) if horiz else (y1 - y0)
        for k in range(0, L, 3):
            h = hs[(k // 3) % len(hs)]
            if h <= 0:
                continue
            if horiz:
                g.box(CX + x0 + k, CY + y0, 0, CX + x0 + min(k + 3, L), CY + y1, h, "ft_cream")
            else:
                g.box(CX + x0, CY + y0 + k, 0, CX + x1, CY + y0 + min(k + 3, L), h, "ft_cream")
    g.vary("ft_cream", CREAM[1:], cell=(3, 2, 1), seed=seed, prob=0.5)
    for dx, dy, w, h in rubble:
        D.cbox(g, CX + dx, CY + dy, 0, w, w, h, rnd.choice(CREAM))
    moss_top(g, CREAM, rnd, prob=0.4)
    # a little moss climbing the bottom course
    ids = [g.mid(m) for m in CREAM]
    for x in range(g.v.shape[0]):
        for y in range(g.v.shape[1]):
            if g.v[x, y, 0] in ids and rnd.random() < 0.18:
                g.v[x, y, 0] = g.mid("ft_moss_2")
    return D.crop(g, pivot=(CX, CY))


def ruined_foundation_a():          # L-corner
    return ruin([(-9, -9, 9, -7, [5, 6, 4, 3, 2, 1]), (-9, -7, -7, 9, [6, 5, 3, 4, 2, 0])],
                [(2, -4, 2, 1), (-4, 4, 2, 2), (5, 1, 1, 1)], seed=31)


def ruined_foundation_b():          # U with a doorway gap
    return ruin([(-8, -8, 8, -6, [3, 4, 0, 0, 4, 3]), (-8, -6, -6, 8, [4, 3, 2, 1, 0]),
                 (6, -6, 8, 8, [2, 3, 3, 1, 0])],
                [(0, 2, 2, 1), (-2, -4, 1, 1), (3, 5, 2, 2)], seed=32)


def ruined_foundation_c():          # broken square floor outline
    return ruin([(-8, -8, 8, -6, [2, 3, 1, 0, 2, 1]), (-8, 6, 8, 8, [1, 2, 0, 3, 2, 2]),
                 (-8, -6, -6, 6, [2, 1, 0, 2]), (6, -6, 8, 6, [3, 2, 2, 0])],
                [(-1, 0, 3, 1), (2, -2, 2, 1), (-3, 3, 1, 1)], seed=33)


# -------------------------------------------------------------- gate ------
GATE_W = TG.W          # 2 m passage = path band
POST = 3


def stone_gate(opened):
    g = D.canvas()
    half = GATE_W // 2
    xl0, xl1 = CX - half - POST, CX - half          # left post
    xr0, xr1 = CX + half, CX + half + POST          # right post
    y0, y1 = CY - 2, CY + 2
    H = 15
    for a, b in ((xl0, xl1), (xr0, xr1)):
        g.box(a - 1, y0 - 1, 0, b + 1, y1 + 1, 2, "ft_rock_2")   # plinth
        g.box(a, y0, 2, b, y1, H, "ft_rock")
        g.box(a - 1, y0 - 1, H, b + 1, y1 + 1, H + 1, "ft_rock_3")
    g.vary("ft_rock", ROCK[1:], cell=(3, 2, 2), seed=41, prob=0.5)
    # lintel with a glowing rune
    g.box(xl0 - 1, y0, H + 1, xr1 + 1, y1, H + 4, "ft_rock_2")
    D.knock(g, xl0 - 1, y0, H + 1, xr1 + 1, y1, H + 4, 1)
    for x in (CX - 2, CX - 1, CX, CX + 1):
        g.set(x, y0, H + 2, "ft_rune")
    g.set(CX - 1, y0, H + 3, "ft_rune")
    g.set(CX, y0, H + 3, "ft_rune")
    # doors: two wooden leaves with iron bands, hinged on the posts
    leaf = half
    dh = H - 2
    if not opened:
        for a, b in ((xl1, CX), (CX, xr0)):
            g.box(a, CY - 1, 0, b, CY + 1, dh, "ft_wood")
            for z in (2, dh - 3):
                g.box(a, CY - 1, z, b, CY + 1, z + 1, "ft_iron")
        g.vary("ft_wood", WOOD[1:], cell=(2, 2, 3), seed=42, prob=0.4)
        g.box(CX - 1, CY - 2, 5, CX + 1, CY - 1, 7, "ft_iron")     # ring pull
    else:
        # swung 90 degrees, standing against the inside of each post
        for x in (xl1, xr0 - 2):
            g.box(x, CY + 2, 0, x + 2, CY + 2 + leaf, dh, "ft_wood")
            for z in (2, dh - 3):
                g.box(x, CY + 2, z, x + 2, CY + 2 + leaf, z + 1, "ft_iron")
        g.vary("ft_wood", WOOD[1:], cell=(2, 2, 3), seed=42, prob=0.4)
    return D.crop(g, pivot=(CX, CY))


def stone_gate_closed():
    return stone_gate(False)


def stone_gate_open():
    return stone_gate(True)


# ---------------------------------------------------------- water side ---
def sandstone_pier():
    """Deck top is 1 voxel above the grass; land end at -y, water end at +y."""
    g = D.canvas()
    w, L = 8, 14
    x0, y0 = CX - w // 2, CY - L // 2
    for x, y in ((x0, y0 + 5), (x0 + w - 2, y0 + 5), (x0, y0 + L - 2), (x0 + w - 2, y0 + L - 2)):
        g.box(x, y, 0, x + 2, y + 2, 2, "ft_sand_2")             # piers in the water
    g.box(x0, y0, 2, x0 + w, y0 + L, 3, "ft_sand")                 # deck
    for y in range(y0, y0 + L, 3):                                 # slab joints
        g.box(x0, y, 2, x0 + w, y + 1, 3, "ft_sand_3" if (y // 3) % 2 else "ft_sand_2")
    g.box(x0 - 1, y0 + L - 1, 2, x0 + w + 1, y0 + L, 4, "ft_sand_2")   # kerb at the end
    for x in (x0, x0 + w - 1):
        g.box(x, y0 + L - 4, 3, x + 1, y0 + L - 3, 5, "ft_sand_3")     # bollards
        g.set(x, y0 + L - 4, 4, "ft_rope")
    return D.crop(g, pivot=(CX, CY))


def wooden_raft():
    rnd = random.Random(51)
    g = D.canvas()
    w, L = 9, 11
    x0, y0 = CX - w // 2, CY - L // 2
    # foam ring on the water around it
    for x in range(x0 - 2, x0 + w + 2):
        for y in range(y0 - 2, y0 + L + 2):
            inside = x0 <= x < x0 + w and y0 <= y < y0 + L
            if not inside and rnd.random() < (0.75 if y >= y0 + L else 0.45):
                g.set(x, y, 0, "ft_foam")
    for i, x in enumerate(range(x0, x0 + w)):                    # logs along y
        g.box(x, y0, 0, x + 1, y0 + L, 2, WOOD[i % 3])
        g.set(x, y0 + (i % 2), 1, "ft_wood_3")
    for y in (y0 + 2, y0 + L - 3):                                 # cross battens
        g.box(x0, y, 2, x0 + w, y + 1, 3, "ft_wood_2")
        g.set(x0, y, 2, "ft_rope")
        g.set(x0 + w - 1, y, 2, "ft_rope")
    g.box(x0 + 2, y0 + 4, 2, x0 + 4, y0 + 6, 3, "ft_rope")          # coil of rope
    return D.crop(g, pivot=(CX, CY))


def rock_ridge_long():
    rnd = random.Random(61)
    g = D.canvas()
    for dx, dy, w, d, h in ((-9, 0, 5, 5, 3), (-4, 1, 6, 6, 5), (2, 0, 7, 6, 7),
                            (7, -1, 5, 5, 4), (11, 0, 4, 4, 2)):
        D.rock_body(g, CX + dx, CY + dy, 0, w, d, h, ROCK, rnd)
    g.vary("ft_rock", ROCK[1:], cell=(3, 3, 2), seed=61, prob=0.45)
    moss_top(g, ROCK, rnd, prob=0.35)
    return D.crop(g, pivot=(CX, CY))


def current_stone():
    """Rock in a river; water flows +y.  Pivot at the water surface."""
    rnd = random.Random(71)
    g = D.canvas()
    for x in range(CX - 6, CX + 7):
        for y in range(CY - 5, CY + 11):
            r = math.hypot((x - CX) / 6.0, (y - CY) / (5.0 if y < CY else 10.0))
            if r < 1.0 and rnd.random() < (0.9 if r < 0.75 else 0.5):
                g.set(x, y, 0, "ft_foam")
    D.rock_body(g, CX, CY, 0, 6, 5, 4, ROCK, rnd, chip=True)
    D.rock_body(g, CX + 2, CY + 2, 0, 3, 3, 2, ROCK, rnd, chip=False)
    g.vary("ft_rock", ROCK[1:], cell=(2, 2, 2), seed=71, prob=0.45)
    g.box(CX - 3, CY - 3, 0, CX + 3, CY - 2, 1, "ft_foam")           # bow wave
    return D.crop(g, pivot=(CX, CY))


FEATURES = [
    ("crystal_ridge_a", crystal_ridge_a), ("crystal_ridge_b", crystal_ridge_b),
    ("mana_crystal", mana_crystal), ("rune_spring", rune_spring),
    ("basalt_pedestal", basalt_pedestal), ("frost_pedestal", frost_pedestal),
    ("ember_collar", ember_collar), ("frost_collar", frost_collar),
    ("ruined_foundation_a", ruined_foundation_a), ("ruined_foundation_b", ruined_foundation_b),
    ("ruined_foundation_c", ruined_foundation_c), ("rock_ridge_long", rock_ridge_long),
    ("stone_gate_closed", stone_gate_closed), ("stone_gate_open", stone_gate_open),
    ("sandstone_pier", sandstone_pier), ("wooden_raft", wooden_raft),
    ("current_stone", current_stone),
]

# demo: 3x2 meadow tiles.  (feature, tile i, tile j, dx, dy, rot, z offset in voxels)
DEMO_TILES = {(0, 0): ("grass", 0), (1, 0): ("path_straight", 0), (2, 0): ("grass_b", 0),
              (0, 1): ("river_straight", 1), (1, 1): ("river_straight", 1),
              (2, 1): ("river_straight", 1)}
DEMO = [("stone_gate_open", 1, 0, 0, 0.1, 0, -1),
        ("mana_crystal", 0, 0, -0.7, 0.6, 0, 0), ("ruined_foundation_a", 2, 0, 0.1, 0.1, 0, 0),
        ("rune_spring", 0, 0, 0.55, -0.75, 0, 0), ("wooden_raft", 1, 1, -0.8, 0.1, 1, -2),
        ("current_stone", 2, 1, 0.1, 0.1, 3, -2), ("sandstone_pier", 1, 1, 0.5, -0.65, 0, -2)]


def main():
    sys.path.insert(0, os.path.join(os.path.dirname(HERE), "meadow"))
    import meadow as M
    lines = []

    def log(s):
        print(s)
        lines.append(s)

    V.reset_scene()
    objs = {}
    grids = {}
    for name, fn in FEATURES:
        g, pv = fn()
        grids[name] = (g, pv)
        o = V.grid_to_object(g, f"feat_{name}", pivot_xy=pv)
        objs[name] = o
        TG.export_piece(o, os.path.join(HERE, f"feat_{name}.glb"))
        log(f"[feat_{name}] tris={TG.stats(o)} size={g.v.shape[0]*V.VOXEL:.2f}x"
            f"{g.v.shape[1]*V.VOXEL:.2f}x{g.v.shape[2]*V.VOXEL:.2f} m")
    names = [n for n, _ in FEATURES]
    if "--demo-only" in sys.argv:
        names = []
    pos = TG.sheet_layout([objs[n] for n in names], 4) if names else []
    labels = []
    for p, n in zip(pos, names):
        objs[n].location = p
        labels.append((objs[n], n))
    if names:
        TG.render_scene(os.path.join(HERE, "features_sheet.png"), list(objs.values()),
                        width=2000, samples=48, labels=labels, label_font=18)
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)

    # demo on meadow tiles
    V.reset_scene()
    mo = []
    for (i, j), (kind, k) in DEMO_TILES.items():
        t, _ = TG.make_tile(M.S, kind, seed=500 + i * 7 + j)
        M.extras(t)
        o = V.grid_to_object(t.g, f"demo_{i}_{j}", pivot_xy=(TG.N / 2, TG.N / 2, TG.SLAB))
        o.location = ((i - 1) * TG.TILE_M, (j - 0.5) * TG.TILE_M, 0)
        o.rotation_euler = (0, 0, k * math.pi / 2)
        mo.append(o)
    for name, i, j, dx, dy, rk, dz in DEMO:
        g, pv = grids[name]
        o = V.grid_to_object(g, f"d_{name}", pivot_xy=pv)
        o.location = ((i - 1) * TG.TILE_M + dx, (j - 0.5) * TG.TILE_M + dy, dz * V.VOXEL)
        o.rotation_euler = (0, 0, rk * math.pi / 2)
        mo.append(o)
    TG.render_scene(os.path.join(HERE, "features_demo.png"), mo, width=2000, samples=48)
    with open(os.path.join(HERE, "features_report.txt"), "w") as f:
        f.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
