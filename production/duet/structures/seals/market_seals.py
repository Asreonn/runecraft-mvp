"""bazaar_expensive and the seal standing stones.

stall_rich_ov_<kind>, castle5_booth_rich_ov_<kind>  overlays in each stall/booth frame (24x24x28): a royal guard
    at the front corner, a price board with a gold coin on a post at the other corner, gold coin stacks on the
    counter's front edge where the counter is free.
stall_castle_rich      swap for stall_castle: the same overlay baked in, and a gold-banded locked chest on the
    shelf in place of the walnut sack.
seal_stone_<mod>       one standing stone per seal: stone plinth, menhir with the seal glyph as a warm glowing
    inlay on its front and back, gold cap. Glyphs are clean 11x11 pixel shapes in the seal-card icon language.
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from seallib import V, P, capture, clone, Overlay, mbox, finish

STALLS = ["blacksmith", "castle", "gambler", "money_changer", "priest", "relic_dealer", "rune_trader", "tower_architect"]
BOOTHS = ["smith", "keeper", "packer", "runesmith"]


def guard(o, x0):
    """3x3 royal guard standing on the floor (z1) with a spear, front -y."""
    if not o.free(x0, 0, 1, x0 + 4, 3, 21):
        return False
    o.box(x0, 1, 1, x0 + 3, 3, 2, "iron")                       # boots
    o.box(x0, 1, 2, x0 + 1, 3, 6, "royal_dark"); o.box(x0 + 2, 1, 2, x0 + 3, 3, 6, "royal_dark")
    o.box(x0, 1, 6, x0 + 3, 3, 11, "steel")                     # mail
    o.box(x0, 0, 6, x0 + 3, 1, 10, "royal")                     # tabard
    o.box(x0 + 1, 0, 7, x0 + 2, 1, 9, "gold")
    o.box(x0, 0, 10, x0 + 3, 1, 11, "gold")                     # belt line
    o.box(x0, 1, 11, x0 + 3, 3, 13, "hide")                     # face
    o.box(x0, 1, 13, x0 + 3, 3, 15, "steel")                    # helmet
    o.box(x0 + 1, 1, 15, x0 + 2, 3, 16, "royal")                # crest
    o.box(x0, 0, 12, x0 + 3, 1, 13, "iron")                     # visor line
    sx = x0 + 3
    o.box(sx, 1, 1, sx + 1, 2, 19, "timber_light")              # spear
    o.box(sx, 1, 19, sx + 1, 2, 21, "steel")
    return True


def price_board(o, x0):
    if not o.free(x0, 0, 1, x0 + 4, 2, 14):
        return False
    o.box(x0 + 1, 1, 1, x0 + 3, 2, 9, "frame_wood")
    o.box(x0, 0, 8, x0 + 4, 1, 14, "timber_light")
    o.box(x0, 0, 13, x0 + 4, 1, 14, "crimson")
    o.box(x0 + 1, 0, 9, x0 + 3, 1, 12, "gold")
    o.box(x0, 0, 10, x0 + 4, 1, 11, "gold")
    o.box(x0 + 1, 0, 10, x0 + 3, 1, 11, "brass")
    return True


def coins(o):
    for x, h in ((5, 2), (8, 3), (15, 3), (18, 2)):
        for y in (3,):
            if o.free(x, y, 8, x + 2, y + 2, 8 + h):
                o.box(x, y, 8, x + 2, y + 2, 8 + h, "gold")
                o.box(x, y, 8 + h - 1, x + 1, y + 1, 8 + h, "brass")


def rich_overlay(base):
    o = Overlay(base)
    guard(o, 20) or guard(o, 0)
    price_board(o, 0) or price_board(o, 20)
    coins(o)
    return o


def castle_rich():
    g = capture("stall_castle")
    g.box(10, 17, 7, 13, 19, 10, None)                          # the walnut sack goes
    g.box(10, 17, 12, 13, 19, 15, None)
    g.box(9, 16, 7, 15, 20, 11, "walnut")                       # locked chest on the shelf
    g.box(9, 16, 9, 15, 20, 10, "gold")
    g.box(9, 16, 7, 10, 20, 11, "gold"); g.box(14, 16, 7, 15, 20, 11, "gold")
    g.box(11, 15, 8, 13, 16, 10, "steel"); g.box(11, 15, 8, 12, 16, 9, "iron")
    o = rich_overlay(g)
    return o.combined()


GLYPHS = {
    "castle15": ["#.#.....#.#", "###.....###", "###.....###", "###.#.#.###", "###########", "###########",
                 "###########", "####...####", "####...####", "####...####", "####...####"],
    "hp30": ["...#####...", "..#######..", ".#########.", ".#########.", ".##..#..##.", ".##..#..##.",
             ".#########.", "..###.###..", "...#####...", "...#.#.#...", "...#####..."],
    "shield_escort": ["###########", "#####.#####", "#####.#####", "##.......##", "#####.#####", ".####.####.",
                      ".####.####.", "..###.###..", "...##.##...", "....#.#....", ".....#....."],
    "bazaar_expensive": [".....#.....", ".#########.", ".#...#...#.", ".#...#...#.", "###..#..###", "###..#..###",
                         ".....#.....", ".....#.....", ".....#.....", "...#####...", "..#######.."],
    "night": ["....####...", "..####.....", ".###.....#.", ".###....###", "###......#.", "###........",
              "###........", ".###.......", ".###.......", "..####.....", "....####..."],
    "fast_swarm": ["...........", "#....#.....", "##...##....", ".##...##...", "..##...##..", "...##...##.",
                   "..##...##..", ".##...##...", "##...##....", "#....#.....", "..........."],
    "no_terrain": ["...#####...", ".##.....##.", ".#.....###.", "#.....###.#", "#....###..#", "#...###...#",
                   "#..###....#", "#.###.....#", ".###.....#.", ".##.....##.", "...#####..."],
    "two_entries": ["......#....", "......##...", "#########..", "......##...", "......#....", "...........",
                    "......#....", "......##...", "#########..", "......##...", "......#...."],
    "double_champion": ["#....#....#", "##..###..##", "###########", "###########", "...........", "..#######..",
                        ".##..#..##.", ".##..#..##.", ".#########.", "..##.#.##..", "..#######.."],
}


def seal_stone(mod):
    g = V.Grid(24, 16, 44)
    g.box(2, 1, 0, 22, 15, 2, "stone_dark")
    g.box(3, 2, 2, 21, 14, 4, "stone")
    g.vary("stone", ["stone_b", "stone_c"], cell=(3, 3, 2), seed=5, prob=0.35)
    g.box(5, 4, 4, 18, 12, 34, "stone_light")
    g.vary("stone_light", ["stone_c"], cell=(4, 4, 3), seed=8, prob=0.3)
    g.box(6, 5, 34, 17, 11, 37, "stone_light")
    g.box(8, 6, 37, 15, 10, 39, "stone_c")
    g.box(10, 7, 39, 13, 9, 40, "gold")
    g.box(5, 4, 6, 18, 12, 7, "gold")                           # gold band near the foot
    rows = GLYPHS[mod]
    for face_y in (4, 11):
        g.box(5, face_y, 14, 18, face_y + 1, 27, "stone_dark")  # recessed panel frame
        for k, row in enumerate(rows):
            z = 26 - k
            for i, ch in enumerate(row):
                x = 6 + i if face_y == 4 else 16 - i
                g.set(x, face_y, z, "seal_glow" if ch == "#" else "stone_dark")
    return g


if __name__ == "__main__":
    which = set(sys.argv[1:])
    if not which or "rich" in which:
        for k in STALLS:
            if k == "castle":
                continue
            o = rich_overlay(capture(f"stall_{k}"))
            finish(f"stall_rich_ov_{k}", o.g, preview_grid=o.combined() if k == "rune_trader" else None)
        for k in BOOTHS:
            o = rich_overlay(capture(f"castle5_booth_{k}"))
            finish(f"castle5_booth_rich_ov_{k}", o.g, preview_grid=o.combined() if k == "smith" else None)
        finish("stall_castle_rich", castle_rich())
    if not which or "stones" in which:
        for mod in GLYPHS:
            finish(f"seal_stone_{mod}", seal_stone(mod))
