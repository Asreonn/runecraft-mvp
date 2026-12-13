"""Blocky decoration builders shared by all biomes (trees, rocks, plants, props).

Every builder draws into a big voxlib Grid canvas around (CX, CY) with the
ground at z = 0, then tilegen.crop() trims it. Shapes are stacked boxes only:
no cones, no round blobs. Shade variation uses Grid.vary in block-sized cells.
"""
import random
import numpy as np
from tilegen import canvas, crop

CX = CY = 36


def knock(g, x0, y0, z0, x1, y1, z1, k=1):
    """Clear the four vertical edges (k x k) of a box: softer, chunkier silhouette."""
    for xa, ya in ((x0, y0), (x1 - k, y0), (x0, y1 - k), (x1 - k, y1 - k)):
        g.box(xa, ya, z0, xa + k, ya + k, z1, None)


def cbox(g, cx, cy, z0, w, d, h, mat):
    x0, y0 = cx - w // 2, cy - d // 2
    g.box(x0, y0, z0, x0 + w, y0 + d, z0 + h, mat)
    return x0, y0, x0 + w, y0 + d


# ------------------------------------------------------------------ trees --
def leaf_box(g, cx, cy, z0, w, d, h, L, rnd, bumps=2):
    x0, y0, x1, y1 = cbox(g, cx, cy, z0, w, d, h, L["base"])
    g.box(x0, y0, z0, x1, y1, z0 + 1, L["dark"])
    g.box(x0 + 1, y0 + 1, z0 + h - 1, x1 - 1, y1 - 1, z0 + h, L["light"])
    knock(g, x0, y0, z0, x1, y1, z0 + h, 1)
    # a few leaf clumps sticking out of the sides (2x2x2)
    for _ in range(bumps):
        side = rnd.choice("NSEW")
        zz = z0 + rnd.randint(1, max(1, h - 3))
        if side in "NS":
            xx = rnd.randint(x0 + 1, x1 - 3)
            yy = y1 if side == "N" else y0 - 1
            g.box(xx, yy, zz, xx + 2, yy + 1, zz + 2, L["base"])
        else:
            yy = rnd.randint(y0 + 1, y1 - 3)
            xx = x1 if side == "E" else x0 - 1
            g.box(xx, yy, zz, xx + 1, yy + 2, zz + 2, L["base"])


def trunk(g, cx, cy, w, h, Bk, z0=0, flare=True):
    x0, y0, x1, y1 = cbox(g, cx, cy, z0, w, w, h, Bk["base"])
    if flare:
        # root flare: one voxel stubs on each side at the base
        g.box(cx - 1, y0 - 1, z0, cx + 1, y0, z0 + 2, Bk["dark"])
        g.box(cx - 1, y1, z0, cx + 1, y1 + 1, z0 + 1, Bk["dark"])
        g.box(x0 - 1, cy - 1, z0, x0, cy + 1, z0 + 1, Bk["dark"])
        g.box(x1, cy, z0, x1 + 1, cy + 2, z0 + 2, Bk["dark"])
    return x0, y0, x1, y1


def finish_tree(g, L, Bk, seed):
    g.vary(L["base"], [L["alt"]], cell=(3, 3, 2), seed=seed, prob=0.35, brick=False)
    g.vary(Bk["base"], [Bk["alt"]], cell=(2, 2, 3), seed=seed + 1, prob=0.4)


def tree(kind, L, Bk, seed=1, scale=1.0):
    """kind: big, tall, small, round, lean. Canopies are stacked boxes."""
    rnd = random.Random(seed)
    g = canvas()
    s = lambda v: max(1, int(round(v * scale)))
    cx, cy = CX, CY
    if kind == "big":
        trunk(g, cx, cy, s(4), s(11), Bk)
        g.box(cx - s(5), cy - 1, s(9), cx + s(5), cy + 1, s(11), Bk["base"])   # branches
        leaf_box(g, cx, cy, s(10), s(18), s(16), s(6), L, rnd, 3)
        leaf_box(g, cx + 1, cy - 1, s(16), s(13), s(13), s(5), L, rnd, 2)
        leaf_box(g, cx - 1, cy + 1, s(21), s(8), s(8), s(3), L, rnd, 0)
    elif kind == "tall":
        trunk(g, cx, cy, s(3), s(14), Bk)
        leaf_box(g, cx, cy, s(11), s(12), s(12), s(6), L, rnd, 2)
        leaf_box(g, cx, cy, s(17), s(10), s(10), s(6), L, rnd, 2)
        leaf_box(g, cx, cy, s(23), s(6), s(6), s(4), L, rnd, 0)
    elif kind == "small":
        trunk(g, cx, cy, s(2), s(6), Bk, flare=False)
        leaf_box(g, cx, cy, s(5), s(10), s(10), s(5), L, rnd, 1)
        leaf_box(g, cx, cy, s(10), s(6), s(6), s(3), L, rnd, 0)
    elif kind == "round":
        trunk(g, cx, cy, s(3), s(9), Bk)
        leaf_box(g, cx, cy, s(8), s(10), s(10), s(9), L, rnd, 0)
        for dx, dy, dz in ((-5, 0, 2), (5, 0, 1), (0, -5, 3), (0, 5, 2)):
            leaf_box(g, cx + s(dx), cy + s(dy), s(8 + dz), s(6), s(6), s(6), L, rnd, 0)
        leaf_box(g, cx, cy, s(17), s(6), s(6), s(4), L, rnd, 0)
    elif kind == "lean":
        x = cx
        for i, z in enumerate(range(0, s(14), s(3))):
            g.box(x - 1, cy - 1, z, x + 2, cy + 2, z + s(3) + 1, Bk["base"])
            if i >= 1:
                x += 1
        g.box(cx - 2, cy - 1, 0, cx, cy + 1, 1, Bk["dark"])
        leaf_box(g, x + 2, cy, s(13), s(12), s(11), s(5), L, rnd, 2)
        leaf_box(g, x + 3, cy, s(18), s(7), s(7), s(3), L, rnd, 0)
    finish_tree(g, L, Bk, seed)
    return crop(g, pivot=(cx, cy))


def pine(L, Bk, layers=6, base_w=14, step=2, lh=3, trunk_h=4, snow=None, seed=1, top_w=2):
    """Stepped pine: boxes narrowing upward (never a cone). snow caps each step."""
    rnd = random.Random(seed)
    g = canvas()
    cx, cy = CX, CY
    trunk(g, cx, cy, 2 if base_w < 10 else 3, trunk_h + 2, Bk, flare=base_w >= 10)
    z = trunk_h
    w = base_w
    for i in range(layers):
        x0, y0, x1, y1 = cbox(g, cx, cy, z, w, w, lh, L["base"])
        g.box(x0, y0, z, x1, y1, z + 1, L["dark"])
        knock(g, x0, y0, z, x1, y1, z + lh, 1)
        if snow:
            g.box(x0 + 1, y0 + 1, z + lh - 1, x1 - 1, y1 - 1, z + lh, snow)
            # snow drips over a few edges
            for _ in range(3 if w >= 4 else 0):
                side = rnd.choice("NSEW")
                if side in "NS":
                    xx = rnd.randint(x0 + 1, x1 - 2)
                    g.box(xx, y0 if side == "S" else y1 - 1, z + lh - 2, xx + 1 + (w > 6),
                          (y0 if side == "S" else y1 - 1) + 1, z + lh - 1, snow)
                else:
                    yy = rnd.randint(y0 + 1, y1 - 2)
                    g.box(x0 if side == "W" else x1 - 1, yy, z + lh - 2,
                          (x0 if side == "W" else x1 - 1) + 1, yy + 1 + (w > 6), z + lh - 1, snow)
        z += lh - 1
        w = max(top_w, w - step)
    cbox(g, cx, cy, z, top_w, top_w, 2, snow or L["light"])
    g.vary(L["base"], [L["alt"]], cell=(3, 3, 2), seed=seed, prob=0.35, brick=False)
    return crop(g, pivot=(cx, cy))


def snag(Bk, h=16, seed=1, w=3, branches=3, ember=None):
    """Dead/burnt tree: chunky trunk with stubby side branches."""
    rnd = random.Random(seed)
    g = canvas()
    cx, cy = CX, CY
    trunk(g, cx, cy, w, h, Bk)
    cbox(g, cx, cy, h, w - 1, w - 1, 2, Bk["base"])
    for i in range(branches):
        z = rnd.randint(h // 3, h - 2)
        side = "NSEW"[i % 4]
        L = rnd.randint(3, 5)
        if side == "E":
            g.box(cx + w // 2, cy - 1, z, cx + w // 2 + L, cy + 1, z + 2, Bk["base"])
            g.box(cx + w // 2 + L - 2, cy - 1, z + 2, cx + w // 2 + L, cy + 1, z + 4, Bk["base"])
        elif side == "W":
            g.box(cx - w // 2 - L, cy - 1, z, cx - w // 2, cy + 1, z + 2, Bk["base"])
        elif side == "N":
            g.box(cx - 1, cy + w // 2, z, cx + 1, cy + w // 2 + L, z + 2, Bk["base"])
            g.box(cx - 1, cy + w // 2 + L - 2, z + 2, cx + 1, cy + w // 2 + L, z + 3, Bk["base"])
        else:
            g.box(cx - 1, cy - w // 2 - L, z, cx + 1, cy - w // 2, z + 2, Bk["base"])
    g.vary(Bk["base"], [Bk["alt"]], cell=(2, 2, 3), seed=seed, prob=0.45)
    if ember:
        xs, ys, zs = np.nonzero(g.v == g.mid(Bk["alt"]))
        for x, y, z in list(zip(xs, ys, zs))[::9]:
            g.v[x, y, z] = g.mid(ember)
    return crop(g, pivot=(cx, cy))


# ------------------------------------------------------------------ rocks --
def rock_body(g, cx, cy, z0, w, d, h, mats, rnd, cap=None, chip=True):
    x0, y0, x1, y1 = cbox(g, cx, cy, z0, w, d, h, mats[0])
    knock(g, x0, y0, z0 + 1, x1, y1, z0 + h, 1)
    if h >= 4 and w >= 5:
        # stepped top: upper third inset on one or two random sides
        top = z0 + h - max(1, h // 3)
        for side in rnd.sample("NSEW", 2):
            if side == "N":
                g.box(x0, y1 - 1, top, x1, y1, z0 + h, None)
            elif side == "S":
                g.box(x0, y0, top, x1, y0 + 1, z0 + h, None)
            elif side == "E":
                g.box(x1 - 1, y0, top, x1, y1, z0 + h, None)
            else:
                g.box(x0, y0, top, x0 + 1, y1, z0 + h, None)
    if chip:
        for _ in range(2):
            xx = rnd.choice((x0, x1 - 1))
            yy = rnd.choice((y0, y1 - 1))
            g.set(xx, yy, z0 + h - 1, None)
    if cap:
        # cap on the top surface of this body only
        for x in range(x0, x1):
            for y in range(y0, y1):
                col = np.nonzero(g.v[x, y, z0:z0 + h])[0]
                if len(col) and rnd.random() < 0.7:
                    g.v[x, y, z0 + col.max()] = g.mid(cap)
    return x0, y0, x1, y1


def boulder(mats, w=10, d=9, h=7, seed=1, cap=None, second=True):
    rnd = random.Random(seed)
    g = canvas()
    rock_body(g, CX, CY, 0, w, d, h, mats, rnd, cap=cap)
    if second:
        rock_body(g, CX + w // 3, CY - d // 4, 0, max(3, w // 2), max(3, d // 2), max(2, h // 2),
                  mats, rnd)
    g.vary(mats[0], mats[1:], cell=(3, 3, 2), seed=seed, prob=0.45)
    return crop(g)


def crag(mats, parts, seed=1, cap=None):
    """parts: list of (dx, dy, w, d, h) rock bodies; tall jagged outcrop."""
    rnd = random.Random(seed)
    g = canvas()
    for dx, dy, w, d, h in parts:
        rock_body(g, CX + dx, CY + dy, 0, w, d, h, mats, rnd, cap=cap)
    g.vary(mats[0], mats[1:], cell=(3, 3, 3), seed=seed, prob=0.45)
    return crop(g)


def stones(mats, parts, seed=1, cap=None):
    rnd = random.Random(seed)
    g = canvas()
    for dx, dy, w, d, h in parts:
        x0, y0, x1, y1 = cbox(g, CX + dx, CY + dy, 0, w, d, h, rnd.choice(mats))
        if w >= 3 and d >= 3:
            g.set(x0, y0, h - 1, None)
            g.set(x1 - 1, y1 - 1, h - 1, None)
        if cap:
            g.box(x0 + 1, y0 + 1, h - 1, x1 - 1, y1 - 1, h, cap) if w > 2 else None
    return crop(g)


def cairn(mats, seed=1, levels=5, base=8):
    rnd = random.Random(seed)
    g = canvas()
    z = 0
    w = base
    for i in range(levels):
        dx, dy = rnd.randint(-1, 1), rnd.randint(-1, 1)
        hh = 2 if i < levels - 1 else 3
        x0, y0, x1, y1 = cbox(g, CX + dx, CY + dy, z, w, w - 1, hh, mats[i % len(mats)])
        knock(g, x0, y0, z, x1, y1, z + hh, 1)
        z += hh
        w = max(3, w - 1 - (i % 2))
    return crop(g)


def spire(mats, levels, seed=1, lean=(0, 0), cap=None, vary_cell=(3, 3, 3)):
    """levels: list of (w, d, h) from bottom; each box centred, shifted by lean per level."""
    rnd = random.Random(seed)
    g = canvas()
    z = 0
    for i, (w, d, h) in enumerate(levels):
        cx, cy = CX + lean[0] * i, CY + lean[1] * i
        x0, y0, x1, y1 = cbox(g, cx, cy, z, w, d, h, mats[0])
        if w >= 4:
            knock(g, x0, y0, z, x1, y1, z + h, 1)
        if cap and i == len(levels) - 1:
            g.box(x0, y0, z + h - 1, x1, y1, z + h, cap)
        z += h
    g.vary(mats[0], mats[1:], cell=vary_cell, seed=seed, prob=0.45)
    return crop(g, pivot=(CX, CY))


def banded(g, mats, z_band=2):
    """Recolour every solid voxel by horizontal band (canyon layers)."""
    xs, ys, zs = np.nonzero(g.v)
    for x, y, z in zip(xs, ys, zs):
        g.v[x, y, z] = g.mid(mats[(z // z_band) % len(mats)])


def arch(mats, span=12, h=14, w=4, d=5, seed=1, band=None):
    rnd = random.Random(seed)
    g = canvas()
    for sx in (-1, 1):
        cx = CX + sx * (span // 2 + w // 2)
        x0, y0, x1, y1 = cbox(g, cx, CY, 0, w + 2, d + 1, 3, mats[0])
        cbox(g, cx, CY, 3, w, d, h - 3, mats[0])
    x0 = CX - span // 2 - w
    g.box(x0, CY - d // 2, h, x0 + span + 2 * w, CY - d // 2 + d, h + 4, mats[0])
    g.box(x0 + 2, CY - d // 2, h + 4, x0 + span + 2 * w - 3, CY - d // 2 + d, h + 6, mats[0])
    g.box(CX - span // 2, CY - d // 2, h - 2, CX - span // 2 + 2, CY - d // 2 + d, h, mats[0])
    g.box(CX + span // 2 - 2, CY - d // 2, h - 2, CX + span // 2, CY - d // 2 + d, h, mats[0])
    if band:
        banded(g, band)
    else:
        g.vary(mats[0], mats[1:], cell=(3, 3, 3), seed=seed, prob=0.45)
    return crop(g)


def columns(mats, cols, seed=1, top=None, glow=None):
    """Basalt-style column cluster: cols = list of (dx, dy, w, h)."""
    rnd = random.Random(seed)
    g = canvas()
    for i, (dx, dy, w, h) in enumerate(cols):
        m = mats[i % len(mats)]
        x0, y0, x1, y1 = cbox(g, CX + dx, CY + dy, 0, w, w, h, m)
        g.set(x0, y0, h - 1, None)
        g.set(x1 - 1, y1 - 1, h - 1, None)
        if top:
            g.box(x0 + 1, y0 + 1, h - 1, x1 - 1, y1 - 1, h, top)
        # horizontal joint lines every few voxels (darker ring)
        for z in range(3 + i % 2, h - 1, 5):
            g.box(x0, y0, z, x1, y1, z + 1, mats[-1])
    if glow:
        for _ in range(3):
            x, y = CX + rnd.randint(-4, 4), CY + rnd.randint(-4, 4)
            if not g.v[x, y, 0]:
                g.box(x, y, 0, x + 1, y + 1, 1, glow)
    return crop(g)


def crystal(g, cx, cy, z0, w, h, mats, lean=(0, 0)):
    """Prism crystal from stacked boxes: body, then two narrowing tips."""
    cbox(g, cx, cy, z0, w, w, h, mats[0])
    if w >= 3:
        g.box(cx - w // 2, cy - w // 2, z0, cx - w // 2 + 1, cy - w // 2 + w, z0 + h, mats[1])
    z = z0 + h
    for i, ww in enumerate((max(1, w - 2), max(1, w - 4))):
        cbox(g, cx + lean[0] * (i + 1), cy + lean[1] * (i + 1), z, ww, ww, 2 if i == 0 else 1 + (w > 3),
             mats[0])
        z += 2 if i == 0 else 1 + (w > 3)


# ----------------------------------------------------------------- plants --
def bush(L, parts, seed=1, berries=None):
    rnd = random.Random(seed)
    g = canvas()
    for dx, dy, z, w, d, h in parts:
        leaf_box(g, CX + dx, CY + dy, z, w, d, h, L, rnd, 0)
    if berries:
        for _ in range(5):
            xs, ys, zs = np.nonzero(g.v)
            i = rnd.randrange(len(xs))
            x, y, z = xs[i], ys[i], zs[i]
            if z > 0:
                g.v[x, y, z] = g.mid(berries)
    g.vary(L["base"], [L["alt"]], cell=(2, 2, 2), seed=seed, prob=0.35, brick=False)
    return crop(g)


def tufts(mats, n=5, spread=3, hmax=3, seed=1, base=None):
    rnd = random.Random(seed)
    g = canvas()
    if base:
        cbox(g, CX, CY, 0, spread * 2 - 1, spread * 2 - 1, 1, base)
    zb = 1 if base else 0
    for i in range(n):
        x, y = CX + rnd.randint(-spread, spread - 1), CY + rnd.randint(-spread, spread - 1)
        h = rnd.randint(1, hmax)
        g.box(x, y, zb, x + 1, y + 1, zb + h, mats[i % len(mats)])
    return crop(g)


def reeds(stem, head, n=6, spread=3, hmin=4, hmax=7, seed=1, leaf=None):
    rnd = random.Random(seed)
    g = canvas()
    for i in range(n):
        x, y = CX + rnd.randint(-spread, spread - 1), CY + rnd.randint(-spread, spread - 1)
        h = rnd.randint(hmin, hmax)
        g.box(x, y, 0, x + 1, y + 1, h, stem)
        if head and i % 2 == 0:
            g.box(x, y, h, x + 1, y + 1, h + 2, head)
    if leaf:
        cbox(g, CX, CY, 0, 3, 3, 1, leaf)
    return crop(g)


def flower(g, x, y, h, petal, centre, stem):
    g.box(x, y, 0, x + 1, y + 1, h, stem)
    g.box(x - 1, y - 1, h, x + 2, y + 2, h + 1, petal)
    for xa, ya in ((x - 1, y - 1), (x + 1, y - 1), (x - 1, y + 1), (x + 1, y + 1)):
        g.set(xa, ya, h, None)
    g.set(x, y, h, centre)
    g.set(x, y, h + 1, petal)
    # two leaves
    g.set(x - 1, y, 1, stem)
    g.set(x + 1, y, 2, stem)


def flowers(petals, centre, stem, spots, seed=1):
    g = canvas()
    for i, (dx, dy, h) in enumerate(spots):
        flower(g, CX + dx, CY + dy, h, petals[i % len(petals)], centre, stem)
    return crop(g)


def patch(base, dots, w=7, d=6, seed=1, ndots=6):
    """Low clover/heather/frost patch: 1-voxel leafy mat with flower dots."""
    rnd = random.Random(seed)
    g = canvas()
    x0, y0, x1, y1 = cbox(g, CX, CY, 0, w, d, 1, base)
    knock(g, x0, y0, 0, x1, y1, 1, 1)
    for _ in range(4):
        x, y = rnd.randint(x0 + 1, x1 - 2), rnd.randint(y0 + 1, y1 - 2)
        g.set(x, y, 1, base)
    for i in range(ndots):
        x, y = rnd.randint(x0, x1 - 1), rnd.randint(y0, y1 - 1)
        if g.v[x, y, 0]:
            z = 2 if g.v[x, y, 1] else 1
            g.set(x, y, z, dots[i % len(dots)])
    return crop(g)


def cactus(mats, h=14, arms=((1, 6, 4, 4), (-1, 8, 3, 3)), w=3, seed=1, flower=None):
    g = canvas()
    x0, y0, x1, y1 = cbox(g, CX, CY, 0, w, w, h, mats[0])
    g.box(x0 + 1, y0, 0, x0 + 2, y1, h, mats[1])      # ribs
    for side, z, out, up in arms:
        if side > 0:
            g.box(x1, CY - 1, z, x1 + out, CY + 1, z + 2, mats[0])
            g.box(x1 + out - 2, CY - 1, z, x1 + out, CY + 1, z + up + 2, mats[0])
        else:
            g.box(x0 - out, CY - 1, z, x0, CY + 1, z + 2, mats[0])
            g.box(x0 - out, CY - 1, z, x0 - out + 2, CY + 1, z + up + 2, mats[0])
    if flower:
        cbox(g, CX, CY, h, 1, 1, 1, flower)
    return crop(g, pivot=(CX, CY))


def palm(trunk_m, frond, seed=1, h=18):
    g = canvas()
    x = CX
    for i, z in enumerate(range(0, h, 3)):
        g.box(x - 1, CY - 1, z, x + 2, CY + 2, z + 3, trunk_m[i % 2])
        if i in (2, 4):
            x += 1
    top = h
    cbox(g, x, CY, top, 4, 4, 2, frond["dark"])
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1)):
        for k in range(1, 7):
            zz = top + 1 - (k >= 5) - (k >= 7)
            g.box(x + dx * k, CY + dy * k, zz, x + dx * k + 2, CY + dy * k + 2, zz + 1,
                  frond["base"] if k < 5 else frond["light"])
    cbox(g, x, CY, top + 1, 2, 2, 2, frond["base"])
    g.box(x, CY - 1, top - 1, x + 1, CY, top, trunk_m[1])    # coconut
    return crop(g, pivot=(CX, CY))


# ------------------------------------------------------------------ props --
def fence(wood, length=24, h=7):
    g = canvas()
    y0 = CY - 1
    for x in (CX - length // 2, CX - 1, CX + length // 2 - 2):
        g.box(x, y0, 0, x + 2, y0 + 2, h, wood[1])
        g.box(x, y0, h, x + 2, y0 + 2, h + 1, wood[2])
    for z in (2, 5):
        g.box(CX - length // 2, y0, z, CX + length // 2, y0 + 1, z + 1, wood[0])
    return crop(g)


def crate(wood, s=8):
    g = canvas()
    x0, y0, x1, y1 = cbox(g, CX, CY, 0, s, s, s, wood[0])
    # darker frame on every edge
    for (a, b) in ((x0, y0), (x1 - 1, y0), (x0, y1 - 1), (x1 - 1, y1 - 1)):
        g.box(a, b, 0, a + 1, b + 1, s, wood[1])
    g.box(x0, y0, 0, x1, y1, 1, wood[1])
    g.box(x0, y0, s - 1, x1, y1, s, wood[1])
    g.box(x0 + 1, y0 + 1, s - 1, x1 - 1, y1 - 1, s, wood[2])
    # plank seams on the side faces
    for z in (3, 5):
        g.box(x0, y0, z, x1, y0 + 1, z + 1, wood[2])
        g.box(x1 - 1, y0, z, x1, y1, z + 1, wood[2])
    g.box(x0 + 1, y0 + 1, s - 1, x1 - 1, y1 - 1, s, wood[2])
    return crop(g)


def marker(wood, sign, rune=None, h=11):
    g = canvas()
    cbox(g, CX, CY, 0, 4, 4, 1, wood[1])
    g.box(CX - 1, CY - 1, 0, CX + 1, CY + 1, h, wood[0])
    g.box(CX - 1, CY - 2, h - 4, CX + 6, CY - 1, h - 1, sign)         # board
    g.box(CX + 6, CY - 2, h - 3, CX + 7, CY - 1, h - 2, sign)         # arrow tip
    g.box(CX - 1, CY - 1, h, CX + 1, CY + 1, h + 1, wood[1])
    if rune:
        g.box(CX + 1, CY - 3, h - 3, CX + 4, CY - 2, h - 2, rune)
    return crop(g, pivot=(CX, CY))


def log(bark, rings, moss=None, length=14, w=4):
    g = canvas()
    x0 = CX - length // 2
    g.box(x0, CY - w // 2, 0, x0 + length, CY + w // 2, w, bark[0])
    g.box(x0 + 3, CY - w // 2, w - 1, x0 + 7, CY + w // 2, w, bark[1])
    g.box(x0, CY - w // 2, 0, x0 + 1, CY + w // 2, w, rings[0])
    g.box(x0 + length - 1, CY - w // 2, 0, x0 + length, CY + w // 2, w, rings[0])
    g.box(x0, CY - w // 2 + 1, 1, x0 + 1, CY + w // 2 - 1, w - 1, rings[1])
    g.box(x0 + length - 1, CY - w // 2 + 1, 1, x0 + length, CY + w // 2 - 1, w - 1, rings[1])
    knock(g, x0, CY - w // 2, 0, x0 + length, CY + w // 2, 1, 1)
    # stub branch
    g.box(x0 + 9, CY + w // 2, 2, x0 + 11, CY + w // 2 + 2, 4, bark[0])
    if moss:
        g.box(x0 + 2, CY - w // 2, w, x0 + 6, CY + w // 2 - 1, w + 1, moss)
    return crop(g)
