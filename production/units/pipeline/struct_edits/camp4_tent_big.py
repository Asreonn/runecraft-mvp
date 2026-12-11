"""Big red war tent: the stepped 'cake' terraces become a real A-frame (both reviewers: ziggurat, no door, no gables)."""
from _common import load, finish, a_frame

m = load("camp4_tent_big")
RED, RED_L, RED_D = "#a3222b", "#bf3138", "#8c1c24"
CREAM, CREAM_D = "#dbc9a3", "#c9b48c"
WOOD, WOOD_D, IRON, DARK = "#6f5238", "#5c442f", "#3a3533", "#1c1714"
m.carve(0, 47, 3, 47, 0, 39)                       # old terraces, black belt, door slab and flat ridge plank
a_frame(m, 5, 42, 3, 40, 1, 38, RED, hem=RED_D, shade=RED_L)
# gable ends: cream canvas triangles set 1 voxel inside the red edge, outlined by the red roof
for gx in (5, 42):
    for y in range(4, 38):
        t = (y - 3) / 37.0
        half = 18.0 * (1.0 - t) - 1.0
        if half < 1:
            break
        m.paint(gx, gx, y, y, int(round(19.5 - half)), int(round(19.5 + half)), CREAM)
# front door (x = 5 side): a dark opening with two cream flaps folded back
m.carve(5, 11, 3, 20, 15, 24)
m.box(12, 12, 3, 20, 15, 24, DARK)
m.box(3, 5, 3, 19, 12, 14, CREAM_D)
m.box(3, 5, 3, 19, 25, 27, CREAM_D)
m.box(3, 3, 20, 22, 13, 26, RED_D)                 # flap tie bar
# ridge pole poking out at both gables, and two upright poles under it
m.box(1, 46, 40, 42, 18, 21, WOOD_D)
m.box(44, 46, 3, 42, 18, 21, WOOD)
# iron stakes at the four base corners
for x in (1, 45):
    for z in (1, 37):
        m.box(x, x + 1, 3, 6, z, z + 1, IRON)
finish(m, "camp4_tent_big")
