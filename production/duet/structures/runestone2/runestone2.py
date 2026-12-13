"""runestone2 v2 - standing runestone / watch stone. Footprint 24x24 voxels = 3x3 m (3x3 tiles), voxel 0.125 m."""
import os, sys, random
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V

V.reset_scene()
g = V.Grid(24, 24, 58)
rnd = random.Random(7)

# stepped base
g.box(0, 0, 0, 24, 24, 2, "stone_dark")
g.box(2, 2, 2, 22, 22, 4, "stone")
g.box(4, 4, 4, 20, 20, 6, "stone_light")
# chipped step corners
for x, y, z in ((0, 0, 1), (23, 23, 1), (2, 21, 3), (21, 2, 3)):
    g.set(x, y, z, None)

# chunky monolith 10x10 with a stepped tapered crown
g.box(7, 7, 6, 17, 17, 40, "stone_dark")
g.box(8, 8, 40, 16, 16, 43, "stone_dark")
g.box(10, 10, 43, 14, 14, 45, "stone_dark")
g.vary("stone_dark", ["stone_b", "stone_c"], cell=(5, 5, 4), seed=3, prob=0.35)
# weathered vertical edges: knock out a few edge voxels
for (x, y) in ((7, 7), (16, 7), (16, 16), (7, 16)):
    for z in range(8, 40):
        if rnd.random() < 0.07 and not (18 <= z <= 38):
            g.set(x, y, z, None)

# carved frame + big glowing runes (v1 runes at 2x), one per face
def scale2(p):
    rows = [r for r in p.strip("\n").split("\n")]
    out = []
    for r in rows:
        rr = "".join(ch * 2 for ch in r)
        out += [rr, rr]
    return "\n".join(out)
RUNE_TIWAZ = scale2(""".##.\n####\n#..#\n.##.\n.##.\n.##.\n.##.\n.##.""")
RUNE_ALGIZ = scale2("""#..#\n#..#\n####\n.##.\n.##.\n.##.\n.##.\n.##.""")
RUNE_KAUN = scale2("""####\n#...\n#...\n###.\n#...\n#...\n#...\n#...""")
FRAME = "\n".join(["#" * 10] + ["#" + "." * 8 + "#"] * 18 + ["#" * 10])
g.paint_face("-y", (7, 37, 7), FRAME, "stone_b")
g.paint_face("+x", (7, 37, 16), FRAME, "stone_b")
g.paint_face("-y", (8, 35, 7), RUNE_TIWAZ, "rune_cyan")
g.paint_face("+x", (8, 35, 16), RUNE_ALGIZ, "rune_cyan")
g.paint_face("+y", (15, 35, 16), RUNE_KAUN, "rune_cyan")
g.paint_face("-x", (15, 35, 7), RUNE_ALGIZ, "rune_cyan")

# moss creeping over the base and the foot of the stone
for x0, y0, w, d in ((0, 0, 7, 5), (0, 5, 4, 6), (17, 0, 7, 3), (0, 18, 5, 6), (21, 15, 3, 9)):
    g.box(x0, y0, 0, x0 + w, y0 + d, 2, "moss")
g.box(2, 2, 2, 8, 6, 4, "moss")
g.box(4, 4, 4, 10, 7, 6, "moss_dark")
for x in range(7, 17):
    h = 7 + (2 if rnd.random() < 0.4 else 0) + (1 if rnd.random() < 0.3 else 0)
    g.box(x, 7, 6, x + 1, 8, h, "moss")
for y in range(7, 17):
    h = 7 + (2 if rnd.random() < 0.3 else 0)
    g.box(16, y, 6, 17, y + 1, h, "moss")

# small cyan crystal cluster at the base corner
g.box(18, 3, 4, 20, 5, 9, "crystal_cyan")
g.box(20, 4, 2, 22, 6, 6, "crystal_cyan")
g.box(17, 5, 4, 18, 6, 7, "crystal_cyan")

# floating stone fragments around the crown (rough two-block chunks)
def fragment(x, y, z, s=4):
    g.box(x, y, z, x + s, y + s, z + s - 1, "stone_light")
    g.box(x + 1, y + 1, z + s - 1, x + s - 1, y + s, z + s, "stone_c")
for x, y, z in ((0, 2, 34), (20, 18, 40), (6, 19, 49)):
    fragment(x, y, z)
for x, y, z in ((2, 10, 44), (19, 8, 48)):
    g.box(x, y, z, x + 2, y + 2, z + 2, "stone_light")

body = V.grid_to_object(g, "runestone2")
V.finish("runestone2", [body], HERE)
