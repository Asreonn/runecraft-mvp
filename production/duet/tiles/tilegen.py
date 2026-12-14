import random
"""RuneCraft ground-tile generator, seam checker and sheet/map renderer.

Shared by every biome script (tiles/<biome>/<biome>.py). Built on voxlib.py
(a copy of samples/voxlib.py: same 0.125 m voxel, greedy meshing, palette).

Tile conventions (all biomes):
  * one ground tile = N x N = 24 x 24 voxels = 3 x 3 m (3 x 3 cells of the
    samples' 1 m footprint grid, so structures still snap to it)
  * slab = SLAB = 4 voxels thick: bottom rock row, 2 soil rows, top row
  * PIVOT = centre of the tile, TOP SURFACE of plain ground at z = 0
    (slab goes down to z = -0.5 m). Decorations/structures are placed at z = 0.
  * path / river band = N/3 = 8 voxels wide, centred on each edge
    (voxels 8..15), so it meets the tile border exactly in the middle.
  * path is sunk 1 voxel, river banks 1 voxel, water 2 voxels below ground.
  * tiles are flat: nothing rises above the grass plane; water and paths
    are recessed into it (path 1 voxel, bank 1, water surface 2).
  * canonical connectors: N = +Y, S = -Y, E = +X, W = -X. Blender/Godot
    rotation by k*90 deg about up maps S->E->N->W (counter-clockwise).
"""
import os, sys, math, random
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import voxlib as V  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

N = 24                             # 3 m tile = 3 x 3 one-metre grid cells
W = 16                         # path / river band: 2 m, 0.5 m grass each side
A, B = (N - W) // 2, (N + W) // 2  # band = [A, B) = [8, 16)
RS = 2                             # corner rounding radius (must stay < grass margin)
SLAB = 4
LEVEL = 8
SZ = SLAB + 3 * LEVEL + 4
TILE_M = N * V.VOXEL               # 3.0 m
MARGIN = 3                         # extras stay this far from the border


def add_palette(d):
    V.PALETTE.update(d)


def mclass(name):
    """Material class: shade suffixes _2/_3/_4 belong to the base material."""
    if name is None:
        return None
    p = name.rsplit("_", 1)
    return p[0] if len(p) == 2 and p[1].isdigit() else name


# ------------------------------------------------------------ 2D masks ----
def _disk(r):
    return [(dx, dy) for dx in range(-r, r + 1) for dy in range(-r, r + 1)
            if dx * dx + dy * dy <= r * r + 0.6 * r]


def dilate(m, r):
    if r <= 0:
        return m.copy()
    p = np.pad(m, r, mode="constant")   # outside = False for dilate, True for erode
    out = np.zeros_like(m)
    n0, n1 = m.shape
    for dx, dy in _disk(r):
        out |= p[r + dx:r + dx + n0, r + dy:r + dy + n1]
    return out


def erode(m, r):
    return ~dilate(~m, r)


def smooth(m, r_open=2, r_close=2):
    m = dilate(erode(m, r_open), r_open)        # round convex corners
    return erode(dilate(m, r_close), r_close)   # fillet concave corners


def band_mask(conns, end_round=None):
    """Band from the centre to each connected edge. A single connection is a
    dead end that stops at the tile centre with a rounded tip."""
    m = np.zeros((N, N), bool)
    if len(conns) == 1:
        h = N // 2
        span = {"S": (slice(A, B), slice(0, h)), "N": (slice(A, B), slice(N - h, N)),
                "W": (slice(0, h), slice(A, B)), "E": (slice(N - h, N), slice(A, B))}
        m[span[conns]] = True
        return _clamp_border(smooth(m, end_round or RS, RS), conns)
    m[A:B, A:B] = True
    for c in conns:
        if c == "S":
            m[A:B, 0:B] = True
        elif c == "N":
            m[A:B, A:N] = True
        elif c == "W":
            m[0:B, A:B] = True
        elif c == "E":
            m[A:N, A:B] = True
    return _clamp_border(smooth(m, RS, RS), conns)


def _clamp_border(m, conns):
    """The two rows along each edge are always the straight band (or nothing),
    so every connector has exactly one border profile; rounding stays inside."""
    band = np.zeros(N, bool)
    band[A:B] = True
    m[:, 0:2] = band[:, None] if "S" in conns else False
    m[:, N - 2:N] = band[:, None] if "N" in conns else False
    m[0:2, :] = band[None, :] if "W" in conns else False
    m[N - 2:N, :] = band[None, :] if "E" in conns else False
    # corner overlap: a cell in two edge regions is on only if both say so
    for xs in (slice(0, 2), slice(N - 2, N)):
        for ys in (slice(0, 2), slice(N - 2, N)):
            m[xs, ys] = False
    return m


def disc_mask(cx, cy, r):
    xs, ys = np.mgrid[0:N, 0:N]
    return (xs + 0.5 - cx) ** 2 + (ys + 0.5 - cy) ** 2 <= r * r


def interior(margin=MARGIN):
    m = np.zeros((N, N), bool)
    m[margin:N - margin, margin:N - margin] = True
    return m


def h01(*a):
    """Deterministic hash of integers -> [0, 1). Same inputs, same value, on every run."""
    h = 2166136261
    for v in a:
        h = ((h ^ (int(v) & 0xFFFFFFFF)) * 16777619) & 0xFFFFFFFF
    h ^= h >> 13
    h = (h * 0x5BD1E995) & 0xFFFFFFFF
    h ^= h >> 15
    return h / 4294967296.0


# ------------------------------------------------------------- tiles -------
class Tile:
    """Heightmap tile: H[x,y] = number of solid voxels in the column,
    T[x,y] = surface type ('top','path','water','bank','stair')."""

    def __init__(self, S, seed):
        self.S = S
        self.rnd = random.Random(seed)
        self.seed = seed
        self.H = np.full((N, N), SLAB, int)
        self.T = np.full((N, N), "top", object)
        self.g = V.Grid(N, N, SZ)
        self.foam = np.zeros((N, N), bool)

    # surfaces
    def path(self, mask, base=SLAB, conns="", worn=False, ruts=False):
        mask = mask.copy()
        inner = interior(2)
        if worn:
            # irregular worn edges: grass bites in, path frays out, in clumps
            grass_edge = dilate(mask, 1) & ~mask & inner & (self.T == "top")
            path_edge = mask & ~erode(mask, 1) & inner
            add = [c for c in zip(*np.nonzero(grass_edge)) if self.rnd.random() < 0.3]
            cut = [c for c in zip(*np.nonzero(path_edge)) if self.rnd.random() < 0.18]
            for x, y in add:
                mask[x, y] = True
            for x, y in cut:
                mask[x, y] = False
        self.H[mask] = base - 1      # one voxel below the grass, flat
        self.T[mask] = "path"
        self.pathmask = mask
        # cart ruts: two 1-voxel dips along every arm, from the border inwards
        if ruts and W >= 8:
            h2 = N // 2
            for d in conns:
                for off in (A + 2, B - 3):
                    if d == "S":
                        cells = [(off, y) for y in range(0, h2 - 1)]
                    elif d == "N":
                        cells = [(off, y) for y in range(h2 + 1, N)]
                    elif d == "W":
                        cells = [(x, off) for x in range(0, h2 - 1)]
                    else:
                        cells = [(x, off) for x in range(h2 + 1, N)]
                    if len(conns) == 1:
                        cells = cells[:-3] if d in "SW" else cells[3:]
                    for x, y in cells:
                        if mask[x, y]:
                            self.H[x, y] = base - 2
                            self.T[x, y] = "rut"

    def river(self, water, base=SLAB):
        bank = dilate(water, 1) & ~water
#        # blend the banks: extra sand cells in clumps, only inside the tile
#        edge = dilate(bank, 1) & ~bank & ~water & interior(2)
#        for x, y in zip(*np.nonzero(edge)):
#            if self.rnd.random() < 0.3:
#                bank[x, y] = True
        self.H[bank] = base - 1
        self.T[bank] = "bank"
        self.H[water] = base - 2
        self.T[water] = "water"
        self.foam |= water & ~erode(water, 1)
        self.walls = getattr(self, "walls", np.zeros((N, N), bool)) | water
        return bank

    def build(self):
        S, g, H, T = self.S, self.g, self.H, self.T
        for x in range(N):
            for y in range(N):
                h, t = H[x, y], T[x, y]
                for z in range(h):
                    if z == 0:
                        m = S["bottom"]
                    elif z == h - 1 and t != "rut":
                        m = S[t][0]
                    elif t == "rut":
                        m = S.get("rut", S["path"][0]) if z == h - 1 else S["soil"][0]
                    elif t == "stair" and z >= SLAB - 1:
                        m = S["stair"][0]
                    elif z < SLAB - 1:
                        m = S["soil"][0]
                    else:
                        m = S["cliff"][0]
                    g.v[x, y, z] = g.mid(m)
        sd = self.seed
        if len(S["top"]) > 1:
            g.vary(S["top"][0], S["top"][1:], cell=(3, 3, 1), seed=sd, prob=0.45, brick=False)
        g.vary(S["soil"][0], S["soil"][1:], cell=(3, 3, 1), seed=sd + 1, prob=0.35)
        g.vary(S["path"][0], S["path"][1:], cell=(2, 2, 1), seed=sd + 2, prob=0.45, brick=False)
        g.vary(S["water"][0], S["water"][1:], cell=(3, 3, 1), seed=sd + 3, prob=0.35, brick=False)
        g.vary(S["bank"][0], S["bank"][1:], cell=(2, 2, 1), seed=sd + 4, prob=0.4, brick=False)
        if len(S["stair"]) > 1:
            # alternate shade per step block
            sid = g.mid(S["stair"][0])
            for (x, y, z) in zip(*np.nonzero(g.v == sid)):
                if (y // 5 + x // 4) % 2:
                    g.v[x, y, z] = g.mid(S["stair"][1])
        self._cliff_shade()
        if S.get("cozy"):
            self._cozy_top()
        # channel walls next to water read as sandy / rocky banks
        if getattr(self, "walls", None) is not None:
            bid = g.mid(S["bank"][0])
            for x, y in zip(*np.nonzero(self.walls)):
                hw = H[x, y]
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < N and 0 <= ny < N and H[nx, ny] > hw and T[nx, ny] != "water":
                        for z in range(hw, H[nx, ny] - 1):
                            g.v[nx, ny, z] = bid
            g.vary(S["bank"][0], S["bank"][1:], cell=(1, 1, 1), seed=self.seed + 8, prob=0.4,
                   brick=False)
        # foam ring on the water surface (river edges)
        if S.get("foam"):
            fid = g.mid(S["foam"])
            for x, y in zip(*np.nonzero(self.foam)):
                if T[x, y] == "water":
                    g.v[x, y, H[x, y] - 1] = fid
        if S.get("pave"):
            self._pave()
        return self

    def blob(self, mat, rmin, rmax, kind="top", margin=4, avoid=None, tries=40):
        """Paint one soft, irregular patch (two overlapping discs, at least ~5 voxels across)
        into the surface row of `kind` cells, away from the border. Returns its mask or None."""
        H, T = self.H, self.T
        ok = (T == kind) & interior(margin) & ~dilate(T != kind, 1)
        if avoid is not None:
            ok &= ~dilate(avoid, 2)
        cells = list(zip(*np.nonzero(ok)))
        if not cells:
            return None
        for _ in range(tries):
            cx, cy = self.rnd.choice(cells)
            r = self.rnd.uniform(rmin, rmax)
            a = self.rnd.uniform(0, 2 * math.pi)
            m = disc_mask(cx + 0.5, cy + 0.5, r) | disc_mask(cx + 0.5 + math.cos(a) * r * 0.7,
                                                            cy + 0.5 + math.sin(a) * r * 0.7, r * 0.75)
            m &= (T == kind) & (H == H[cx, cy]) & interior(margin - 1)
            if avoid is not None:
                m &= ~dilate(avoid, 1)
            if m.sum() >= 16:
                mid = self.g.mid(mat)
                for x, y in zip(*np.nonzero(m)):
                    self.g.v[x, y, H[x, y] - 1] = mid
                return m
        return None

    def _cozy_top(self):
        """Calm ground: the top is one main tone; 1-2 soft patches of a close second tone and
        at most one small patch of a third (rules: production/duet/TODO_DUET.md, 14 Dec)."""
        C = self.S["cozy"]
        used = np.zeros((N, N), bool)
        n2 = self.rnd.randint(*C.get("n2", (1, 2)))
        for _ in range(n2):
            m = self.blob(C["tone2"], *C.get("r2", (2.6, 3.6)), avoid=used)
            if m is not None:
                used |= m
        if C.get("tone3") and self.rnd.random() < C.get("p3", 0.6):
            m = self.blob(C["tone3"], *C.get("r3", (2.2, 2.8)), avoid=used)
            if m is not None:
                used |= m
        self.cozy_used = used

    def accents(self, mats, n=(5, 7), r=2.0, kind="top", margin=5):
        """One small clump of single-voxel accents (flowers, frost, embers) in one spot."""
        T = self.T
        ok = (T == kind) & interior(margin) & ~dilate(T != kind, 2)
        used = getattr(self, "cozy_used", None)
        cells = list(zip(*np.nonzero(ok & ~used))) if used is not None else list(zip(*np.nonzero(ok)))
        if not cells:
            return
        cx, cy = self.rnd.choice(cells)
        spots = [(x, y) for x in range(N) for y in range(N)
                 if (x - cx) ** 2 + (y - cy) ** 2 <= r * r and ok[x, y]]
        self.rnd.shuffle(spots)
        for i, (x, y) in enumerate(spots[:self.rnd.randint(*n)]):
            self.g.v[x, y, self.H[x, y] - 1] = self.g.mid(mats[i % len(mats)])

    def _pave(self):
        """Flat flagstones painted into the top voxel of path cells: irregular
        stones (nearest-seed cells, ~3 voxels across) in a few shades, a thin
        darker joint between stones, and a dirt rim where the path meets grass.
        Colour only, no height change."""
        S, g, H, T = self.S, self.g, self.H, self.T
        stones, joint = S["pave"][:-1], S["pave"][-1]
        path = T == "path"
        inb = lambda x, y: 0 <= x < N and 0 <= y < N
        rim = np.zeros((N, N), bool)
        for x, y in zip(*np.nonzero(path)):
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if inb(nx, ny) and not path[nx, ny]:
                    rim[x, y] = True
        r = random.Random(self.seed + 77)
        sp = 5
        seeds = []
        for gx in range(-1, N // sp + 2):
            for gy in range(-1, N // sp + 2):
                seeds.append((gx * sp + r.uniform(0.3, sp - 0.3) + (sp / 2 if gy % 2 else 0),
                              gy * sp + r.uniform(0.3, sp - 0.3)))
        seeds = np.array(seeds)
        xs, ys = np.meshgrid(np.arange(N) + 0.5, np.arange(N) + 0.5, indexing="ij")
        d = (xs[..., None] - seeds[:, 0]) ** 2 + (ys[..., None] - seeds[:, 1]) ** 2
        lab = d.argmin(-1)
        shade = [r.randrange(len(stones)) for _ in range(len(seeds))]
        jid, ids = g.mid(joint), [g.mid(m) for m in stones]
        for x, y in zip(*np.nonzero(path & ~rim)):
            z = H[x, y] - 1
            edge = (inb(x + 1, y) and lab[x + 1, y] != lab[x, y]) or \
                   (inb(x, y + 1) and lab[x, y + 1] != lab[x, y])
            g.v[x, y, z] = jid if edge else ids[shade[lab[x, y]]]

    def _cliff_shade(self):
        S, g = self.S, self.g
        base = S["cliff"][0]
        if base not in g.names:
            return
        cid = g.mid(base)
        style = S.get("cliff_style", "blocks")
        if style == "blocks":
            g.vary(base, S["cliff"][1:], cell=(4, 4, 3), seed=self.seed + 5, prob=0.45)
        elif style == "bands":
            bands = S["cliff_bands"]
            bh = S.get("band_h", 1)
            for (x, y, z) in zip(*np.nonzero(g.v == cid)):
                g.v[x, y, z] = g.mid(bands[(z // bh) % len(bands)])
        elif style == "earth":
            self._earth_side(cid)
            return
        elif style == "columns":
            rnd = random.Random(self.seed + 6)
            pick = {}
            for (x, y, z) in zip(*np.nonzero(g.v == cid)):
                k = (x // 3, y // 3)
                if k not in pick:
                    pick[k] = rnd.choice(S["cliff"])
                g.v[x, y, z] = g.mid(pick[k])
        # top-material drips just under the plateau lip, on exposed faces only
        if S.get("drip"):
            rnd = random.Random(self.seed + 7)
            H = self.H
            for x in range(N):
                for y in range(N):
                    h = H[x, y]
                    if h <= SLAB + 1 or self.T[x, y] != "top":
                        continue
                    for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                        exposed = not (0 <= nx < N and 0 <= ny < N) or H[nx, ny] < h - 1
                        if exposed and rnd.random() < 0.4:
                            g.v[x, y, h - 2] = g.mid(S["drip"])
                            break

    def _earth_side(self, cid):
        """Plateau sides that read as a hill: a hanging fringe of the top colour (1-2 voxels, in
        runs), earth bands that darken downwards with wavy borders, a few roots near the top,
        a few 2x2 warm stones lower down, and a darker foot."""
        E, g, H = self.S["earth"], self.g, self.H
        sd = self.seed
        bands = E["bands"]                       # [(fraction from the top, material), ...]
        fringe = E["fringe"]
        for (x, y, z) in zip(*np.nonzero(g.v == cid)):
            h = H[x, y]
            d = h - 1 - z                        # 1 = just under the top voxel
            span = max(1, h - 1 - SLAB)          # visible side height (voxels above the ground top)
            if d == 1 and h01(x // 2, y // 2, sd, 1) < E.get("fringe_p", 0.8):
                g.v[x, y, z] = g.mid(fringe[int(h01(x // 2, y // 2, sd, 9) * len(fringe))])
                continue
            if d == 2 and h01(x // 2 + 5, y // 2 + 3, sd, 2) < E.get("fringe2_p", 0.3):
                g.v[x, y, z] = g.mid(fringe[-1])
                continue
            if z <= SLAB:
                g.v[x, y, z] = g.mid(E["foot"])
                continue
            wave = int(h01(x // 3, y // 3, sd, 3) * 3) - 1
            t = (d - 1 + wave) / span
            bi = len(bands) - 1
            for i, (frac, _m) in enumerate(bands):
                if t < frac:
                    bi = i
                    break
            mat = bands[bi][1]
            if bi == 0 and 2 <= d <= 3 and E.get("root") and h01(x, y, sd, 4) < E.get("root_p", 0.07):
                mat = E["root"]
            elif bi >= 1 and E.get("stone") and h01(x // 2, y // 2, z // 2, sd, 5) < E.get("stone_p", 0.06):
                st = E["stone"]
                mat = st[int(h01(x // 2, y // 2, z // 2, sd, 6) * len(st))]
            g.v[x, y, z] = g.mid(mat)

    # small extras on top of the built grid ------------------------------
    def free_cells(self, kind="top", margin=MARGIN, away=1):
        """Cells of surface `kind` at least `margin` from borders and `away`
        cells from any other surface kind."""
        m = (self.T == kind) & interior(margin)
        other = self.T != kind
        if away:
            m &= ~dilate(other, away)
        return list(zip(*np.nonzero(m)))

    def patches(self, mat, count, kind="top", wmin=2, wmax=4, margin=MARGIN):
        """Recolour rectangles of the surface row (no height change)."""
        cells = self.free_cells(kind, margin, 0)
        self.rnd.shuffle(cells)
        for x, y in cells[:count]:
            w, d = self.rnd.randint(wmin, wmax), self.rnd.randint(wmin, wmax)
            for xx in range(x, min(x + w, N - margin)):
                for yy in range(y, min(y + d, N - margin)):
                    if self.T[xx, yy] == kind and self.H[xx, yy] == self.H[x, y]:
                        self.g.v[xx, yy, self.H[xx, yy] - 1] = self.g.mid(mat)

    def cracks(self, mat, count, kind="top", length=(4, 7), margin=MARGIN):
        """Recolour short wandering lines of the surface row."""
        cells = self.free_cells(kind, margin, 1)
        self.rnd.shuffle(cells)
        for x, y in cells[:count]:
            for _ in range(self.rnd.randint(*length)):
                if not (margin <= x < N - margin and margin <= y < N - margin):
                    break
                if self.T[x, y] != kind:
                    break
                self.g.v[x, y, self.H[x, y] - 1] = self.g.mid(mat)
                if self.rnd.random() < 0.6:
                    x += self.rnd.choice((-1, 1))
                else:
                    y += self.rnd.choice((-1, 1))

    def edge_tufts(self, mat, count, kind="path"):
        """1-voxel grass tufts on `kind` cells that touch grass, inside the tile."""
        m = (self.T == kind) & dilate(self.T == "top", 1) & interior(MARGIN)
        cells = list(zip(*np.nonzero(m)))
        self.rnd.shuffle(cells)
        for x, y in cells[:count]:
            h = self.H[x, y]
            if not self.g.v[x, y, h]:
                self.g.box(x, y, h, x + 1, y + 1, h + 1, mat)

    def scatter(self, mat, count, kind="top", h=1, margin=MARGIN, away=1, size=1):
        cells = self.free_cells(kind, margin, away)
        self.rnd.shuffle(cells)
        placed = 0
        for x, y in cells:
            if placed >= count:
                break
            if size > 1 and (x + size > N - margin or y + size > N - margin):
                continue
            z = self.H[x, y]
            if self.g.v[x:x + size, y:y + size, z].any():
                continue
            hh = h if not callable(h) else h(self.rnd)
            self.g.box(x, y, z, x + size, y + size, z + hh, mat)
            placed += 1
        return placed


def make_tile(S, kind, seed=1):
    """kind: grass, grass_b, path_straight, path_corner, path_t, path_cross,
    path_end, river_straight, river_corner, river_t, river_cross, river_end,
    bridge, stairs, plateau, pond.  Returns (Tile, connectors dict)."""
    t = Tile(S, seed)
    conns = {"N": "g", "S": "g", "E": "g", "W": "g"}
    PATHS = {"straight": "NS", "corner": "SE", "t": "SEW", "cross": "NSEW", "end": "S"}
    water = None
    if kind.startswith("path_"):
        dirs = PATHS[kind[5:]]
        t.path(band_mask(dirs), conns=dirs)
        for d in dirs:
            conns[d] = "p"
    elif kind.startswith("river_"):
        dirs = PATHS[kind[6:]]
        water = band_mask(dirs)
        t.river(water)
        for d in dirs:
            conns[d] = "r"
    elif kind == "bridge":
        water = band_mask("NS")
        bank = t.river(water)
        t.path(band_mask("EW") & ~water & ~bank, conns="EW")
        conns.update(N="r", S="r", E="p", W="p")
    elif kind == "pond":
        water = disc_mask(N / 2, N / 2 + 0.5, N * 0.33)
        t.river(water)
    elif kind in ("plateau", "plateau_high", "stairs"):
        hi = kind == "plateau_high"
        t.H[:, :] = SLAB + LEVEL * (2 if hi else 1)
        conns = {d: ("P2" if hi else "P") for d in "NSEW"}
        if kind == "stairs":
            # foot of the stairs on the S edge, at sunk-path height
            # path foot on the S edge, 2-voxel risers, plateau top on the N rows
            q = N // 6
            steps = [(0, q, SLAB - 1, "path")]
            for k in range(1, 5):
                steps.append((k * q, (k + 1) * q, SLAB - 1 + 2 * k, "stair"))
            for y0, y1, h, ty in steps:
                t.H[A:B, y0:y1] = h
                t.T[A:B, y0:y1] = ty
            for off in (A + 2, B - 3):          # ruts carry on into the foot
                t.H[off, 0:q] = SLAB - 2
                t.T[off, 0:q] = "rut"
            conns["S"] = "sf"
    elif kind.startswith("mountain"):
        mountain(t, MOUNTAINS[kind])
    t.build()
    t.water = water
    t.kind = kind
    return t, conns


# mountains: (cx, cy, radius, height in voxels) bumps; terraces every 4 voxels.
MOUNTAINS = {
    "mountain_a": [(12.5, 12.0, 10.5, 26), (8.0, 15.5, 6.0, 14), (16.5, 8.0, 6.0, 12)],
    "mountain_b": [(9.0, 10.0, 8.5, 17), (15.5, 14.5, 8.0, 15)],
}


def mountain(t, bumps, step=4):
    """Stepped rocky hill inside the tile: grass terraces, rock cliffs between,
    bare rock on the top terrace. The 3 border rows stay flat grass, so a
    mountain tile meets any ground ('g') edge."""
    r = random.Random(t.seed + 31)
    xs, ys = np.meshgrid(np.arange(N) + 0.5, np.arange(N) + 0.5, indexing="ij")
    e = np.zeros((N, N))
    for cx, cy, rad, h in bumps:
        d = np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2) / rad
        e = np.maximum(e, h * np.clip(1 - d, 0, 1) ** 0.75)
    jit = np.array([[r.uniform(-1.6, 1.6) for _ in range(N // 3 + 1)] for _ in range(N // 3 + 1)])
    e = e + jit[(np.arange(N) // 3)[:, None], (np.arange(N) // 3)[None, :]] * (e > 2)
    lvl = (np.clip(e, 0, None) // step).astype(int) * step
    lvl[~interior(MARGIN)] = 0
    lvl = np.minimum(lvl, SZ - SLAB - 1)
    t.H[:, :] = SLAB + lvl
    t.T[lvl > 0] = "top"
    t.T[(lvl == lvl.max()) & (lvl > 0)] = "peak"


# ------------------------------------------------------------- bridges ----
def bridge_deck(t, style, M):
    """Flat deck over the N-S river of a 'bridge' tile, flush with the sunk
    path (one voxel below the grass), nothing above the tile's top plane.
    style: planks | rope | slab.  M: dict of material names."""
    g = t.g
    x0, x1 = A - 2, B + 2                 # stays off the two border rows
    y0, y1 = A, B
    z = SLAB - 2                          # path surface voxel
    for x in range(x0, x1):
        if style == "slab":
            m = M["slab"][2] if x in (x0, x1 - 1) or (x - x0) % 4 == 0 else M["slab"][0]
            g.box(x, y0, z, x + 1, y1, z + 1, m)
        else:
            m = M["plank"][(x // 2) % 2] if style == "planks" else M["plank"][x % 2]
            g.box(x, y0, z, x + 1, y1, z + 1, m)
            if style == "rope" and x % 3 == 2:
                g.box(x, y0, z, x + 1, y1, z + 1, M["beam"])
    if style != "slab":
        for ya in (y0, y1 - 1):           # edge beams, still in the same layer
            g.box(x0, ya, z, x1, ya + 1, z + 1, M["beam"])


def spring_stones(t, mats, n=7):
    """Ring of stone blocks around the round end of a river_end tile."""
    ring = dilate(t.water, 3) & ~dilate(t.water, 1) & interior(MARGIN)
    ring[:, :N // 2 - 2] = False
    cells = list(zip(*np.nonzero(ring)))
    t.rnd.shuffle(cells)
    placed = 0
    for x, y in cells:
        if placed >= n:
            break
        if x + 2 > N - MARGIN or y + 2 > N - MARGIN:
            continue
        h = t.H[x, y]
        if t.g.v[x:x + 2, y:y + 2, h:h + 3].any():
            continue
        t.g.box(x, y, h, x + 2, y + 2, h + 1 + t.rnd.randint(0, 2), t.rnd.choice(mats))
        placed += 1


# ----------------------------------------------------------- seam check ---
def surface(v, names):
    """Top height and top material class per column."""
    occ = v != 0
    H = np.where(occ.any(axis=2), v.shape[2] - np.argmax(occ[:, :, ::-1], axis=2), 0)
    C = np.empty(v.shape[:2], object)
    for x in range(v.shape[0]):
        for y in range(v.shape[1]):
            C[x, y] = mclass(names[v[x, y, H[x, y] - 1]]) if H[x, y] else None
    return H, C


def edges(v, names):
    """Two outermost rows of each edge as tuples of (height, class),
    ordered along +x (N/S edges) or +y (E/W edges); outer row first."""
    H, C = surface(v, names)
    def row(xs, ys):
        return tuple((int(H[x, y]), C[x, y]) for x, y in zip(xs, ys))
    r = range(N)
    return {
        "E": (row([N - 1] * N, r), row([N - 2] * N, r)),
        "W": (row([0] * N, r), row([1] * N, r)),
        "N": (row(r, [N - 1] * N), row(r, [N - 2] * N)),
        "S": (row(r, [0] * N), row(r, [1] * N)),
    }


def rot_conns(c, k):
    for _ in range(k % 4):
        c = {"E": c["S"], "N": c["E"], "W": c["N"], "S": c["W"]}
    return c


# label pairs that may meet without matching: a cliff step or the stair foot
SOFT_PAIRS = {frozenset(("g", "P")), frozenset(("p", "P")), frozenset(("r", "P")),
              frozenset(("g", "P2")), frozenset(("p", "P2")), frozenset(("r", "P2")),
              frozenset(("P", "P2")),
              frozenset(("sf", "g")), frozenset(("sf", "P"))}
BAND_PAIRS = {frozenset(("sf", "p"))}       # must match inside the band only


def seam_check(tiles, log):
    """tiles: {name: (Grid, conns)}. Checks every ordered pair of tiles in every
    rotation, left-right and bottom-top. Same connector label => both border
    rows must be identical (heights and surface classes)."""
    rots = {}
    for name, (g, c) in tiles.items():
        for k in range(4):
            v = np.rot90(g.v, k, axes=(0, 1))
            rots[(name, k)] = (edges(v, g.names), rot_conns(c, k))
    checked = fails = 0
    labels = {}
    bad = []
    keys = list(rots)
    for k1 in keys:
        e1, c1 = rots[k1]
        for k2 in keys:
            e2, c2 = rots[k2]
            for a, b in (("E", "W"), ("N", "S")):
                l1, l2 = c1[a], c2[b]
                if l1 == l2:
                    checked += 1
                    labels.setdefault(l1, set()).add(e1[a])
                    if e1[a] != e2[b]:
                        fails += 1
                        if len(bad) < 12:
                            bad.append(f"{k1}{a} vs {k2}{b} label {l1}")
                elif frozenset((l1, l2)) in BAND_PAIRS:
                    checked += 1
                    if [p[A:B] for p in e1[a]] != [p[A:B] for p in e2[b]]:
                        fails += 1
                        bad.append(f"band {k1}{a} vs {k2}{b}")
    log(f"seam check: {len(tiles)} tiles x 4 rotations, {checked} matching edge pairs "
        f"compared, {fails} mismatches")
    for lab, profs in sorted(labels.items()):
        log(f"  connector '{lab}': {len(profs)} distinct border profile(s)")
    for b in bad:
        log("  FAIL " + b)
    # path/river band position on the border
    return fails


def layout_check(layout, tiles, log):
    """layout: {(i,j): (name, k)}. Checks real neighbours on the test map."""
    fails = 0
    for (i, j), (name, k) in layout.items():
        g, c = tiles[name]
        e1 = edges(np.rot90(g.v, k, axes=(0, 1)), g.names)
        c1 = rot_conns(c, k)
        for di, dj, a, b in ((1, 0, "E", "W"), (0, 1, "N", "S")):
            if (i + di, j + dj) not in layout:
                continue
            n2, k2 = layout[(i + di, j + dj)]
            g2, c2 = tiles[n2]
            e2 = edges(np.rot90(g2.v, k2, axes=(0, 1)), g2.names)
            c2 = rot_conns(c2, k2)
            l1, l2 = c1[a], c2[b]
            pair = frozenset((l1, l2))
            if l1 == l2:
                ok = e1[a] == e2[b]
            elif pair in BAND_PAIRS:
                ok = [p[A:B] for p in e1[a]] == [p[A:B] for p in e2[b]]
            else:
                ok = pair in SOFT_PAIRS
            if not ok:
                fails += 1
                log(f"  MAP FAIL ({i},{j}) {name} r{k} {a}={l1} | ({i+di},{j+dj}) {n2} r{k2} {b}={l2}")
    log(f"test map: {len(layout)} tiles, {fails} bad neighbour edges")
    return fails


# ---------------------------------------------------------- decorations ---
def canvas(sx=72, sy=72, sz=96):
    return V.Grid(sx, sy, sz)


def crop(g, pivot=None):
    """Crop to the solid bbox in x/y (z keeps 0 as ground). Returns
    (grid, pivot) with pivot in cropped voxel coords (default bbox centre)."""
    xs, ys, zs = np.nonzero(g.v)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    z1 = zs.max() + 1
    out = V.Grid(1, 1, 1)
    out.names = list(g.names)
    out.v = g.v[x0:x1, y0:y1, 0:z1].copy()
    if pivot is None:
        pv = ((x1 - x0) / 2, (y1 - y0) / 2, 0)
    else:
        pv = (pivot[0] - x0, pivot[1] - y0, 0)
    return out, pv


# ------------------------------------------------------------- render ------
def _setup_render(samples):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.denoiser = "OPENIMAGEDENOISE"
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    sc.cycles.max_bounces = 6
    world = bpy.data.worlds.new("World")
    sc.world = world
    world.use_nodes = True
    bgn = world.node_tree.nodes["Background"]
    bgn.inputs["Color"].default_value = (0.78, 0.82, 0.90, 1)
    bgn.inputs["Strength"].default_value = 0.55
    sun_d = bpy.data.lights.new("Sun", "SUN")
    sun_d.energy = 3.2
    sun_d.angle = math.radians(12)
    sun_d.color = (1.0, 0.96, 0.9)
    sun = bpy.data.objects.new("Sun", sun_d)
    sc.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(42), 0, math.radians(-15))
    return sc


def render_scene(path, objects, width=2000, samples=48, bg=(232, 232, 232), labels=None,
                 margin=1.06, label_font=20):
    """True-iso ortho render of `objects`; labels = [(obj, text)] drawn under
    each object. Output size follows the content's aspect ratio."""
    from bpy_extras.object_utils import world_to_camera_view
    from PIL import Image, ImageDraw, ImageFont
    sc = _setup_render(samples)
    bpy.context.view_layer.update()
    verts = [o.matrix_world @ v.co for o in objects for v in o.data.vertices]
    lo = Vector((min(p.x for p in verts), min(p.y for p in verts), min(p.z for p in verts)))
    hi = Vector((max(p.x for p in verts), max(p.y for p in verts), max(p.z for p in verts)))
    centre = (lo + hi) / 2
    bpy.ops.mesh.primitive_plane_add(size=1000, location=(0, 0, lo.z - 0.001))
    ground = bpy.context.active_object
    ground.is_shadow_catcher = True

    cam_d = bpy.data.cameras.new("Cam")
    cam_d.type = "ORTHO"
    cam = bpy.data.objects.new("Cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    elev = math.atan(1 / math.sqrt(2))
    yaw = math.radians(45)
    d = Vector((math.sin(yaw) * math.cos(elev), -math.cos(yaw) * math.cos(elev), math.sin(elev)))
    cam.location = centre + d * 200
    cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    cam_d.clip_end = 2000
    bpy.context.view_layer.update()
    inv = cam.matrix_world.inverted()
    cs = [inv @ p for p in verts]
    w = max(c.x for c in cs) - min(c.x for c in cs)
    h = max(c.y for c in cs) - min(c.y for c in cs)
    cx = (max(c.x for c in cs) + min(c.x for c in cs)) / 2
    cy = (max(c.y for c in cs) + min(c.y for c in cs)) / 2
    extra = 0.04 * h if labels else 0          # room for the last row of labels
    cy -= extra / 2
    h += extra
    w *= margin
    h *= margin
    res_x = width
    res_y = max(64, int(round(width * h / w)))
    sc.render.resolution_x, sc.render.resolution_y = res_x, res_y
    cam_d.sensor_fit = "HORIZONTAL"
    cam_d.ortho_scale = w
    cam.location = cam.matrix_world @ Vector((cx, cy, 0))
    bpy.context.view_layer.update()

    tmp = path + ".rgba.png"
    sc.render.filepath = tmp
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    bpy.ops.render.render(write_still=True)
    im = Image.open(tmp).convert("RGBA")
    card = Image.new("RGBA", im.size, (*bg, 255))
    card.alpha_composite(im)
    card = card.convert("RGB")
    if labels:
        dr = ImageDraw.Draw(card)
        try:
            font = ImageFont.truetype("DejaVuSans.ttf", label_font)
        except OSError:
            font = ImageFont.load_default()
        for obj, text in labels:
            pts = [world_to_camera_view(sc, cam, obj.matrix_world @ v.co) for v in obj.data.vertices]
            px = (min(p.x for p in pts) + max(p.x for p in pts)) / 2 * res_x
            py = (1 - min(p.y for p in pts)) * res_y
            dr.text((px, py + 6), text, fill=(70, 70, 80), font=font, anchor="mt")
    card.save(path)
    os.remove(tmp)
    bpy.data.objects.remove(ground)


def sheet_positions(n, cols, step):
    """Uniform grid laid out along the screen axes of the iso camera."""
    right = Vector((1, 1, 0)) / math.sqrt(2)
    down = Vector((1, -1, 0)) / math.sqrt(2)
    return [right * (i % cols) * step + down * (i // cols) * step for i in range(n)]


def sheet_layout(objs, cols, label_m=0.45, gap=0.35):
    """Row-by-row layout on the iso screen axes: column pitch from the widest
    item, row pitch from the tallest item of the next row, so labels never sit
    under the next row's objects."""
    right = Vector((1, 1, 0)) / math.sqrt(2)
    down = Vector((1, -1, 0)) / math.sqrt(2)
    foot = [max(o.dimensions.x, o.dimensions.y) * 1.414 for o in objs]
    hgt = [o.dimensions.z for o in objs]
    pitch = max(max(foot) + gap, 1.6)
    rows = [list(range(i, min(i + cols, len(objs)))) for i in range(0, len(objs), cols)]
    pos = [None] * len(objs)
    d = 0.0
    for r, idx in enumerate(rows):
        for c, i in enumerate(idx):
            pos[i] = right * c * pitch + down * d
        if r + 1 < len(rows):
            nxt = rows[r + 1]
            screen = (max(hgt[i] for i in nxt) * 0.816 + 0.29 * max(foot[i] for i in nxt)
                      + 0.29 * max(foot[i] for i in idx) + label_m + gap)
            d += screen / 0.577
    return pos


def export_piece(obj, path):
    loc, rot = obj.location.copy(), obj.rotation_euler.copy()
    obj.location = (0, 0, 0)
    obj.rotation_euler = (0, 0, 0)
    bpy.context.view_layer.update()
    V.export_glb(path, [obj])
    obj.location, obj.rotation_euler = loc, rot


def stats(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


# ----------------------------------------------------------- biome run ----
TILE_ORDER = ["grass", "grass_b", "path_straight", "path_corner",
              "path_t", "path_cross", "path_end", "river_straight",
              "river_corner", "river_t", "river_cross", "river_end",
              "bridge", "pond", "plateau", "plateau_high"]

# 5x5 test map (3 m tiles = 15 x 15 m): river from a spring (N) under a
# bridge, round two corners to the S edge; an E-W path over the bridge with a
# path ends; a pond.  Everything flat: only water and paths sink in.
MAP_SIZE = 5
TEST_MAP = {
    (0, 0): ("grass_b", 0), (1, 0): ("grass", 0), (2, 0): ("grass", 1),
    (3, 0): ("river_straight", 0), (4, 0): ("grass_b", 2),
    (0, 1): ("grass", 3), (1, 1): ("river_corner", 1), (2, 1): ("river_straight", 1),
    (3, 1): ("river_corner", 3), (4, 1): ("grass", 0),
    (0, 2): ("path_end", 1), (1, 2): ("bridge", 0), (2, 2): ("path_straight", 1),
    (3, 2): ("path_t", 2), (4, 2): ("path_corner", 2),
    (0, 3): ("pond", 0), (1, 3): ("river_straight", 0), (2, 3): ("plateau", 0),
    (3, 3): ("path_end", 0), (4, 3): ("path_end", 0),
    (0, 4): ("grass", 1), (1, 4): ("river_end", 0), (2, 4): ("plateau", 2),
    (3, 4): ("plateau_high", 0), (4, 4): ("plateau", 1),
}

# decoration spots: (i, j, dx m, dy m, level, size class L/M/S/P)
MAP_SPOTS = [
    (0, 0, -0.5, -0.3, 0, "L"), (1, 0, 0.4, 0.2, 0, "L"), (4, 1, 0.1, -0.1, 0, "L"),
    (0, 4, -0.4, 0.3, 0, "L"), (2, 4, 0.1, 0.0, 0, "L"), (2, 3, 0.0, 0.2, 0, "L"),
    (4, 4, 0.0, 0.0, 0, "L"),
    (0, 0, 0.9, 0.9, 0, "M"), (4, 0, 0.2, 0.3, 0, "M"), (2, 0, -0.3, -0.2, 0, "M"),
    (0, 1, -0.6, -0.5, 0, "M"), (4, 3, -0.9, 0.9, 0, "M"), (3, 4, -0.6, 0.3, 0, "M"),
    (0, 4, 0.9, -0.9, 0, "M"), (4, 0, -0.9, -0.8, 0, "M"), (1, 3, 1.05, 0.7, 0, "M"),
    (1, 0, -0.8, -0.7, 0, "S"), (2, 0, 0.9, 0.8, 0, "S"), (2, 1, 0.3, 0.9, 0, "S"),
    (0, 3, 1.05, -1.05, 0, "S"), (3, 4, 0.8, -0.7, 0, "S"), (1, 0, -0.9, 0.9, 0, "S"),
    (4, 0, 1.0, -1.0, 0, "S"), (0, 1, 0.9, -1.0, 0, "S"), (0, 2, 0.9, 1.0, 0, "S"),
    (2, 2, -0.9, 1.0, 0, "S"), (4, 2, 0.9, 1.05, 0, "S"),
    (2, 2, 0.0, -1.15, 0, "P"), (0, 1, 0.6, 0.5, 0, "P"), (0, 2, -0.2, -1.0, 0, "P"),
    (4, 2, 0.6, -1.05, 0, "P"),
]


def _on_grass(tile, ttypes, theights, dx, dy, shape):
    """True if a deco of grid `shape` centred at (dx, dy) m on this map tile
    stands only on plain ground ('top') cells, with a 1-voxel gap."""
    kind, k = tile
    T = ttypes[kind]
    c, s_ = math.cos(-k * math.pi / 2), math.sin(-k * math.pi / 2)
    lx, ly = dx * c - dy * s_, dx * s_ + dy * c
    r = max(shape[0], shape[1]) / 2 * 0.7 + 1
    cx, cy = N / 2 + lx / V.VOXEL, N / 2 + ly / V.VOXEL
    x0, x1 = int(math.floor(cx - r)), int(math.ceil(cx + r))
    y0, y1 = int(math.floor(cy - r)), int(math.ceil(cy + r))
    if x0 < 0 or y0 < 0 or x1 > N or y1 > N:
        return None
    Hs = theights[kind][x0:x1, y0:y1]
    if not (T[x0:x1, y0:y1] == "top").all() or Hs.min() != Hs.max():
        return None
    return int(Hs.min())


def auto_map_decos(pools):
    """pools: {'L': [...], 'M': [...], 'S': [...], 'P': [...]} deco names, used in turn."""
    out, used = [], {}
    for i, j, dx, dy, lvl, cls in MAP_SPOTS:
        pool = pools.get(cls) or []
        if not pool:
            continue
        k = used.get(cls, 0)
        used[cls] = k + 1
        out.append((pool[k % len(pool)], i, j, dx, dy, (i + j) % 4 if cls != "P" else 0, lvl))
    return out


def tile_world(i, j, z_level=0):
    c = (MAP_SIZE - 1) / 2
    return ((i - c) * TILE_M, (j - c) * TILE_M, z_level * LEVEL * V.VOXEL)


def run_biome(biome, S, tile_extras, decos, map_decos, out_dir, width=2000, samples=48,
              b_cols=5, a_only=False):
    """tile_extras(tile) adds biome details to a built Tile.
    decos: list of (name, builder) where builder() -> (Grid, pivot).
    map_decos: list of (deco name, tile i, tile j, dx, dy, rot_k, level)."""
    os.makedirs(out_dir, exist_ok=True)
    lines = []
    def log(s):
        print(s)
        lines.append(s)
    V.reset_scene()
    # ---- A: tiles
    tiles = {}
    ttypes = {}
    theights = {}
    objs = {}
    for idx, kind in enumerate(TILE_ORDER):
        t, conns = make_tile(S, kind, seed=1000 + idx * 17)
        tile_extras(t)
        name = f"{biome}_{kind}"
        tiles[kind] = (t.g, conns)
        ttypes[kind] = t.T.copy()
        theights[kind] = t.H.copy()
        obj = V.grid_to_object(t.g, name, pivot_xy=(N / 2, N / 2, SLAB))
        objs[kind] = obj
        export_piece(obj, os.path.join(out_dir, name + ".glb"))
        log(f"[{name}] tris={stats(obj)} connectors N={conns['N']} E={conns['E']} "
            f"S={conns['S']} W={conns['W']}")
    fails = seam_check(tiles, log)
    fails += layout_check(TEST_MAP, tiles, log)
    no_render = os.environ.get("DUET_NO_RENDER") == "1"
    # sheet A
    pos = sheet_layout([objs[k] for k in TILE_ORDER], 4, label_m=0.2, gap=0.25)
    labels = []
    for p, kind in zip(pos, TILE_ORDER):
        objs[kind].location = p
        labels.append((objs[kind], kind))
    if not no_render:
        render_scene(os.path.join(out_dir, f"{biome}_A_sheet.png"), list(objs.values()),
                     width=width, samples=samples, labels=labels)
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    if a_only:
        return fails
    # ---- B: decorations
    dobjs = {}
    for name, builder in decos:
        g, pv = builder()
        obj = V.grid_to_object(g, f"{biome}_{name}", pivot_xy=pv)
        dobjs[name] = obj
        export_piece(obj, os.path.join(out_dir, f"{biome}_{name}.glb"))
        log(f"[{biome}_{name}] tris={stats(obj)} size={g.v.shape[0]*V.VOXEL:.2f}x"
            f"{g.v.shape[1]*V.VOXEL:.2f}x{g.v.shape[2]*V.VOXEL:.2f} m")
    names = [n for n, _ in decos]
    pos = sheet_layout([dobjs[n] for n in names], b_cols)
    labels = []
    for p, n in zip(pos, names):
        dobjs[n].location = p
        labels.append((dobjs[n], n))
    if not no_render:
        render_scene(os.path.join(out_dir, f"{biome}_B_sheet.png"), list(dobjs.values()),
                     width=width, samples=samples, labels=labels, label_font=18)
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    # ---- test map
    V.reset_scene()
    mo = []
    for (i, j), (kind, k) in TEST_MAP.items():
        g, _ = tiles[kind]
        o = V.grid_to_object(g, f"map_{i}_{j}", pivot_xy=(N / 2, N / 2, SLAB))
        o.location = tile_world(i, j)
        o.rotation_euler = (0, 0, k * math.pi / 2)
        mo.append(o)
    cache = {}
    skipped = 0
    for name, ti, tj, dx, dy, rk, lvl in map_decos:
        if name not in cache:
            cache[name] = dict(decos)[name]()
        g, pv = cache[name]
        hz = _on_grass(TEST_MAP[(ti, tj)], ttypes, theights, dx, dy, g.v.shape)
        if hz is None:
            skipped += 1
            continue
        o = V.grid_to_object(g, f"d_{name}", pivot_xy=pv)
        x, y, z = tile_world(ti, tj, 0)
        o.location = (x + dx, y + dy, z + (hz - SLAB) * V.VOXEL)
        o.rotation_euler = (0, 0, rk * math.pi / 2)
        mo.append(o)
    log(f"test map: {len(map_decos) - skipped} decorations placed, {skipped} spots "
        f"skipped (not fully on grass)")
    if not no_render:
        render_scene(os.path.join(out_dir, f"{biome}_test_map.png"), mo, width=width,
                     samples=samples)
    with open(os.path.join(out_dir, f"{biome}_report.txt"), "w") as f:
        f.write("\n".join(lines) + "\n")
    return fails
