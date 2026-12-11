"""Tower architect stall (reviews: the blueprint is a thick bright-cyan tray that reads as water, blank rear, litter).
- The blue tray (x34..42 y13..21 z14..31) becomes a low drawing table with a white blueprint sheet on top: blue border,
  a blue tower drawing (walls, crenellations, door).
- Rear cloth sign in the slate awning colour with a white tower emblem; litter removed (stallkit)."""
from _common import load, finish, drop_floating
from stallkit import rear_sign, specks, join_awning

m = load("stall_tower_architect")
PAPER, INK, WOOD = "#f8f0df", "#3e7cc9", "#9a6a3c"
m.carve(34, 42, 17, 21, 14, 31)
m.box(35, 41, 13, 15, 15, 30, WOOD)
m.box(34, 42, 16, 16, 14, 31, PAPER)
m.paint(34, 42, 16, 16, 14, 14, INK)
m.paint(34, 42, 16, 16, 31, 31, INK)
m.paint(34, 34, 16, 16, 14, 31, INK)
m.paint(42, 42, 16, 16, 14, 31, INK)
# tower drawing seen from above (x = height axis of the drawing)
m.paint(36, 40, 16, 16, 18, 18, INK)
m.paint(36, 40, 16, 16, 27, 27, INK)
m.paint(36, 36, 16, 16, 18, 27, INK)
for z in (18, 21, 24, 27):
    m.paint(35, 35, 16, 16, z, z + 1 if z < 27 else z, INK)
m.paint(39, 40, 16, 16, 22, 23, INK)


def tower(p):
    p(10, 23, 31, 40, "#f8f0df")
    for z in (31, 35, 39):
        p(24, 25, z, z + 1, "#f8f0df")
    p(10, 14, 34, 37, "#3f3d4d")
    p(18, 19, 33, 34, "#3f3d4d")
    p(18, 19, 37, 38, "#3f3d4d")


rear_sign(m, "#7b7a8d", "#3f3d4d", tower)
specks(m)
join_awning(m)
drop_floating(m, 8)               # loose platform-edge bits
finish(m, "stall_tower_architect")
