"""Castle stall edits after the free-model reviews (both: reads as a closed stone keep - the shop window on the +x
face shows three muted grey/cream boxes, no timber, no goods; loose specks around the base).
- Window goods become readable wares: a royal-blue cloth bolt with a gold band, a timber treasure chest with a gold
  lid rim, a stack of gold coins (x42..48, y22..30).
- Timber jambs (2 voxels) frame the shop window on the x51 face.
- Royal-blue banners with a gold crown on the three blank stone walls (proud on -x / -z, painted on +z) so the
  stall reads from the other corners too.
- Loose white specks on the grass removed."""
from _common import load, finish, drop_floating
from stallkit import specks

m = load("stall_castle")
s = m.vm.solid
BLUE, BLUE_D, GOLD, GOLD_D, WOOD, WOOD_D = "#3e7cc9", "#2f63a6", "#f2c14e", "#b9811a", "#9a6a3c", "#60452c"


def recolour(z0, z1, fn):
    for x in range(42, 49):
        for y in range(22, 31):
            for z in range(z0, z1 + 1):
                if s[x, y, z] and m.color(x, y, z) not in ("#ffeaa9", "#fff2ae"):
                    m.box(x, x, y, y, z, z, fn(x, y, z))


recolour(21, 27, lambda x, y, z: GOLD if z in (23, 24) else (BLUE_D if y == 22 else BLUE))
recolour(37, 42, lambda x, y, z: GOLD if y >= 27 and (x in (42, 48) or z in (37, 42) or y == 27) else
         (GOLD_D if z == 40 and y in (25, 26) else WOOD))
recolour(47, 53, lambda x, y, z: GOLD_D if y % 2 else GOLD)
m.box(51, 52, 4, 39, 12, 13, WOOD)
m.box(51, 52, 4, 39, 57, 58, WOOD)
m.box(51, 52, 38, 39, 12, 58, WOOD_D)


def banner(put, a0):
    """10-wide royal banner hanging from a gold rod: gold edges, gold crown emblem, swallowtail hem.
    put(y0, y1, a0, a1, col) draws on the wall plane, a = the along-wall axis."""
    put(35, 36, a0 - 1, a0 + 10, GOLD)
    put(12, 34, a0, a0 + 9, BLUE)
    put(12, 34, a0, a0, GOLD)
    put(12, 34, a0 + 9, a0 + 9, GOLD)
    put(12, 13, a0 + 1, a0 + 8, BLUE_D)
    put(22, 23, a0 + 2, a0 + 7, GOLD)              # crown band
    for k in (2, 4, 7):
        put(24, 27, a0 + k, a0 + k + (1 if k != 4 else 1), GOLD)


for z0 in (14, 44):                                    # -x wall: proud banners x 1..2
    banner(lambda y0, y1, a0, a1, c: m.box(1, 2, y0, y1, a0, a1, c), z0)
    m.carve(1, 2, 12, 13, z0 + 4, z0 + 5)
for x0 in (12, 32):                                    # -z wall: proud banners z 1..2; +z wall: painted
    banner(lambda y0, y1, a0, a1, c: m.box(a0, a1, y0, y1, 1, 2, c), x0)
    m.carve(x0 + 4, x0 + 5, 12, 13, 1, 2)
    banner(lambda y0, y1, a0, a1, c: m.paint(a0, a1, y0, y1, 67, 67, c), x0)
specks(m)
drop_floating(m, 8)
finish(m, "stall_castle")
