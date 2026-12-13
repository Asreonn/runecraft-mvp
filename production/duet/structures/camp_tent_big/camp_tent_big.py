"""camp_tent_big - big rectangular crimson ridge tent. Footprint 40x32 voxels = 5x4 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(40, 32, 30)
P.earth_pad(g, 0, 0, 40, 32, 1)
X0, X1, Y0, Y1, H = 6, 34, 5, 28, 19
P.ridge_tent(g, X0, X1, Y0, Y1, 1, H, "crimson", ridge="crimson_dark", axis="y")
g.vary("crimson", ["crimson_dark"], cell=(4, 5, 3), seed=4, prob=0.15)
# skirt of cream canvas along the bottom
g.box(X0, Y0, 1, X1, Y1, 3, "canvas")
# front gable: dark doorway with cream flaps pinned open
for i in range(14):
    z = 1 + i
    inset = round(i * 14 / H) + 4
    a, b = X0 + inset, X1 - inset
    if b - a < 2: break
    g.box(a, Y0, z, b, Y0 + 2, z + 1, "timber_dark")
for i in range(12):
    z = 1 + i
    a = X0 + 4 + round(i * 14 / H)
    w = max(1, 5 - i // 3)
    g.box(a - 1, Y0 - 2, z, a - 1 + w, Y0, z + 1, "canvas")
    b = X1 - 4 - round(i * 14 / H)
    g.box(b + 1 - w, Y0 - 2, z, b + 1, Y0, z + 1, "canvas")
# end poles poking out of the ridge, small banner on top
for y in (Y0 - 2, Y1):
    g.box(19, y, 1, 21, y + 2, H + 5, "timber")
g.box(18, Y0 - 3, H + 4, 22, Y1 + 3, H + 5, "timber_dark")
g.box(19, 14, H + 4, 21, 16, H + 10, "timber")
g.box(21, 15, H + 5, 27, 16, H + 9, "crimson"); g.box(25, 15, H + 5, 27, 16, H + 6, None)
# guy ropes and pegs on the visible right side and front-left
for y in (9, 22):
    for k in range(6):
        g.set(X1 + k, y, 7 - k, "rope")
    g.box(X1 + 5, y, 0, X1 + 6, y + 1, 2, "timber_dark")
    for k in range(6):
        g.set(X0 - 1 - k, y, 7 - k, "rope")
# gear by the door
P.crate(g, 34, 2, 1, 4, 4, 4)
P.barrel(g, 1, 1, 1, wood="timber_b", band="iron", h=5)
body = V.grid_to_object(g, "camp_tent_big")
V.finish("camp_tent_big", [body], HERE)
