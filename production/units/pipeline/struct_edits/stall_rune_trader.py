"""Rune trader stall (reviews: goods are tiny scattered dots on white boxes, blank rear, litter).
- The white goods blocks on the counter become dark rune stones, so their coloured glow bars read as glowing runes.
- Rear cloth sign in the awning teal with a cyan rune glyph; litter removed (stallkit)."""
from _common import load, finish, ve, drop_floating
from stallkit import rear_sign, specks, join_awning

m = load("stall_rune_trader")
s = m.vm.solid
STONE = {"#e7decb": "#4c4c5b", "#f6f3e9": "#5d5c70"}     # goods share the counter's cream: select them by position
for (x0, x1, y0, y1) in ((33, 50, 19, 30), (5, 13, 33, 39)):
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            for z in range(4, 64):
                c = m.color(x, y, z)
                if c in STONE:
                    m.vm.face[x, y, z] = ve._lin(STONE[c])


def glyph(p):
    p(10, 25, 34, 36, "#9beff7")          # stave
    p(22, 23, 29, 41, "#9beff7")          # crossbar
    for k in range(5):                    # branches
        p(15 + k, 16 + k, 31 + k, 31 + k, "#9beff7")
        p(15 + k, 16 + k, 39 - k, 39 - k, "#9beff7")


rear_sign(m, "#2a9d8f", "#1f776c", glyph)
specks(m)
join_awning(m)
drop_floating(m, 8)               # loose platform-edge bits
finish(m, "stall_rune_trader")
