"""camp_totem - tall tribal war totem of carved faces with horns. Footprint 16x16 voxels = 2x2 m, about 5 m tall."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 16, 42)
# (grid is 3 tiles wide so the horns fit; the base is the central 2x2 tiles)
g.box(4, 0, 0, 20, 16, 3, "stone_dark"); g.box(6, 2, 3, 18, 14, 5, "stone")
g.vary("stone", ["stone_b"], cell=(3, 3, 2), seed=4, prob=0.4)
X0, Y0 = 7, 3                       # 10x10 trunk
blocks = [(5, 15, "timber"), (15, 25, "timber_light"), (25, 34, "timber")]
for z0, z1, m in blocks:
    g.box(X0, Y0, z0, X0 + 10, Y0 + 10, z1, m)
    g.box(X0 - 1, Y0 - 1, z0, X0 + 11, Y0 + 11, z0 + 1, "timber_dark")
def face(z0, m, style):
    zt = z0 + 8
    # brows / headband
    g.box(X0 + 1, Y0 - 1, zt - 1, X0 + 9, Y0, zt, "red_paint")
    g.box(X0 + 10, Y0 + 1, zt - 1, X0 + 11, Y0 + 9, zt, "red_paint")
    # big square eyes (bone with iron pupils), front and right
    for u in (X0 + 1, X0 + 6):
        g.box(u, Y0 - 1, zt - 4, u + 3, Y0, zt - 1, "bone"); g.box(u + 1, Y0 - 1, zt - 3, u + 2, Y0 - 0, zt - 2, "iron")
    for u in (Y0 + 1, Y0 + 6):
        g.box(X0 + 10, u, zt - 4, X0 + 11, u + 3, zt - 1, "bone"); g.box(X0 + 10, u + 1, zt - 3, X0 + 11, u + 2, zt - 2, "iron")
    # nose
    g.box(X0 + 4, Y0 - 2, zt - 5, X0 + 6, Y0, zt - 2, "timber_dark")
    g.box(X0 + 10, Y0 + 4, zt - 5, X0 + 12, Y0 + 6, zt - 2, "timber_dark")
    # mouth with teeth
    g.box(X0 + 1, Y0 - 1, z0, X0 + 9, Y0, z0 + 3, "iron")
    g.box(X0 + 10, Y0 + 1, z0, X0 + 11, Y0 + 9, z0 + 3, "iron")
    for k in range(4):
        u = X0 + 1 + 2 * k
        g.set(u, Y0 - 1, z0 + (2 if style else 0), "bone"); g.set(X0 + 10, Y0 + 1 + 2 * k, z0 + (2 if style else 0), "bone")
        if style:
            g.set(u + 1, Y0 - 1, z0, "bone"); g.set(X0 + 10, Y0 + 2 + 2 * k, z0, "bone")
for (z0, z1, m), st in zip(blocks, (1, 0, 1)):
    face(z0 + 1, m, st)
# cream paint on the middle block cheeks
g.box(X0 - 1, Y0 + 2, 17, X0, Y0 + 8, 20, "canvas")
# top cap and horns
g.box(X0 - 1, Y0 - 1, 34, X0 + 11, Y0 + 11, 36, "red_paint")
g.box(X0 + 2, Y0 + 2, 36, X0 + 8, Y0 + 8, 37, "timber_dark")
for side in (-1, 1):
    x = X0 - 1 if side < 0 else X0 + 10
    hx = [0, 1, 2, 3, 4, 4, 4]
    for k, dx in enumerate(hx):
        xx = x + side * dx
        g.box(xx, Y0 + 4, 32 + k, xx + 1, Y0 + 6, 33 + k + (1 if k < 3 else 0), "bone")
    g.box(x + side * 1, Y0 + 3, 31, x + side * 1 + 1, Y0 + 7, 34, "bone")
body = V.grid_to_object(g, "camp_totem")
V.finish("camp_totem", [body], HERE)
