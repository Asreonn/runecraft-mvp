"""Duet road + camp-ground tiles in the game's own tile format (13 Dec 2026, TODO_DUET 'Bütün yollar', 'Düşman kampı
zemini'). 2x2 m tile, 0.04 m voxels (50 x 50), slab bottom -0.16, grass top 0, path trough -1 voxel, river bank -1 and
water -3 voxels; N = -Z (map_gen N = +cell.y), E = +X. Openings stay where the game expects them: path / water between
voxel columns 12..37 (26 voxels) on every open edge, so new tiles seam with each other and with grass.

Flat vertex colours (COLOR_0, float), material vcol_matte. TEXCOORD_0 on path / bank / water tops:
U = metres along the flow (0 at the inflow edge -> 2 at the outflow edge of a straight; arc length on corners),
V = 0..1 across the channel (0.5 = centre line). Everything else has UV (0, 0)."""
import math, sys, json, os
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import glb

N = 50
V = 2.0 / N
HALF = 13.0            # channel half width in voxels: columns 12..37
BOT = -4               # slab bottom (-0.16)
C = 25.0               # tile centre in voxel units

def h01(i, j, seed):
    x = math.sin(i * 127.1 + j * 311.7 + seed * 74.7) * 43758.5453
    return x - math.floor(x)

def vnoise(x, y, seed, scale):
    x, y = x / scale, y / scale
    i, j = math.floor(x), math.floor(y); fx, fy = x - i, y - j
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b, c, d = h01(i, j, seed), h01(i + 1, j, seed), h01(i, j + 1, seed), h01(i + 1, j + 1, seed)
    return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy

def smin(a, b, k=6.0):
    h = max(k - abs(a - b), 0.0) / k
    return min(a, b) - h * h * k * 0.25

# --- channel shapes: dist (voxels, <0 inside), along u (voxels), across v (-1..1) -----------------------------
ARMS = {"N": ((C, C), (C, N + 2)), "S": ((C, C), (C, -2)), "E": ((C, C), (N + 2, C)), "W": ((C, C), (-2, C))}

def seg(px, py, a, b):
    ax, ay = a; bx, by = b
    dx, dy = bx - ax, by - ay
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
    qx, qy = ax + dx * t, ay + dy * t
    side = (dx * (py - ay) - dy * (px - ax)) / math.hypot(dx, dy)
    return math.hypot(px - qx, py - qy), t * math.hypot(dx, dy), side

def shape(kind, x, y):
    """kind: straight (N-S), corner (N+E), t (N+E+S), cross, end (S), estraight (E-W), ecorner, et (N+E+W), eend (S)."""
    if kind in ("straight",):
        return abs(x - C) - HALF, y, (x - C) / HALF
    if kind == "estraight":
        return abs(y - C) - HALF, x, -(y - C) / HALF
    if kind in ("corner",):
        r = math.hypot(N - x, N - y)
        ang = math.atan2(N - y, N - x)          # 0 at E edge ... pi/2 at N edge
        return abs(r - C) - HALF, (math.pi / 2 - ang) * C, (C - r) / HALF   # U from N edge to E edge
    if kind == "end":
        d, t, side = seg(x, y, (C, C), (C, -2))
        return d - HALF, max(0.0, C - y), side / HALF   # U from S edge inward
    arms = {"t": "NES", "cross": "NESW", "et": "NEW"}[kind]
    best = None
    dist = 1e9
    for a in arms:
        d, t, side = seg(x, y, *ARMS[a])
        dist = smin(dist, d - HALF)
        if best is None or d < best[0]:
            best = (d, a, side)
    _, a, side = best
    # U along a main through axis (N-S for t/cross, E-W for et), branches run from their edge to the centre
    if kind in ("t", "cross") and a in "NS":
        return dist, y, (x - C) / HALF
    if kind == "et" and a in "EW":
        return dist, x, -(y - C) / HALF
    u = {"N": N - y, "S": y, "E": N - x, "W": x}[a]
    vv = {"N": (x - C), "S": (C - x), "E": -(C - y), "W": (y - C)}[a] / HALF
    return dist, u, vv

def border_fade(x, y):
    m = min(x, y, N - x, N - y)
    return max(0.0, min(1.0, (m - 3.0) / 5.0))

# --- palettes per biome (ground and water bands are the game's own; path / bank / camp tones are new) ----------
# ground / verge = the Duet ground tiles' main tone and hanging-fringe tone (sRGB), so the road margins
# meet the ground with no visible band (user playtest 14 Dec 2026, production/duet/TODO_DUET.md).
PAL = {
    "meadow": dict(ground=(0.486, 0.765, 0.318), verge=(0.435, 0.698, 0.278),
                   path=[(0.80, 0.65, 0.46), (0.76, 0.60, 0.42), (0.83, 0.69, 0.50)], rut=(0.66, 0.50, 0.35),
                   rim=(0.62, 0.47, 0.32), pebble=[(0.88, 0.80, 0.66), (0.55, 0.50, 0.44)],
                   bank=[(0.47, 0.44, 0.38), (0.40, 0.38, 0.33), (0.54, 0.50, 0.42)],
                   water=[(0.533, 0.839, 0.894), (0.298, 0.627, 0.808), (0.192, 0.482, 0.729)], mode=0,
                   camp=[(0.55, 0.43, 0.30), (0.50, 0.39, 0.27), (0.60, 0.48, 0.34)], ash=(0.30, 0.27, 0.25), bone=(0.90, 0.86, 0.76)),
    "mountain": dict(ground=(0.549, 0.580, 0.525), verge=(0.498, 0.541, 0.463),  # grey-sage alpine ground (user 18 Dec)
                     path=[(0.78, 0.70, 0.55), (0.73, 0.65, 0.50), (0.81, 0.74, 0.59)], rut=(0.62, 0.55, 0.42),
                     rim=(0.58, 0.51, 0.39), pebble=[(0.86, 0.82, 0.72), (0.52, 0.48, 0.42)],
                     bank=[(0.50, 0.46, 0.40), (0.43, 0.40, 0.35), (0.56, 0.52, 0.45)],
                     water=[(0.345, 0.702, 0.949), (0.126, 0.447, 0.847), (0.078, 0.302, 0.608)], mode=1,
                     camp=[(0.56, 0.50, 0.42), (0.51, 0.46, 0.39), (0.61, 0.55, 0.46)], ash=(0.28, 0.27, 0.27), bone=(0.90, 0.87, 0.80)),
    "glacier": dict(ground=(0.933, 0.957, 0.98), verge=(0.886, 0.922, 0.961),
                    path=[(0.45, 0.52, 0.59), (0.41, 0.48, 0.55), (0.49, 0.56, 0.63)], rut=(0.36, 0.42, 0.49),
                    rim=(0.37, 0.44, 0.51), pebble=[(0.62, 0.68, 0.74), (0.30, 0.35, 0.41)],
                    bank=[(0.52, 0.58, 0.66), (0.45, 0.51, 0.60), (0.58, 0.64, 0.71)],
                    water=[(0.318, 0.698, 0.933), (0.118, 0.431, 0.769), (0.067, 0.275, 0.541)], mode=1,
                    camp=[(0.56, 0.60, 0.65), (0.50, 0.55, 0.60), (0.62, 0.66, 0.71)], ash=(0.30, 0.31, 0.34), bone=(0.93, 0.92, 0.88)),
    "canyon": dict(ground=(0.91, 0.659, 0.384), verge=(0.847, 0.58, 0.306),
                   path=[(0.91, 0.85, 0.73), (0.87, 0.80, 0.67), (0.94, 0.88, 0.77)], rut=(0.78, 0.68, 0.53),
                   rim=(0.74, 0.60, 0.44), pebble=[(0.97, 0.93, 0.84), (0.62, 0.42, 0.28)],
                   bank=[(0.60, 0.38, 0.24), (0.52, 0.33, 0.21), (0.66, 0.43, 0.28)],
                   water=[(0.345, 0.792, 0.878), (0.11, 0.6, 0.718), (0.071, 0.427, 0.557)], mode=1,
                   camp=[(0.70, 0.46, 0.30), (0.64, 0.42, 0.27), (0.76, 0.52, 0.34)], ash=(0.32, 0.25, 0.22), bone=(0.94, 0.89, 0.78)),
    "volcanic": dict(ground=(0.298, 0.290, 0.314), verge=(0.263, 0.255, 0.282),  # cool dark slate ash (user 18 Dec)
                     path=[(0.56, 0.53, 0.51), (0.51, 0.49, 0.47), (0.60, 0.57, 0.55)], rut=(0.44, 0.41, 0.39),
                     rim=(0.40, 0.38, 0.37), pebble=[(0.66, 0.63, 0.60), (0.22, 0.21, 0.23)],
                     bank=[(0.20, 0.19, 0.22), (0.16, 0.15, 0.18), (0.25, 0.23, 0.25)], ember=(0.62, 0.26, 0.14),
                     water=[(1.0, 0.761, 0.22), (1.0, 0.49, 0.102), (0.871, 0.243, 0.071)], mode=2,
                     camp=[(0.36, 0.33, 0.32), (0.32, 0.30, 0.29), (0.40, 0.37, 0.35)], ash=(0.18, 0.17, 0.18), bone=(0.84, 0.80, 0.72)),
}

def is_water(c, mode):
    r, g, b = c
    if mode == 0: return b > r and b > g
    if mode == 1: return b > r + 0.22 and b >= g - 0.02
    return r > 0.72 and r - b > 0.45

# --- tile builders: H (levels), COL, UV per voxel ---------------------------------------------------------------
def build_path(kind, P, seed, specks=False):
    H = np.zeros((N, N), int); COL = np.zeros((N, N, 3)); UV = np.zeros((N, N, 4))  # u0 v0 + flag
    for j in range(N):
        for i in range(N):
            x, y = i + 0.5, j + 0.5
            d, u, v = shape(kind, x, y)
            f = border_fade(x, y)
            dj = d + (vnoise(x, y, seed, 3.5) - 0.5) * 2.6 * f
            col = P["ground"]
            if dj < 0:
                H[j, i] = -1
                k = int(h01(i // 2, j // 2, seed + 3) * 3)
                col = P["path"][k]
                av = abs(v) * HALF
                # ruts along the flow, broken every so often
                if 4.5 < av < 6.5 and vnoise(u, 0, seed + 9, 6) > 0.32:
                    col = P["rut"]
                if dj > -1.6:
                    col = P["rim"]
                pe = h01(i, j, seed + 5)
                if pe > (0.955 if specks else 0.982):
                    col = P["pebble"][0 if pe > (0.977 if specks else 0.991) else 1]
                UV[j, i] = (u * V, 0.5 + 0.5 * v, 1, 0)
            elif dj < 1.4:
                col = P["verge"]                      # darker worn verge (no bright rim)
            elif h01(i, j, seed + 11) > 0.985 and dj < 4:
                col = P["verge"]
            COL[j, i] = col
    return H, COL, UV

def build_river(kind, P, seed):
    H = np.zeros((N, N), int); COL = np.zeros((N, N, 3)); UV = np.zeros((N, N, 4))
    W = P["water"]
    for j in range(N):
        for i in range(N):
            x, y = i + 0.5, j + 0.5
            d, u, v = shape(kind, x, y)
            f = border_fade(x, y)
            col = P["ground"]
            if d < 0:
                H[j, i] = -3
                dj = d + (vnoise(x + 40, y, seed, 4.0) - 0.5) * 2.2 * f
                col = W[0] if dj > -3 else (W[1] if dj > -7.5 else W[2])
                UV[j, i] = (u * V, 0.5 + 0.5 * v, 1, 0)
            elif d < 2:
                H[j, i] = -1
                k = int(h01(i, j, seed + 7) * 3)
                col = P["bank"][k]
                if "ember" in P and h01(i, j, seed + 13) > 0.9:
                    col = P["ember"]
                UV[j, i] = (u * V, 0.5 + 0.5 * v, 1, 0)
            elif d < 3.4 + (vnoise(x, y, seed + 2, 3) - 0.5) * 2 * f:
                col = P["verge"]
            COL[j, i] = col
            assert (d < 0) == is_water(col, P["mode"]), (kind, i, j, col)
    return H, COL, UV

def build_camp(kind, P, seed):
    """inner: all camp ground. edge: grass on the S side. corner: grass on S and W (outer corner).
    inner_corner: camp everywhere but a rounded notch of grass at the SW corner."""
    H = np.zeros((N, N), int); COL = np.zeros((N, N, 3)); UV = np.zeros((N, N, 4))
    R = 11.0
    for j in range(N):
        for i in range(N):
            x, y = i + 0.5, j + 0.5
            if kind == "inner": d = -99
            elif kind == "edge": d = R - y
            elif kind == "corner":
                d = math.hypot(2 * R - x, 2 * R - y) - R if (x < 2 * R and y < 2 * R) else max(R - x, R - y)
            else:  # inner_corner
                d = R - math.hypot(x, y)
            f = border_fade(x, y)
            dj = d + (vnoise(x, y, seed, 3.0) - 0.5) * 3.0 * f
            col = P["ground"]
            if dj < 0:
                k = int(h01(i // 2, j // 2, seed + 3) * 3)
                col = P["camp"][k]
                a = vnoise(x, y, seed + 21, 7.0)
                if a > 0.77: col = P["ash"]                      # trampled ash patches
                if dj > -1.5: col = tuple(c * 0.86 for c in P["camp"][1])   # scuffed boundary, darker
                if h01(i, j, seed + 17) > 0.993: col = P["bone"]
            elif dj < 2.0 and h01(i, j, seed + 19) > 0.55:
                col = P["verge"]
            COL[j, i] = col
    return H, COL, UV

# --- mesher -------------------------------------------------------------------------------------------------------
def world(i, j, lvl):
    return (-1 + i * V, lvl * V, 1 - j * V)   # voxel grid corner (i, j) -> x, y, z ; j north index

def mesh(H, COL, UV, name, path, extra=None):
    pos, nrm, col, uv, idx = [], [], [], [], []
    def quad(ps, n, c, uvs=None):
        b = len(pos)
        for k, p in enumerate(ps):
            pos.append(p); nrm.append(n); col.append((*c, 1.0)); uv.append(uvs[k] if uvs else (0, 0))
        idx.extend([b, b + 1, b + 2, b, b + 2, b + 3])
    done = np.zeros((N, N), bool)
    for j in range(N):
        for i in range(N):
            if done[j, i]: continue
            if UV[j, i, 2]:
                # per voxel quad with UVs at its corners (computed from its own centre + local gradient)
                u, v = UV[j, i, 0], UV[j, i, 1]
                y = H[j, i]
                ps = [world(i, j, y), world(i + 1, j, y), world(i + 1, j + 1, y), world(i, j + 1, y)]
                # winding: normal +Y with x right, z down (north index j -> -z). (i,j)->(i+1,j)->(i+1,j+1)->(i,j+1)
                quad(ps[::-1], (0, 1, 0), COL[j, i], [(u, v)] * 4)
                done[j, i] = True
                continue
            # greedy rectangle of same level + colour, no UV
            c, lv = COL[j, i], H[j, i]
            w = 1
            while i + w < N and not done[j, i + w] and not UV[j, i + w, 2] and H[j, i + w] == lv and np.allclose(COL[j, i + w], c): w += 1
            h = 1
            while j + h < N and all(not done[j + h, i + q] and not UV[j + h, i + q, 2] and H[j + h, i + q] == lv and np.allclose(COL[j + h, i + q], c) for q in range(w)): h += 1
            done[j:j + h, i:i + w] = True
            quad([world(i, j, lv), world(i + w, j, lv), world(i + w, j + h, lv), world(i, j + h, lv)][::-1], (0, 1, 0), c)
    # inner side faces where a neighbour is lower: coloured like the lower voxel's wall (darkened), never brighter
    def wall_col(c):
        return tuple(min(1.0, x * 0.78) for x in c)
    for j in range(N):
        for i in range(N):
            for di, dj, n in ((1, 0, (1, 0, 0)), (-1, 0, (-1, 0, 0)), (0, 1, (0, 0, 1)), (0, -1, (0, 0, -1))):
                ii, jj = i + di, j + dj
                top = H[j, i]
                low = H[jj, ii] if 0 <= ii < N and 0 <= jj < N else BOT
                if low >= top: continue
                c = COL[j, i] if (0 <= ii < N and 0 <= jj < N) else P_SOIL
                c = wall_col(c)
                if di == 1: a, b = (i + 1, j), (i + 1, j + 1)
                elif di == -1: a, b = (i, j + 1), (i, j)
                elif dj == 1: a, b = (i + 1, j + 1), (i, j + 1)
                else: a, b = (i, j), (i + 1, j)
                quad([world(*a, top), world(*b, top), world(*b, low), world(*a, low)], n, c)
    # bottom
    quad([world(0, 0, BOT), world(N, 0, BOT), world(N, N, BOT), world(0, N, BOT)], (0, -1, 0), P_SOIL)
    pos, nrm, col, uv, idx = map(np.array, (pos, nrm, col, uv, idx))
    # fix winding to match normals
    tri = idx.reshape(-1, 3)
    p = pos[tri]
    fn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    flip = (fn * nrm[tri[:, 0]]).sum(1) < 0
    tri[flip] = tri[flip][:, ::-1]
    if extra is not None:
        ep, en, ec, et = extra
        b = len(pos)
        pos = np.vstack([pos, ep]); nrm = np.vstack([nrm, en]); col = np.vstack([col, ec]); uv = np.vstack([uv, np.zeros((len(ep), 2))])
        tri = np.vstack([tri, et + b])
    glb.write(path, name, pos, nrm, col, tri, uv)
    return len(pos)

P_SOIL = (0.30, 0.24, 0.18)
GROUND_NOW = (0.522, 0.784, 0.369)

PATHS = {"path_straight": "straight", "path_straight_specks": "straight", "path_corner": "corner", "path_t": "t",
         "path_cross": "cross", "path_end": "end"}
RIVERS = {"river_straight": "estraight", "river_corner": "corner", "river_t": "et", "river_cross": "cross", "river_end": "end"}
CAMP = {"camp_ground_inner": "inner", "camp_ground_edge": "edge", "camp_ground_corner": "corner",
        "camp_ground_inner_corner": "inner_corner"}

def bridge_extra(src):
    """Deck, rails and posts of the game's own bridge model: triangles above the ground plane (centroid y > 0)."""
    P_, C_, T_, _ = glb.read(src)
    keep = P_[T_].mean(1)[:, 1] > 0.002
    g = np.array(GROUND_NOW)
    keep &= np.abs(C_[T_].mean(1) - g).sum(1) > 0.03       # drop the old model's own grass blocks
    T2 = T_[keep]
    used = np.unique(T2)
    remap = -np.ones(len(P_), int); remap[used] = np.arange(len(used))
    p = P_[used]; c = np.c_[C_[used], np.ones(len(used))]
    tri = remap[T2]
    fn = np.cross(p[tri[:, 1]] - p[tri[:, 0]], p[tri[:, 2]] - p[tri[:, 0]])
    # per-vertex normals: from the faces (flat shading needs split verts; split them)
    P2, N2, C2, I2 = [], [], [], []
    for t, n in zip(tri, fn):
        n = n / (np.linalg.norm(n) or 1)
        b = len(P2)
        for k in t: P2.append(p[k]); N2.append(n); C2.append(c[k])
        I2.append([b, b + 1, b + 2])
    return np.array(P2), np.array(N2), np.array(C2), np.array(I2)

def build_all(out_root, biomes=PAL, game_root=None):
    report = {}
    for bi, (b, P) in enumerate(biomes.items()):
        global P_SOIL
        P_SOIL = tuple(x * 0.6 for x in P["rim"])
        global GROUND_NOW
        GROUND_NOW = P["ground"]
        d = os.path.join(out_root, b); os.makedirs(d, exist_ok=True)
        for k, (name, kind) in enumerate(PATHS.items()):
            H, COL, UV = build_path(kind, P, 100 + bi * 31 + k, specks=name.endswith("specks"))
            report[f"{b}/{name}"] = mesh(H, COL, UV, name, os.path.join(d, name + ".glb"))
        for k, (name, kind) in enumerate(RIVERS.items()):
            H, COL, UV = build_river(kind, P, 300 + bi * 31 + k)
            report[f"{b}/{name}"] = mesh(H, COL, UV, name, os.path.join(d, name + ".glb"))
        # bridge: new river (E-W) + new path trough (N-S) on land, the game's own deck on top
        H, COL, UV = build_river("estraight", P, 300 + bi * 31)
        Hp, Cp, Up = build_path("straight", P, 100 + bi * 31)
        land = H == 0
        trough = land & (Hp < 0)
        H[trough] = -1; COL[trough] = Cp[trough]; UV[trough] = Up[trough]
        src = os.path.join(game_root, "assets/tiles" if b == "meadow" else f"assets/tiles/biomes/{b}", "bridge_crossing.glb")
        report[f"{b}/bridge_crossing"] = mesh(H, COL, UV, "bridge_crossing", os.path.join(d, "bridge_crossing.glb"), bridge_extra(src))
        for k, (name, kind) in enumerate(CAMP.items()):
            H, COL, UV = build_camp(kind, P, 500 + bi * 31 + k)
            report[f"{b}/{name}"] = mesh(H, COL, UV, name, os.path.join(d, name + ".glb"))
    return report

if __name__ == "__main__":
    r = build_all(sys.argv[1], game_root=sys.argv[2])
    print(len(r), "tiles", max(r.values()), "max verts")
