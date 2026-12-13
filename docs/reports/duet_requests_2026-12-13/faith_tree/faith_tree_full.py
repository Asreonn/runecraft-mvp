"""Faith tree, drawn whole from the game's own data (asrin 13 Dec 17:31: "Direk treenin kendisini yap dosyalardan okuyup").

Every stone, edge, rank count, icon and name comes from the repo:
  data/meta/faith_tree_v1.json   nodes, positions, edges, ranks, costs, effects, icons
  scripts/locale/tr.json         ft_<ID> names, ft_<ID>_desc descriptions, ft_* UI strings
  assets/ui/f2d (published)      hudv3.faith_node / faith_rank / band / button / tooltip.rich parts, icon.ability.*,
                                 icon.ui.*, render.rune48.*;  assets/ui/bodies/<body>_g1.png
Geometry follows ui/faith_tree_view.gd: world positions as stored, slot sides SIDE[kind] * k with k = clamp(zoom*2,
0.42, 1.35), the same branch curve (_bezier) and depth taper (16 -> 5), fit_view() for the default zoom.
The look is the approved Dec 11 tree (round 9): well #14151E, grooved branches gold / cyan / slate, pale-collar octagon
stones, category title plates at each arm's tip, names only where they fit.

Usage: python3 faith_tree_full.py REPO PUBLISHED_F2D OUT_DIR
Writes faith_tree_fit.png (the game's default whole-tree view), faith_tree_zoom.png (close zoom + tooltip),
faith_tree_atlas.png (every stone named) and faith_tree_atlas.svg. Player state is an example build.
"""
import sys, json, math, re, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

REPO, PUB, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(OUT, exist_ok=True)
DATA = json.load(open(f"{REPO}/data/meta/faith_tree_v1.json"))
TR = json.load(open(f"{REPO}/scripts/locale/tr.json")); TR = TR.get("ui", TR)
NODES = {n["id"]: n for n in DATA["nodes"]}
ADJ = {}
for n in DATA["nodes"]:
    for e in n.get("edges", []):
        ADJ.setdefault(n["id"], []).append(e); ADJ.setdefault(e, []).append(n["id"])

# ---- round 9 palette
WELL, GROOVE, GOLD, RUNE, SLATE, INK, INK_DIM = "#14151E", "#0E0F16", "#F2C14E", "#7FE3F0", "#3A3F55", "#ECE6D6", "#8C8590"
NEUTRAL = (185, 194, 208)
# ---- colours as ui/faith_tree_view.gd
FAMILY = {"fire": "#ff6a2b", "ice": "#8fd8ff", "water": "#3f8cff", "electric": "#ffe14a", "poison": "#7ed957", "blood": "#d9314a",
          "meteor": "#ff9a3c", "volcano": "#e0482a", "stone": "#c8b8a0", "golem": "#b0a08a", "wind": "#bfeee0", "hive": "#f2c14e",
          "light": "#fff3b0", "mana": "#6fa8ff"}
REGION = {"craft": "#d9b27a", "tower": "#a9bcd6", "merchant": "#e3b45e", "event": "#c39be8", "root": GOLD}
AXIS = {"axis_tick": "poison", "axis_area": "meteor", "axis_control": "ice", "axis_conduct": "electric", "axis_chain": "light"}
SIDE = {"trunk": 104.0, "knot": 84.0, "rune_mech": 72.0, "keystone": 78.0, "notable": 62.0, "mechanic": 62.0, "small": 50.0}
PART_MARGIN = {"keystone": 13, "trunk": 10}

# ---- category titles: arm -> label (names from tr.json where the game has one; the rest are proposed ft_arm_* strings)
def nm(i): return TR.get("ft_" + i, i)
ARM_LABEL = {a: nm(a.upper() + "_ROOT") for a in ("fire", "ice", "water", "electric")}
ARM_LABEL.update({a: nm(a.upper() + "_M") for a in ("blood", "poison", "volcano", "meteor", "golem", "stone", "hive", "wind", "mana", "light")})
ARM_LABEL.update({a: nm(a.upper() + "_E1") for a in AXIS})
ARM_LABEL.update({"merchant": nm("MERCHANT_ROOT"), "event": nm("EVENT_ROOT"),
                  "craft_left": "Rün Zanaatı", "craft_right": "Aşı ve Gövde", "tw_marksman": "Nişancı", "tw_multi": "Çoklu Hedef",
                  "tw_siege": "Kuşatma", "tw_special": "Özel Kuleler", "tw_support": "Destek"})
PROPOSED = ["craft_left", "craft_right", "tw_marksman", "tw_multi", "tw_siege", "tw_special", "tw_support"]

# ---- example build (ranks bought); start_open stones are owned by the data
BUILD = {"FIRE_K1": 3, "FIRE_K2": 5, "FIRE_K3": 2, "FIRE_KEY": 1, "ICE_K1": 2, "AXIS_AREA_E1": 1, "WATER_K2": 1,
         "CRAFT_L1": 5, "CRAFT_L2": 1, "CRAFT_R1": 1, "TW_MARK_K1": 3, "TW_MARK_M1": 1, "TW_SUP_M1": 1, "TW_SUP_K1": 2,
         "MERCH_M1": 1, "MERCH_K1": 1, "EV_K1": 1, "EV_K2": 1}
def rank(i): return 1 if NODES[i].get("start_open") else BUILD.get(i, 0)
def owned(i): return rank(i) > 0
def reach(i): return owned(i) or any(owned(m) for m in ADJ.get(i, []))
def buyable(i): return reach(i) and rank(i) < int(NODES[i].get("ranks", 1))

DEPTH = {"ROOT": 0}; q = ["ROOT"]
while q:
    i = q.pop(0)
    for m in ADJ.get(i, []):
        if m not in DEPTH: DEPTH[m] = DEPTH[i] + 1; q.append(m)

def family(n):
    u = n.get("unlock")
    if isinstance(u, dict) and u.get("type") == "rune_family": return str(u["value"])
    return n.get("arm") if n.get("arm") in FAMILY else ""
def color(n):
    f = family(n)
    if f: return FAMILY[f]
    a = n.get("arm", "")
    if a in AXIS: return FAMILY[AXIS[a]]
    return REGION.get(n.get("region", ""), "#b9c2d0")
def arm_color(a):
    if a in FAMILY: return FAMILY[a]
    if a in AXIS: return FAMILY[AXIS[a]]
    for n in DATA["nodes"]:
        if n.get("arm") == a: return color(n)
    return "#C9C3D0"
def shape(n):
    if n["id"] == "ROOT": return "trunk"
    fu = isinstance(n.get("unlock"), dict) and n["unlock"].get("type") == "rune_family"
    if n["kind"] == "root": return "knot" if fu else "mechanic"
    if n["kind"] == "mechanic" and fu: return "rune_mech"
    return n["kind"] if n["kind"] in SIDE else "small"
def part_shape(sh): return {"knot": "notable", "rune_mech": "mechanic"}.get(sh, sh)
def state(i):
    n = NODES[i]; r, rk = rank(i), int(n.get("ranks", 1))
    if r >= rk and rk > 1: return "maxed"
    if r > 0: return "owned"
    return "available" if reach(i) else "locked"
def rgb(h, a=255):
    h = h.lstrip("#"); return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a if len(h) <= 6 else int(h[6:8], 16))

# ---- assets
_cache = {}
def part(pid, st, s2=True):
    k = (pid, st, s2)
    if k not in _cache: _cache[k] = Image.open(f"{PUB}/{pid}/{st}{'@2x' if s2 else ''}.png").convert("RGBA")
    return _cache[k]
def tinted(im, col):
    col = rgb(col) if isinstance(col, str) else col
    g = im.convert("LA"); L, A = g.split()
    out = Image.new("RGBA", im.size, col[:3] + (0,))
    lum = L.point(lambda v: int(90 + v * 165 / 255))
    r = lum.point(lambda v: v * col[0] // 255); gg = lum.point(lambda v: v * col[1] // 255); b = lum.point(lambda v: v * col[2] // 255)
    out = Image.merge("RGBA", (r, gg, b, A)); return out
def icon_img(n, size, st):
    spec = n.get("icon", "ui:gear"); kind, v = spec.split(":", 1)
    col = color(n)
    if st in ("owned", "maxed"): c = rgb(col)
    elif st == "available": c = tuple(int(a + (b - a) * 0.45) for a, b in zip(rgb(col)[:3], NEUTRAL)) + (255,)
    else: c = tuple(int(x * 0.55) for x in NEUTRAL) + (255,)
    try:
        if kind == "rune":
            g = 1 + sum(rank(m["id"]) for m in DATA["nodes"] if family(m) == v and m["kind"] not in ("root", "mechanic")) // 3 if st != "locked" else 1
            im = part("render.rune48", f"{v}_g{min(g, 5)}")
            if st == "locked": im = desat(im, 0.5)
        elif kind == "body":
            im = Image.open(f"{REPO}/assets/ui/bodies/{v}_g1.png").convert("RGBA")
            if st == "locked": im = desat(im, 0.45)
            elif st == "available": im = desat(im, 0.8)
        else:
            im = tinted(part(f"icon.{kind}.{v}", "default"), c)
    except FileNotFoundError:
        im = tinted(part("icon.ui", "gear") if False else part("icon.ui.gear", "default"), c)
    return im.resize((size, size), Image.LANCZOS)
def desat(im, a):
    g = im.convert("LA").convert("RGBA"); out = Image.blend(g, im, 0.35)
    al = im.getchannel("A").point(lambda v: int(v * a)); out.putalpha(al); return out

def font(name, size, wght=None):
    f = ImageFont.truetype(f"{REPO}/fonts/{name}", int(size))
    if wght:
        try: f.set_variation_by_axes([wght])
        except Exception: pass
    return f
NUN = lambda s, w=700: font("Nunito.ttf", s, w)
ECZ = lambda s: font("Eczar.ttf", s, 600)

def nine(img, w, h, m, scale=1):
    l, t, r, b = [int(x * scale) for x in m]; W, H = img.size; w, h = int(w), int(h); out = Image.new("RGBA", (w, h))
    xs = [(0, l, 0, l), (l, W - r, l, w - r), (W - r, W, w - r, w)]; ys = [(0, t, 0, t), (t, H - b, t, h - b), (H - b, H, h - b, h)]
    for sx0, sx1, dx0, dx1 in xs:
        for sy0, sy1, dy0, dy1 in ys:
            if dx1 > dx0 and dy1 > dy0: out.paste(img.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.LANCZOS), (dx0, dy0))
    return out

# ---- descriptions (scripts/meta/faith_tree.gd description_values / next_cost)
def num(v): return (f"{v:.3f}".rstrip("0").rstrip(".")).replace(".", ",")
def desc_values(n):
    vals = {}
    for i, e in enumerate(n.get("effects", [])):
        p = f"e{i}_"; v = float(e.get("per_rank", 0.0)); s = "+" if v >= 0 else "−"
        vals[p + "value"] = num(v); vals[p + "factor"] = num(1 + v); vals[p + "flat"] = s + num(abs(v))
        vals[p + "pct"] = s + "%" + num(abs(v) * 100)
        for k, x in (e.get("params") or {}).items():
            if isinstance(x, (int, float)): vals[p + k] = num(float(x)); vals[p + k + "_pct"] = num(float(x) * 100)
    return vals
def fill(s, vals): return re.sub(r"\{(\w+)\}", lambda m: str(vals.get(m.group(1), m.group(0))), s)
def strip_tags(s): return re.sub(r"\[/?[^\]]*\]", "", s)
def next_cost(n, r):
    c = n.get("cost", 0)
    if isinstance(c, list): return int(c[r]) if r < len(c) else 0
    return int(c) if r < int(n.get("ranks", 1)) else 0

# ---- geometry (ui/faith_tree_view.gd)
def bezier(a, b):
    dy = b[1] - a[1]
    if abs(dy) < 30: return [a, b]
    c1 = (a[0], a[1] + dy * 0.55); c2 = (b[0], b[1] - dy * 0.30); pts = []
    for i in range(25):
        t = i / 24; u = 1 - t
        pts.append((a[0]*u*u*u + c1[0]*3*u*u*t + c2[0]*3*u*t*t + b[0]*t*t*t, a[1]*u*u*u + c1[1]*3*u*u*t + c2[1]*3*u*t*t + b[1]*t*t*t))
    return pts
def kk(zoom): return max(0.42, min(zoom * 2.0, 1.35))
def fit(VW, VH, top=116):
    xs = [n["pos"][0] for n in DATA["nodes"]]; ys = [n["pos"][1] for n in DATA["nodes"]]
    lo, hi = (min(xs), min(ys)), (max(xs), max(ys)); span = (hi[0] - lo[0] + 260, hi[1] - lo[1] + 260)
    z = max(0.12, min(min(VW / span[0], (VH - top) / span[1]), 1.2))
    return z, (VW * 0.5 - (lo[0] + hi[0]) * 0.5 * z, top + (VH - top) * 0.5 - (lo[1] + hi[1]) * 0.5 * z)

def oct_pts(cx, cy, r, ch):
    return [(cx - r + ch, cy - r), (cx + r - ch, cy - r), (cx + r, cy - r + ch), (cx + r, cy + r - ch),
            (cx + r - ch, cy + r), (cx - r + ch, cy + r), (cx - r, cy + r - ch), (cx - r, cy - r + ch)]

SVG = []   # (kind, attrs) in canvas pixels, filled by render(..., svg=True)

def render(VW, VH, zoom, pan, top_ui=True, hover=None, names="fit", labels="fit", svg=False, stamp=""):
    k = kk(zoom); SS = 2
    to = lambda p: (pan[0] + p[0] * zoom, pan[1] + p[1] * zoom)
    C = Image.new("RGBA", (VW, VH), WELL)
    soil = to((0, 70))[1]
    # glows: cool blue behind the canopy, warm behind the roots (round 9)
    gl = Image.new("RGBA", (VW, VH)); gd = ImageDraw.Draw(gl); c0 = to((0, 0))
    gd.ellipse((c0[0] - 2500 * zoom, c0[1] - 2100 * zoom, c0[0] + 2500 * zoom, c0[1] + 150 * zoom), fill=(86, 112, 168, 36))
    gd.ellipse((c0[0] - 2300 * zoom, c0[1] - 50 * zoom, c0[0] + 2300 * zoom, c0[1] + 2050 * zoom), fill=(242, 193, 78, 18))
    C.alpha_composite(gl.filter(ImageFilter.GaussianBlur(max(30, 260 * zoom))))
    d = ImageDraw.Draw(C)
    d.line([(0, soil), (VW, soil)], fill="#4A4655", width=1)
    if svg:
        SVG.append(("rect", dict(x=0, y=0, width=VW, height=VH, fill=WELL)))
        SVG.append(("line", dict(x1=0, y1=soil, x2=VW, y2=soil, stroke="#4A4655", **{"stroke-width": 1})))
    # ---- branches at 2x
    L = Image.new("RGBA", (VW * SS, VH * SS)); ld = ImageDraw.Draw(L)
    G = Image.new("RGBA", (VW, VH)); gdd = ImageDraw.Draw(G)
    S2 = lambda p: (p[0] * SS, p[1] * SS)
    edges = []
    for n in DATA["nodes"]:
        for e in n.get("edges", []):
            if e in NODES: edges.append((NODES[e], n))
    def ecol(p, c):
        po, co = owned(p["id"]), owned(c["id"])
        if po and co: return 2
        if (po and buyable(c["id"]) and not co) or (co and buyable(p["id"]) and not po): return 1
        return 0
    edges.sort(key=lambda pc: ecol(*pc))
    for p, c in edges:
        a, b = to(p["pos"]), to(c["pos"]); pts = bezier(a, b)
        dd = max(DEPTH.get(c["id"], 6), DEPTH.get(p["id"], 6))
        w = (16 + (5 - 16) * max(0.0, min((dd - 1) / 5.0, 1.0))) * k * 0.62
        st = ecol(p, c); core = [SLATE, RUNE + "C8", GOLD][st]
        ld.line([S2(q) for q in pts], fill=GROOVE, width=max(2, int((w + 3.0 * k) * SS)), joint="curve")
        ld.line([S2(q) for q in pts], fill=core, width=max(1, int(w * (1.0 if st != 1 else 0.55) * SS)), joint="curve")
        if st == 2: gdd.line(pts, fill=(242, 193, 78, 70), width=max(2, int(w * 2.4)), joint="curve")
        if svg:
            dstr = "M" + " L".join(f"{q[0]:.1f},{q[1]:.1f}" for q in pts)
            SVG.append(("path", dict(d=dstr, stroke=GROOVE, fill="none", **{"stroke-width": round(w + 3.0 * k, 2), "stroke-linecap": "round"})))
            SVG.append(("path", dict(d=dstr, stroke=core[:7], fill="none", **{"stroke-width": round(w * (1.0 if st != 1 else 0.55), 2),
                        "stroke-linecap": "round", "stroke-opacity": 0.78 if st == 1 else 1})))
    C.alpha_composite(G.filter(ImageFilter.GaussianBlur(max(2, 6 * k))))
    C.alpha_composite(L.resize((VW, VH), Image.LANCZOS))
    d = ImageDraw.Draw(C)
    # ---- stones (the published hudv3.faith_node parts), icons, rank pips
    boxes = []
    order = sorted(DATA["nodes"], key=lambda n: SIDE[shape(n)])
    for n in order:
        i = n["id"]; sh = shape(n); s = SIDE[sh] * k; cx, cy = to(n["pos"])
        if cx < -s or cy < -s or cx > VW + s or cy > VH + s: continue
        st = state(i); ps = part_shape(sh); m = PART_MARGIN.get(ps, 6)
        side_part = SIDE[ps]; canvas = (side_part + 2 * m) * (s / side_part)
        if st in ("owned", "maxed") or (sh == "trunk"):
            halo = Image.new("RGBA", (VW, VH)); hd = ImageDraw.Draw(halo)
            hd.ellipse((cx - s * 0.75, cy - s * 0.75, cx + s * 0.75, cy + s * 0.75), fill=(242, 193, 78, 46))
            C.alpha_composite(halo.filter(ImageFilter.GaussianBlur(max(3, s * 0.35))))
        im = part("hudv3.faith_node", f"{ps}_{st}").resize((int(round(canvas)), int(round(canvas))), Image.LANCZOS)
        C.alpha_composite(im, (int(round(cx - canvas / 2)), int(round(cy - canvas / 2))))
        if svg:
            SVG.append(("image", dict(href=f"../../../../assets/ui/f2d/hudv3.faith_node/{ps}_{st}@2x.png", x=round(cx - canvas / 2, 1),
                        y=round(cy - canvas / 2, 1), width=round(canvas, 1), height=round(canvas, 1))))
        isz = int(s * (0.84 if n.get("icon", "").startswith(("body:", "rune:")) else 0.52))
        if sh == "trunk":
            star = [(cx + math.cos(-math.pi / 2 + j * math.pi / 8) * s * (0.27 if j % 2 == 0 else 0.10),
                     cy + math.sin(-math.pi / 2 + j * math.pi / 8) * s * (0.27 if j % 2 == 0 else 0.10)) for j in range(16)]
            d.polygon(star, fill=GOLD, outline=GROOVE)
        elif isz >= 6:
            ic = icon_img(n, isz, st); C.alpha_composite(ic, (int(cx - isz / 2), int(cy - isz / 2)))
            if svg:
                spec = n.get("icon", ""); kind, v = spec.split(":", 1)
                href = {"rune": f"../../../../assets/ui/f2d/render.rune48/{v}_g1@2x.png", "body": f"../../../../assets/ui/bodies/{v}_g1.png"}.get(
                    kind, f"../../../../assets/ui/f2d/icon.{kind}.{v}/default@2x.png")
                SVG.append(("image", dict(href=href, x=round(cx - isz / 2, 1), y=round(cy - isz / 2, 1), width=isz, height=isz,
                            opacity=1 if st != "locked" else 0.45)))
        rk = int(n.get("ranks", 1)); boxes.append((cx - s / 2, cy - s / 2, cx + s / 2, cy + s / 2))
        if rk > 1:
            ps_ = max(5, int(10 * k * 1.25)); rad = s * 0.5 + ps_ * 0.9; step = math.radians(max(18, min(150 / rk, 28)))
            got = rank(i)
            for j in range(rk):
                ang = math.pi / 2 + ((rk - 1) * 0.5 - j) * step
                qx, qy = cx + math.cos(ang) * rad, cy + math.sin(ang) * rad
                pip = part("hudv3.faith_rank", "max" if (got >= rk) else ("filled" if j < got else "empty")).resize((ps_, ps_), Image.LANCZOS)
                C.alpha_composite(pip, (int(qx - ps_ / 2), int(qy - ps_ / 2)))
            boxes[-1] = (cx - s / 2, cy - s / 2, cx + s / 2, cy + s / 2 + ps_ * 1.6)
    d = ImageDraw.Draw(C)
    # ---- hover: a light around the stone (round 9 selection) + the game's rich tooltip
    if hover:
        n = NODES[hover]; s = SIDE[shape(n)] * k; cx, cy = to(n["pos"]); rs = s / 2 + 6
        halo = Image.new("RGBA", (VW, VH)); hd = ImageDraw.Draw(halo)
        hd.polygon(oct_pts(cx, cy, rs + 4, (rs + 4) * 0.58), outline=(170, 240, 255, 230), width=6)
        C.alpha_composite(halo.filter(ImageFilter.GaussianBlur(4)))
        d.polygon(oct_pts(cx, cy, rs, rs * 0.58), outline="#DFF7FF", width=2)
    # ---- names where they fit (greedy by importance, never overlapping, as the game does)
    taken = list(boxes)
    def free(bx): return all(bx[2] < t[0] or bx[0] > t[2] or bx[3] < t[1] or bx[1] > t[3] for t in taken)
    if names:
        imp = {"trunk": 0, "knot": 1, "rune_mech": 2, "keystone": 3, "mechanic": 4, "notable": 5, "small": 6}
        fs = max(10, min(15, int(13 * k * 1.05)))
        for n in sorted(DATA["nodes"], key=lambda n: (imp[shape(n)], DEPTH.get(n["id"], 9))):
            if names == "fit" and shape(n) == "small" and k < 0.6: continue
            if names == "fit" and k < 0.5 and shape(n) not in ("trunk", "knot", "rune_mech", "keystone"): continue
            i = n["id"]; s = SIDE[shape(n)] * k; cx, cy = to(n["pos"])
            txt = nm(i); f = NUN(fs + (1 if shape(n) in ("knot", "rune_mech", "keystone", "trunk") else 0), 800 if shape(n) != "small" else 700)
            tw = d.textlength(txt, font=f); rk = int(n.get("ranks", 1))
            y0 = cy + s / 2 + (max(5, int(10 * k * 1.25)) * 1.7 if rk > 1 else 4) + (s * 0.14 if shape(n) in ("keystone", "trunk") else 0)
            bx = (cx - tw / 2 - 3, y0, cx + tw / 2 + 3, y0 + fs + 4)
            if bx[0] < 4 or bx[2] > VW - 4 or bx[3] > VH - 4 or bx[1] < (64 if top_ui else 0): continue
            if not free(bx): continue
            taken.append(bx); st = state(i)
            col = INK if st in ("owned", "maxed") else ("#C9C3D0" if st == "available" else "#6E6A78")
            d.text((cx + 1, y0 + 1), txt, font=f, fill=(8, 9, 14, 200), anchor="ma"); d.text((cx, y0), txt, font=f, fill=col, anchor="ma")
            if svg: SVG.append(("text", dict(x=round(cx, 1), y=round(y0 + fs, 1), fill=col, **{"font-family": "Nunito", "font-size": fs,
                                "font-weight": 800 if shape(n) != "small" else 700, "text-anchor": "middle"}), txt))
    # ---- category title plates at each arm's tip
    if labels:
        arms = {}
        for n in DATA["nodes"]:
            a = n.get("arm", "")
            if a in ARM_LABEL: arms.setdefault(a, []).append(n)
        fs = 13 if k < 0.6 else 15
        for a, ns in arms.items():
            if labels == "fit" and a in AXIS: continue
            ys = [x["pos"][1] for x in ns]; xs = [x["pos"][0] for x in ns]
            if a.startswith("craft"):
                far = min(ns, key=lambda x: x["pos"][0]) if a == "craft_left" else max(ns, key=lambda x: x["pos"][0])
                fx, fy = to(far["pos"]); off = SIDE[shape(far)] * k / 2 + 16
                txt = ARM_LABEL[a].upper(); f = NUN(fs, 800); tw = d.textlength(txt, font=f)
                tx = fx - off - tw / 2 - 10 if a == "craft_left" else fx + off + tw / 2 + 10; ty = fy
            elif min(ys) < 0:
                tip = min(ys); tops = [x for x in ns if x["pos"][1] == tip]
                fx = sum(x["pos"][0] for x in tops) / len(tops); fx, fy = to((fx, tip))
                far = tops[0]; ty = fy - SIDE[shape(far)] * k / 2 - 22; tx = fx
            else:
                tip = max(ys); bots = [x for x in ns if x["pos"][1] == tip]
                fx = sum(x["pos"][0] for x in bots) / len(bots); fx, fy = to((fx, tip)); far = bots[0]
                ty = fy + SIDE[shape(far)] * k / 2 + 30 + (fs + 6 if names else 0); tx = fx
            txt = ARM_LABEL[a].upper(); f = NUN(fs, 800); tw = d.textlength(txt, font=f)
            ok = False
            for dx, dy in ((0, 0), (0, -(fs + 10) if min(ys) < 0 else (fs + 10)), (-tw * 0.6, 0), (tw * 0.6, 0)):
                bx = (tx + dx - tw / 2 - 12, ty + dy - fs / 2 - 7, tx + dx + tw / 2 + 12, ty + dy + fs / 2 + 7)
                if free(bx): ok = True; tx, ty = tx + dx, ty + dy; break
            if not ok: continue
            if bx[0] < 2 or bx[2] > VW - 2 or bx[1] < (70 if top_ui else 2) or bx[3] > VH - 2: continue
            taken.append(bx); col = arm_color(a)
            d.rounded_rectangle(bx, 4, fill="#1A1C28", outline=rgb(col, 150), width=1)
            d.text((tx, ty), txt, font=f, fill=col, anchor="mm")
            if svg:
                SVG.append(("rect", dict(x=round(bx[0], 1), y=round(bx[1], 1), width=round(bx[2] - bx[0], 1), height=round(bx[3] - bx[1], 1),
                            rx=4, fill="#1A1C28", stroke=col, **{"stroke-opacity": 0.6})))
                SVG.append(("text", dict(x=round(tx, 1), y=round(ty + fs * 0.35, 1), fill=col, **{"font-family": "Nunito", "font-size": fs,
                            "font-weight": 800, "text-anchor": "middle", "letter-spacing": 0.5}), txt))
    # ---- top bar: keeper (level / faith / mechanic rights), the tree's one action, the X (ui/faith_tree_view.gd setup)
    if top_ui:
        band = part("hudv3.band", "default", False)
        kp = nine(band, 340, 64, (16, 16, 16, 16)); C.alpha_composite(kp, (16, 16))
        d = ImageDraw.Draw(C)
        lvl = TR["ft_level"].replace("{n}", "7"); fa = TR["ft_faith"].replace("{n}", "340"); ri = TR["ft_rights"].replace("{n}", "1")
        d.text((36, 48), lvl, font=ECZ(22), fill=GOLD, anchor="lm")
        d.text((140, 39), fa, font=NUN(14, 800), fill=INK, anchor="lm"); d.text((140, 58), ri, font=NUN(14, 800), fill=RUNE, anchor="lm")
        lab = TR["ft_reset"]; f = NUN(15, 800); bw = int(d.textlength(lab, font=f)) + 44
        b2 = nine(band, bw + 36, 64, (16, 16, 16, 16)); C.alpha_composite(b2, (368, 16))
        bt = nine(part("hudv3.button", "secondary", False), bw, 44, (16, 14, 16, 14)); C.alpha_composite(bt, (386, 26))
        d = ImageDraw.Draw(C); d.text((386 + bw / 2, 48), lab, font=f, fill="#232534", anchor="mm")
        x0 = VW - 24 - 40; xb = nine(part("hudv3.button", "secondary", False), 40, 40, (16, 14, 16, 14)); C.alpha_composite(xb, (x0, 20))
        cr = tinted(part("icon.ui.cross", "default"), "#232534").resize((20, 20), Image.LANCZOS); C.alpha_composite(cr, (x0 + 10, 30))
    if hover:
        tooltip(C, hover, to, k, VW, VH)
    if stamp:
        d = ImageDraw.Draw(C); d.text((20, VH - 18), stamp, font=NUN(13, 600), fill=(236, 230, 214, 150), anchor="lm")
    return C

def tooltip(C, i, to, k, VW, VH):
    n = NODES[i]; r = rank(i); rk = int(n.get("ranks", 1)); col = color(n)
    lines = []   # (text, font, colour)
    lines.append([(nm(i), NUN(19, 800), col), ("  " + TR.get("ft_kind_" + n["kind"], ""), NUN(14, 700), INK_DIM)])
    desc = strip_tags(fill(TR.get(f"ft_{i}_desc", ""), desc_values(n)))
    body = []
    if desc: body.append((desc, NUN(15, 600), INK))
    if rk > 1:
        e = next((e for e in n.get("effects", []) if e.get("kind", "inc") in ("inc", "more", "flat")), None)
        vl = ""
        if e:
            v = float(e.get("per_rank", 0.0)); f = lambda x: ("+" if x >= 0 else "−") + "%" + num(abs(round(x * 100, 1)))
            vl = TR["ft_now_next"].replace("{now}", f(v * r)).replace("{next}", f(v * min(r + 1, rk)) if r < rk else "—")
        body.append((TR["ft_rank"].replace("{a}", str(r)).replace("{b}", str(rk)) + (" · " + vl if vl else ""), NUN(15, 800), GOLD))
    c = next_cost(n, r)
    if c > 0: body.append((TR["ft_cost"].replace("{n}", str(c)) + ("  " + TR["ft_mechanic_cost"] if n["kind"] == "mechanic" else ""), NUN(15, 700), INK))
    W = 400; pad_x, pad_y = 22, 20
    tmp = ImageDraw.Draw(Image.new("RGBA", (1, 1)))
    wrapped = []
    for t, f, cl in body:
        words = t.split(" "); cur = ""
        for w in words:
            if tmp.textlength((cur + " " + w).strip(), font=f) > W - 2 * pad_x: wrapped.append((cur, f, cl)); cur = w
            else: cur = (cur + " " + w).strip()
        wrapped.append((cur, f, cl))
    H = pad_y * 2 + 28 + len(wrapped) * 22 + 6
    cx, cy = to(n["pos"]); s = SIDE[shape(n)] * k
    x = int(min(cx + s / 2 + 22, VW - W - 12)); y = int(max(84, min(cy - H / 2, VH - H - 12)))
    box = nine(part("tooltip.rich", "default", False), W, H, (12, 16, 12, 16)); C.alpha_composite(box, (x, y))
    d = ImageDraw.Draw(C); xx = x + pad_x
    for t, f, cl in lines[0]:
        d.text((xx, y + pad_y + 12), t, font=f, fill=cl, anchor="lm"); xx += d.textlength(t, font=f)
    yy = y + pad_y + 40
    for t, f, cl in wrapped:
        d.text((x + pad_x, yy), t, font=f, fill=cl, anchor="lm"); yy += 22

def write_svg(path, VW, VH):
    def esc(s): return str(s).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace('"', "&quot;")
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{VW}" height="{VH}" viewBox="0 0 {VW} {VH}">']
    for item in SVG:
        tag, attrs = item[0], item[1]
        a = " ".join(f'{k}="{esc(v)}"' for k, v in attrs.items())
        if tag == "text": out.append(f"<text {a}>{esc(item[2])}</text>")
        elif tag == "image": out.append(f"<image {a.replace('href=', 'xlink:href=')}/>")
        else: out.append(f"<{tag} {a}/>")
    out.append("</svg>"); open(path, "w").write("\n".join(out))

if __name__ == "__main__":
    STAMP = "MOCKUP · inanç ağacı, data/meta/faith_tree_v1.json'dan: gerçek konumlar, bağlar, dereceler, ikonlar ve adlar · örnek oyuncu · oyun görüntüsü değil"
    z, pan = fit(1920, 1080)
    render(1920, 1080, z, pan, stamp=STAMP).convert("RGB").save(f"{OUT}/faith_tree_fit.png")
    z2 = 0.62; fp = NODES["FIRE_K1"]["pos"]
    pan2 = (760 - fp[0] * z2, 560 - fp[1] * z2)
    render(1920, 1080, z2, pan2, hover="FIRE_K1", names="all", stamp=STAMP).convert("RGB").save(f"{OUT}/faith_tree_zoom.png")
    za = 0.5; xs = [n["pos"][0] for n in DATA["nodes"]]; ys = [n["pos"][1] for n in DATA["nodes"]]
    AW, AH = int((max(xs) - min(xs) + 560) * za), int((max(ys) - min(ys) + 520) * za)
    pana = (AW / 2 - (min(xs) + max(xs)) / 2 * za, AH / 2 - (min(ys) + max(ys)) / 2 * za)
    render(AW, AH, za, pana, top_ui=False, names="all", labels="all", svg=True).convert("RGB").save(f"{OUT}/faith_tree_atlas.png")
    write_svg(f"{OUT}/faith_tree_atlas.svg", AW, AH)
    print("fit zoom", round(z, 3), "atlas", AW, AH, "ok")
