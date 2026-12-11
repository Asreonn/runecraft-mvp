"""Small town house: taller walls, a pitched blue tile roof instead of the flat stepped slab under a wide white cornice,
lit windows on every face, a framed door with a step, a flower box (both reviewers: shrine/altar box, no windows)."""
from _common import load, finish, a_frame

m = load("castle5_house_a")
m.grow_up(4)
CREAM, CREAM_D, WHITE, BLUE, BLUE_D, BLUE_L = "#d9cbad", "#cabea2", "#f5f1e9", "#3e7cc9", "#2f63a6", "#649cdf"
WOOD, WOOD_D, GLASS, GOLD, STONE, RED, GREEN = "#9a6a3c", "#6b4a2a", "#ffd27a", "#e9b949", "#958773", "#d8574f", "#5fa35a"
X, Y, Z = m.size
m.carve(0, X - 1, 20, Y - 1, 0, Z - 1)
m.box(8, 27, 4, 23, 8, 27, CREAM)                          # taller walls
m.box(8, 27, 4, 5, 8, 27, CREAM_D)
m.box(7, 28, 24, 24, 7, 28, WHITE)                          # slim cornice
a_frame(m, 6, 29, 25, 37, 6, 29, BLUE, hem=BLUE_D, shade=BLUE_L)
for gx in (7, 28):                                          # cream gable ends
    for y in range(25, 36):
        half = 11.5 * (1 - (y - 25) / 12.0) - 1
        if half < 1: break
        m.paint(gx, gx, y, y, int(round(17.5 - half)), int(round(17.5 + half)), CREAM)
m.box(22, 25, 28, 41, 21, 24, STONE)                        # chimney through the roof
m.box(21, 26, 41, 41, 20, 25, CREAM_D)


def window(face, a, y0):
    """2-wide lit window with a cream frame on a wall face; a = position along the face."""
    if face in ("x0", "x1"):
        x = 8 if face == "x0" else 27
        m.box(x, x, y0 - 1, y0 + 4, a - 1, a + 2, WHITE)
        m.box(x, x, y0, y0 + 3, a, a + 1, GLASS)
    else:
        z = 8 if face == "z0" else 27
        m.box(a - 1, a + 2, y0 - 1, y0 + 4, z, z, WHITE)
        m.box(a, a + 1, y0, y0 + 3, z, z, GLASS)


for face in ("x1", "z0", "z1"):
    window(face, 12, 12); window(face, 22, 12)
window("x0", 22, 12)
m.box(7, 8, 4, 16, 11, 16, WHITE)                           # door frame (front, -x)
m.box(7, 7, 4, 15, 12, 15, WOOD_D)
m.box(6, 6, 9, 9, 14, 14, GOLD)                             # knob
m.box(5, 7, 4, 4, 11, 16, STONE)                            # step
m.box(6, 7, 10, 11, 20, 25, WOOD)                           # flower box under the front window
m.box(6, 6, 12, 12, 20, 25, GREEN); m.box(6, 6, 12, 12, 21, 21, RED); m.box(6, 6, 12, 12, 24, 24, RED)
finish(m, "castle5_house_a")
