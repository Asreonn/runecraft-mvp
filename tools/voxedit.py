"""Careful voxel edits on an installed structure model (free-model edit cage, user 10 Dec 2026: "apply the critiques,
edit the model, do not rebuild it"). Coordinates are voxel indices: x (0..X-1), y = UP (0 = ground), z (0..Z-1);
all ranges are INCLUSIVE. One voxel = 0.04 world units. Colours are "#rrggbb" (as seen in the game).

    import voxedit as ve
    m = ve.load("models/camp4_banner.glb")
    m.info()                      # size, voxel count, most used colours
    m.components()                # connected parts: bbox, voxels, main colour, FLOATING if it does not touch the ground
    m.find("#8b2a2a")             # bbox + count of voxels of (about) this colour
    m.preview("work/before.png")  # four views with a coordinate grid (every 4 voxels a tick, every 20 a label)
    m.box(10, 13, 0, 40, 8, 11, "#5a3a22")   # fill a box
    m.carve(0, 3, 30, 33, 0, 19)             # remove voxels
    m.paint(4, 11, 50, 70, 8, 9, "#b02020")  # recolour existing voxels only
    m.move(4, 11, 50, 70, 8, 9, 0, -2, 0)    # move a block (keeps its colours), leaves empty space behind
    m.copy(4, 11, 50, 70, 8, 9, 0, 0, 6)     # duplicate a block at an offset
    m.save("out/camp4_banner.glb"); m.preview("out/camp4_banner.png")
"""
from __future__ import annotations

import os
import sys
from collections import Counter, deque

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import glb_vox  # noqa: E402


def _hex(c) -> str:
    s = glb_vox._linear_to_srgb(np.asarray(c, np.float32))
    return "#%02x%02x%02x" % tuple(int(round(float(v) * 255)) for v in s)


def _lin(h: str) -> np.ndarray:
    h = h.lstrip("#")
    srgb = np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)
    return glb_vox._srgb_to_linear(srgb).astype(np.float32)


class Model:
    def __init__(self, vm: glb_vox.VoxModel):
        self.vm = vm
        self.start = vm.solid.copy()
        self.start_face = vm.face.copy()

    @property
    def size(self):
        return self.vm.solid.shape

    def _clip(self, x0, x1, y0, y1, z0, z1):
        X, Y, Z = self.size
        xs = slice(max(0, min(x0, x1)), min(X, max(x0, x1) + 1))
        ys = slice(max(0, min(y0, y1)), min(Y, max(y0, y1) + 1))
        zs = slice(max(0, min(z0, z1)), min(Z, max(z0, z1) + 1))
        return xs, ys, zs

    # ---------------------------------------------------------------- inspect
    def info(self):
        X, Y, Z = self.size
        print(f"size X={X} Y(up)={Y} Z={Z} voxels={int(self.vm.solid.sum())}")
        print("colours:", ", ".join(f"{c} x{n}" for c, n in self.colours(12)))

    def colours(self, n=12):
        """Most used colours on the VISIBLE faces (reuse them for edits so new parts match)."""
        cnt = Counter(_hex(c) for _, _, c in self._surface())
        return cnt.most_common(n)

    def color(self, x, y, z):
        return _hex(self.vm.base(x, y, z)) if self.vm.solid[x, y, z] else None

    def find(self, hexcol: str, tol: float = 0.06):
        target = glb_vox._linear_to_srgb(_lin(hexcol))
        pts = []
        for x, y, z in zip(*np.nonzero(self.vm.solid)):
            c = glb_vox._linear_to_srgb(self.vm.base(x, y, z))
            if np.abs(c - target).max() <= tol:
                pts.append((x, y, z))
        if not pts:
            print("find", hexcol, "none")
            return None
        a = np.array(pts)
        lo, hi = a.min(0), a.max(0)
        print(f"find {hexcol}: {len(pts)} voxels, x {lo[0]}..{hi[0]} y {lo[1]}..{hi[1]} z {lo[2]}..{hi[2]}")
        return tuple(int(v) for v in (lo[0], hi[0], lo[1], hi[1], lo[2], hi[2]))

    def components(self, show=25):
        """Connected parts (6-neighbour). FLOATING = not touching y=0 and not resting on another part below."""
        s = self.vm.solid
        lab = np.zeros(s.shape, np.int32)
        comps = []
        for start in zip(*np.nonzero(s)):
            if lab[start]:
                continue
            k = len(comps) + 1
            q = deque([start])
            lab[start] = k
            pts = []
            while q:
                p = q.popleft()
                pts.append(p)
                for d in glb_vox.DIRS:
                    n = (p[0] + d[0], p[1] + d[1], p[2] + d[2])
                    if all(0 <= n[i] < s.shape[i] for i in range(3)) and s[n] and not lab[n]:
                        lab[n] = k
                        q.append(n)
            a = np.array(pts)
            cols = Counter(_hex(self.vm.base(*p)) for p in pts[:4000])
            comps.append({"id": k, "voxels": len(pts), "bbox": [int(a[:, 0].min()), int(a[:, 0].max()),
                          int(a[:, 1].min()), int(a[:, 1].max()), int(a[:, 2].min()), int(a[:, 2].max())],
                          "colour": cols.most_common(1)[0][0], "grounded": bool(a[:, 1].min() == 0)})
        comps.sort(key=lambda c: -c["voxels"])
        for c in comps[:show]:
            flag = "" if c["grounded"] else "  FLOATING (touches nothing below)"
            b = c["bbox"]
            print(f"part {c['id']:3d}: {c['voxels']:6d} vox  x {b[0]}..{b[1]} y {b[2]}..{b[3]} z {b[4]}..{b[5]}  {c['colour']}{flag}")
        if len(comps) > show:
            print(f"... {len(comps) - show} more small parts")
        return comps

    # ---------------------------------------------------------------- edit
    def box(self, x0, x1, y0, y1, z0, z1, color: str):
        sl = self._clip(x0, x1, y0, y1, z0, z1)
        self.vm.solid[sl] = True
        self.vm.face[sl] = _lin(color)

    def carve(self, x0, x1, y0, y1, z0, z1):
        sl = self._clip(x0, x1, y0, y1, z0, z1)
        self.vm.solid[sl] = False

    def paint(self, x0, x1, y0, y1, z0, z1, color: str):
        sl = self._clip(x0, x1, y0, y1, z0, z1)
        mask = self.vm.solid[sl]
        sub = self.vm.face[sl]
        sub[mask] = _lin(color)
        self.vm.face[sl] = sub

    def copy(self, x0, x1, y0, y1, z0, z1, dx, dy, dz, _carve=False):
        xs, ys, zs = self._clip(x0, x1, y0, y1, z0, z1)
        blk_s = self.vm.solid[xs, ys, zs].copy()
        blk_f = self.vm.face[xs, ys, zs].copy()
        if _carve:
            self.vm.solid[xs, ys, zs] = False
        X, Y, Z = self.size
        for (i, j, k) in zip(*np.nonzero(blk_s)):
            x, y, z = xs.start + i + dx, ys.start + j + dy, zs.start + k + dz
            if 0 <= x < X and 0 <= y < Y and 0 <= z < Z:
                self.vm.solid[x, y, z] = True
                self.vm.face[x, y, z] = blk_f[i, j, k]

    def move(self, x0, x1, y0, y1, z0, z1, dx, dy, dz):
        self.copy(x0, x1, y0, y1, z0, z1, dx, dy, dz, _carve=True)

    def grow_up(self, n: int):
        """Add n empty layers on top (the footprint never changes)."""
        X, Y, Z = self.size
        s = np.zeros((X, Y + n, Z), bool)
        f = np.full((X, Y + n, Z, 6, 3), np.nan, np.float32)
        s[:, :Y] = self.vm.solid
        f[:, :Y] = self.vm.face
        self.vm.solid, self.vm.face = s, f
        self.start = np.pad(self.start, ((0, 0), (0, n), (0, 0)))
        self.start_face = np.pad(self.start_face, ((0, 0), (0, n), (0, 0), (0, 0), (0, 0)), constant_values=np.nan)

    def changed(self) -> float:
        """Share of the model's voxels added, removed or recoloured since load()."""
        s0, s1 = self.start, self.vm.solid
        diff = s0 ^ s1
        both = s0 & s1
        recol = both & ~np.all(np.isclose(np.nan_to_num(self.start_face, nan=-1), np.nan_to_num(self.vm.face, nan=-1),
                                          atol=1e-3), axis=(-1, -2))
        return float((diff.sum() + recol.sum()) / max(1, s0.sum()))

    def save(self, path: str):
        os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
        tris = self.vm.save(path, os.path.basename(path)[:-4])
        print(f"saved {path}: {int(self.vm.solid.sum())} voxels, {tris} triangles, changed {self.changed() * 100:.1f}%")

    # ---------------------------------------------------------------- look
    def preview(self, path: str, px: int = 0):
        """Four views: corner A, corner B (game-like 45 degrees), FRONT (looking along +z) and TOP, with voxel
        coordinate ticks so parts can be located by number."""
        from PIL import Image, ImageDraw
        s = self.vm.solid
        X, Y, Z = s.shape
        px = px or max(2, min(6, 520 // max(X, Y, Z)))
        views = [self._iso(px, flip=False), self._iso(px, flip=True), self._ortho(px, "front"), self._ortho(px, "top")]
        W = sum(v.width for v in views) + 30
        H = max(v.height for v in views) + 24
        img = Image.new("RGB", (W, H), (34, 38, 46))
        d = ImageDraw.Draw(img)
        x = 0
        for v, name in zip(views, ["corner A", "corner B", "FRONT (x right, y up)", "TOP (x right, z down)"]):
            img.paste(v, (x, 20))
            d.text((x + 4, 4), name, fill=(230, 230, 230))
            x += v.width + 10
        os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
        img.save(path)
        print("preview", path)

    def _surface(self):
        s = self.vm.solid
        out = []
        for fi, (dx, dy, dz) in enumerate(glb_vox.DIRS):
            nb = np.zeros_like(s)
            src = s
            sh = np.roll(src, (-dx, -dy, -dz), axis=(0, 1, 2))
            if dx > 0: sh[-1, :, :] = False
            if dx < 0: sh[0, :, :] = False
            if dy > 0: sh[:, -1, :] = False
            if dy < 0: sh[:, 0, :] = False
            if dz > 0: sh[:, :, -1] = False
            if dz < 0: sh[:, :, 0] = False
            nb = sh
            vis = s & ~nb
            for p in zip(*np.nonzero(vis)):
                c = self.vm.face[p[0], p[1], p[2], fi]
                if np.isnan(c[0]):
                    c = self.vm.base(*p)
                out.append((p, fi, c))
        return out

    def _iso(self, px, flip):
        from PIL import Image, ImageDraw
        s = self.vm.solid
        X, Y, Z = s.shape
        faces = self._surface()
        # camera from (+x, +y, +z) corner (A) or (-x, +y, -z) corner (B); 2:1 dimetric projection
        def proj(x, y, z):
            if flip:
                x, z = X - x, Z - z
            return ((x - z) * px, (x + z) * px * 0.5 - y * px * 1.15)
        vis_dirs = {0, 2, 4} if not flip else {1, 2, 5}
        corners = [proj(x, y, z) for x in (0, X) for y in (0, Y) for z in (0, Z)]
        minx = min(c[0] for c in corners); miny = min(c[1] for c in corners)
        maxx = max(c[0] for c in corners); maxy = max(c[1] for c in corners)
        img = Image.new("RGB", (int(maxx - minx) + 8, int(maxy - miny) + 8), (110, 150, 95))
        d = ImageDraw.Draw(img)
        # ground grid ticks every 4 voxels
        for t in range(0, X + 1, 4):
            a, b = proj(t, 0, 0), proj(t, 0, Z)
            d.line([(a[0] - minx + 4, a[1] - miny + 4), (b[0] - minx + 4, b[1] - miny + 4)], fill=(96, 132, 84))
        for t in range(0, Z + 1, 4):
            a, b = proj(0, 0, t), proj(X, 0, t)
            d.line([(a[0] - minx + 4, a[1] - miny + 4), (b[0] - minx + 4, b[1] - miny + 4)], fill=(96, 132, 84))
        shade = {0: 0.86, 1: 0.86, 2: 1.0, 3: 0.6, 4: 0.72, 5: 0.72}
        def depth(item):
            (x, y, z), fi, _ = item
            if flip:
                x, z = X - 1 - x, Z - 1 - z
            return x + z + y
        for (p, fi, c) in sorted((f for f in faces if f[1] in vis_dirs), key=depth):
            x, y, z = p
            dx, dy, dz = glb_vox.DIRS[fi]
            ax = fi // 2
            o = [x + (1 if dx > 0 else 0), y + (1 if dy > 0 else 0), z + (1 if dz > 0 else 0)]
            a1, a2 = [a for a in range(3) if a != ax]
            quad = []
            for (u, v) in ((0, 0), (1, 0), (1, 1), (0, 1)):
                q = list(o)
                q[a1] += u
                q[a2] += v
                pp = proj(*q)
                quad.append((pp[0] - minx + 4, pp[1] - miny + 4))
            col = tuple(int(round(float(v) * 255 * shade[fi])) for v in glb_vox._linear_to_srgb(c))
            d.polygon(quad, fill=col)
        return img

    def _ortho(self, px, kind):
        from PIL import Image, ImageDraw
        s = self.vm.solid
        X, Y, Z = s.shape
        if kind == "front":       # look along +z: first solid voxel from z=0, image x = x, image y = up
            W, H = X, Y
        else:                     # top: highest voxel per column, image x = x, image y = z
            W, H = X, Z
        img = Image.new("RGB", (W * px + 30, H * px + 30), (40, 44, 52))
        d = ImageDraw.Draw(img)
        for i in range(W):
            for j in range(H):
                if kind == "front":
                    col = s[i, j, :]
                    if not col.any():
                        continue
                    k = int(np.argmax(col))
                    c = self.vm.face[i, j, k, 5]
                    c = self.vm.base(i, j, k) if np.isnan(c[0]) else c
                    yy = (H - 1 - j)
                else:
                    col = s[i, :, j]
                    if not col.any():
                        continue
                    k = int(len(col) - 1 - np.argmax(col[::-1]))
                    c = self.vm.face[i, k, j, 2]
                    c = self.vm.base(i, k, j) if np.isnan(c[0]) else c
                    yy = j
                rgb = tuple(int(round(float(v) * 255)) for v in glb_vox._linear_to_srgb(c))
                d.rectangle([30 + i * px, yy * px, 30 + (i + 1) * px - 1, (yy + 1) * px - 1], fill=rgb)
        for t in range(0, W + 1, 4):
            xx = 30 + t * px
            d.line([(xx, H * px), (xx, H * px + (8 if t % 20 == 0 else 3))], fill=(220, 220, 220))
            if t % 20 == 0:
                d.text((xx - 4, H * px + 10), str(t), fill=(220, 220, 220))
        for t in range(0, H + 1, 4):
            yy = (H - t) * px if kind == "front" else t * px
            d.line([(30 - (8 if t % 20 == 0 else 3), yy), (30, yy)], fill=(220, 220, 220))
            if t % 20 == 0:
                d.text((2, yy - 6), str(t), fill=(220, 220, 220))
        return img


def load(path: str) -> Model:
    return Model(glb_vox.load(path))


def empty(x: int, y: int, z: int) -> Model:
    """A blank grid (only for a piece that is explicitly rebuilt from scratch)."""
    vm = glb_vox.VoxModel(np.zeros((x, y, z), bool), np.full((x, y, z, 6, 3), np.nan, np.float32),
                          np.array([-x * glb_vox.STEP / 2, 0.0, -z * glb_vox.STEP / 2], np.float32))
    return Model(vm)
