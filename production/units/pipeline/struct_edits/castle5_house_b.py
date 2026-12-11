"""Narrow two-storey house: cream ground floor with a door and windows, a half-timbered upper floor (dark frame,
cream panels, windows), a pitched blue roof, and a real balcony on brackets with a railing instead of the floating
annex (both reviewers: reads one storey, flat lid, blank faces, floating balcony)."""
from _common import load, finish, a_frame

m = load("castle5_house_b")
m.grow_up(14)
CREAM, CREAM_D, WHITE, BLUE, BLUE_D, BLUE_L = "#d9cbad", "#cabea2", "#f5f1e9", "#3e7cc9", "#2f63a6", "#649cdf"
WOOD, WOOD_D, GLASS, GOLD, STONE = "#9a6a3c", "#5e3f22", "#ffd27a", "#e9b949", "#958773"
X, Y, Z = m.size
m.carve(0, X - 1, 4, Y - 1, 0, Z - 1)
m.box(9, 26, 4, 16, 9, 26, CREAM)                           # ground floor
m.box(9, 26, 4, 5, 9, 26, CREAM_D)
m.box(8, 27, 17, 17, 8, 27, WOOD_D)                         # jetty beam
m.box(8, 27, 18, 29, 8, 27, CREAM)                          # upper floor: cream panels...
for t in (8, 13, 18, 22, 27):                               # ...in a dark timber frame
    m.box(t, t, 18, 29, 8, 8, WOOD_D); m.box(t, t, 18, 29, 27, 27, WOOD_D)
    m.box(8, 8, 18, 29, t, t, WOOD_D); m.box(27, 27, 18, 29, t, t, WOOD_D)
for y in (18, 29):
    m.box(8, 27, y, y, 8, 8, WOOD_D); m.box(8, 27, y, y, 27, 27, WOOD_D)
    m.box(8, 8, y, y, 8, 27, WOOD_D); m.box(27, 27, y, y, 8, 27, WOOD_D)
m.box(7, 28, 30, 30, 7, 28, WHITE)
a_frame(m, 6, 29, 31, 41, 6, 29, BLUE, hem=BLUE_D, shade=BLUE_L)
for gx in (7, 28):
    for y in range(31, 40):
        half = 11.5 * (1 - (y - 31) / 10.0) - 1
        if half < 1: break
        m.paint(gx, gx, y, y, int(round(17.5 - half)), int(round(17.5 + half)), CREAM)
for (x, z) in ((27, 14), (27, 21), (9, 21)):                # windows: ground floor...
    if x == 27:
        m.box(x, x, 9, 13, z - 1, z + 2, WHITE); m.box(x, x, 10, 12, z, z + 1, GLASS)
    else:
        m.box(x, x, 9, 13, z - 1, z + 2, WHITE); m.box(x, x, 10, 12, z, z + 1, GLASS)
for z in (14, 21):
    m.box(z - 1, z + 2, 9, 13, 26, 26, WHITE); m.box(z, z + 1, 10, 12, 26, 26, GLASS)
for (z0, z1) in ((10, 12), (23, 25)):                       # ...and upper floor, every face
    m.box(8, 8, 21, 25, z0, z1, GLASS); m.box(27, 27, 21, 25, z0, z1, GLASS)
    m.box(z0, z1, 21, 25, 8, 8, GLASS); m.box(z0, z1, 21, 25, 27, 27, GLASS)
m.box(8, 9, 4, 14, 12, 16, WHITE)                           # front door (-x)
m.box(8, 8, 4, 13, 13, 15, WOOD)
m.box(7, 7, 8, 8, 15, 15, GOLD)
m.box(6, 8, 4, 4, 12, 16, STONE)
# balcony on the +z face of the upper floor: deck on two brackets, railing, a door onto it
m.box(13, 22, 18, 18, 28, 31, WOOD)
for x in (13, 22):
    m.box(x, x, 14, 17, 28, 28, WOOD_D); m.box(x, x, 16, 17, 29, 30, WOOD_D)
m.box(13, 22, 21, 21, 31, 31, WOOD_D)
for x in range(13, 23, 3):
    m.box(x, x, 19, 20, 31, 31, WOOD_D)
m.box(13, 13, 19, 21, 28, 31, WOOD_D); m.box(22, 22, 19, 21, 28, 31, WOOD_D)
m.box(16, 19, 19, 25, 27, 27, WOOD)                         # balcony door
finish(m, "castle5_house_b")
