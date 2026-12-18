"""castle5 v2 - the player's royal castle. Footprint 56x56 voxels = 7x7 m (7x7 tiles), voxel 0.125 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V

V.reset_scene()
g = V.Grid(56, 56, 66)

# ---- stepped stone base ------------------------------------------------
g.box(0, 0, 0, 56, 56, 2, "cream_dark")
g.box(2, 2, 2, 54, 54, 4, "cream_dark")
g.box(24, 0, 2, 32, 2, 3, "cream_c")              # front steps up to the gate
g.box(24, 0, 0, 32, 1, 2, "cream_c")

# ---- central keep 28x28 ------------------------------------------------
g.box(14, 14, 4, 42, 42, 32, "cream")
g.box(12, 12, 32, 44, 44, 34, "marble")           # cornice
g.box(13, 13, 31, 43, 43, 32, "marble")           # cornice under-step
roof = [(14, 42, 34), (16, 40, 36), (18, 38, 38), (20, 36, 40), (22, 34, 42)]
for a, b, z in roof:
    g.box(a, a, z, b, b, z + 2, "royal")
g.box(24, 24, 44, 32, 32, 46, "gold")             # crystal plinth
g.box(26, 26, 46, 30, 30, 47, "gold")

def arched_window(face, u0, z0, w=4, h=8):
    """Warm window with marble frame + sill on a keep face."""
    if face == "-y":
        y = 14
        g.box(u0 - 1, y - 1, z0 - 1, u0 + w + 1, y, z0 + h + 1, "marble")
        g.box(u0, y - 1, z0, u0 + w, y + 1, z0 + h, None)
        g.box(u0, y, z0, u0 + w, y + 1, z0 + h, "window_warm")
        g.box(u0 - 1, y - 2, z0 - 1, u0 + w + 1, y - 1, z0, "marble")      # sill
        g.box(u0 + 1, y - 1, z0 + h - 1, u0 + w - 1, y, z0 + h, None)      # arch: open top middle
        g.set(u0, y - 1, z0 + h - 1, "marble"); g.set(u0 + w - 1, y - 1, z0 + h - 1, "marble")
    else:  # "+x"
        x = 41
        g.box(x + 1, u0 - 1, z0 - 1, x + 2, u0 + w + 1, z0 + h + 1, "marble")
        g.box(x, u0, z0, x + 2, u0 + w, z0 + h, None)
        g.box(x, u0, z0, x + 1, u0 + w, z0 + h, "window_warm")
        g.box(x + 2, u0 - 1, z0 - 1, x + 3, u0 + w + 1, z0, "marble")
        g.box(x + 1, u0 + 1, z0 + h - 1, x + 2, u0 + w - 1, z0 + h, None)
        g.set(x + 1, u0, z0 + h - 1, "marble"); g.set(x + 1, u0 + w - 1, z0 + h - 1, "marble")

# ---- four corner towers 14x14 centred on the keep corners -----------------
for tx in (7, 35):
    for ty in (7, 35):
        g.box(tx, ty, 4, tx + 14, ty + 14, 28, "cream")
        g.box(tx, ty, 4, tx + 14, ty + 14, 6, "marble")               # foot band
        g.box(tx - 1, ty - 1, 26, tx + 15, ty + 15, 28, "marble")     # upper band
        g.box(tx - 2, ty - 2, 28, tx + 16, ty + 16, 30, "marble")     # cornice
        steps = [(0, 30), (2, 32), (4, 34)]
        for inset, z in steps:
            g.box(tx + inset, ty + inset, z, tx + 14 - inset, ty + 14 - inset, z + 2, "royal")
        g.box(tx + 5, ty + 5, 36, tx + 9, ty + 9, 38, "royal_dark")
        g.box(tx + 6, ty + 6, 38, tx + 8, ty + 8, 42, "gold")           # gold finial
        g.box(tx + 5, ty + 5, 40, tx + 9, ty + 9, 41, "gold")

g.vary("cream", ["cream_b", "cream_c"], cell=(4, 4, 2), seed=3, prob=0.4)
g.vary("royal", ["royal_b"], cell=(4, 4, 2), seed=5, prob=0.3, brick=False)
g.vary("cream_dark", ["cream_b"], cell=(6, 6, 2), seed=7, prob=0.3)

# front of the keep is mostly hidden by the gatehouse: windows high up
arched_window("-y", 16, 20, 4, 8)
arched_window("-y", 36, 20, 4, 8)
arched_window("+x", 22, 14, 4, 9)
arched_window("+x", 30, 14, 4, 9)

# tower slit windows + banners on the outward faces
def banner(face, tx, ty):
    if face == "-y":
        y = ty - 1
        g.box(tx + 5, y, 15, tx + 9, y + 1, 26, "royal")
        g.box(tx + 4, y, 25, tx + 10, y + 1, 26, "gold")              # rod
        g.box(tx + 6, y, 15, tx + 8, y + 1, 16, None)                  # swallow-tail notch
        g.box(tx + 6, y, 19, tx + 8, y + 1, 22, "gold")                # emblem
        g.box(tx + 6, ty, 8, tx + 8, ty + 1, 13, "glass_dark")       # slit below
    elif face == "+y":
        y = ty + 14
        g.box(tx + 5, y, 15, tx + 9, y + 1, 26, "royal")
        g.box(tx + 4, y, 25, tx + 10, y + 1, 26, "gold")
    elif face == "+x":
        x = tx + 14
        g.box(x, ty + 5, 15, x + 1, ty + 9, 26, "royal")
        g.box(x, ty + 4, 25, x + 1, ty + 10, 26, "gold")
        g.box(x, ty + 6, 15, x + 1, ty + 8, 16, None)
        g.box(x, ty + 6, 19, x + 1, ty + 8, 22, "gold")
        g.box(tx + 13, ty + 6, 8, tx + 14, ty + 8, 13, "glass_dark")
    else:
        x = tx - 1
        g.box(x, ty + 5, 15, x + 1, ty + 9, 26, "royal")
        g.box(x, ty + 4, 25, x + 1, ty + 10, 26, "gold")
for tx in (7, 35):
    banner("-y", tx, 7); banner("+y", tx, 35)
for ty in (7, 35):
    banner("+x", 35, ty); banner("-x", 7, ty)

# ---- gatehouse pushed forward between the front towers ---------------------
g.box(19, 5, 4, 37, 15, 24, "cream")
g.vary("cream", ["cream_b", "cream_c"], cell=(4, 4, 2), seed=11, prob=0.4)
g.box(19, 5, 4, 37, 15, 6, "marble")
g.box(18, 4, 24, 38, 15, 26, "marble")
g.box(19, 5, 26, 37, 14, 28, "royal")
g.box(21, 6, 28, 35, 14, 30, "royal")
g.box(23, 7, 30, 33, 14, 32, "royal_dark")
# arched gate: gold frame, opening, recessed plank door
g.box(22, 4, 4, 34, 5, 21, "gold")
g.box(24, 3, 4, 32, 8, 18, None)
g.box(25, 3, 18, 31, 8, 19, None)
g.box(26, 3, 19, 30, 8, 20, None)
g.box(24, 8, 4, 32, 9, 20, "door_wood")
g.vary("door_wood", ["frame_wood"], cell=(2, 64, 64), seed=2, prob=0.5, brick=False)
g.box(27, 7, 10, 29, 8, 12, "gold")                # door ring
g.box(27, 3, 19, 29, 4, 23, "gold")                # keystone
# wall lanterns beside the gate
for x in (19, 35):
    g.box(x, 4, 15, x + 2, 5, 16, "gold")          # bracket
    g.box(x, 2, 12, x + 2, 4, 15, "lantern")
    g.box(x, 2, 15, x + 2, 4, 16, "gold")          # cap

# ---- floating cyan rune crystal (stepped bipyramid) ----------------------
for i, h in enumerate([1, 2, 3, 4, 4, 4, 3, 3, 2, 2, 1]):
    z = 50 + i
    g.box(28 - h, 28 - h, z, 28 + h, 28 + h, z + 1, "crystal_cyan")

# ---- low crenellated rim on the lower step (user 18 Dec: the base read as a bare sand slab) --------
# 2 voxels of wall on the outer band, a merlon on every other pair; the front steps stay open.
g.ring(0, 0, 2, 56, 56, 4, "cream_dark", t=1)
for k in range(0, 56, 4):
    for x0, y0 in ((k, 0), (k, 55), (0, k), (55, k)):
        g.box(x0, y0, 4, x0 + (2 if y0 in (0, 55) else 1), y0 + (1 if y0 in (0, 55) else 2), 5, "cream_dark")
g.box(22, 0, 2, 34, 1, 5, None)
g.box(24, 0, 2, 32, 2, 3, "cream_c")
g.box(24, 0, 0, 32, 1, 2, "cream_c")

# ---- base stone per biome (user 18 Dec: the same sand base stood out on snow and ash) ----------------
# castle5.glb keeps the meadow cream; castle5_<biome>.glb repaint only the base and rim (z < 5).
BASE = {
    "mountain": ("9A988F", "8C8A82", "B2B0A8"),
    "glacier": ("A6B6C6", "98A8B9", "C0CDD9"),
    "canyon": ("BE8C5E", "B07F53", "D4A479"),
    "volcanic": ("56525B", "4B4850", "6E6A73"),
}
NO_RENDER = os.environ.get("DUET_NO_RENDER") == "1"
body = V.grid_to_object(g, "castle5")
V.finish("castle5", [body], HERE, render=not NO_RENDER)
import numpy as np
v0 = g.v.copy()
src = {n: g.mid(n) for n in ("cream_dark", "cream_b", "cream_c")}
for biome, (base, base_b, step) in BASE.items():
    V.reset_scene()
    names = {"cream_dark": f"plinth_{biome}", "cream_b": f"plinth_b_{biome}", "cream_c": f"plinth_step_{biome}"}
    V.PALETTE[names["cream_dark"]] = (base, 0)
    V.PALETTE[names["cream_b"]] = (base_b, 0)
    V.PALETTE[names["cream_c"]] = (step, 0)
    g.v = v0.copy()
    low = np.zeros(g.v.shape, bool)
    low[:, :, :5] = True
    for old, new in names.items():
        mask = (v0 == src[old]) & (low | (old == "cream_dark"))
        g.v[mask] = g.mid(new)
    body = V.grid_to_object(g, f"castle5_{biome}")
    V.finish(f"castle5_{biome}", [body], HERE, render=not NO_RENDER)
