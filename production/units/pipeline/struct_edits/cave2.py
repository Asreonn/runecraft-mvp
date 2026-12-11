"""Cave edits after the free-model reviews (both: no dark cave mouth, the timber portal stands detached in front of the
rock, crystals unreadable, a floating grass slab).
- The rock grows forward over the portal (a slate hood with a grass top from the rock face x55 to the portal x68,
  plus the right cheek), so the portal is the timber frame of a tunnel cut into the hill.
- A dark mouth: the tunnel is carved 9 voxels into the rock face; back wall near black, sides and ceiling dark slate.
- Two chunky cyan crystal clusters (tapered stacks) stand at the portal feet.
- Floating grass slab and litter specks removed."""
from _common import load, finish, drop_floating

m = load("cave2")
SLATE, SLATE_D, GRASS, GRASS_L = "#636174", "#4c4c5b", "#3f9c45", "#65b85c"
BLACK, DARK = "#15141b", "#2a2933"
CY, CY_L, CY_D, VIO = "#6ee0ed", "#99eef6", "#3fb8c9", "#9b7be0"
s = m.vm.solid


def fill_empty(x0, x1, y0, y1, z0, z1, col):
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            for z in range(z0, z1 + 1):
                if not s[x, y, z]:
                    m.box(x, x, y, y, z, z, col)


# rock hood over the portal and the right cheek
fill_empty(56, 68, 35, 46, 28, 86, SLATE)
m.box(56, 68, 47, 47, 28, 86, GRASS)
m.box(56, 68, 47, 47, 28, 29, GRASS_L)
fill_empty(56, 68, 0, 34, 77, 86, SLATE)
m.paint(56, 68, 0, 46, 86, 86, SLATE_D)

# dark mouth
m.carve(47, 68, 3, 34, 38, 76)
m.box(46, 46, 3, 34, 38, 76, BLACK)
m.paint(47, 68, 3, 34, 37, 37, DARK)
m.paint(47, 68, 3, 34, 77, 77, DARK)
m.paint(47, 68, 35, 35, 38, 76, DARK)
m.paint(47, 55, 2, 2, 38, 76, DARK)


def crystal(x0, z0, h):
    fill_empty(x0, x0 + 6, 0, h, z0, z0 + 6, CY_D)
    fill_empty(x0 + 1, x0 + 5, h + 1, h + 7, z0 + 1, z0 + 5, CY)
    fill_empty(x0 + 2, x0 + 4, h + 8, h + 12, z0 + 2, z0 + 4, CY_L)
    m.paint(x0, x0 + 6, h - 1, h, z0, z0 + 6, VIO)


crystal(75, 86, 6)
crystal(83, 92, 3)
crystal(75, 16, 5)
crystal(68, 12, 2)
drop_floating(m, 120)
finish(m, "cave2")
