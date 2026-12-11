"""Small cream tent: stacked cream/red slabs become a cream A-frame with red hem and door trim, a dark doorway, a
ridge pole and the bedroll in front (both reviewers)."""
from _common import load, finish, a_frame

m = load("camp4_tent_small")
CREAM, CREAM_L, CREAM_D = "#c9b48c", "#dbc9a3", "#b5a07a"
RED, RED_D = "#a3222b", "#8c1c24"
WOOD, WOOD_D, DARK, IRON = "#6f5238", "#5c442f", "#1c1714", "#3a3533"
m.carve(0, 39, 3, 35, 0, 31)
a_frame(m, 5, 34, 3, 28, 4, 27, CREAM, hem=RED, shade=CREAM_L)
for gx in (5, 34):                                   # gables a shade darker than the slopes
    for y in range(4, 27):
        half = 12.0 * (1.0 - (y - 3) / 25.0) - 1.0
        if half < 1:
            break
        m.paint(gx, gx, y, y, int(round(15.5 - half)), int(round(15.5 + half)), CREAM_D)
m.carve(5, 9, 3, 13, 13, 18)                          # doorway at the front gable (x = 5)
m.box(10, 10, 3, 13, 13, 18, DARK)
m.box(5, 5, 14, 15, 12, 19, RED)                      # red door trim
m.box(5, 5, 3, 13, 12, 12, RED)
m.box(5, 5, 3, 13, 19, 19, RED)
m.box(2, 37, 28, 29, 14, 17, WOOD_D)                  # ridge pole, poking out of both gables
m.box(35, 37, 3, 28, 14, 17, WOOD)                    # back pole
m.box(0, 3, 3, 4, 10, 21, CREAM_L)                    # bedroll on the base plank in front of the door
m.box(0, 3, 3, 4, 13, 13, RED_D)
m.box(0, 3, 3, 4, 18, 18, RED_D)
for x in (1, 37):
    for z in (2, 28):
        m.box(x, x + 1, 3, 5, z, z + 1, IRON)
finish(m, "camp4_tent_small")
