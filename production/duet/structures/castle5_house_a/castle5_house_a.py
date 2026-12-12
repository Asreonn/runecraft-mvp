"""castle5_house_a v2 - castle-town house A. Footprint 32x32 voxels = 4x4 m (4x4 tiles), voxel 0.125 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V

V.reset_scene()
g = V.Grid(32, 32, 42)
X0, X1, Y0, Y1, ZW = 3, 29, 7, 27, 20          # walls and wall-top height

# plinth + path stones to the door
g.box(1, 4, 0, 31, 30, 2, "cream_dark")
g.vary("cream_dark", ["cream_b"], cell=(5, 5, 2), seed=4, prob=0.3)
for y, x in ((0, 13), (2, 15), (0, 17)):
    g.box(x, y, 0, x + 3, y + 2, 1, "cream_c")

# cream stone walls with laid-block variation
g.box(X0, Y0, 2, X1, Y1, ZW, "cream")
g.box(X0, Y0, 2, X1, Y1, 4, "cream_dark")       # footing course
g.vary("cream", ["cream_b", "cream_c"], cell=(4, 4, 2), seed=8, prob=0.4)
# marble quoins: alternating long/short blocks at the corners
for x, y in ((X0, Y0), (X1 - 1, Y0), (X0, Y1 - 1), (X1 - 1, Y1 - 1)):
    for k, z in enumerate(range(4, ZW, 3)):
        long_ = 3 if k % 2 == 0 else 2
        dx = 1 if x == X0 else -1
        dy = 1 if y == Y0 else -1
        for i in range(long_):
            g.box(x + dx * i, y, z, x + dx * i + 1, y + 1, z + 2, "marble")
        for i in range(5 - long_):
            g.box(x, y + dy * i, z, x + 1, y + dy * i + 1, z + 2, "marble")
g.box(X0, Y0, ZW - 1, X1, Y1, ZW, "marble")     # wall-top course

# stepped gable roof, ridge front-to-back: 2-voxel-thick blue shell, cream gable
RY0, RY1 = Y0 - 2, Y1 + 2                         # 2-voxel overhang front and back
for i in range(15):
    z = ZW + i
    a, b = 1 + i, 31 - i
    if b - a <= 4:
        g.box(a, RY0, z, b, RY1, z + 1, "royal_dark")    # ridge
        break
    g.box(a + 2, Y0 - 1, z, b - 2, Y1 + 1, z + 1, "cream")   # gable infill, 1 back from the eave
    g.box(a, RY0, z, a + 2, RY1, z + 1, "royal")
    g.box(b - 2, RY0, z, b, RY1, z + 1, "royal")
g.vary("royal", ["royal_b"], cell=(2, 3, 1), seed=6, prob=0.3, brick=True)
# timber bargeboard trim along the front gable edge
for i in range(14):
    z = ZW + i
    a, b = 1 + i, 31 - i
    if b - a <= 4:
        break
    g.set(a + 2, Y0 - 2, z, "frame_wood"); g.set(b - 3, Y0 - 2, z, "frame_wood")

# chimney with stone cap
g.box(21, 17, 18, 25, 21, 38, "cream")
g.vary("cream", ["cream_b"], cell=(2, 2, 2), seed=9, prob=0.4)
g.box(20, 16, 38, 26, 22, 39, "chimney_top")
g.box(21, 17, 39, 25, 21, 40, "chimney_top")
g.box(22, 18, 39, 24, 20, 40, None)

# front door: plank door in a marble arch, lantern beside it
g.box(13, Y0 - 1, 2, 19, Y0, 16, "marble")
g.box(14, Y0 - 1, 2, 18, Y0 + 1, 14, None)
g.box(15, Y0 - 1, 14, 17, Y0 + 1, 15, None)
g.box(14, Y0 + 1, 2, 18, Y0 + 2, 15, "door_wood")
g.vary("door_wood", ["frame_wood"], cell=(1, 64, 64), seed=1, prob=0.5, brick=False)
g.set(17, Y0, 8, "gold")                         # handle
g.box(14, Y0 - 1, 2, 18, Y0 - 2 + 1, 3, "cream_c")   # threshold
g.box(20, Y0 - 1, 12, 22, Y0, 13, "steel")
g.box(20, Y0 - 3, 9, 22, Y0 - 1, 12, "lantern")
g.box(20, Y0 - 3, 12, 22, Y0 - 1, 13, "steel")

def window(face, u0, z0, w=4, h=5, shutters=False, box=False):
    if face == "-y":
        y = Y0
        g.box(u0 - 1, y - 1, z0 - 1, u0 + w + 1, y, z0 + h + 1, "marble")
        g.box(u0, y - 1, z0, u0 + w, y + 1, z0 + h, None)
        g.box(u0, y, z0, u0 + w, y + 1, z0 + h, "window_warm")
        g.box(u0 + w // 2, y, z0, u0 + w // 2 + 1, y + 1, z0 + h, "frame_wood")   # mullion
        g.box(u0 - 1, y - 2, z0 - 2, u0 + w + 1, y - 1, z0 - 1, "marble")        # sill
        if box:
            g.box(u0 - 1, y - 3, z0 - 4, u0 + w + 1, y - 1, z0 - 2, "door_wood")
            for k in range(w + 2):
                g.set(u0 - 1 + k, y - 3, z0 - 2, "flower" if k % 2 else "leaf")
                g.set(u0 - 1 + k, y - 2, z0 - 2, "leaf")
    else:  # +x
        x = X1 - 1
        g.box(x + 1, u0 - 1, z0 - 1, x + 2, u0 + w + 1, z0 + h + 1, "marble")
        g.box(x, u0, z0, x + 2, u0 + w, z0 + h, None)
        g.box(x, u0, z0, x + 1, u0 + w, z0 + h, "window_warm")
        g.box(x, u0 + w // 2, z0, x + 1, u0 + w // 2 + 1, z0 + h, "frame_wood")
        g.box(x + 2, u0 - 1, z0 - 2, x + 3, u0 + w + 1, z0 - 1, "marble")
        if shutters:
            g.box(x + 1, u0 - 3, z0, x + 2, u0 - 1, z0 + h, "royal_dark")
            g.box(x + 1, u0 + w + 1, z0, x + 1 + 1, u0 + w + 3, z0 + h, "royal_dark")

window("-y", 6, 9, box=True)
window("-y", 23, 9)
window("+x", 10, 9, shutters=True)
window("+x", 19, 9, shutters=True)
# small round-ish gable window
g.box(14, Y0 - 2, 23, 18, Y0 - 1, 28, "marble")
g.box(15, Y0 - 2, 24, 17, Y0, 27, "window_warm")

# props: barrel and a small crate by the side wall
def barrel(x, y, z=2):
    g.box(x + 1, y, z, x + 4, y + 5, z + 6, "walnut")
    g.box(x, y + 1, z, x + 5, y + 4, z + 6, "walnut")
    g.box(x, y + 1, z + 1, x + 5, y + 4, z + 2, "steel")
    g.box(x + 1, y, z + 1, x + 4, y + 5, z + 2, "steel")
    g.box(x, y + 1, z + 4, x + 5, y + 4, z + 5, "steel")
    g.box(x + 1, y, z + 4, x + 4, y + 5, z + 5, "steel")
barrel(26, 1)
g.box(23, 1, 2, 26, 4, 5, "timber_light")
g.box(23, 1, 4, 26, 4, 5, "frame_wood")

body = V.grid_to_object(g, "castle5_house_a")
V.finish("castle5_house_a", [body], HERE)
