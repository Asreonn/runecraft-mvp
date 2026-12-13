"""castle5_house_b - taller narrow castle-town house, two storeys. Footprint 24x32 = 3x4 m, voxel 0.125 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 32, 52)
X0, X1, Y0, Y1 = 3, 21, 8, 28
Z1, ZW = 15, 28                 # floor line, wall top

g.box(1, 5, 0, 23, 30, 2, "cream_dark")
g.vary("cream_dark", ["cream_b"], cell=(5, 5, 2), seed=4, prob=0.3)
g.box(9, 0, 0, 12, 2, 1, "cream_c"); g.box(11, 2, 0, 14, 4, 1, "cream_c")

# ground floor stone, upper floor stone with timber framing
g.box(X0, Y0, 2, X1, Y1, ZW, "cream")
g.box(X0, Y0, 2, X1, Y1, 4, "cream_dark")
g.vary("cream", ["cream_b", "cream_c"], cell=(4, 4, 2), seed=17, prob=0.4)
for x, y in ((X0, Y0), (X1 - 1, Y0), (X1 - 1, Y1 - 1), (X0, Y1 - 1)):
    for k, z in enumerate(range(4, Z1, 3)):
        g.box(x, y, z, x + 1, y + 1, z + 2, "marble")
# jettied upper floor: 1 voxel proud, timber frame
g.box(X0 - 1, Y0 - 1, Z1, X1 + 1, Y1 + 1, ZW, "cream_c")
g.box(X0 - 1, Y0 - 1, Z1, X1 + 1, Y1 + 1, Z1 + 1, "frame_wood")
g.box(X0 - 1, Y0 - 1, ZW - 1, X1 + 1, Y1 + 1, ZW, "frame_wood")
for x in (X0 - 1, X0 + 5, X1 - 6, X1):                       # front posts
    g.box(x, Y0 - 1, Z1, x + 1, Y0, ZW, "frame_wood")
for y in (Y0 - 1, Y0 + 6, Y0 + 13, Y1):                        # side posts
    g.box(X1, y, Z1, X1 + 1, y + 1, ZW, "frame_wood")
for k in range(6):                                            # side braces
    g.set(X1, Y0 + 1 + k, Z1 + 2 + 2 * k, "frame_wood"); g.set(X1, Y0 + 1 + k, Z1 + 3 + 2 * k, "frame_wood")
    g.set(X1, Y1 - 2 - k, Z1 + 2 + 2 * k, "frame_wood"); g.set(X1, Y1 - 2 - k, Z1 + 3 + 2 * k, "frame_wood")

# roof: ridge runs left-right, long slopes front and back, gable ends at the sides
for i in range(16):
    z = ZW + i
    a, b = Y0 - 3 + i, Y1 + 3 - i
    if b - a <= 4:
        g.box(0, a, z, 24, b, z + 1, "royal_dark")
        break
    g.box(X0, a + 2, z, X1, b - 2, z + 1, "cream_c")
    g.box(1, a, z, 23, a + 2, z + 1, "royal")
    g.box(1, b - 2, z, 23, b, z + 1, "royal")
g.vary("royal", ["royal_b"], cell=(3, 2, 1), seed=6, prob=0.3)
for i in range(14):                                           # gable bargeboards
    a, b = Y0 - 1 + i, Y1 + 1 - i
    if b - a <= 4: break
    for x in (X0 - 1, X1):
        g.set(x, a + 1, ZW + i, "frame_wood"); g.set(x, b - 2, ZW + i, "frame_wood")
# gable window on the right side
g.box(X1, 16, ZW + 2, X1 + 1, 20, ZW + 7, "marble")
g.box(X1 - 1, 17, ZW + 3, X1 + 1, 19, ZW + 6, "window_warm")
# dormer-free chimney on the left
g.box(4, 20, 30, 8, 24, 46, "cream")
g.box(3, 19, 46, 9, 25, 47, "chimney_top")
g.box(4, 20, 47, 8, 24, 48, "chimney_top"); g.box(5, 21, 47, 7, 23, 48, None)

def win(face, u0, z0, w=4, h=5, frame="marble"):
    if face == "-y":
        y = Y0 if z0 < Z1 else Y0 - 1
        g.box(u0 - 1, y - 1, z0 - 1, u0 + w + 1, y, z0 + h + 1, frame)
        g.box(u0, y - 1, z0, u0 + w, y + 1, z0 + h, None)
        g.box(u0, y, z0, u0 + w, y + 1, z0 + h, "window_warm")
        g.box(u0 + w // 2, y, z0, u0 + w // 2 + 1, y + 1, z0 + h, "frame_wood")
        g.box(u0 - 1, y - 2, z0 - 1, u0 + w + 1, y - 1, z0, frame)
    else:
        x = X1 - 1 if z0 < Z1 else X1
        g.box(x + 1, u0 - 1, z0 - 1, x + 2, u0 + w + 1, z0 + h + 1, frame)
        g.box(x, u0, z0, x + 2, u0 + w, z0 + h, None)
        g.box(x, u0, z0, x + 1, u0 + w, z0 + h, "window_warm")
        g.box(x, u0 + w // 2, z0, x + 1, u0 + w // 2 + 1, z0 + h, "frame_wood")
        g.box(x + 2, u0 - 1, z0 - 1, x + 3, u0 + w + 1, z0, frame)
# door + ground floor window
g.box(8, Y0 - 1, 2, 14, Y0, 14, "marble")
g.box(9, Y0 - 1, 2, 13, Y0 + 1, 13, None)
g.box(9, Y0 + 1, 2, 13, Y0 + 2, 13, "door_wood")
g.vary("door_wood", ["frame_wood"], cell=(1, 64, 64), seed=1, prob=0.5, brick=False)
g.set(12, Y0, 7, "gold")
win("-y", 15, 7, 4, 5)
win("+x", 13, 7, 4, 5); win("+x", 20, 7, 4, 5)
# upper floor: balcony door + window, side windows
g.box(6, Y0 - 1, Z1 + 1, 12, Y0, Z1 + 11, "frame_wood")
g.box(7, Y0 - 1, Z1 + 1, 11, Y0 + 1, Z1 + 10, "window_warm")
g.box(9, Y0 - 1, Z1 + 1, 10, Y0, Z1 + 10, "frame_wood")
win("-y", 15, Z1 + 4, 4, 5, frame="frame_wood")
win("+x", 11, Z1 + 4, 4, 5, frame="frame_wood"); win("+x", 19, Z1 + 4, 4, 5, frame="frame_wood")
# balcony: plank floor on brackets, railing, flower box
g.box(4, Y0 - 5, Z1, 14, Y0 - 1, Z1 + 1, "timber_light")
for x in (5, 12):
    g.box(x, Y0 - 3, Z1 - 3, x + 1, Y0 - 1, Z1, "frame_wood")
for x in range(4, 14, 3):
    g.box(x, Y0 - 5, Z1 + 1, x + 1, Y0 - 4, Z1 + 5, "frame_wood")
g.box(4, Y0 - 5, Z1 + 5, 14, Y0 - 4, Z1 + 6, "frame_wood")
g.box(4, Y0 - 5, Z1 + 1, 4 + 1, Y0 - 1, Z1 + 5, "frame_wood")
g.box(13, Y0 - 5, Z1 + 1, 14, Y0 - 1, Z1 + 5, "frame_wood")
for k, x in enumerate(range(5, 13)):
    g.set(x, Y0 - 6, Z1 + 3, "flower" if k % 2 else "leaf"); g.box(x, Y0 - 6, Z1 + 1, x + 1, Y0 - 5, Z1 + 3, "door_wood")
# blue shutters on the ground window
for x in (13, 20):
    g.box(x, Y0 - 1, 7, x + 2, Y0, 12, "royal_dark")
# barrel by the door + lantern
P.barrel(g, 2, 2, 2)
g.box(14, Y0 - 1, 12, 16, Y0, 13, "steel")
g.box(14, Y0 - 3, 9, 16, Y0 - 1, 12, "lantern"); g.box(14, Y0 - 3, 12, 16, Y0 - 1, 13, "steel")

body = V.grid_to_object(g, "castle5_house_b")
V.finish("castle5_house_b", [body], HERE)
