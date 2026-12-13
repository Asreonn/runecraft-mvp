"""castle5_temple - temple wing of the royal castle. Footprint 40x32 voxels = 5x4 m, voxel 0.125 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(40, 32, 52)
ZE = 22                                   # eave height

# plinth, marble portico floor, three marble steps
g.box(2, 2, 0, 38, 32, 2, "cream_dark")
g.vary("cream_dark", ["cream_b"], cell=(5, 5, 2), seed=4, prob=0.3)
g.box(4, 2, 2, 36, 11, 3, "marble")
g.box(12, 0, 0, 28, 1, 1, "marble")
g.box(12, 1, 0, 28, 2, 2, "marble")
g.box(12, 2, 0, 28, 3, 3, "marble")

# hall
g.box(6, 11, 2, 34, 30, ZE, "cream")
g.box(6, 11, 2, 34, 30, 4, "cream_dark")
g.vary("cream", ["cream_b", "cream_c"], cell=(4, 4, 2), seed=12, prob=0.4)
g.box(5, 10, ZE - 2, 35, 31, ZE, "marble")           # cornice band

# stepped gable roof, ridge front-to-back, pediment over the portico
RY0, RY1 = 2, 32
top = ZE
for i in range(9):
    a, b = 3 + 3 * i, 37 - 3 * i
    z = ZE + 2 * i
    if b - a <= 4:
        g.box(a, RY0, z, b, RY1, z + 2, "royal_dark")
        top = z + 2
        break
    g.box(a, RY0, z, b, RY1, z + 2, "royal")
    g.box(a + 2, RY0, z, b - 2, RY0 + 1, z + 2, "marble")   # pediment face
    top = z + 2
g.vary("royal", ["royal_b"], cell=(2, 3, 2), seed=6, prob=0.3, brick=True)
g.box(3, RY0, ZE - 1, 37, RY0 + 9, ZE, "marble")          # architrave over the columns
g.box(3, RY0 - 1, ZE - 1, 37, RY0, ZE + 1, "marble")      # front lip

# gold sun disc on the pediment
SUN = """
...#...
.#####.
.#####.
#######
.#####.
.#####.
...#...
"""
P.stamp(g, "-y", 17, ZE + 8, RY0 - 1, SUN, "gold")
# gold acroteria at the eaves and ridge front
for x in (3, 35):
    g.box(x, RY0 - 1, ZE + 1, x + 2, RY0 + 1, ZE + 3, "gold")

# marble columns with base and capital
for x in (6, 12, 25, 31):
    g.box(x, 4, 3, x + 3, 7, ZE - 1, "marble")
    g.box(x - 1, 3, 3, x + 4, 8, 4, "marble")
    g.box(x - 1, 3, ZE - 3, x + 4, 8, ZE - 1, "marble")
    g.box(x + 1, 4, 5, x + 2, 5, ZE - 3, "cream_c")        # flute shadow line

# doorway: arched opening, warm light inside
g.box(15, 10, 2, 25, 11, 17, "marble")
g.box(16, 10, 3, 24, 14, 15, None)
g.box(17, 10, 15, 23, 14, 16, None)
g.box(18, 10, 16, 22, 14, 17, None)
g.box(16, 14, 3, 24, 15, 17, "holy_glow")
g.box(16, 10, 2, 24, 14, 3, "marble")
g.box(19, 10, 17, 21, 11, 19, "gold")                     # keystone

# tall windows on the side (+x) with marble frames
for y0 in (15, 23):
    g.box(34, y0 - 1, 7, 35, y0 + 4, 18, "marble")
    g.box(33, y0, 8, 35, y0 + 3, 17, None)
    g.box(33, y0, 8, 34, y0 + 3, 17, "window_warm")
    g.box(34, y0, 16, 35, y0 + 3, 17, "marble")
    g.box(35, y0 - 1, 7, 36, y0 + 4, 8, "marble")

# small blue banners either side of the door
for x in (8, 29):
    g.box(x, 10, 7, x + 3, 11, 17, "royal")
    g.box(x - 1, 10, 16, x + 4, 11, 17, "gold")
    g.box(x + 1, 10, 7, x + 2, 11, 8, None)
    g.box(x + 1, 10, 11, x + 2, 11, 13, "gold")

# eternal flame bowl on the ridge
c = 20
ry = 17
g.box(c - 2, ry - 2, top, c + 2, ry + 2, top + 1, "gold")
g.box(c - 3, ry - 3, top + 1, c + 3, ry + 3, top + 3, "gold")
g.box(c - 2, ry - 2, top + 2, c + 2, ry + 2, top + 3, "fire")
g.box(c - 2, ry - 2, top + 3, c + 2, ry + 2, top + 5, "fire")
g.box(c - 1, ry - 2, top + 5, c + 2, ry + 1, top + 7, "fire")
g.box(c - 1, ry - 1, top + 7, c + 1, ry + 1, top + 9, "fire_yellow")

body = V.grid_to_object(g, "castle5_temple")
V.finish("castle5_temple", [body], HERE)
