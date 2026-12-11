"""Prisoner cage: thick near-black square bars with gaps you can see through, a timber frame, an open bar lattice
roof, a padlocked door on the front, straw inside (both reviewers: solid panels, no door, sealed lid)."""
from _common import load, finish

m = load("camp4_cage")
BAR, WOOD, WOOD_D, STRAW, GOLD, IRON = "#231c19", "#6f5238", "#5c442f", "#b89a5a", "#d8a83a", "#3a3533"
m.carve(0, 23, 3, 39, 0, 23)
m.box(1, 22, 3, 5, 1, 22, WOOD_D)                    # floor frame
m.box(3, 20, 6, 6, 3, 20, STRAW)                     # straw
m.box(6, 9, 7, 7, 12, 15, STRAW)
m.box(1, 22, 30, 32, 1, 22, WOOD_D)                  # top frame
for x in (1, 20):
    for z in (1, 20):
        m.box(x, x + 2, 6, 29, z, z + 2, WOOD_D)     # corner posts
for t in range(5, 19, 4):                             # bars on all four sides (2x2, 2 apart)
    m.box(1, 2, 6, 29, t, t + 1, BAR); m.box(21, 22, 6, 29, t, t + 1, BAR)
    m.box(t, t + 1, 6, 29, 1, 2, BAR); m.box(t, t + 1, 6, 29, 21, 22, BAR)
for t in range(5, 19, 4):                             # open roof lattice
    m.box(1, 22, 33, 33, t, t + 1, BAR)
    m.box(t, t + 1, 33, 33, 1, 22, BAR)
# front door (x = 0 side): a heavier barred panel standing 1 voxel proud, hinges and a gold padlock
m.box(0, 0, 7, 27, 7, 16, WOOD)
m.carve(0, 0, 9, 25, 9, 14)
for z in (9, 12):
    m.box(0, 0, 9, 25, z, z + 1, BAR)
m.box(0, 0, 16, 17, 9, 14, BAR)
m.box(0, 0, 10, 11, 17, 17, IRON); m.box(0, 0, 22, 23, 17, 17, IRON)   # hinges (door edge)
m.box(0, 0, 15, 18, 5, 6, GOLD)                      # padlock on the latch side
m.box(11, 12, 26, 32, 11, 12, IRON)                  # hanging chain
finish(m, "camp4_cage")
