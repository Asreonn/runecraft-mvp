"""caravan3 - travelling merchant caravan: covered wagon with side awning stall. Footprint 40x32 = 5x4 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(40, 32, 30)
g.box(0, 0, 0, 40, 32, 1, "grass")
g.vary("grass", ["grass_dark"], cell=(5, 5, 1), seed=2, prob=0.35, brick=False)
g.box(0, 12, 0, 40, 22, 1, "earth")                          # dirt track
X0, X1, Y0, Y1 = 7, 33, 12, 24
# wagon bed
g.box(X0, Y0, 6, X1, Y1, 11, "timber_light")
g.vary("timber_light", ["timber_b"], cell=(64, 2, 64), seed=3, prob=0.4, brick=False)
g.box(X0, Y0, 6, X1, Y1, 7, "timber_dark")
g.box(X0, Y0, 10, X1, Y1, 11, "timber_dark")
# wheels (axis y) with iron rims and hubs
for x in (11, 28):
    for a0, a1 in ((Y0 - 2, Y0), (Y1, Y1 + 2)):
        g.wheel("y", a0, a1, x, 6, 5.5, "timber")
        g.wheel("y", a0, a1, x, 6, 6, "iron", hole=5.2)
        g.box(x - 1, a0 - (1 if a0 < Y0 else 0), 5, x + 1, a1 + (1 if a0 >= Y0 else 0), 7, "iron")
g.box(X0 + 2, Y0, 4, X1 - 2, Y1, 6, "timber_dark")          # chassis
# rounded-blocky canvas cover
for (a, b, z0, z1) in ((Y0, Y1, 11, 16), (Y0 + 1, Y1 - 1, 16, 19), (Y0 + 2, Y1 - 2, 19, 21), (Y0 + 4, Y1 - 4, 21, 22)):
    g.box(X0 + 2, a, z0, X1 - 2, b, z1, "canvas")
for x in (X0 + 2, 19, X1 - 3):                               # wooden hoops
    for (a, b, z0, z1) in ((Y0, Y1, 11, 16), (Y0 + 1, Y1 - 1, 16, 19), (Y0 + 2, Y1 - 2, 19, 21), (Y0 + 4, Y1 - 4, 21, 22)):
        g.box(x, a - 1 if z0 == 11 else a, z0, x + 1, b + 1 if z0 == 11 else b, z1, "timber_light")
g.box(X0 + 2, Y0 + 3, 11, X0 + 3, Y1 - 3, 19, "cave_dark")   # dark opening at the front end
# shafts out to the left
for y in (Y0 + 2, Y1 - 3):
    g.box(0, y, 7, X0, y + 1, 8, "timber")
g.box(1, Y0 + 2, 7, 2, Y1 - 2, 8, "timber")
# crates and barrels tied on the back
P.crate(g, X1 - 1, Y0 + 1, 7, 5, 5, 5); P.crate(g, X1 - 1, Y0 + 6, 7, 5, 5, 6, wood="timber_b")
P.barrel(g, X1 - 2, Y0 + 2, 12, wood="walnut", band="iron", h=5)
g.box(X1 + 3, Y0 + 1, 9, X1 + 4, Y0 + 11, 10, "rope")
# colourful side awning as a stall over the front side
AY0, AY1 = 3, Y0
for x0, x1, m in ((X0 + 3, X0 + 10, "royal"), (X0 + 10, X0 + 17, "ochre"), (X0 + 17, X0 + 24, "teal")):
    P.slope_canopy(g, x0, x1, AY0, AY1, 15, 18, m, trim="gold", valance=True)
for x in (X0 + 3, X0 + 22):
    g.box(x, AY0, 1, x + 2, AY0 + 2, 15, "timber")
# little table of goods under the awning
g.box(X0 + 6, 5, 1, X0 + 20, 9, 6, "timber_b"); g.box(X0 + 5, 4, 6, X0 + 21, 9, 7, "timber_light")
for i, m in enumerate(("rune_orange", "gold", "crystal_cyan", "crimson", "rune_green")):
    g.box(X0 + 6 + 3 * i, 5, 7, X0 + 8 + 3 * i, 7, 9, m)
P.lantern_hang(g, X0 + 23, AY0 + 1, 15, glow="lantern", cap="iron")
body = V.grid_to_object(g, "caravan3")
V.finish("caravan3", [body], HERE)
