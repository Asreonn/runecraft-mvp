import json, math, pathlib
OUT = pathlib.Path("/home/claude/runecraft-mvp/tools/asset_factory_2d/components/hudv3")
W, H = "$param.w", "$param.h"
K = lambda n: f"@hudv3.kit.{n}"
def c(op, a, b): return {"$calc": [op, a, b]}
def wm(n): return c("-", W, n) if n else W
def hm(n): return c("-", H, n) if n else H
LAYOUT = {"resize": "fixed", "adaptation": ["reallocate", "relayout", "reflow", "compact", "scroll", "bounded_scale"],
          "minimum_scale": 0.85, "preview_bleed": [6, 6, 6, 6]}
def load(name): return json.loads((OUT / f"{name}.json").read_text())
def save(d): (OUT / (d["id"].split(".")[-1] + ".json")).write_text(json.dumps(d, indent=1) + "\n")
def keep(name, layers, states, **extra):
    """Same id, size, stretch, params as the published part; new layers and states."""
    d = load(name)
    d["layers"] = layers; d["states"] = states; d["layout"] = LAYOUT
    d.update(extra)
    save(d)
def rep(i, layer): return {"$replace": i, **layer}
def S(col, w, op=None, align=None):
    s = {"color": K(col), "width": w}
    if op is not None: s["opacity"] = op
    if align: s["align"] = align
    return s
def rect(x, y, w, h, ch, fill="none", stroke=None, **kw):
    l = {"type": "rect", "x": x, "y": y, "w": w, "h": h, "corner": {"chamfer": ch}, "fill": fill}
    if stroke: l["stroke"] = stroke
    l.update(kw); return l
def line(x1, y1, x2, y2, col, w, op=None):
    return {"type": "line", "x1": x1, "y1": y1, "x2": x2, "y2": y2, "stroke": S(col, w, op)}
def diamond(cx, cy, r, fill, stroke="ink_900", sw=1.2, **kw):
    l = {"type": "regular_polygon", "cx": cx, "cy": cy, "r": r, "n": 4, "rotation": -90, "fill": fill}
    if stroke: l["stroke"] = S(stroke, sw)
    l.update(kw); return l
LIN = lambda a, b: {"type": "linear", "from": [0, 0], "to": [0, 1], "stops": [{"position": 0, "color": K(a)}, {"position": 1, "color": K(b)}]}
SPECKLE = lambda base: {"type": "speckle", "base": K(base), "colors": [K("night_450"), K("night_800"), K("night_500")],
                        "tile": 64, "count": "@material.granite.density", "size": 2, "seed": 77, "opacity": 0.35}
def states_from(base, variants):
    """variants: name -> full layer list; emits only the layers that differ (by index)."""
    out = {}
    for n, ls in variants.items():
        layers = [rep(i, l) for i, l in enumerate(ls[:len(base)]) if l != base[i]] + ls[len(base):]
        out[n] = {"layers": layers} if layers else {}
    return out
ROOT2 = 2 - math.sqrt(2)
def inset(x, y, w, h, ch, d):
    """The same chamfered rect, inset by d px on every side (45-degree chamfer stays parallel)."""
    return (x + d, y + d, c("-", w, 2 * d) if isinstance(w, (dict, str)) else w - 2 * d,
            c("-", h, 2 * d) if isinstance(h, (dict, str)) else h - 2 * d, round(ch - d * ROOT2, 3))

_save = save
def _lift(l):
    """The renderer has no stroke opacity (renderer/paint.py _stroke): a stroke-only layer carries it as layer opacity."""
    st = l.get("stroke")
    if isinstance(st, dict) and "opacity" in st:
        o = st.pop("opacity")
        if l.get("fill", "none") == "none":
            l["opacity"] = o
        else:
            raise SystemExit(f"filled layer with stroke opacity: {l}")
    return l
def save(d):
    d["layers"] = [_lift(l) for l in d["layers"]]
    for stv in d.get("states", {}).values():
        if "layers" in stv:
            for l in stv["layers"]: _lift(l)
    _save(d)
RAD = lambda a, b: {"type": "radial", "stops": [{"position": 0, "color": K(a)}, {"position": 1, "color": K(b)}]}
def poly(cx, cy, r, n, rot, fill="none", stroke=None, **kw):
    l = {"type": "regular_polygon", "cx": cx, "cy": cy, "r": round(r, 3), "n": n, "rotation": rot, "fill": fill}
    if stroke: l["stroke"] = stroke
    l.update(kw); return l

# ---------------------------------------------------------- round 6 (asrin 17:51): keep the hexagon / octagons, better
# One cut-gem bezel: a light-to-dark stone bevel with an ink edge, a carved night groove where the progress track runs
# (track = r-5, 4.5 wide -> groove r-2.4 .. r-7.8), a thin inverted inner lip (reads as recessed), and a softly lit
# face for the number. No drop shadow, no vertex rivets. Same ids, canvases (2r+8), radii and rotations as round 4.
LIGHT = (-0.55, -0.83)            # light from the top left, like every other part's top light
SHADES = ["stone_700", "stone_500", "stone_300", "stone_200", "stone_100", "stone_50"]
def verts(cx, cy, r, n, rot):
    return [(cx + r * math.cos(math.radians(rot + 360 * k / n)), cy + r * math.sin(math.radians(rot + 360 * k / n))) for k in range(n)]
def facets(cx, cy, r_out, r_in, n, rot, invert=False, lo=0, hi=5):
    """One flat quad per edge between two concentric polygons, shaded by how its face turns to the light."""
    o, i = verts(cx, cy, r_out, n, rot), verts(cx, cy, r_in, n, rot); out = []
    for k in range(n):
        a = math.radians(rot + 360 * (k + 0.5) / n)
        d = math.cos(a) * LIGHT[0] + math.sin(a) * LIGHT[1]
        if invert: d = -d
        t = lo + (hi - lo) * (d + 1) / 2
        pts = [o[k], o[(k + 1) % n], i[(k + 1) % n], i[k]]
        out.append({"type": "polygon", "points": [[round(x, 3), round(y, 3)] for x, y in pts], "fill": K(SHADES[round(t)])})
    return out
def medallion(r, n, rot):
    s = 2 * r + 8; cx = cy = s / 2; R = r + 2
    return ([poly(cx, cy, R, n, rot, fill=K("stone_500"))]
            + facets(cx, cy, R, r - 2.4, n, rot)
            + [poly(cx, cy, R, n, rot, stroke=S("ink_900", 2.0)),
               poly(cx, cy, r - 2.4, n, rot, fill=K("night_900"), stroke=S("ink_900", 1.0))]
            + facets(cx, cy, r - 7.8, r - 10.2, n, rot, invert=True, lo=0, hi=4)
            + [poly(cx, cy, r - 7.8, n, rot, stroke=S("ink_900", 1.0)),
               poly(cx, cy, r - 10.2, n, rot, fill=RAD("night_450", "night_750"), stroke=S("ink_900", 1.0)),
               poly(cx, cy, r - 11.6, n, rot, stroke=S("stone_300", 0.7, 0.18))]), s
for name, r, n, rot in (("medallion_level", 38, 6, -90), ("medallion_wave", 44, 8, -67.5), ("medallion_castle", 30, 8, -67.5)):
    ls, s = medallion(r, n, rot)
    keep(name, ls, {"default": {}}, size={"w": s, "h": s})

# ---------------------------------------------------------- cell: 52x52 octagon (wave mix, boss pip), same faceted bezel
def cell_layers(face_a="night_450", face_b="night_750", boss=False):
    cx = cy = 26; r = 25; rot = -67.5
    rim = facets(cx, cy, r, r - 3.6, 8, rot)
    if boss:
        rim = facets(cx, cy, r, r - 3.6, 8, rot)
        for l in rim:
            l["fill"] = {K("stone_700"): K("red_900"), K("stone_500"): K("red_700"), K("stone_300"): K("red_500"),
                         K("stone_200"): K("red_400"), K("stone_100"): K("red_300"), K("stone_50"): K("red_300")}[l["fill"]]
    return ([poly(cx, cy, r, 8, rot, fill=K("stone_500"))] + rim
            + [poly(cx, cy, r, 8, rot, stroke=S("ink_900", 2.0)),
               poly(cx, cy, r - 3.6, 8, rot, fill=RAD(face_a, face_b), stroke=S("ink_900", 1.2))])
cbase = cell_layers()
keep("cell", cbase, {"default": {}, **states_from(cbase, {"boss": cell_layers(face_a="red_700", face_b="red_900", boss=True)})})

# ---------------------------------------------------------- speed control (asrin 17:51: 1x..5x as one joined control)
# speed_track: one recessed trough (nine-slice); speed_seg: the flush segments inside it, 2 px trough between them.
# The chosen speed is a lit face with a cyan border light (no yellow frame).
TRACK = {"w": {"type": "number", "default": 220}, "h": {"type": "number", "default": 44}}
SEG = {"w": {"type": "number", "default": 52}, "h": {"type": "number", "default": 38}}
def new(name, layers, states, params, w, h, margins, content):
    d = {"id": f"component.hudv3.{name}", "kind": "component", "version": "1.0.0",
         "size": {"w": W, "h": H, "min": [24, 24], "max": [1024, 256]},
         "stretch": {"mode": "nine_slice", "margins": margins, "content_margins": content, "center": "tile", "edges": "tile"},
         "layout": LAYOUT, "params": params, "layers": layers, "states": states}
    save(d)
track = [
    rect(0, 0, W, H, 8, fill=K("night_900"), stroke=S("ink_900", 2, align="inside")),
    line(9, 2.8, wm(9), 2.8, "ink_900", 1.4, 0.8),
    line(9, hm(2.2), wm(9), hm(2.2), "stone_500", 1.0, 0.35),
]
new("speed_track", track, {"default": {}}, TRACK, 220, 44, [12, 10, 12, 10], [3, 3, 3, 3])
def seg_layers(face_a, face_b, rim, rim_w=1.0, rim_op=0.7, light_op=0.28, glow=None):
    ls = [rect(0, 0, W, H, 5, fill=LIN(face_a, face_b), stroke=S("ink_900", 1.2, align="inside")),
          line(6, 1.8, wm(6), 1.8, "stone_300", 1.0, light_op),
          rect(*inset(0, 0, W, H, 5, 1.2), stroke=S(rim, rim_w, rim_op))]
    if glow: ls.append(rect(*inset(0, 0, W, H, 5, 2.4), stroke=S(glow, 1.0, 0.45)))
    return ls
sv = {"default": seg_layers("night_600", "night_750", "night_450"),
      "hover": seg_layers("night_500", "night_700", "stone_700", light_op=0.4),
      "pressed": seg_layers("night_750", "night_800", "night_550", light_op=0.0),
      "active": seg_layers("night_450", "night_600", "rune_cyan", rim_w=1.6, rim_op=1.0, light_op=0.45, glow="rune_cyan_hot")}
new("speed_seg", sv["default"], {"default": {}, **{k: v for k, v in states_from(sv["default"], sv).items() if k != "default"}},
    SEG, 52, 38, [8, 8, 8, 8], [6, 4, 6, 4])

# ---------------------------------------------------------- graft arc (asrin 17:51: grafts as arcs around the rune)
# One ring segment around the canvas centre: r = mid radius, w = thickness, start/end in degrees (0 = right, clockwise).
# empty = a carved socket; hover = a drop target (cyan border light); one state per family = a filled graft.
FAMS = ["fire", "ice", "electric", "poison", "water", "stone", "light", "blood", "meteor", "volcano", "golem", "hive", "mana", "wind"]
GA = {"d": {"type": "number", "default": 392}, "r": {"type": "number", "default": 82}, "w": {"type": "number", "default": 44},
      "start": {"type": "number", "default": -130}, "end": {"type": "number", "default": -50}}
D2 = c("/", "$param.d", 2)
def arc(r, w, col, op=None, start="$param.start", end="$param.end"):
    st = S(col, w, op); st["cap"] = "butt"
    return {"type": "arc", "cx": D2, "cy": D2, "r": r, "start": start, "end": end, "fill": "none", "stroke": st}
RP, WP = "$param.r", "$param.w"
def ga_layers(body, rim, rim_op, shade_op, light=None, glow=None):
    return [
        arc(RP, c("+", WP, 2.6), "ink_900"),
        arc(RP, WP, body),
        arc(c("-", RP, c("/", WP, 4)), c("/", WP, 2), "night_900", shade_op),
        arc(c("-", c("+", RP, c("/", WP, 2)), 1.4), 1.2, rim, rim_op),
        arc(c("+", c("-", RP, c("/", WP, 2)), 1.0), 1.0, light or "ink_900", 0.5 if light else 0.0),
    ] + ([arc(RP, c("-", WP, 3.0), glow, 0.0)] if False else [])
gav = {"empty": ga_layers("night_800", "stone_700", 0.7, 0.0),
       "hover": ga_layers("night_700", "rune_cyan", 1.0, 0.0, light="rune_cyan_hot")}
for f in FAMS:
    gav[f] = ga_layers("family_" + f, "stone_50", 0.55, 0.38, light="ink_900")
d = {"id": "component.hudv3.graft_arc", "kind": "component", "version": "1.0.0",
     "size": {"w": "$param.d", "h": "$param.d", "min": [64, 64], "max": [512, 512]}, "stretch": {"mode": "layout"},
     "layout": LAYOUT, "params": GA, "layers": gav["empty"],
     "states": {"default": {}, **{k: v for k, v in states_from(gav["empty"], gav).items() if k != "empty"}}}
save(d)

# ---------------------------------------------------------- loot reveal (asrin 17:51: the chest opening must hook)
RAR = ["common", "uncommon", "rare", "epic", "legendary"]
def rays_layers(rar, n=14):
    col = K("rarity_" + rar); cx = cy = 150
    ls = [{"type": "circle", "cx": cx, "cy": cy, "r": 96, "fill": col, "opacity": 0.24, "blur": 20}]
    for k in range(n):
        a = math.radians(-90 + 360 * k / n); w = math.radians(5.5 if k % 2 == 0 else 3.0); L = 136 if k % 2 == 0 else 106
        pts = [[cx, cy], [round(cx + L * math.cos(a - w), 2), round(cy + L * math.sin(a - w), 2)],
               [round(cx + L * math.cos(a + w), 2), round(cy + L * math.sin(a + w), 2)]]
        ls.append({"type": "polygon", "points": pts, "fill": col, "opacity": 0.28 if k % 2 == 0 else 0.18, "blur": 1.5})
    ls.append({"type": "circle", "cx": cx, "cy": cy, "r": 46, "fill": col, "opacity": 0.55, "blur": 14})
    ls.append({"type": "circle", "cx": cx, "cy": cy, "r": 16, "fill": K("bone_50"), "opacity": 0.7, "blur": 8})
    return ls
rv = {r: rays_layers(r) for r in RAR}
save({"id": "component.hudv3.loot_rays", "kind": "component", "version": "1.0.0", "size": {"w": 300, "h": 300},
      "layout": LAYOUT, "layers": rv["common"],
      "states": {"default": {}, **{k: v for k, v in states_from(rv["common"], rv).items() if k != "common"}}})
def tell_layers(rar):
    col = K("rarity_" + rar)
    return [rect(1, 1, 96, 132, 8, stroke={"color": col, "width": 2.4}, glow={"blur": 5, "color": col}),
            rect(5, 5, 88, 124, 6, stroke={"color": col, "width": 1.0}, opacity=0.45),
            diamond(49, 4, 6, col, sw=1.2, glow={"blur": 3, "color": col})]
tl = {r: tell_layers(r) for r in RAR}
save({"id": "component.hudv3.card_tell", "kind": "component", "version": "1.0.0", "size": {"w": 98, "h": 134},
      "layout": LAYOUT, "layers": tl["common"],
      "states": {"default": {}, **{k: v for k, v in states_from(tl["common"], tl).items() if k != "common"}}})
print("ok")
