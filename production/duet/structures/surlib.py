"""Modular castle wall (sur) kit for RuneCraft, castle5 style.

Grid rules (shared with towers 8x8 and ground tiles 24x24):
  * voxel 0.125 m, one grid cell = 1 m = 8 voxels
  * every wall arm is 6 voxels thick (y 1..6 inside its cell) and runs to the
    cell edge, so any two pieces meet flush on a cell boundary
  * wall body top z=14, parapet and merlons to z=17 (about 2.1 m); merlon
    period is 4 voxels, so merlons line up across pieces
  * pivot = centre of the piece's footprint on the ground; front = Blender -Y
Pieces:
  wall_straight   1x1  arms W,E
  wall_straight_3 3x1  arms W,E (one 3 m ground tile long, with banner)
  wall_end        1x1  arm E, closed end on the W side
  wall_corner     1x1  arms E,N (turns towards the back)
  wall_t          1x1  arms W,E,N
  wall_cross      1x1  all four arms
  wall_tower_small 1x1 node tower, walls join on any side
  wall_tower      3x3  big tower, walls join in the middle cell of any side
  wall_gate       5x1  two gate towers and a closed arched gate, 2 m wide passage
                       centred on the middle cell; put the gate's centre on a ground
                       tile's centre line and the passage covers the 2 m tile path
  wall_gate_open  5x1  same, doors swung open and the portcullis raised
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import voxlib as V  # noqa: E402

TOP = 14          # wall body height (walkway surface)
PAR = 3           # parapet height above the walkway


def _dilate(m):
    d = m.copy()
    d[1:, :] |= m[:-1, :]
    d[:-1, :] |= m[1:, :]
    d[:, 1:] |= m[:, :-1]
    d[:, :-1] |= m[:, 1:]
    return d


def wall_mask(sx, sy, arms):
    """2D mask of the wall body for a piece of sx x sy voxels (one cell, or a long run)."""
    m = np.zeros((sx, sy), bool)
    if sx > 8:                          # long straight run
        m[:, 1:7] = True
        return m
    m[1:7, 1:7] = True
    if "E" in arms:
        m[6:8, 1:7] = True
    if "W" in arms:
        m[0:2, 1:7] = True
    if "N" in arms:
        m[1:7, 6:8] = True
    if "S" in arms:
        m[1:7, 0:2] = True
    return m


def build_wall(g, m, top=TOP, z0=0):
    """Stone wall body over mask m with plinth, ledge, walkway and crenellations."""
    sx, sy = m.shape
    d = _dilate(m)
    for x, y in zip(*np.nonzero(d)):
        g.box(x, y, z0, x + 1, y + 1, z0 + 2, "cream_dark")          # plinth
        if not m[x, y]:
            g.box(x, y, z0 + top - 2, x + 1, y + 1, z0 + top - 1, "marble")   # ledge
    for x, y in zip(*np.nonzero(m)):
        g.box(x, y, z0 + 2, x + 1, y + 1, z0 + top - 1, "cream")
        g.set(x, y, z0 + top - 1, "cream_dark")                       # walkway
    g.vary("cream", ["cream_b", "cream_c"], cell=(4, 4, 2), seed=sx * 7 + sy, prob=0.4)

    def outside(x, y):
        if 0 <= x < sx and 0 <= y < sy:
            return not m[x, y]
        return False                                                   # arm continues past the cell

    zt = z0 + top
    for x, y in zip(*np.nonzero(m)):
        oy = outside(x, y - 1) or outside(x, y + 1)
        ox = outside(x - 1, y) or outside(x + 1, y)
        if not (ox or oy):
            continue
        g.set(x, y, zt, "marble")                                      # low parapet
        merlon = (oy and x % 4 < 2) or (ox and y % 4 < 2) or (ox and oy)
        if merlon:
            g.box(x, y, zt + 1, x + 1, y + 1, zt + PAR, "cream")
    g.vary("cream", ["cream_b"], cell=(2, 2, 2), seed=sx + 3 * sy, prob=0.3, brick=False)


def slit(g, x, y, z0=6, h=4):
    g.box(x, y, z0, x + 1, y + 1, z0 + h, "glass_dark")


def banner_front(g, x0, x1, y, z0, z1):
    g.box(x0, y, z0, x1, y + 1, z1, "royal")
    g.box(x0 - 1, y, z1 - 1, x1 + 1, y + 1, z1, "gold")               # rod
    mid = (x0 + x1) // 2
    g.box(mid - 1, y, z0, mid + 1, y + 1, z0 + 1, None)                # swallow-tail
    g.box(mid - 1, y, z0 + (z1 - z0) // 2, mid + 1, y + 1, z0 + (z1 - z0) // 2 + 3, "gold")


def stepped_roof(g, x0, y0, x1, y1, z, steps, cap=True):
    for i in range(steps):
        g.box(x0 + i, y0 + i, z + 2 * i, x1 - i, y1 - i, z + 2 * i + 2, "royal")
    g.vary("royal", ["royal_b"], cell=(4, 4, 2), seed=x0 + z, prob=0.3, brick=False)
    if cap:
        cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
        zt = z + 2 * steps
        g.box(cx - 1, cy - 1, zt, cx + 1, cy + 1, zt + 3, "gold")


def tower_block(g, x0, y0, x1, y1, top, roof_steps, slits=True):
    """Square castle tower filling [x0,x1)x[y0,y1) with band, cornice and stepped roof."""
    g.box(x0, y0, 0, x1, y1, top, "cream")
    g.vary("cream", ["cream_b", "cream_c"], cell=(4, 4, 2), seed=x0 * 5 + top, prob=0.4)
    g.box(x0, y0, 0, x1, y1, 2, "cream_dark")
    g.box(x0, y0, 2, x1, y1, 3, "marble")
    g.box(x0, y0, top, x1, y1, top + 2, "marble")                      # cornice
    stepped_roof(g, x0, y0, x1, y1, top + 2, roof_steps)
    if slits:
        cx = (x0 + x1) // 2
        cy = (y0 + y1) // 2
        slit(g, cx, y0, top - 12, 4)
        slit(g, x1 - 1, cy, top - 12, 4)
        slit(g, cx, y1 - 1, top - 12, 4)
        slit(g, x0, cy, top - 12, 4)


# ---- pieces -----------------------------------------------------------------

def p_wall(arms):
    g = V.Grid(8, 8, TOP + PAR + 1)
    build_wall(g, wall_mask(8, 8, arms))
    if arms == "WE":
        slit(g, 4, 1); slit(g, 3, 6)
    if arms == "E":
        slit(g, 1, 3)                                                  # end face
        slit(g, 5, 1)
    return g


def p_straight3():
    g = V.Grid(24, 8, TOP + PAR + 1)
    build_wall(g, wall_mask(24, 8, "WE"))
    for x in (4, 20):
        slit(g, x, 1); slit(g, x - 1, 6)
    banner_front(g, 10, 14, 0, 4, 12)
    return g


def p_tower_small():
    g = V.Grid(8, 8, 40)
    tower_block(g, 0, 0, 8, 8, 26, 4)
    # door onto the wall walkways on all four sides (opening only, at walkway level)
    for (x0, y0, x1, y1) in ((3, 0, 5, 1), (7, 3, 8, 5), (3, 7, 5, 8), (0, 3, 1, 5)):
        g.box(x0, y0, TOP, x1, y1, TOP + 3, "door_wood")
    return g


def p_tower():
    g = V.Grid(24, 24, 60)
    g.box(0, 0, 0, 24, 24, 3, "cream_dark")                             # footing plate
    g.vary("cream_dark", ["cream_b"], cell=(6, 6, 2), seed=4, prob=0.3)
    # wall stubs in the middle cell of each side, so walls join flush
    for (x0, y0, x1, y1) in ((0, 9, 1, 15), (23, 9, 24, 15), (9, 0, 15, 1), (9, 23, 15, 24)):
        g.box(x0, y0, 3, x1, y1, TOP - 1, "cream")
        g.box(x0, y0, TOP - 1, x1, y1, TOP, "cream_dark")
    g.box(1, 1, 3, 23, 23, 38, "cream")
    g.vary("cream", ["cream_b", "cream_c"], cell=(4, 4, 2), seed=9, prob=0.4)
    g.box(1, 1, 3, 23, 23, 5, "marble")                                 # foot band
    g.box(1, 1, 34, 23, 23, 36, "marble")                               # upper band
    g.box(0, 0, 36, 24, 24, 38, "marble")                               # cornice
    stepped_roof(g, 0, 0, 24, 24, 38, 8, cap=False)
    g.box(10, 10, 54, 14, 14, 56, "royal_dark")
    g.box(11, 11, 56, 13, 13, 60, "gold")                               # finial
    g.box(10, 10, 58, 14, 14, 59, "gold")
    # corner quoins in marble
    for x, y in ((1, 1), (21, 1), (1, 21), (21, 21)):
        for z in range(5, 34, 4):
            g.box(x, y, z, x + 2, y + 2, z + 2, "marble")
    # front door, arched windows, slits
    g.box(9, 0, 5, 15, 1, 17, "gold")                                   # frame
    g.box(10, 0, 5, 14, 2, 15, None)
    g.box(11, 0, 15, 13, 2, 16, None)
    g.box(10, 1, 5, 14, 2, 15, "door_wood")
    g.box(11, 1, 15, 13, 2, 16, "door_wood")
    g.box(11, 0, 9, 13, 1, 11, "gold")                                   # ring
    for face in ("-y", "+x"):
        for u0 in (5, 15):
            if face == "-y":
                g.box(u0 - 1, 0, 23, u0 + 5, 1, 33, "marble")
                g.box(u0, 0, 24, u0 + 4, 2, 31, None)
                g.box(u0 + 1, 0, 31, u0 + 3, 2, 32, None)
                g.box(u0, 1, 24, u0 + 4, 2, 31, "window_warm")
                g.box(u0 + 1, 1, 31, u0 + 3, 2, 32, "window_warm")
            else:
                g.box(23, u0 - 1, 23, 24, u0 + 5, 33, "marble")
                g.box(22, u0, 24, 24, u0 + 4, 31, None)
                g.box(22, u0 + 1, 31, 24, u0 + 3, 32, None)
                g.box(22, u0, 24, 23, u0 + 4, 31, "window_warm")
                g.box(22, u0 + 1, 31, 23, u0 + 3, 32, "window_warm")
    slit(g, 23, 11, 10, 5); slit(g, 23, 12, 10, 5)
    # lanterns beside the door
    for x in (6, 17):
        g.box(x, 0, 12, x + 2, 1, 15, "lantern")
        g.box(x, 0, 15, x + 2, 1, 16, "gold")
    return g


def p_gate(open_):
    """5x1 cells: 2 m passage centred on the middle cell, so it lines up with the 2 m path
    of a 3 m ground tile when the gate's centre sits on the tile's centre line."""
    g = V.Grid(40, 8, 48)
    O0, O1 = 12, 28                                                   # passage x range (16 = 2 m)
    m = np.zeros((40, 8), bool)
    m[10:30, 1:7] = True
    build_wall(g, m, top=24)
    # two gate towers, 12 x 7, front set back 1 so banners sit proud
    for x0 in (0, 28):
        tower_block(g, x0, 1, x0 + 12, 8, 32, 6, slits=False)
        slit(g, x0 + 6, 7, 18, 4)
        banner_front(g, x0 + 4, x0 + 8, 0, 13, 28)
        g.box(x0, 0, 0, x0 + 12, 1, 2, "cream_dark")                  # plinth lip
    # arched opening, 2 m wide and 2 m high plus the arch
    g.box(O0, 0, 0, O1, 8, 16, None)
    g.box(O0 + 1, 0, 16, O1 - 1, 8, 17, None)
    g.box(O0 + 2, 0, 17, O1 - 2, 8, 18, None)
    g.box(O0 + 4, 0, 18, O1 - 4, 8, 19, None)
    g.box(O0, 0, 0, O1, 8, 1, "cream_dark")                           # threshold
    # gold arch frame on the front face of the span
    g.box(O0 - 1, 1, 1, O0, 2, 16, "gold")
    g.box(O1, 1, 1, O1 + 1, 2, 16, "gold")
    for x0, x1, z in ((O0 - 1, O0 + 1, 16), (O1 - 1, O1 + 1, 16), (O0, O0 + 2, 17), (O1 - 2, O1, 17),
                      (O0 + 1, O0 + 4, 18), (O1 - 4, O1 - 1, 18), (O0 + 3, O1 - 3, 19)):
        g.box(x0, 1, z, x1, 2, z + 1, "gold")
    g.box(19, 1, 19, 21, 2, 23, "gold")                                # keystone
    if not open_:
        g.box(O0, 4, 1, O1, 5, 16, "door_wood")
        g.box(O0 + 1, 4, 16, O1 - 1, 5, 17, "door_wood")
        g.box(O0 + 2, 4, 17, O1 - 2, 5, 18, "door_wood")
        g.box(O0 + 4, 4, 18, O1 - 4, 5, 19, "door_wood")
        g.vary("door_wood", ["frame_wood"], cell=(2, 64, 64), seed=6, prob=0.5, brick=False)
        g.box(19, 3, 1, 21, 4, 19, "iron")                            # centre seam strap
        for z in (4, 12):
            g.box(O0, 3, z, O1, 4, z + 1, "iron")                      # cross straps
        for x in (17, 22):
            g.box(x, 3, 7, x + 1, 4, 9, "gold")                        # rings
    else:
        # door leaves swung back against the passage walls
        for x in (O0, O1 - 1):
            g.box(x, 4, 1, x + 1, 8, 15, "door_wood")
            g.box(x, 5, 4, x + 1, 6, 5, "iron")
            g.box(x, 5, 11, x + 1, 6, 12, "iron")
        # raised portcullis teeth just showing under the arch
        for x in range(O0 + 3, O1 - 3, 2):
            g.box(x, 2, 16, x + 1, 3, 18, "iron")
        g.box(O0 + 2, 2, 17, O1 - 2, 3, 18, "iron")
    # wall lanterns
    for x in (O0 - 3, O1 + 2):
        g.box(x, 0, 10, x + 1, 1, 13, "lantern")
        g.box(x, 0, 13, x + 1, 1, 14, "gold")
    return g


PIECES = {
    "wall_straight": lambda: p_wall("WE"),
    "wall_straight_3": p_straight3,
    "wall_end": lambda: p_wall("E"),
    "wall_corner": lambda: p_wall("EN"),
    "wall_t": lambda: p_wall("WEN"),
    "wall_cross": lambda: p_wall("WENS"),
    "wall_tower_small": p_tower_small,
    "wall_tower": p_tower,
    "wall_gate": lambda: p_gate(False),
    "wall_gate_open": lambda: p_gate(True),
}


def make(pid, here):
    V.reset_scene()
    g = PIECES[pid]()
    body = V.grid_to_object(g, pid)
    V.finish(pid, [body], here)
