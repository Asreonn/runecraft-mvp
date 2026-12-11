"""Camp fire: a low log pile in a stone ring with a layered flame, a black pot hanging from a timber tripod over it,
two short log benches on opposite sides facing the fire (both reviewers: torch pillar, stray pot, fence rails).
This piece has no plank, so it is rebuilt from the ground (g = ground row)."""
from _common import load, finish, cyl

m = load("camp4_fire")
m.grow_up(18)
STONE, STONE_D, WOOD, WOOD_D, EMBER, FIRE, FIRE_L, YEL, POT, RIM, DIRT = ("#7c6e5b", "#5d5245", "#6f5238", "#5c442f",
    "#8c2a14", "#e2672a", "#f29a3a", "#f7d25a", "#1c1714", "#3a3533", "#6b543c")
X, Y, Z = m.size
m.carve(0, X - 1, 0, Y - 1, 0, Z - 1)
g = 0
cx, cz = 21.5, 17.5
cyl(m, cx, cz, 9.0, g, g, DIRT)                       # trodden earth
cyl(m, cx, cz, 8.5, g, g + 2, STONE, r_in=6.0)        # stone ring
for dx, dz in [(-8, 0), (7, 1), (0, -8), (1, 7), (-5, -6), (5, 5)]:
    m.box(int(cx + dx) - 1, int(cx + dx), g + 2, g + 3, int(cz + dz) - 1, int(cz + dz), STONE_D)
m.box(16, 27, g + 1, g + 2, 16, 18, WOOD_D)           # crossed logs
m.box(20, 22, g + 1, g + 2, 12, 23, WOOD)
cyl(m, cx, cz, 4.0, g + 3, g + 3, EMBER)              # embers, then the layered flame
cyl(m, cx, cz, 3.6, g + 4, g + 6, FIRE)
cyl(m, cx, cz, 2.6, g + 7, g + 9, FIRE_L)
cyl(m, cx, cz, 1.6, g + 10, g + 11, YEL)
for (x, z) in [(13, 10), (29, 10), (21, 26)]:         # tripod legs (2 thick) leaning in to the apex
    for y in range(g, g + 20):
        t = (y - g) / 19.0
        px = int(round(x + (cx - 1 - x) * t)); pz = int(round(z + (cz - 1 - z) * t))
        m.box(px, px + 1, y, y + 1, pz, pz + 1, WOOD_D)
m.box(21, 21, g + 15, g + 20, 17, 17, POT)            # chain
cyl(m, cx, cz, 3.0, g + 13, g + 15, POT)              # the pot over the flame
cyl(m, cx, cz, 3.2, g + 15, g + 15, RIM)
for bz in (1, 31):                                    # log benches on opposite sides, facing the fire
    m.box(13, 30, g, g + 2, bz, bz + 3, WOOD)
    m.box(13, 30, g + 3, g + 3, bz, bz + 3, WOOD_D)
finish(m, "camp4_fire")
