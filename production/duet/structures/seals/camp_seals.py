"""Enemy-camp seal looks. Swap pieces keep their base piece's grid size so the same scale fits;
gate overlays share the camp gate frame (48x24x64) and only fill cells the gate leaves empty.

hp30            camp_armor_rack (for camp_rack), camp_shield_pile (camp_supplies), camp_war_banner (camp_banner),
                seal_trampled_ring (ground ring at the camp), camp_gate_ov_hp30_{a,b,c} (war standards on the towers)
shield_escort   camp_pavise_row (camp_barricade / _b), camp_gate_ov_shield_{a,b,c} (shields on the tower fronts)
double_champion camp_champion_totem (camp_totem), camp_command_tent_grand, camp_gate_ov_champion_{a,b,c} (skull pikes)
night           camp_gate_ov_night_{a,b,c} (braziers on the beam ends, lanterns inside the gate)
two_entries     camp_barricade_broken (the barricade where the two roads meet)
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from seallib import V, P, STRUCT, capture, clone, Overlay, mbox, mset, finish

sys.path.insert(0, os.path.join(STRUCT, "camp_gate"))
import gatelib  # noqa: E402


def armor_rack():
    g = V.Grid(24, 16, 26)
    P.earth_pad(g, 0, 0, 24, 16, 1)
    mbox(g, 2, 5, 1, 10, 11, 2, "timber_dark")                 # stand feet
    mbox(g, 5, 7, 2, 7, 9, 18, "timber")                        # stand posts
    mbox(g, 3, 7, 17, 9, 9, 18, "timber_dark")                  # shoulder bar
    mbox(g, 4, 6, 10, 8, 10, 17, "steel")                       # cuirass
    mbox(g, 4, 5, 9, 8, 6, 15, "crimson")                       # tabard front
    mbox(g, 5, 5, 11, 7, 6, 13, "iron")                         # tabard emblem
    mbox(g, 3, 6, 15, 4, 10, 17, "iron"); mbox(g, 8, 6, 15, 9, 10, 17, "iron")   # pauldrons
    mbox(g, 4, 6, 18, 8, 10, 22, "steel")                       # helmet
    mbox(g, 4, 5, 19, 8, 6, 20, "iron")                         # visor slit
    mbox(g, 5, 7, 22, 7, 9, 23, "iron"); mbox(g, 5, 7, 23, 7, 9, 25, "crimson")  # plume
    # centre: weapon trestle with crossed spears and a round shield
    g.box(10, 9, 1, 14, 11, 12, "timber_dark")
    for k in range(10):
        g.set(9 + k // 2, 10, 2 + 2 * k, "timber_light"); g.set(9 + k // 2, 10, 3 + 2 * k, "timber_light")
        g.set(14 - k // 2, 10, 2 + 2 * k, "timber_light"); g.set(14 - k // 2, 10, 3 + 2 * k, "timber_light")
    g.box(13, 10, 21, 15, 11, 24, "steel"); g.box(9, 10, 21, 11, 11, 24, "steel")
    P.round_shield(g, "-y", 12.0, 8.0, 8, r=4.0, mat="crimson")
    return g


def shield_pile():
    g = V.Grid(24, 24, 22)
    P.earth_pad(g, 0, 0, 24, 24, 1)
    # low A-frame the shields lean on
    mbox(g, 3, 9, 1, 5, 11, 12, "timber_dark")
    g.box(3, 9, 11, 21, 11, 13, "timber")
    # flat stack at the back
    for i, m in enumerate(("crimson_dark", "iron", "crimson", "steel", "crimson_dark")):
        g.disc(12, 17, 1 + i, 2 + i, 6 - i * 0.6, m)
    g.box(11, 16, 6, 13, 18, 7, "steel")
    # front row leaning on the frame
    P.round_shield(g, "-y", 7.0, 7.0, 8, r=4.5, mat="crimson")
    P.round_shield(g, "-y", 17.0, 7.0, 8, r=4.5, mat="crimson")
    P.round_shield(g, "-y", 12.0, 9.5, 9, r=4.5, mat="crimson_dark")
    # spears behind
    for x in (6, 17):
        g.box(x, 12, 1, x + 1, 13, 19, "timber_light"); g.box(x, 12, 19, x + 1, 13, 21, "steel")
    return g


def war_banner():
    g = V.Grid(16, 16, 48)
    P.earth_pad(g, 0, 0, 16, 16, 1)
    g.box(3, 3, 1, 13, 13, 3, "stone_dark"); g.box(4, 4, 3, 12, 12, 5, "stone")
    g.box(7, 7, 5, 9, 9, 44, "timber_dark")
    g.box(6, 6, 20, 10, 10, 21, "iron"); g.box(6, 6, 34, 10, 10, 35, "iron")
    g.box(7, 7, 44, 9, 9, 45, "steel"); g.box(7, 7, 45, 9, 9, 47, "steel")
    g.box(1, 6, 40, 15, 7, 42, "timber_dark")                   # crossbar
    P.hanging_banner(g, 3, 13, 5, 14, 40, "crimson", rod="timber_dark")
    g.box(3, 5, 14, 13, 6, 15, "crimson_dark")
    g.box(3, 5, 22, 13, 6, 23, "crimson_dark")
    for x in (1, 14):                                           # side pennants
        g.box(x, 6, 30, x + 1, 7, 40, "crimson_dark")
        g.box(x, 6, 29, x + 1, 7, 30, "iron")
    return g


def pavise_row():
    g = V.Grid(32, 16, 20)
    P.earth_pad(g, 0, 0, 32, 16, 1)
    g.box(1, 5, 1, 31, 12, 2, "earth_dark")
    for x0 in (2, 9):
        for xa in (x0, 32 - x0 - 6):
            g.box(xa, 5, 2, xa + 6, 6, 17, "pavise")
            g.box(xa + 2, 5, 2, xa + 4, 6, 17, "pavise_b")        # centre stripe
            g.box(xa, 4, 2, xa + 6, 5, 3, "iron")                 # foot
            g.box(xa, 5, 16, xa + 1, 6, 17, None); g.box(xa + 5, 5, 16, xa + 6, 6, 17, None)  # rounded top
            g.box(xa, 4, 15, xa + 1, 5, 16, "iron"); g.box(xa + 5, 4, 15, xa + 6, 5, 16, "iron")
            g.box(xa + 1, 4, 16, xa + 5, 5, 17, "iron")
            g.box(xa + 2, 4, 9, xa + 4, 5, 11, "iron")            # boss
            for k in range(5):                                    # prop
                g.box(xa + 2, 6 + k, 12 - 2 * k, xa + 4, 7 + k, 14 - 2 * k, "timber")
    return g


def skull_block(g, cx, y, z0, mat="bone", eye="iron"):
    """6 wide skull face on the -y plane y, centred between columns cx-1 and cx."""
    rows = ["..##..", ".####.", "######", "#..#..", "######", ".####.", ".#.#.."]
    rows = ["######", "#.##.#", "######", "##..##", ".####.", ".#..#."]
    for k, row in enumerate(rows):
        z = z0 + len(rows) - 1 - k
        for i, ch in enumerate(row):
            x = cx - 3 + i
            g.set(x, y, z, mat if ch == "#" else eye)
    g.box(cx - 3, y + 1, z0 + 1, cx + 3, y + 6, z0 + 6, mat)    # skull depth


def champion_totem():
    g = V.Grid(24, 16, 42)
    g.box(0, 0, 0, 24, 16, 1, "earth")
    g.box(4, 1, 1, 20, 15, 3, "stone_dark"); g.box(6, 2, 3, 18, 14, 4, "stone")
    g.box(8, 4, 4, 16, 12, 30, "timber")
    g.vary("timber", ["timber_b", "timber_c"], cell=(8, 8, 3), seed=6, prob=0.5)
    for z in (9, 20):
        g.box(7, 3, z, 17, 13, z + 1, "iron")
    skull_block(g, 12, 3, 11)
    skull_block(g, 12, 3, 22)
    # crown
    g.box(7, 3, 30, 17, 13, 32, "gold")
    for x in (7, 11, 15):
        g.box(x, 3, 32, x + 2, 5, 35, "gold"); g.box(x, 11, 32, x + 2, 13, 35, "gold")
    g.box(11, 7, 32, 13, 9, 37, "gold"); g.box(11, 7, 37, 13, 9, 38, "fire_yellow")
    # horns curving out
    for side in (-1, 1):
        x = 7 if side < 0 else 16
        for k, (dx, dz) in enumerate(((0, 0), (1, 1), (2, 2), (3, 2), (4, 3), (4, 5), (4, 6))):
            xx = x + side * dx
            g.box(xx, 7, 26 + dz, xx + 1, 9, 28 + dz, "bone")
    # side arms with crimson banners
    mbox(g, 2, 7, 24, 8, 9, 26, "timber_dark")
    mbox(g, 2, 6, 14, 6, 7, 24, "crimson")
    mbox(g, 3, 6, 14, 5, 7, 16, None)
    mbox(g, 3, 5, 19, 5, 6, 21, "bone")
    return g


def command_tent_grand():
    g = capture("camp_command_tent")
    ZW = 24
    g.box(22, 25, ZW + 16, 26, 29, ZW + 17, "gold")                # finial on the iron crown
    g.box(23, 26, ZW + 17, 25, 28, ZW + 21, "gold")
    g.box(23, 26, ZW + 21, 25, 28, ZW + 22, "fire_yellow")
    for (a, z) in ((-2, ZW), (6, ZW + 4)):                         # gold trim on two roof tiers
        X0, X1, Y0, Y1 = 6 + a, 42 - a, 10 + a, 44 - a
        g.ring(X0, Y0, z + 1, X1, Y1, z + 2, "gold")
    for x, y in ((4, 8), (41, 8), (41, 43), (4, 43)):              # pennants on the corner posts
        g.box(x + 1, y, 31, x + 2, y + 1, 35, "timber_dark")
        g.box(x + 1, y - 4 if y < 20 else y + 1, 32, x + 2, y if y < 20 else y + 5, 35, "crimson")
    g.box(21, 7, 14, 27, 8, 21, "iron")                             # skull shield over the entrance
    g.box(22, 6, 15, 26, 7, 20, "bone"); g.box(23, 6, 17, 24, 7, 18, "iron"); g.box(25, 6, 17, 26, 7, 18, "iron")
    return g


def gate_overlay(variant, seal):
    base = gatelib.build(variant)
    o = Overlay(base)
    Y0, Y1 = 9, 21
    if seal == "night":
        for xa in (11,):                                           # big braziers on the beam ends
            o.mbox(xa + 1, 13, 35, xa + 4, 17, 36, "iron")
            o.mbox(xa, 12, 36, xa + 5, 18, 37, "iron")
            o.mbox(xa + 1, 13, 37, xa + 4, 17, 40, "fire")
            o.mbox(xa + 2, 14, 40, xa + 3, 16, 43, "fire_yellow")
            o.mbox(xa + 1, 14, 40, xa + 2, 15, 41, "fire")
        for xa in (16,):                                           # lanterns just inside the doors
            o.mbox(xa + 1, 11, 22, xa + 2, 12, 25, "iron")
            o.mbox(xa, 10, 21, xa + 3, 13, 22, "iron")
            o.mbox(xa, 10, 18, xa + 3, 13, 21, "lantern")
            o.mbox(xa, 10, 17, xa + 3, 13, 18, "iron")
    elif seal == "hp30":
        x0 = 2
        o.mbox(x0 + 5, 18, 26, x0 + 7, 20, 58, "timber_dark")
        o.mbox(x0 + 1, 18, 54, x0 + 11, 20, 55, "timber_dark")
        o.mbox(x0 + 5, 18, 58, x0 + 7, 20, 60, "steel")
        o.mbox(x0 + 2, 17, 42, x0 + 10, 18, 54, "crimson")
        o.mbox(x0 + 5, 17, 42, x0 + 7, 18, 44, None)
        o.mbox(x0 + 2, 17, 46, x0 + 10, 18, 47, "crimson_dark")
        o.mbox(x0 + 4, 16, 48, x0 + 8, 17, 52, "iron")             # skull plate
        o.mbox(x0 + 5, 16, 50, x0 + 6, 17, 51, "bone")
    elif seal == "champion":
        x0 = 2
        o.mbox(x0 + 5, 10, 26, x0 + 7, 12, 46, "timber")
        o.mbox(x0 + 3, 8, 46, x0 + 9, 14, 52, "bone")              # skull
        o.mbox(x0 + 4, 8, 48, x0 + 5, 9, 50, "iron"); o.mbox(x0 + 7, 8, 48, x0 + 8, 9, 50, "iron")
        o.mbox(x0 + 4, 8, 46, x0 + 8, 9, 47, "iron")
        for k, (dx, dz) in enumerate(((0, 0), (1, 1), (2, 3), (2, 5))):   # horns
            o.mbox(x0 + 2 - dx, 10, 50 + dz, x0 + 3 - dx, 12, 52 + dz, "bone")
            o.mbox(x0 + 9 + dx, 10, 50 + dz, x0 + 10 + dx, 12, 52 + dz, "bone")
        o.mbox(x0 + 4, 10, 52, x0 + 8, 12, 54, "gold")             # crown band
        o.mbox(x0 + 4, 10, 54, x0 + 5, 12, 56, "gold"); o.mbox(x0 + 7, 10, 54, x0 + 8, 12, 56, "gold")
    elif seal == "shield":
        def shield(cu):
            for u in range(int(cu - 4), int(cu + 4) + 1):
                for z in range(10, 20):
                    d = (u + 0.5 - cu) ** 2 + (z + 0.5 - 14.5) ** 2
                    if d <= 9:
                        o.set(u, 7, z, "iron" if d > 4 else "crimson")
            o.box(int(cu) - 1, 6, 13, int(cu) + 1, 7, 15, "steel")
        for cu in (4.5, 11.5, 36.5, 43.5):
            shield(cu)
        for xa in (11, 33):                                        # a pavise each side of the path
            if o.free(xa, 2, 2, xa + 4, 4, 14):
                o.box(xa, 2, 2, xa + 4, 3, 14, "pavise")
                o.box(xa + 1, 2, 2, xa + 3, 3, 14, "pavise_b")
                o.box(xa, 2, 13, xa + 4, 3, 14, "iron")
                o.box(xa + 1, 3, 2, xa + 3, 4, 9, "timber")
    return base, o


def broken_barricade():
    g = capture("camp_barricade")
    g.box(11, 0, 3, 21, 16, 20, None)                              # the middle is smashed open
    g.box(11, 3, 1, 21, 13, 3, "earth_dark")
    for x in (12, 18):                                             # fallen logs lying across, mirrored
        g.box(x, 1, 1, x + 2, 15, 3, "timber_dark")
        g.box(x, 0, 1, x + 2, 1, 3, "timber_light")
    mbox(g, 9, 7, 6, 11, 9, 8, "soot")
    return g


def trampled_ring():
    """Ground ring of trodden dark earth (one voxel thin), four clean gaps on the diagonals."""
    import math
    g = V.Grid(96, 96, 1)
    for x in range(96):
        for y in range(96):
            dx, dy = x + 0.5 - 48, y + 0.5 - 48
            d = math.hypot(dx, dy)
            if abs(abs(dx) - abs(dy)) < 5:
                continue
            if 35 <= d < 41:
                g.set(x, y, 0, "trodden")
            elif 41 <= d < 43:
                g.set(x, y, 0, "trodden_b")
    return g


if __name__ == "__main__":
    which = set(sys.argv[1:])
    def want(k):
        return not which or k in which
    if want("pieces"):
        finish("camp_armor_rack", armor_rack())
        finish("camp_shield_pile", shield_pile())
        finish("camp_war_banner", war_banner())
        finish("camp_pavise_row", pavise_row())
        finish("camp_champion_totem", champion_totem())
        finish("camp_command_tent_grand", command_tent_grand())
        finish("camp_barricade_broken", broken_barricade())
        finish("seal_trampled_ring", trampled_ring())
    if want("gates"):
        for seal in ("night", "hp30", "champion", "shield"):
            for v in "abc":
                base, o = gate_overlay(v, seal)
                finish(f"camp_gate_ov_{seal}_{v}", o.g, preview_grid=o.combined() if v == "a" or seal == "shield" else None)
