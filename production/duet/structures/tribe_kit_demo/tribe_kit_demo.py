"""tribe_kit_demo - the tribe village kit snapped together on the 1 m grid, as a fit check and preview.
10x8 cells: fence ring with a gate on the front, chief hut, hut, fire, totem and drying rack inside."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, tribelib as T

V.reset_scene()
C = 8
G = V.Grid(10 * C, 8 * C, 40)
G.box(0, 0, 0, 10 * C, 8 * C, 1, "grass")
G.vary("grass", ["grass_dark"], cell=(4, 4, 1), seed=21, prob=0.35, brick=False)

def paste(pid, cx, cy, rot=0):
    g = T.PIECES[pid]()
    a = np.rot90(g.v, rot, axes=(0, 1))
    lut = np.array([0] + [G.mid(n) for n in g.names[1:]], dtype=np.int16)
    x0, y0 = cx * C, cy * C
    sx, sy, sz = a.shape
    sub = G.v[x0:x0 + sx, y0:y0 + sy, :sz]
    m = a > 0
    sub[m] = lut[a[m]]

# fence ring (rot=1 turns E->N, N->W)
paste("tribe_fence_corner", 0, 0)
paste("tribe_fence_corner", 9, 0, rot=1)
paste("tribe_fence_corner", 9, 7, rot=2)
paste("tribe_fence_corner", 0, 7, rot=3)
for x in (1, 2, 6, 7, 8):
    paste("tribe_fence", x, 0)
paste("tribe_fence_gate", 3, 0)
for x in range(1, 9):
    paste("tribe_fence", x, 7)
for y in range(1, 7):
    paste("tribe_fence", 0, y, rot=1); paste("tribe_fence", 9, y, rot=1)
# village inside
paste("tribe_hut_chief", 5, 3)
paste("tribe_hut", 1, 4)
paste("tribe_fire", 2, 1)
paste("tribe_totem", 6, 1)
paste("tribe_rack", 4, 5, rot=1)
body = V.grid_to_object(G, "tribe_kit_demo")
V.finish("tribe_kit_demo", [body], HERE)
