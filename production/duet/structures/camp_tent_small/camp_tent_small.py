"""camp_tent_small - small two-person cream ridge tent with crimson trim. Footprint 24x24 voxels = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 18)
P.earth_pad(g, 0, 0, 24, 24, 1)
X0, X1, Y0, Y1, H = 4, 20, 7, 22, 12
P.ridge_tent(g, X0, X1, Y0, Y1, 1, H, "canvas", ridge="crimson", axis="y")
g.box(X0, Y0, 1, X1, Y1, 2, "crimson")                    # crimson hem
for i in range(9):                                         # dark open flap
    inset = round(i * 8 / H) + 3
    a, b = X0 + inset, X1 - inset
    if b - a < 2: break
    g.box(a, Y0, 1 + i, b, Y0 + 2, 2 + i, "timber_dark")
for y in (Y0 - 1, Y1):
    g.box(11, y, 1, 13, y + 1, H + 1, "timber_dark")
# bedroll and crate in front of the flap
g.box(5, 1, 1, 13, 5, 3, "crimson_dark"); g.box(5, 1, 3, 13, 4, 4, "crimson_dark")
g.box(7, 1, 1, 8, 5, 4, "rope"); g.box(10, 1, 1, 11, 5, 4, "rope")
P.crate(g, 15, 1, 1, 5, 5, 5)
g.box(16, 2, 6, 19, 4, 7, "walnut")                       # mug-ish bundle on crate
body = V.grid_to_object(g, "camp_tent_small")
V.finish("camp_tent_small", [body], HERE)
