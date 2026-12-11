"""Stone lookout (variant c): the unexplained gold cube becomes an iron brazier with fire, the black slab a framed
timber door, a ladder climbs the shaft, iron bands and crimson banners tie it to the war-camp kit (both reviewers)."""
from _common import load, finish, cyl, recolor

m = load("camp4_tower_c")
WOOD, WOOD_D, WOOD_L, DARK, RED, RED_D, CREAM, IRON = ("#6f5238", "#5c3c27", "#80593a", "#1c1714", "#a3222b",
                                                       "#8c1c24", "#dbc9a3", "#2e2a28")
EMBER, FIRE, FIRE_L, YEL = "#8c2a14", "#e2672a", "#f29a3a", "#f7d25a"
s = m.vm.solid
floor = max(y for y in range(m.size[1]) if s[:, y, :].sum() >= 1200)      # the full platform slab
m.carve(12, 27, floor + 1, 63, 12, 27)                    # gold cube
m.box(15, 24, floor + 1, floor + 2, 15, 24, IRON)          # brazier
m.box(16, 23, floor + 3, floor + 4, 16, 23, IRON)
m.carve(17, 22, floor + 4, floor + 4, 17, 22)
cyl(m, 19.5, 19.5, 2.8, floor + 4, floor + 5, EMBER)
cyl(m, 19.5, 19.5, 2.6, floor + 6, floor + 8, FIRE)
cyl(m, 19.5, 19.5, 1.8, floor + 9, floor + 11, FIRE_L)
cyl(m, 19.5, 19.5, 1.0, floor + 12, floor + 13, YEL)
recolor(m, 0, 39, 0, floor, 0, 39, "#221c19", WOOD_D, tol=0.12)   # the black slab -> a door leaf...
# ...framed: find the shaft's x faces at mid height and frame a door on the x-max face
xs = [x for x in range(40) if s[x, 20, 20]]
fx = max(xs)
m.box(fx + 1, fx + 1, 3, 18, 15, 15, WOOD); m.box(fx + 1, fx + 1, 3, 18, 24, 24, WOOD)
m.box(fx + 1, fx + 1, 17, 18, 15, 24, WOOD)
m.box(fx, fx, 3, 16, 16, 23, WOOD_D)
m.box(fx + 1, fx + 1, 9, 10, 22, 22, IRON)                 # door ring
for yb in (12, 30):                                         # iron bands round the shaft
    xs2 = [x for x in range(40) if s[x, yb, 20]]
    zs2 = [z for z in range(40) if s[20, yb, z]]
    x0, x1, z0, z1 = min(xs2), max(xs2), min(zs2), max(zs2)
    m.paint(x0, x1, yb, yb + 1, z0, z0, IRON); m.paint(x0, x1, yb, yb + 1, z1, z1, IRON)
    m.paint(x0, x0, yb, yb + 1, z0, z1, IRON); m.paint(x1, x1, yb, yb + 1, z0, z1, IRON)
x0 = min(xs)                                                 # ladder on the opposite face
for z in (16, 23):
    m.box(x0 - 2, x0 - 1, 3, floor, z, z + 1, WOOD_D)
for y in range(6, floor - 1, 4):
    m.box(x0 - 2, x0 - 1, y, y, 18, 22, WOOD_L)
for z in (0, 39):                                           # banners hanging from the battlements
    m.box(14, 25, floor - 12, floor + 6, z, z, RED)
    m.box(14, 25, floor - 12, floor - 12, z, z, RED_D)
    m.paint(17, 22, floor - 6, floor, z, z, CREAM)
finish(m, "camp4_tower_c")
