"""Street lamp in the castle palette: cream stone post with a gold band, a gold-framed lantern with a glowing warm
core, a stepped royal-blue cap with a gold finial (both reviewers: solid cream block, chimney cap, wrong palette)."""
from _common import load, finish

m = load("castle5_lamp")
m.grow_up(4)
CREAM, CREAM_D, GOLD, BLUE, BLUE_D, GLOW, CORE, STONE = ("#e4dac3", "#cabea2", "#e9b949", "#3e7cc9", "#2f63a6",
                                                         "#ffd27a", "#fff2ae", "#958773")
X, Y, Z = m.size
m.carve(0, X - 1, 4, Y - 1, 0, Z - 1)
m.box(1, 6, 0, 3, 1, 6, "#665949")                          # close the hollow plinth under the post
m.box(2, 5, 4, 19, 2, 5, CREAM)                             # post
m.box(2, 5, 4, 5, 2, 5, CREAM_D)
m.box(1, 6, 12, 12, 1, 6, GOLD)
m.box(1, 6, 20, 20, 1, 6, GOLD)                             # lantern floor
m.box(1, 6, 21, 28, 1, 6, GLOW)                             # glass
m.box(2, 5, 22, 27, 2, 5, CORE)
for x in (1, 6):                                            # gold frame corners
    for z in (1, 6):
        m.box(x, x, 21, 28, z, z, GOLD)
m.box(0, 7, 29, 30, 0, 7, BLUE_D)                           # stepped blue cap
m.box(1, 6, 31, 32, 1, 6, BLUE)
m.box(2, 5, 33, 34, 2, 5, BLUE_D)
m.box(3, 4, 35, 37, 3, 4, GOLD)
finish(m, "castle5_lamp")
