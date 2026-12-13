"""Shared builder for camp_gate, camp_gate_b, camp_gate_c (48x24 voxels = 6x3 m)."""
import voxlib as V, parts as P


def build(variant="a"):
    V.reset_scene()
    g = V.Grid(48, 24, 64)
    rnd = P.rng(5)
    P.earth_pad(g, 0, 0, 48, 24, 2)
    g.box(16, 0, 1, 32, 24, 2, "earth_dark")                 # trodden path
    Y0, Y1 = 9, 21
    # two log towers: 4x4 logs of 3x3, sharpened, slightly different heights
    for x0 in (2, 34):
        g.box(x0 - 1, Y0 - 1, 2, x0 + 13, Y1 + 1, 4, "earth_dark")   # berm
        for i in range(4):
            for j in range(4):
                h = 34 + rnd.randint(0, 5) - (3 if 0 < j < 3 and 0 < i < 3 else 0)
                m = ("timber", "timber_b", "timber_c")[(i + 2 * j) % 3]
                P.log_post(g, x0 + 3 * i, Y0 + 3 * j, 2, h, m)
        for z in (10, 27):
            g.ring(x0 - 1, Y0 - 1, z, x0 + 13, Y1 + 1, z + 2, "iron")
        g.box(x0 + 5, Y0 - 1, 15, x0 + 7, Y0, 20, "slit")      # arrow slit
    # heavy crossbeams over the opening
    g.box(12, Y0 + 1, 30, 36, Y1 - 1, 34, "timber_dark")
    g.box(12, Y0 + 1, 25, 36, Y0 + 4, 27, "timber_dark")
    for x in (12, 33):
        g.box(x, Y0, 29, x + 3, Y1, 35, "iron")
    # crimson war banner hanging from the beam, black skull
    P.hanging_banner(g, 19, 29, Y0, 12, 30, "crimson", rod="iron")
    # log doors swung open inwards (along y), iron bands
    for x in (14, 32):
        for k in range(3):
            P.log_post(g, x, Y0 + 2 + 3 * k, 2, 24, "timber_light", w=2)
        g.box(x, Y0 + 2, 6, x + 2, Y0 + 11, 8, "iron")
        g.box(x, Y0 + 2, 18, x + 2, Y0 + 11, 20, "iron")
    # torches on the tower fronts
    for x in (7, 39):
        g.box(x, Y0 - 2, 18, x + 2, Y0 - 1, 24, "timber_dark")
        g.box(x, Y0 - 3, 23, x + 2, Y0 - 1, 25, "iron")
        g.box(x, Y0 - 3, 25, x + 2, Y0 - 1, 28, "fire")
    if variant == "b":
        # skull totem on top of the crossbeam
        g.box(22, 13, 34, 26, 17, 44, "timber_dark")
        g.box(20, 12, 44, 28, 18, 51, "bone")
        g.box(21, 11, 46, 23, 12, 48, "iron"); g.box(25, 11, 46, 27, 12, 48, "iron")
        g.box(23, 11, 44, 25, 12, 45, "iron")
        g.box(21, 11, 44, 27, 12, 45, "bone"); g.box(22, 11, 44, 23, 12, 45, "iron"); g.box(25, 11, 44, 26, 12, 45, "iron")
        for side in (-1, 1):
            x = 20 if side < 0 else 27
            for k in range(5):
                g.box(x + side * (k + 1), 14, 49 + k, x + side * (k + 1) + 1, 16, 51 + k, "bone")
        g.box(18, 12, 34, 30, 18, 35, "crimson")
    if variant == "c":
        # spiked log barricade in front of each tower
        for x0 in (1, 33):
            g.box(x0, 1, 2, x0 + 14, 7, 3, "earth_dark")
            g.box(x0, 3, 6, x0 + 14, 6, 9, "timber_dark")
            for x in range(x0 + 1, x0 + 13, 4):
                P.spike(g, x, 5, 2, -1, 1, 7, w=2)
                P.spike(g, x, 2, 2, 1, 1, 7, w=2)
            g.box(x0, 3, 6, x0 + 14, 6, 7, "rope")
    return g
