"""RuneCraft icon language v2: solid 45-degree silhouettes, engraved cuts, light from the top left.
Shapes are authored with shapely booleans and emitted as factory icon specs (two evenodd paths:
lit face at full alpha, carved shade at SHADE alpha), so runtime tinting still works."""
import json, math, pathlib
from shapely.geometry import Polygon, LineString, box, MultiPolygon
from shapely.affinity import rotate as _rot, translate as _tr, scale as _sc
from shapely.ops import unary_union
SHADE = 0.5
BEVEL = 2.2
def P(*xy): return Polygon(list(zip(xy[0::2], xy[1::2])))
def cbox(x0, y0, x1, y1, c):
    return P(x0+c, y0, x1-c, y0, x1, y0+c, x1, y1-c, x1-c, y1, x0+c, y1, x0, y1-c, x0, y0+c)
def octo(cx, cy, r):
    R = r / math.cos(math.radians(22.5))
    return Polygon([(cx + R*math.cos(math.radians(22.5+45*k)), cy + R*math.sin(math.radians(22.5+45*k))) for k in range(8)])
def stroke(pts, w, cap="flat"):
    return LineString(pts).buffer(w/2, cap_style=cap, join_style="mitre", mitre_limit=2.5)
def U(*g): return unary_union(list(g))
def rot(g, a, o=(0, 0)): return _rot(g, a, origin=o)
def tr(g, x, y): return _tr(g, x, y)
def sc(g, s, o=(0, 0)): return _sc(g, s, s, origin=o)
def star(n, r1, r2, cx=0, cy=0, a0=-90):
    pts = []
    for k in range(2*n):
        r = r1 if k % 2 == 0 else r2; a = math.radians(a0 + 180*k/n)
        pts.append((cx + r*math.cos(a), cy + r*math.sin(a)))
    return Polygon(pts)
def _polys(g):
    if g.is_empty: return []
    if isinstance(g, Polygon): return [g]
    return [p for p in getattr(g, "geoms", []) if isinstance(p, Polygon) and p.area > 0.05]
def _d(g):
    out = []
    for p in _polys(g):
        for ring in [p.exterior, *p.interiors]:
            c = list(ring.coords)[:-1]
            out.append("M" + " L".join(f"{x:.2f} {y:.2f}" for x, y in c) + " Z")
    return out
def split(G):
    G = G.buffer(0)
    lit = G.intersection(tr(G, -BEVEL, -BEVEL))
    shade = G.difference(tr(G, -BEVEL, -BEVEL))
    return lit, shade
def layers(G):
    lit, shade = split(G)
    inner = []
    for g, op in ((lit, None), (shade, SHADE)):
        d = _d(g)
        if not d: continue
        L = {"type": "compound_path", "d": d, "fill": "$param.color"}
        if op is not None: L["opacity"] = op
        inner.append(L)
    half = {"$calc": ["/", "@craft.geometry.sigil_canvas", 2]}
    return [{"type": "group", "transform": {"translate": [half, half]},
             "layers": [{"type": "group", "transform": {"scale": "$param.scale"}, "layers": inner}]}]
def emit(path, G):
    p = pathlib.Path(path); spec = json.loads(p.read_text())
    spec["version"] = "2.0.0"; spec["layers"] = layers(G)
    p.write_text(json.dumps(spec, indent=2) + "\n")
