"""Lossless face reduction for axis-aligned voxel meshes (model performance pipeline, stages `cull` + `merge`).

Per glTF mesh (one rigid part: faces of different nodes are never compared, because parts move independently):

1. Classify triangles. Axis-aligned triangles with one constant colour take part; everything else (slanted faces,
   per-vertex colour gradients) is copied unchanged.
2. Per plane (axis, coordinate) build a compressed cell grid from the unique coordinates of the faces on that plane,
   and label every cell with (primitive, colour) per facing direction. A plane whose faces do not tile its grid
   exactly (overlapping coplanar faces, non-rectangular outlines) is copied unchanged.
3. Hidden faces:
   * internal: a cell covered by both a +n and a -n face, with solid material on both sides (ray parity), lies between
     two touching solids and is invisible from everywhere;
   * bottom (optional, static parts only): a -Y cell with solid material above it. The game camera is fixed at a 45°
     downward pitch (DECISIONS), so a downward face is never seen.
   A double-sided card (two opposite faces with nothing behind them) fails the solid test and is kept.
4. Greedy merge: every remaining cell group of one label becomes maximal rectangles (two triangles each).

Visible pixels are unchanged: every visible cell keeps its plane, normal, colour and material.
"""
from __future__ import annotations

import numpy as np

Q = 1e-5            # coordinate quantum for plane keys and grid lines
AXIS_EPS = 1e-4


def _q(x):
    return np.round(np.asarray(x, dtype=np.float64) / Q).astype(np.int64)


class MeshInput:
    """One glTF mesh: a list of primitives with positions, normals, optional colours and triangle indices."""

    def __init__(self):
        self.prims = []   # dicts: P (n,3) f64, N (n,3), C (n,k) or None, T (m,3) int

    def add(self, P, N, C, T):
        self.prims.append({"P": np.asarray(P, np.float64), "N": np.asarray(N, np.float64),
                           "C": None if C is None else np.asarray(C, np.float64), "T": np.asarray(T, np.int64)})


def _point_in_tris(pt, A, B, C):
    """pt (2,), A/B/C (k,2): strict containment (barycentric, tiny tolerance excluded)."""
    v0 = C - A
    v1 = B - A
    v2 = pt[None, :] - A
    d00 = (v0 * v0).sum(1)
    d01 = (v0 * v1).sum(1)
    d11 = (v1 * v1).sum(1)
    d20 = (v2 * v0).sum(1)
    d21 = (v2 * v1).sum(1)
    den = d00 * d11 - d01 * d01
    ok = np.abs(den) > 1e-18
    den = np.where(ok, den, 1.0)
    v = (d11 * d20 - d01 * d21) / den
    w = (d00 * d21 - d01 * d20) / den
    return ok & (v > 1e-9) & (w > 1e-9) & (v + w < 1 - 1e-9)


def reduce_mesh(mesh: MeshInput, cull_bottom: bool, stats: dict):
    """Returns per-primitive dicts {P, N, C, T} with the reduced geometry."""
    tris = []        # global list: (prim, tri index)
    for pi, pr in enumerate(mesh.prims):
        for ti in range(len(pr["T"])):
            tris.append((pi, ti))
    out = [{"P": [], "N": [], "C": [] if pr["C"] is not None else None, "T": []} for pr in mesh.prims]

    def emit_raw(pi, ti):
        pr = mesh.prims[pi]
        o = out[pi]
        base = len(o["P"])
        for vi in pr["T"][ti]:
            o["P"].append(pr["P"][vi])
            o["N"].append(pr["N"][vi])
            if o["C"] is not None:
                o["C"].append(pr["C"][vi])
        o["T"].append([base, base + 1, base + 2])

    # ---- classify
    planes = {}          # (axis, coord_q) -> list of (pi, ti, sign)
    free = []            # (pi, ti) kept unchanged
    slanted_2d = {0: [], 1: [], 2: []}   # per axis: projected slanted triangles (for the parity guard)
    perp = {0: [], 1: [], 2: []}         # per axis: (coord, A, B, C) projected for parity counting
    for pi, ti in tris:
        pr = mesh.prims[pi]
        v = pr["P"][pr["T"][ti]]
        n = np.cross(v[1] - v[0], v[2] - v[0])
        ln = np.linalg.norm(n)
        if ln < 1e-12:
            stats["degenerate"] = stats.get("degenerate", 0) + 1
            continue                      # zero-area triangle: draws nothing
        n = n / ln
        axis = int(np.argmax(np.abs(n)))
        aligned = abs(abs(n[axis]) - 1.0) < AXIS_EPS and np.ptp(v[:, axis]) < Q * 2
        if not aligned:
            free.append((pi, ti))
            for ax in range(3):
                u, w = [a for a in range(3) if a != ax]
                slanted_2d[ax].append(v[:, [u, w]])
            continue
        u, w = [a for a in range(3) if a != axis]
        perp[axis].append((v[0, axis], v[:, [u, w]]))
        const_colour = pr["C"] is None or np.ptp(pr["C"][pr["T"][ti]], axis=0).max() < 1e-4
        if not const_colour:
            free.append((pi, ti))
            continue
        key = (axis, int(_q(v[0, axis])))
        planes.setdefault(key, []).append((pi, ti, 1 if n[axis] > 0 else -1))

    perp_arr = {}
    for ax in range(3):
        if perp[ax]:
            coords = np.array([c for c, _ in perp[ax]])
            tri2 = np.array([t for _, t in perp[ax]])
            perp_arr[ax] = (coords, tri2)
        else:
            perp_arr[ax] = (np.zeros(0), np.zeros((0, 3, 2)))
    slanted_arr = {ax: (np.array(slanted_2d[ax]) if slanted_2d[ax] else np.zeros((0, 3, 2))) for ax in range(3)}

    def solid_side(axis, coord, pt, direction):
        """Is the point just past `coord` in `direction` (+1/-1 along axis) inside the mesh? Ray parity along axis.
        None when a slanted triangle covers the point (parity unreliable)."""
        sl = slanted_arr[axis]
        if len(sl) and _point_in_tris(pt, sl[:, 0], sl[:, 1], sl[:, 2]).any():
            return None
        coords, tri2 = perp_arr[axis]
        if not len(coords):
            return False
        hit = _point_in_tris(pt, tri2[:, 0], tri2[:, 1], tri2[:, 2])
        cs = coords[hit]
        start = coord + direction * Q * 10
        crossed = (cs > start) if direction > 0 else (cs < start)
        # coplanar duplicates on one plane count once
        return len(np.unique(_q(cs[crossed]))) % 2 == 1

    for (pi, ti) in free:
        emit_raw(pi, ti)

    for (axis, cq), faces in planes.items():
        u, w = [a for a in range(3) if a != axis]
        verts2 = []
        for pi, ti, s in faces:
            pr = mesh.prims[pi]
            verts2.append(pr["P"][pr["T"][ti]][:, [u, w]])
        verts2 = np.array(verts2)                         # (f,3,2)
        # grid lines keep the exported float values (one representative per quantized coordinate), so merged
        # rectangles share their corners bit-for-bit with the faces around them
        flat_u = verts2[:, :, 0].ravel()
        flat_w = verts2[:, :, 1].ravel()
        us, iu = np.unique(_q(flat_u), return_index=True)
        ws, iw = np.unique(_q(flat_w), return_index=True)
        if len(us) < 2 or len(ws) < 2:
            for pi, ti, s in faces:
                emit_raw(pi, ti)
            continue
        uc = flat_u[iu].astype(np.float64)
        wc = flat_w[iw].astype(np.float64)
        pr0 = mesh.prims[faces[0][0]]
        coord = float(pr0["P"][pr0["T"][faces[0][1]][0], axis])
        cu = (uc[:-1] + uc[1:]) * 0.5
        cw = (wc[:-1] + wc[1:]) * 0.5
        area = np.outer(np.diff(uc), np.diff(wc))
        labels = {1: -np.ones((len(cu), len(cw)), np.int64), -1: -np.ones((len(cu), len(cw)), np.int64)}
        label_keys = []
        label_index = {}
        tri_area = {1: 0.0, -1: 0.0}
        bad = False
        for k, (pi, ti, s) in enumerate(faces):
            pr = mesh.prims[pi]
            col = tuple(np.round(pr["C"][pr["T"][ti][0]], 5)) if pr["C"] is not None else ()
            lk = (pi, col)
            if lk not in label_index:
                label_index[lk] = len(label_keys)
                label_keys.append(lk)
            lab = label_index[lk]
            t = verts2[k]
            tri_area[s] += 0.5 * abs((t[1, 0] - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (t[1, 1] - t[0, 1]))
            i0, i1 = np.searchsorted(uc, t[:, 0].min() - Q), np.searchsorted(uc, t[:, 0].max() + Q)
            j0, j1 = np.searchsorted(wc, t[:, 1].min() - Q), np.searchsorted(wc, t[:, 1].max() + Q)
            gi, gj = np.meshgrid(np.arange(max(i0 - 1, 0), min(i1, len(cu))), np.arange(max(j0 - 1, 0), min(j1, len(cw))),
                                 indexing="ij")
            gi = gi.ravel()
            gj = gj.ravel()
            if not len(gi):
                continue
            pts = np.stack([cu[gi], cw[gj]], 1)
            inside = _tri_contains_many(t, pts)
            gi = gi[inside]
            gj = gj[inside]
            grid = labels[s]
            prev = grid[gi, gj]
            if ((prev >= 0) & (prev != lab)).any():
                bad = True                                   # coplanar faces of different looks overlap
                break
            grid[gi, gj] = lab
        if not bad:
            for s in (1, -1):
                covered = (labels[s] >= 0)
                if abs((area * covered).sum() - tri_area[s]) > 1e-4 * max(1e-3, tri_area[s]):
                    bad = True                                # faces do not tile the grid (non-rectangular outline)
        if bad:
            stats["planes_kept"] = stats.get("planes_kept", 0) + 1
            for pi, ti, s in faces:
                emit_raw(pi, ti)
            continue
        stats["cells_before"] = stats.get("cells_before", 0) + int((labels[1] >= 0).sum() + (labels[-1] >= 0).sum())

        # ---- internal faces (both directions covered, solid on both sides)
        both = np.argwhere((labels[1] >= 0) & (labels[-1] >= 0))
        removed_internal = 0
        for i, j in both:
            pt = np.array([cu[i] + 0.1234 * (uc[i + 1] - uc[i]) * 0.5, cw[j] + 0.0987 * (wc[j + 1] - wc[j]) * 0.5])
            behind_pos = solid_side(axis, coord, pt, -1)      # the +n face's solid lies on the -axis side
            behind_neg = solid_side(axis, coord, pt, 1)
            if behind_pos and behind_neg:
                labels[1][i, j] = -1
                labels[-1][i, j] = -1
                removed_internal += 2
        stats["internal_cells"] = stats.get("internal_cells", 0) + removed_internal

        # ---- bottom faces (downward, solid above), static parts only
        if cull_bottom and axis == 1:
            down = np.argwhere(labels[-1] >= 0)
            removed_bottom = 0
            for i, j in down:
                pt = np.array([cu[i] + 0.1234 * (uc[i + 1] - uc[i]) * 0.5, cw[j] + 0.0987 * (wc[j + 1] - wc[j]) * 0.5])
                if solid_side(axis, coord, pt, 1):
                    labels[-1][i, j] = -1
                    removed_bottom += 1
            stats["bottom_cells"] = stats.get("bottom_cells", 0) + removed_bottom

        # ---- greedy rectangles per direction and label
        normal = np.zeros(3)
        for s in (1, -1):
            grid = labels[s]
            normal[:] = 0.0
            normal[axis] = s
            for lab in np.unique(grid[grid >= 0]):
                mask = grid == lab
                pi, col = label_keys[lab]
                for (i0, j0, i1, j1) in _greedy(mask):
                    _emit_rect(out[pi], axis, u, w, coord, uc[i0], uc[i1], wc[j0], wc[j1], normal,
                               np.array(col) if col else None)
                    stats["rects"] = stats.get("rects", 0) + 1
    return out


def _tri_contains_many(t, pts):
    """t (3,2), pts (k,2): inclusive containment of cell centres (centres never lie on grid lines)."""
    a, b, c = t
    d1 = (pts[:, 0] - b[0]) * (a[1] - b[1]) - (a[0] - b[0]) * (pts[:, 1] - b[1])
    d2 = (pts[:, 0] - c[0]) * (b[1] - c[1]) - (b[0] - c[0]) * (pts[:, 1] - c[1])
    d3 = (pts[:, 0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (pts[:, 1] - a[1])
    neg = (d1 < 0) | (d2 < 0) | (d3 < 0)
    pos = (d1 > 0) | (d2 > 0) | (d3 > 0)
    return ~(neg & pos)


def _greedy(mask: np.ndarray):
    """Maximal rectangles covering `mask` exactly (rows = u cells, cols = w cells). Yields (i0, j0, i1, j1) exclusive."""
    m = mask.copy()
    rows, cols = m.shape
    for i in range(rows):
        j = 0
        while j < cols:
            if not m[i, j]:
                j += 1
                continue
            j1 = j
            while j1 < cols and m[i, j1]:
                j1 += 1
            i1 = i + 1
            while i1 < rows and m[i1, j:j1].all():
                i1 += 1
            m[i:i1, j:j1] = False
            yield (i, j, i1, j1)
            j = j1


def _emit_rect(o, axis, u, w, coord, u0, u1, w0, w1, normal, colour):
    base = len(o["P"])
    corners = [(u0, w0), (u1, w0), (u1, w1), (u0, w1)]
    for cu_, cw_ in corners:
        p = np.zeros(3)
        p[axis] = coord
        p[u] = cu_
        p[w] = cw_
        o["P"].append(p)
        o["N"].append(normal.copy())
        if o["C"] is not None:
            o["C"].append(colour)
    a, b, c, d = base, base + 1, base + 2, base + 3
    # winding: counter-clockwise seen from the normal side (glTF front face)
    p0, p1, p2 = (np.array(o["P"][k]) for k in (a, b, c))
    if np.dot(np.cross(p1 - p0, p2 - p0), normal) < 0:
        o["T"].append([a, c, b])
        o["T"].append([a, d, c])
    else:
        o["T"].append([a, b, c])
        o["T"].append([a, c, d])
