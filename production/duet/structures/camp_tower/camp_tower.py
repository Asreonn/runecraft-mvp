"""camp_tower v2 - enemy war-camp watchtower. Footprint 32x32 voxels = 4x4 m (4x4 tiles), voxel 0.125 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V

V.reset_scene()
g = V.Grid(32, 32, 54)
DECK = 28                       # deck bottom
LEGS = [(5, 5), (23, 5), (5, 23), (23, 23)]

# packed-earth pad with darker patches and a few stones
g.box(0, 0, 0, 32, 32, 2, "earth")
g.vary("earth", ["earth_dark"], cell=(5, 5, 2), seed=2, prob=0.35, brick=False)
for x, y in ((1, 14), (28, 2), (14, 28)):
    g.box(x, y, 2, x + 3, y + 2, 3, "stone")

# four thick log legs (4x4) with bark-like vertical variation
for x, y in LEGS:
    g.box(x - 1, y - 1, 2, x + 5, y + 5, 4, "stone_dark")      # footing stone
    g.box(x, y, 2, x + 4, y + 4, 46, "timber")
g.vary("timber", ["timber_b", "timber_c"], cell=(1, 1, 6), seed=4, prob=0.4, brick=True)
for x, y in LEGS:
    for z in (12, DECK - 2):
        g.box(x - 1, y - 1, z, x + 5, y + 5, z + 1, "iron")        # iron bands
    g.box(x, y, 46, x + 4, y + 4, 47, "timber_dark")

# horizontal beams and X bracing on every side (2-voxel thick)
def beam_x(y, z):
    g.box(9, y, z, 23, y + 2, z + 2, "timber_dark")
def beam_y(x, z):
    g.box(x, 9, z, x + 2, 23, z + 2, "timber_dark")
for z in (12, DECK - 2):
    beam_x(6, z); beam_x(24, z); beam_y(6, z); beam_y(24, z)
for k in range(13):                       # diagonals between the two beam levels
    z = 14 + k
    for x0, x1 in ((9 + k, 22 - k),):
        g.box(x0, 6, z, x0 + 1, 8, z + 1, "timber_dark")
        g.box(x1, 6, z, x1 + 1, 8, z + 1, "timber_dark")
        g.box(24, x0, z, 26, x0 + 1, z + 1, "timber_dark")
        g.box(24, x1, z, 26, x1 + 1, z + 1, "timber_dark")

# plank deck
g.box(2, 2, DECK, 30, 30, DECK + 2, "timber_light")
g.vary("timber_light", ["timber_b"], cell=(3, 64, 64), seed=6, prob=0.35, brick=False)
g.box(2, 2, DECK, 30, 30, DECK + 1, "timber_dark")                 # deck edge beam
# log railing: posts every 4 voxels, top rail
for i in range(2, 30, 4):
    for x, y in ((i, 2), (i, 28), (2, i), (28, i)):
        g.box(x, y, DECK + 2, x + 2, y + 2, DECK + 7, "timber_dark")
g.ring(2, 2, DECK + 6, 30, 30, DECK + 8, "timber", t=2)
g.box(12, 2, DECK + 2, 18, 4, DECK + 8, None)                     # ladder gap

# crimson cloth canopy: flat roof, stepped top, scalloped skirt
g.box(1, 1, 46, 31, 31, 48, "crimson")
g.box(5, 5, 48, 27, 27, 50, "crimson")
g.box(10, 10, 50, 22, 22, 51, "crimson_dark")
for i in range(1, 31, 6):                                         # scallops
    for (x0, y0, x1, y1) in ((i, 1, i + 4, 2), (i, 30, i + 4, 31), (1, i, 2, i + 4), (30, i, 31, i + 4)):
        g.box(x0, y0, 44, x1, y1, 46, "crimson")

# ladder on the front face
g.box(12, 0, 2, 13, 2, DECK + 6, "timber_light")
g.box(17, 0, 2, 18, 2, DECK + 6, "timber_light")
for z in range(5, DECK + 2, 4):
    g.box(13, 0, z, 17, 1, z + 1, "timber_light")

# crimson war cloth over the front railing, black iron emblem
g.box(20, 1, DECK - 6, 28, 2, DECK + 7, "crimson")
g.box(20, 1, DECK - 6, 28, 2, DECK - 5, "crimson_dark")
g.box(23, 0, DECK + 1, 25, 1, DECK + 4, "iron")
# round-ish shields hung on the right railing
for y in (8, 19):
    g.box(30, y + 1, DECK + 1, 31, y + 5, DECK + 7, "crimson")
    g.box(30, y, DECK + 2, 31, y + 6, DECK + 6, "crimson")
    g.box(31, y + 2, DECK + 3, 32, y + 4, DECK + 5, "steel")

# deck props: crate, barrel, fire basket
g.box(20, 20, DECK + 2, 25, 25, DECK + 7, "timber_light")
g.ring(20, 20, DECK + 6, 25, 25, DECK + 7, "frame_wood")
g.box(7, 20, DECK + 2, 11, 24, DECK + 8, "walnut")
g.box(7, 20, DECK + 4, 11, 24, DECK + 5, "iron")
g.box(22, 7, DECK + 2, 26, 11, DECK + 4, "iron")
g.box(23, 8, DECK + 4, 25, 10, DECK + 7, "fire")

body = V.grid_to_object(g, "camp_tower")
V.finish("camp_tower", [body], HERE)
