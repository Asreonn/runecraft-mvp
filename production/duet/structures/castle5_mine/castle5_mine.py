"""castle5_mine - treasury-mine wing of the royal castle. Footprint 40x32 voxels = 5x4 m, voxel 0.125 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(40, 32, 44)
ZE = 20
g.box(0, 0, 0, 40, 32, 2, "cream_dark")
g.vary("cream_dark", ["cream_b"], cell=(5, 5, 2), seed=4, prob=0.3)

# building
X0, X1, Y0, Y1 = 3, 29, 9, 30
g.box(X0, Y0, 2, X1, Y1, ZE, "cream")
g.box(X0, Y0, 2, X1, Y1, 4, "cream_dark")
g.vary("cream", ["cream_b", "cream_c"], cell=(4, 4, 2), seed=21, prob=0.4)
for x, y in ((X0, Y0), (X1 - 1, Y0), (X1 - 1, Y1 - 1)):
    for k, z in enumerate(range(4, ZE, 3)):
        g.box(x, y, z, x + 1, y + 1, z + 2, "marble")
        if k % 2 == 0:
            g.box(x - (1 if x == X1 - 1 else -1) * 0, y, z, x + 1, y + 1, z + 2, "marble")
g.box(X0 - 1, Y0 - 1, ZE - 2, X1 + 1, Y1 + 1, ZE, "marble")
# stepped hipped royal-blue roof
for i, (a, z) in enumerate([(0, ZE), (2, ZE + 2), (4, ZE + 4), (6, ZE + 6), (8, ZE + 8)]):
    g.box(X0 - 1 + a, Y0 - 1 + a, z, X1 + 1 - a, Y1 + 1 - a, z + 2, "royal" if i < 4 else "royal_dark")
g.vary("royal", ["royal_b"], cell=(4, 4, 2), seed=5, prob=0.3, brick=False)
# gold ridge ornaments
for x in (13, 17):
    g.box(x, 18, ZE + 10, x + 2, 20, ZE + 12, "gold")

# mine entrance: timber-framed arch into darkness
g.box(9, Y0, 2, 23, Y0 + 7, 16, "cave_dark")          # dark lining of the tunnel
g.box(9, Y0 - 1, 2, 23, Y0, 17, "cream_dark")
g.box(10, Y0 - 1, 2, 22, Y0 + 5, 13, None)
g.box(11, Y0 - 1, 13, 21, Y0 + 5, 14, None)
g.box(13, Y0 - 1, 14, 19, Y0 + 5, 15, None)
g.box(10, Y0 + 5, 2, 22, Y0 + 6, 15, "cave_dark")
g.box(10, Y0 + 1, 2, 22, Y0 + 5, 3, "cave_dark")
for x in (8, 22):
    g.box(x, Y0 - 3, 2, x + 2, Y0, 16, "timber")
g.box(8, Y0 - 3, 14, 24, Y0 - 1, 17, "timber_dark")
g.box(10, Y0 - 3, 12, 12, Y0 - 1, 14, "timber")
g.box(20, Y0 - 3, 12, 22, Y0 - 1, 14, "timber")
# gold pick sign above
g.box(14, Y0 - 4, 17, 18, Y0 - 3, 19, "gold")
# lanterns on the posts
for x in (6, 25):
    g.box(x, Y0 - 3, 10, x + 1 + 0, Y0 - 2, 11, "iron")
for x in (5, 25):
    g.box(x, Y0 - 4, 7, x + 2, Y0 - 2, 10, "lantern")
    g.box(x, Y0 - 4, 10, x + 2, Y0 - 2, 11, "iron")

# rails and sleepers out of the mine
for y in range(0, Y0 + 1, 3):
    g.box(10, y, 2, 22, y + 2, 3, "timber_dark")
for x in (12, 19):
    g.box(x, 0, 3, x + 1, Y0 + 3, 4, "rail")
# mine cart full of cyan crystals and gold
cx0, cy0 = 0, 1
g.box(cx0 + 1, cy0, 4, cx0 + 11, cy0 + 7, 11, "walnut")
g.box(cx0 + 1, cy0, 3, cx0 + 11, cy0 + 7, 4, "iron")
g.box(cx0, cy0, 10, cx0 + 12, cy0 + 7, 11, "steel")
g.box(cx0 + 1, cy0 - 1, 10, cx0 + 11, cy0, 11, "steel")
g.box(cx0 + 2, cy0 - 1, 4, cx0 + 4, cy0, 10, "steel")
g.box(cx0 + 8, cy0 - 1, 4, cx0 + 10, cy0, 10, "steel")
for y in (cy0 + 1, cy0 + 5):
    pass
for x in (cx0 + 2, cx0 + 8):
    g.wheel("y", cy0 - 1, cy0, x + 1, 3, 2.2, "iron")
g.box(cx0 + 2, cy0 + 1, 11, cx0 + 10, cy0 + 6, 12, "gold")
g.box(cx0 + 3, cy0 + 2, 13, cx0 + 6, cy0 + 5, 18, "crystal_cyan")
g.box(cx0 + 6, cy0 + 3, 13, cx0 + 8, cy0 + 5, 16, "crystal_cyan")
g.box(cx0 + 2, cy0 + 4, 13, cx0 + 4, cy0 + 6, 15, "crystal_cyan")
for x, y in ((cx0 + 8, cy0 + 1), (cx0 + 9, cy0 + 4), (cx0 + 2, cy0 + 1)):
    g.box(x, y, 13, x + 2, y + 2, 14, "gold")
# gold nugget pile beside the rails
g.box(23, 2, 2, 28, 6, 3, "gold"); g.box(24, 3, 3, 27, 5, 4, "gold")
g.box(25, 3, 4, 26, 4, 6, "crystal_cyan")

# timber crane / winch on the right side
CX, CY = 32, 18
g.box(CX - 1, CY - 1, 2, CX + 5, CY + 5, 3, "stone_dark")
g.box(CX, CY, 3, CX + 4, CY + 4, 34, "timber")
g.vary("timber", ["timber_b", "timber_c"], cell=(1, 1, 6), seed=4, prob=0.4)
g.box(CX - 1, CY - 1, 34, CX + 5, CY + 5, 35, "iron")
g.box(CX, 4, 30, CX + 4, CY + 4, 34, "timber_dark")              # jib to the front
for k in range(9):                                                 # brace
    g.box(CX + 1, CY - 2 - k, 20 + k, CX + 3, CY - k, 21 + k, "timber_dark")
g.box(CX + 1, 5, 18, CX + 2, 6, 30, "rope")                        # rope + bucket
g.box(CX - 1, 3, 13, CX + 4, 8, 18, "walnut")
g.box(CX - 1, 3, 17, CX + 4, 8, 18, "iron")
g.box(CX, 4, 17, CX + 3, 7, 19, "gold")
g.wheel("x", CX + 4, CX + 6, CY + 2, 8, 4, "timber_dark", hub="iron")   # winch drum
g.box(CX + 6, CY + 1, 4, CX + 7, CY + 3, 9, "iron")

body = V.grid_to_object(g, "castle5_mine")
V.finish("castle5_mine", [body], HERE)
