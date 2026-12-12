"""camp_command_tent - the warlord's command pavilion. Footprint 48x48 voxels = 6x6 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(48, 48, 46)
P.earth_pad(g, 0, 0, 48, 48, 1)
# raised timber floor with front step
g.box(3, 5, 1, 45, 46, 4, "timber_light")
g.vary("timber_light", ["timber_b"], cell=(3, 64, 64), seed=6, prob=0.35, brick=False)
g.box(3, 5, 1, 45, 46, 2, "timber_dark")
g.box(14, 2, 1, 34, 5, 2, "timber_dark"); g.box(14, 3, 2, 34, 5, 3, "timber_light")
X0, X1, Y0, Y1, ZW = 6, 42, 10, 44, 24
# crimson canvas walls on the back and sides; front left open
g.box(X0, Y0, 4, X1, Y1, ZW, "crimson")
g.box(X0 + 1, Y0, 4, X1 - 1, Y1 - 1, ZW, None)
g.vary("crimson", ["crimson_dark"], cell=(4, 4, 4), seed=7, prob=0.15)
g.box(X0, Y0, 4, X1, Y1, 6, "crimson_dark")
g.box(X0, Y0, 4, X0 + 1, Y1, 6, "crimson_dark")
# side wall window flap on the right
g.box(X1 - 1, 22, 12, X1, 32, 19, "timber_dark")
g.box(X1, 21, 18, X1 + 1, 33, 20, "canvas")
# stepped pyramid roof with scalloped valance
for i, (a, z) in enumerate(((-2, ZW), (2, ZW + 2), (6, ZW + 4), (10, ZW + 6), (14, ZW + 8))):
    g.box(X0 + a, Y0 + a, z, X1 - a, Y1 - a, z + 2, "crimson" if i % 2 == 0 else "crimson_dark")
for i in range(X0 - 2, X1 + 2, 6):
    g.box(i, Y0 - 2, ZW - 3, min(X1 + 2, i + 4), Y0 - 1, ZW, "crimson")
for i in range(Y0 - 2, Y1 + 2, 6):
    g.box(X1 + 1, i, ZW - 3, X1 + 2, min(Y1 + 2, i + 4), ZW, "crimson")
g.box(21, 24, ZW + 10, 27, 30, ZW + 12, "iron")              # iron crown spike
g.box(23, 26, ZW + 12, 25, 28, ZW + 16, "iron")
# black iron corner posts with spikes
for x, y in ((X0 - 2, Y0 - 2), (X1 - 1, Y0 - 2), (X1 - 1, Y1 - 1), (X0 - 2, Y1 - 1)):
    g.box(x, y, 1, x + 3, y + 3, ZW + 4, "iron")
    g.box(x + 1, y + 1, ZW + 4, x + 2, y + 2, ZW + 7, "steel")
# canvas flaps tied back beside the opening
for x in (X0 + 1, X1 - 4):
    g.box(x, Y0, 4, x + 3, Y0 + 2, ZW - 1, "canvas")
    g.box(x, Y0 - 1, 12, x + 3, Y0, 13, "rope")
# war map table inside
g.box(17, 22, 4, 31, 32, 10, "timber_dark")
g.box(18, 22, 4, 30, 31, 9, None)
for x, y in ((17, 22), (29, 22), (17, 30), (29, 30)):
    g.box(x, y, 4, x + 2, y + 2, 10, "timber_dark")
g.box(16, 21, 10, 32, 33, 11, "parchment")
g.box(19, 24, 11, 22, 26, 12, "crimson"); g.box(25, 27, 11, 27, 29, 12, "iron")
g.box(23, 23, 11, 24, 30, 12, "royal_dark"); g.box(27, 24, 11, 29, 25, 12, "crimson")
g.box(20, 29, 11, 21, 30, 13, "gold")
# warlord's chair and a weapon stand at the back
g.box(21, 36, 4, 27, 41, 8, "timber"); g.box(21, 39, 8, 27, 41, 18, "timber")
g.box(21, 39, 18, 27, 41, 20, "crimson"); g.box(23, 38, 14, 25, 39, 17, "bone")
P.barrel(g, 9, 37, 4, wood="timber_b", band="iron")
P.crate(g, 34, 36, 4, 5, 5, 5)
# two banners with black skulls flanking the entrance
for x in (4, 41):
    g.box(x, 2, 1, x + 3, 5, 3, "stone_dark")
    g.box(x + 1, 3, 3, x + 2, 4, 36, "timber_dark")
    g.box(x + 1, 3, 36, x + 2, 4, 38, "steel")
    bx0 = x - 3 if x < 20 else x - 2
    P.hanging_banner(g, bx0, bx0 + 7, 2, 16, 34, "crimson", rod="timber_dark")
body = V.grid_to_object(g, "camp_command_tent")
V.finish("camp_command_tent", [body], HERE)
