"""stall_gambler - gambler stall, deep-red and gold canopy, dice, wheel of fortune, mystery chest. Footprint 24x24 = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 30)
P.stall(g, "red_deep", trim="gold", frame="timber", seed=51)
g.vary("red_deep", ["crimson"], cell=(4, 3, 2), seed=3, prob=0.2, brick=False)
for x in (6, 17):                                            # gold pennants on the canopy
    g.box(x, 13, 24, x + 1, 14, 28, "gold"); g.box(x + 1, 13, 26, x + 4, 14, 28, "gold")
# big dice blocks
def die(x, y, z, top_pips):
    g.box(x, y, z, x + 4, y + 4, z + 4, "white_cloth")
    for (u, w) in top_pips:
        g.set(x + u, y + w, z + 4, "iron")
    g.box(x + 1, y, z + 1, x + 3, y + 1, z + 3, "white_cloth")
die(4, 4, 8, [])
g.set(5, 3, 9, "iron"); g.set(6, 3, 10, "iron"); g.set(7, 3, 11, "iron")        # three pips on the front
g.set(5, 4, 12, "iron"); g.set(7, 6, 12, "iron")
g.box(9, 5, 8, 12, 8, 11, "white_cloth"); g.set(10, 4, 9, "red_deep"); g.box(10, 4, 9, 11, 5, 10, "red_deep")
# wheel of fortune standing on the counter, facing front
g.box(15, 6, 8, 17, 7, 12, "timber_dark")
for k, (m) in enumerate(("red_deep", "gold", "royal", "white_cloth")):
    pass
cx, cz, r = 16, 17, 5.5
for u in range(10, 22):
    for z in range(11, 23):
        dx, dz = u + 0.5 - cx, z + 0.5 - cz
        d2 = dx * dx + dz * dz
        if d2 <= r * r:
            if d2 > (r - 1) ** 2:
                m = "gold"
            else:
                q = (dx >= 0) * 1 + (dz >= 0) * 2
                m = ("red_deep", "white_cloth", "royal", "teal")[q]
            g.set(u, 6, z, m)
g.box(15, 5, 16, 17, 6, 18, "gold")
g.box(16, 5, 22, 17, 6, 25, "iron")                         # pointer
# mysterious glowing chest with question marks on the floor at the right
g.box(18, 10, 1, 24, 15, 6, "purple"); g.box(18, 10, 6, 24, 15, 8, "purple_dark")
g.box(18, 10, 5, 24, 15, 6, "orb_purple")
P.stamp(g, "-y", 19, 7, 9, ".##.\n...#\n..#.\n....\n..#.", "gold")
# coin stacks
for x, y, h in ((5, 17, 3), (8, 17, 5), (11, 17, 2), (19, 4, 0)):
    if h: P.coin_stack(g, x, y, 7, h)
P.coin_stack(g, 13, 4, 8, 2)
body = V.grid_to_object(g, "stall_gambler")
V.finish("stall_gambler", [body], HERE)
