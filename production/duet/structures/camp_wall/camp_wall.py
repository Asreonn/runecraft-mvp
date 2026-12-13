"""camp_wall - straight war-camp log palisade segment. Footprint 32x12 voxels = 4x1.5 m.
Logs run edge to edge along x so segments tile seamlessly."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(32, 12, 36)
rnd = P.rng(3)
# packed-earth berm
g.box(0, 0, 0, 32, 12, 2, "earth")
g.box(0, 2, 2, 32, 10, 4, "earth_dark")
g.vary("earth", ["earth_dark"], cell=(5, 5, 2), seed=5, prob=0.3, brick=False)
mats = ("timber", "timber_b", "timber_c")
for i in range(0, 32, 4):
    h = 26 + rnd.randint(0, 5)
    P.log_post(g, i, 4, 2, h, mats[(i // 4) % 3], w=4)
# iron bands across the front and back
for z in (9, 21):
    g.box(0, 3, z, 32, 9, z + 2, "iron")
# crimson cloth tied on one log
g.box(17, 3, 14, 22, 4, 26, "crimson")
g.box(18, 3, 14, 21, 4, 15, None)
g.box(16, 3, 25, 23, 4, 27, "rope")
# back props
for x in (3, 19):
    for k in range(7):
        g.box(x, 8 + (k // 2), 4 + 2 * k, x + 2, 9 + (k // 2), 6 + 2 * k, "timber_dark")
body = V.grid_to_object(g, "camp_wall")
V.finish("camp_wall", [body], HERE)
