"""wall_kit_demo - the modular wall kit snapped together on the 1 m grid, as a fit check and preview.
12x8 cells: big tower back-left, corner piece front-left, node towers on the right,
a gate in the front wall, and an inner wall from a T piece ending in an end piece."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, surlib as S

V.reset_scene()
C = 8
G = V.Grid(12 * C, 8 * C, 60)

def paste(pid, cx, cy, rot=0):
    g = S.PIECES[pid]()
    a = np.rot90(g.v, rot, axes=(0, 1))
    lut = np.array([0] + [G.mid(n) for n in g.names[1:]], dtype=np.int16)
    x0, y0 = cx * C, cy * C
    sx, sy, sz = a.shape
    sub = G.v[x0:x0 + sx, y0:y0 + sy, :sz]
    m = a > 0
    sub[m] = lut[a[m]]

paste("wall_tower", 0, 5)                    # big tower, back-left corner
paste("wall_corner", 1, 0)                   # front-left corner
paste("wall_tower_small", 10, 0)             # front-right node
paste("wall_tower_small", 10, 6)             # back-right node
paste("wall_straight", 2, 0)
paste("wall_gate", 3, 0)
paste("wall_straight", 8, 0); paste("wall_straight", 9, 0)
paste("wall_straight_3", 1, 1, rot=1); paste("wall_straight", 1, 4, rot=1)
paste("wall_straight_3", 3, 6); paste("wall_straight_3", 6, 6); paste("wall_straight", 9, 6)
paste("wall_straight", 10, 1, rot=1); paste("wall_straight", 10, 2, rot=1)
paste("wall_t", 10, 3, rot=1)
paste("wall_straight", 10, 4, rot=1); paste("wall_straight", 10, 5, rot=1)
paste("wall_straight", 9, 3); paste("wall_straight", 8, 3); paste("wall_end", 7, 3)
body = V.grid_to_object(G, "wall_kit_demo")
V.finish("wall_kit_demo", [body], HERE)
