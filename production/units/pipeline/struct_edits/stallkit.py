"""Shared edits for the four open merchant stalls (rune trader, tower architect, relic dealer, gambler: one frame,
58 x 54 x 72). Both reviewers on every stall: the rear is one blank brown cabinet face (x 4) seen from the other
corner, and loose white/grey single voxels litter the grass.
- rear_sign(): a cloth sign in the stall's awning colour hangs on a timber bar on the rear face (x 2..3), gold border,
  with the stall's own emblem painted on it.
- specks(): small grounded white/grey bits off the platform are removed (green tufts and flowers stay)."""
import numpy as np
from collections import deque
from _common import ve
import glb_vox

WOOD_D, GOLD = "#60452c", "#f2c14e"
Z0, Z1, Y0, Y1 = 22, 49, 7, 27


def rear_sign(m, cloth, cloth_d, emblem):
    m.box(2, 3, Y1 + 1, Y1 + 2, Z0 - 2, Z1 + 2, WOOD_D)       # hanging bar, on the cabinet face x 4
    for y in range(Y0, Y1 + 1):
        for z in range(Z0, Z1 + 1):
            edge = z in (Z0, Z1) or y == Y1
            m.box(2, 3, y, y, z, z, GOLD if edge else cloth)
    m.paint(2, 3, Y0, Y0 + 1, Z0 + 1, Z1 - 1, cloth_d)       # hem
    for z in range(Z0 + 2, Z1 - 1, 4):                        # swallowtail fringe
        m.carve(2, 3, Y0, Y0, z, z + 1)
    emblem(lambda y0, y1, z0, z1, col: m.paint(2, 2, y0, y1, z0, z1, col))


def specks(m, max_vox=8):
    s = m.vm.solid
    lab = np.zeros(s.shape, np.int32)
    k = gone = 0
    for start in zip(*np.nonzero(s[:, :4, :])):
        if lab[start]:
            continue
        k += 1
        q = deque([start])
        lab[start] = k
        pts = []
        while q and len(pts) <= max_vox:
            p = q.popleft()
            pts.append(p)
            for d in glb_vox.DIRS:
                n = (p[0] + d[0], p[1] + d[1], p[2] + d[2])
                if all(0 <= n[i] < s.shape[i] for i in range(3)) and s[n] and not lab[n]:
                    lab[n] = k
                    q.append(n)
        if q or len(pts) > max_vox:
            continue
        c = glb_vox._linear_to_srgb(m.vm.base(*pts[0]))
        c = np.clip(c, 0, 1)
        if c.max() - c.min() < 0.12 and c.mean() > 0.45:       # white / grey (not green tufts or flowers)
            for p in pts:
                s[p] = False
            gone += 1
    print("specks removed:", gone)


def join_awning(m):
    """The four stepped awning planks only touched along edges (FLOATING in components()): one riser row per step
    joins them into one stepped cloth; the small hanging sign board at x 56..57 gets an iron bracket to the post."""
    for x, y in ((14, 50), (25, 47), (36, 43)):
        col = m.color(x, y - 1, 35)
        m.box(x, x, y, y, 0, 71, col)
    if m.vm.solid[56, 30, 8]:
        m.box(42, 57, 31, 32, 8, 9, "#4b4a4b")
