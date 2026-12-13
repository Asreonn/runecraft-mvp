"""Round 9 skill tree mix mock (asrin 11 Dec 22:13: "skill tree mix vardı, onun da mockup'ını yap, oyundan info alıp").
ui/meta_trees_view.gd puts both trees in one picture: Specialization (HRP build web) grows UP from one centre, Grace
(permanent unlocks) grows DOWN. This mock places every stone at its real data position (data/meta/spec_v3.json,
grace_v3.json, ui.pos, x stretched by XS=1.35), sizes stones by tier like _radius(), draws the V7 trunk/bough/limb
routes and the prerequisite branches like _trunks()/_edge(), titles each category at its outer tip, and fills the top
bar and the node card from the game's own strings (scripts/locale/en.json). Player state is an example build.
Mockup, not a game capture."""
import sys, json, math; sys.path.insert(0, "/home/claude/work")
from mocks6 import *
import gdata as G

R = "/home/claude/runecraft-mvp/"
SPEC = json.load(open(R + "data/meta/spec_v3.json")); GRACE = json.load(open(R + "data/meta/grace_v3.json"))
EN = G.EN["ui"]
XS, TOP_H, CARD_W = 1.35, 64, 380
R_TIER = {"small": 15.0, "notable": 21.0, "keystone": 28.0}
SEC = {"dot": "#E0773A", "area": "#D9A441", "control": "#6FC3E8", "crit": "#F06A5A", "towers": "#C9C3D0", "chain": "#8FA8FF",
       "graft": "#9ED46A", "mana": "#7FE3F0", "merchant": "#F2C14E", "artifacts": "#C69CFF", "runes": "#E0773A",
       "features": "#7FE3F0", "merchants": "#F2C14E", "towers_support": "#6FD3B0", "core": "#C9C3D0"}
GOLD, RUNE, GROOVE, WELL = "#F2C14E", "#7FE3F0", "#0E0F16", "#14151E"
SS = 2   # supersample for the line layer

NODES = {}
for tree, data in (("spec", SPEC), ("grace", GRACE)):
    for n in data["nodes"]: NODES[(tree, n["id"])] = n
KIDS = {}
for (tree, nid), n in NODES.items():
    for p in n["prerequisites"][:1]: KIDS.setdefault((tree, p), []).append((tree, nid))

def name(nid): return EN.get("st3_" + nid, nid)
def cat(n): return n["ui"].get("cat", n["branch"])

# ---- example build: what a mid-game player owns (chains from the root), what is buyable next
OWN = set()
def own_chain(tree, ids):
    for i in ids: OWN.add((tree, i))
own_chain("spec", ["S00", "SD1", "SD2", "SD3", "SD4", "SD5", "SC1", "SC2", "SC3"])
def bfs_own(tree, root, cats, depth):
    front = [(tree, root)]
    for _ in range(depth):
        nxt = []
        for k in front:
            for c in KIDS.get(k, []):
                if cat(NODES[c]) in cats: OWN.add(c); nxt.append(c)
        front = nxt
OWN.add(("grace", "G00")); bfs_own("grace", "G00", {"runes", "towers", "core"}, 2)
AVAIL = {c for k in OWN for c in KIDS.get(k, []) if c not in OWN}
SEL = ("spec", "SD6")

def radius(k, zoom):
    tree, nid = k; n = NODES[k]
    if tree == "spec": r = 34.0 if n.get("start_open") else R_TIER.get(str(n["tier"]), 15.0); fl = {"keystone": 12.0, "notable": 9.5}.get(str(n["tier"]), 7.5)
    else: r = 34.0 if nid == "G00" else (17.0 if n.get("start_open") else 19.0); fl = 8.0
    return max(fl, r * min(zoom, 1.6))

def oct_pts(cx, cy, r, ch):
    return [(cx - r + ch, cy - r), (cx + r - ch, cy - r), (cx + r, cy - r + ch), (cx + r, cy + r - ch),
            (cx + r - ch, cy + r), (cx - r + ch, cy + r), (cx - r, cy + r - ch), (cx - r, cy - r + ch)]

def bez3(a, c1, c2, b, n=16):
    out = []
    for i in range(n + 1):
        t = i / n; u = 1 - t
        out.append((u*u*u*a[0] + 3*u*u*t*c1[0] + 3*u*t*t*c2[0] + t*t*t*b[0], u*u*u*a[1] + 3*u*u*t*c1[1] + 3*u*t*t*c2[1] + t*t*t*b[1]))
    return out

def quad(a, c, b, n=16):
    return [((1-t)**2*a[0] + 2*(1-t)*t*c[0] + t*t*b[0], (1-t)**2*a[1] + 2*(1-t)*t*c[1] + t*t*b[1]) for t in (i / n for i in range(n + 1))]

def icon_for(k, s):
    tree, nid = k; n = NODES[k]; ic = n["ui"].get("icon", "")
    try:
        if ic.startswith("rune:"): return K.rune_img(ic[5:], 1, s)
        if ic.startswith("body:"):
            im = Image.open(R + f"assets/ui/bodies/{ic[5:]}_g1.png").convert("RGBA"); return im.resize((s, s), Image.LANCZOS)
        m = {"dot": ("ability", "burn"), "area": ("ability", "meteor_strike"), "control": ("ability", "chill"),
             "crit": ("ability", "armor_shred"), "towers": ("ui", "castle"), "chain": ("ability", "chain"),
             "graft": ("ability", "confluence"), "mana": ("ui", "mana"), "merchant": ("ui", "scales"),
             "artifacts": ("ui", "gem"), "merchants": ("ui", "scales"), "features": ("ui", "gear"), "core": ("ui", "crown")}
        kind, nm = m.get(n["branch"], ("ui", "crown"))
        if kind == "ui": return icon(nm, s, None)
        return ab_icon(nm, s)
    except Exception:
        return icon("crown", s, None)

def tree_view(zoom, pan, sel=SEL, names="fit", card=True):
    VW, VH = 1920, 1080
    C = Image.new("RGBA", (VW, VH), WELL); d = ImageDraw.Draw(C)
    to = lambda p: (pan[0] + p[0] * XS * zoom, TOP_H + pan[1] + p[1] * zoom)
    c0 = to((0, 0))
    # soft glows: Spec blue above, Grace warm below
    glow = Image.new("RGBA", (VW, VH)); gd = ImageDraw.Draw(glow)
    gd.ellipse((c0[0] - 900 * zoom * 1.6, c0[1] - 780 * zoom * 1.6, c0[0] + 900 * zoom * 1.6, c0[1] + 120 * zoom), fill=(86, 112, 168, 34))
    gd.ellipse((c0[0] - 900 * zoom * 1.4, c0[1] - 60 * zoom, c0[0] + 900 * zoom * 1.4, c0[1] + 720 * zoom * 1.4), fill=(242, 193, 78, 18))
    C.alpha_composite(glow.filter(ImageFilter.GaussianBlur(80)))
    d.line([(0, c0[1]), (VW, c0[1])], fill="#4A4655", width=1)
    T(d, (18, c0[1] - 16), EN["st3_tree_spec"].upper(), K.ECZ(16), "#7FE3F0D8", "lm", shadow=False)
    T(d, (18, c0[1] + 18), EN["st3_tree_grace"].upper(), K.ECZ(16), "#F2C14ED8", "lm", shadow=False)
    # ---- line layer at 2x
    L = Image.new("RGBA", (VW * SS, VH * SS)); ld = ImageDraw.Draw(L)
    S2 = lambda p: (p[0] * SS, p[1] * SS)
    zf = max(0.6, min(zoom * 1.4, 1.3))
    for tree, data in (("spec", SPEC), ("grace", GRACE)):
        segs = {}; trunk_top = None; trunk_rank = 0
        for n in data["nodes"]:
            r = n["ui"].get("route", [])
            if len(r) < 3: continue
            k = (tree, n["id"]); rank = 2 if k in OWN else (1 if k in AVAIL else 0)
            trunk_top = r[0]; trunk_rank = max(trunk_rank, rank)
            for key, pts, w in ((str(r[1]), [(0, 0), r[0], r[1]], 8.5), (str(r[1]) + str(r[2]), [r[0], r[1], r[2]], 5.5)):
                sg = segs.setdefault(key, {"pts": pts, "w": w, "rank": 0}); sg["rank"] = max(sg["rank"], rank)
        cols = ["#3A3F55", "#7FE3F0CC", GOLD]
        for pass_i in range(2):
            if trunk_top:
                a, b = S2(to((0, 0))), S2(to(trunk_top)); w = 13 * zf
                ld.line([a, b], fill=GROOVE if pass_i == 0 else cols[trunk_rank], width=int((w + (3 if pass_i == 0 else 0)) * SS))
            for sg in segs.values():
                p0, p1, p2 = [to(p) for p in sg["pts"]]
                m01 = ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2); m12 = ((p1[0] + p2[0]) / 2, (p1[1] + p2[1]) / 2)
                curve = [S2(q) for q in quad(m01, p1, m12)] + [S2(p2)]
                w = sg["w"] * zf
                ld.line(curve, fill=GROOVE if pass_i == 0 else cols[sg["rank"]], width=int((w + (3 if pass_i == 0 else 0)) * SS), joint="curve")
    # prerequisite branches (first prerequisite only; alternates show on hover in the game)
    for k, n in NODES.items():
        tree, nid = k; pre = n["prerequisites"]
        if not pre: continue
        kb = (tree, pre[0])
        a, b = to(n["ui"]["pos"]), to(NODES[kb]["ui"]["pos"])
        on_a, on_b = k in OWN, kb in OWN
        col, w = "#363B52", 2.0
        if on_a and on_b: col, w = GOLD, 3.2
        elif (on_b and k in AVAIL) or (on_a and kb in AVAIL): col, w = "#7FE3F0BF", 2.4
        root = data_root = (SPEC if tree == "spec" else GRACE)["root"]
        if pre[0] == root and n["ui"].get("route"):
            b = to(n["ui"]["route"][2]); curve = [b, a]
        else:
            pa, pc = NODES[kb]["ui"]["pos"], n["ui"]["pos"]
            Ld = math.dist(pa, pc); la = math.hypot(*pa); lc = math.hypot(*pc)
            c1 = to((pa[0] + pa[0] / la * Ld * 0.35, pa[1] + pa[1] / la * Ld * 0.35)) if la > 1 else b
            c2 = to((pc[0] - pc[0] / lc * Ld * 0.35, pc[1] - pc[1] / lc * Ld * 0.35))
            curve = bez3(b, c1, c2, a, 12)
        tier = str(n.get("tier", ""))
        w = max(w, {"keystone": 3.4, "notable": 2.6}.get(tier, 2.0) * (1.15 if col == GOLD else 1))
        ld.line([S2(q) for q in curve], fill=GROOVE, width=int((w + 2.5) * SS), joint="curve")
        ld.line([S2(q) for q in curve], fill=col, width=int(w * SS), joint="curve")
    # stones
    for k, n in NODES.items():
        if k == ("grace", "G00"): continue
        cx, cy = S2(to(n["ui"]["pos"])); r = radius(k, zoom) * SS; ch = r * 0.56
        lit, av = k in OWN, k in AVAIL
        if (n.get("tier") == "keystone") and k[0] == "spec":
            ob = r + 6 * max(0.5, min(zoom * 2, 1)) * SS
            ld.polygon(oct_pts(cx, cy, ob + 1.5 * SS, ob * 0.58), fill=GROOVE)
            ld.polygon(oct_pts(cx, cy, ob, ob * 0.58), fill="#C9A35A" if lit else "#5A6074")
        collar = "#C9C3D0" if (lit or av) else "#35394E"
        ld.polygon(oct_pts(cx, cy, r + 1.6 * SS, ch + SS), fill=GROOVE)
        ld.polygon(oct_pts(cx, cy, r, ch), fill=collar)
        ir = r - max(3 * SS, r * 0.2)
        ld.polygon(oct_pts(cx, cy, ir, ir * 0.5), fill="#232534", outline=GROOVE)
        if lit: ld.polygon(oct_pts(cx, cy, r - 2.5 * SS, ch * 0.85), outline=GOLD, width=int(1.8 * SS))
        elif av: ld.polygon(oct_pts(cx, cy, r - 2.5 * SS, ch * 0.85), outline=RUNE, width=int(1.8 * SS))
        if n.get("excludes"):
            q = max(9 * SS, r * 0.62); bx, by = cx - r * 0.66, cy - r * 0.66
            ld.polygon(oct_pts(bx, by, q / 2 + 1.3 * SS, q * 0.3), fill=GROOVE)
            ld.polygon(oct_pts(bx, by, q / 2, q * 0.3), fill="#7A2A26", outline="#E07A6E")
            xs = q * 0.22; ld.line([(bx - xs, by - xs), (bx + xs, by + xs)], fill="#F4D9D4", width=SS * 2); ld.line([(bx - xs, by + xs), (bx + xs, by - xs)], fill="#F4D9D4", width=SS * 2)
    C.alpha_composite(L.resize((VW, VH), Image.LANCZOS))
    # stone icons + soft state glows at 1x
    for k, n in NODES.items():
        if k == ("grace", "G00"): continue
        cx, cy = to(n["ui"]["pos"]); r = radius(k, zoom); ir = r - max(3, r * 0.2)
        s = int(ir * 1.55)
        if s >= 8:
            im = icon_for(k, s)
            if not (k in OWN or k in AVAIL):
                a = im.split()[3].point(lambda v: int(v * 0.45)); im = ImageOps.grayscale(im.convert("RGB")).convert("RGBA"); im.putalpha(a)
            P(C, im, cx - s / 2, cy - s / 2)
    # centre emblem
    cx, cy = c0; r0 = radius(("spec", "S00"), zoom)
    d.polygon(oct_pts(cx, cy, r0 + 2, r0 * 0.56), fill=GROOVE); d.polygon(oct_pts(cx, cy, r0, r0 * 0.56), fill="#C9C3D0")
    d.polygon(oct_pts(cx, cy, r0 - 4, r0 * 0.5), fill="#232534"); d.polygon(oct_pts(cx, cy, r0 - 6, r0 * 0.48), outline=GOLD, width=2)
    P(C, icon("crown", int(r0 * 1.1), "#F2C14E"), cx - int(r0 * 1.1) / 2, cy - int(r0 * 1.1) / 2)
    # selection = a light around the stone (border light, never a yellow frame)
    if sel:
        sx, sy = to(NODES[sel]["ui"]["pos"]); rs = radius(sel, zoom) + 7
        halo = Image.new("RGBA", (VW, VH)); hd = ImageDraw.Draw(halo)
        hd.polygon(oct_pts(sx, sy, rs + 4, (rs + 4) * 0.58), outline=(170, 240, 255, 220), width=5)
        C.alpha_composite(halo.filter(ImageFilter.GaussianBlur(4)))
        d.polygon(oct_pts(sx, sy, rs, rs * 0.58), outline="#DFF7FF", width=2)
    # category titles at the outer tips (outward along the category's mean direction, past its outermost stone)
    taken = []
    for tree, data, pre in (("spec", SPEC, "st3_sector_"), ("grace", GRACE, "st3_branch_")):
        cats = [c for b in data["boughs"] for c in b]
        for cname in cats:
            pts = [NODES[k]["ui"]["pos"] for k in NODES if k[0] == tree and cat(NODES[k]) == cname]
            if not pts: continue
            mx = sum(p[0] for p in pts) / len(pts); my = sum(p[1] for p in pts) / len(pts)
            ang = math.atan2(my, mx * XS)
            far = max(pts, key=lambda p: (p[0] * XS * math.cos(ang) + p[1] * math.sin(ang)))
            fx, fy = to(far); dist = 46
            tx, ty = fx + math.cos(ang) * dist, fy + math.sin(ang) * dist
            if not (40 < tx < VW - (CARD_W + 40 if card else 40) and TOP_H + 10 < ty < VH - 30): continue
            label = EN.get(pre + cname, cname).upper(); f = K.NUN(13 if zoom < 0.5 else 15, 800)
            tw = d.textlength(label, font=f)
            tx = min(max(tx, tw / 2 + 16), VW - (CARD_W + 48 if card else 16) - tw / 2) if card else min(max(tx, tw / 2 + 16), VW - 16 - tw / 2)
            ty = min(max(ty, TOP_H + 22), VH - 52)
            hit = lambda bx: any(not (bx[2] < t[0] or bx[0] > t[2] or bx[3] < t[1] or bx[1] > t[3]) for t in taken)
            for _ in range(6):
                if not hit((tx - tw / 2 - 14, ty - 16, tx + tw / 2 + 14, ty + 16)): break
                ty += 30 if ty < VH - 90 else -30
            col = SEC.get(cname, "#C9C3D0")
            d.rounded_rectangle((tx - tw / 2 - 10, ty - 12, tx + tw / 2 + 10, ty + 12), 5, fill="#191B26F0", outline="#3A3F55")
            T(d, (tx, ty), label, f, col, "mm", shadow=False)
            taken.append((tx - tw / 2 - 10, ty - 12, tx + tw / 2 + 10, ty + 12))
    # names on stone pills (fit: only the selected; close zoom: keystones >= .7, notables >= .95, all >= 1.3)
    order = []
    for k, n in NODES.items():
        if k == ("grace", "G00"): continue
        tier = str(n.get("tier", ""))
        show = k == sel or zoom >= 1.3
        if k[0] == "spec": show = show or (tier == "keystone" and zoom >= 0.7) or (tier == "notable" and zoom >= 0.95)
        if show: order.append((0 if k == sel else {"keystone": 1, "notable": 2}.get(tier, 3), k))
    for pri, k in sorted(order):
        cx, cy = to(NODES[k]["ui"]["pos"]); txt = name(k[1]); fs = 12 if zoom < 1.1 else 14; f = K.NUN(fs, 700)
        w = d.textlength(txt, font=f); y = cy + radius(k, zoom) + 14
        box = (cx - w / 2 - 7, y - fs + 2, cx + w / 2 + 7, y + 8)
        if pri > 0 and any(not (box[2] < t[0] or box[0] > t[2] or box[3] < t[1] or box[1] > t[3]) for t in taken): continue
        if (card and box[2] > VW - CARD_W - 32) or box[0] < 6 or box[1] < TOP_H + 4: continue
        taken.append(box)
        d.polygon(oct_pts((box[0] + box[2]) / 2, (box[1] + box[3]) / 2, 0, 0)[:0] or [(box[0] + 4, box[1]), (box[2] - 4, box[1]), (box[2], box[1] + 4), (box[2], box[3] - 4), (box[2] - 4, box[3]), (box[0] + 4, box[3]), (box[0], box[3] - 4), (box[0], box[1] + 4)], fill="#191B26F0", outline="#3A3F55")
        T(d, ((box[0] + box[2]) / 2, (box[1] + box[3]) / 2), txt, f, "#ECE6D6" if (k in OWN or k in AVAIL) else "#8C8590", "mm", shadow=False)
    topbar(C, d)
    if card: node_card(C, d, sel)
    return C, d

def topbar(C, d):
    box(C, "hudv3.band", "default", -6, -6, 1932, TOP_H + 6)
    x = 22
    T(d, (x, 32), EN["st3_level"].replace("{n}", "7"), K.ECZ(20), GOLD, "lm"); x += 100
    T(d, (x, 22), EN["st3_xp"].replace("{a}", "1 240").replace("{b}", "1 800").replace("{next}", "8").replace("→", "›"), K.NUN(12, 700), "#B9B2C4", "lm", shadow=False)
    bx, by, bw = x, 36, 220
    for i in range(10):
        sx = bx + i * (bw / 10)
        d.rounded_rectangle((sx, by, sx + bw / 10 - 3, by + 10), 2, fill=GOLD if i < 7 else "#2A2B38")
    x += 250
    T(d, (x, 32), EN["st3_grace_points"].replace("{n}", "3"), K.NUN(15, 800), "#ECE6D6", "lm"); x += 150
    done = round(100 * len([k for k in OWN if k[0] == "grace"]) / len(GRACE["nodes"]))
    T(d, (x, 32), EN["st3_completion"].replace("{n}", str(done)), K.NUN(13, 700), "#8C8590", "lm", shadow=False)
    spent = sum(NODES[k]["cost"] for k in OWN if k[0] == "spec")
    xr = 1920 - 16
    key(C, d, xr - 40, 12, 40, 40, "default", None, "cross"); xr -= 52
    button(C, d, xr - 96, 12, 96, 40, "secondary", EN["st3_fit"]); xr -= 108
    button(C, d, xr - 150, 12, 150, 40, "secondary", EN["st3_reset_all"]); xr -= 166
    hrp = EN["st3_hrp_budget"].replace("{a}", str(spent)).replace("{b}", "18").replace("{earned}", "18")
    T(d, (xr, 32), hrp, K.NUN(15, 800), RUNE, "rm"); xr -= d.textlength(hrp, font=K.NUN(15, 800)) + 16
    button(C, d, xr - 150, 12, 150, 40, "secondary", EN["st3_end_run"])

def pct(v): return ("+" if v > 0 else "−") + f"{abs(v) * 100:g}%"

def effect_line(e):
    k = e["kind"]; st = e["stat"]
    f = e.get("filter", {}); q = ""
    if "dot" in f: q = " (" + (EN.get("st3_w_dot", "DoT") if f["dot"] else EN.get("st3_w_hit", "hits")) + ")"
    if k in ("inc", "more"):
        s = pct(e["value"])
        if k == "more": s = EN["st3_more"].replace("{v}", s)
        return EN.get("st3_fx_" + st, st).replace("{v}", s) + q
    if k == "flat": return EN.get("st3_fx_" + st, st).replace("{v}", f"{e['value']:+g}") + q
    return EN.get("st3_fx_" + st, st)

def node_card(C, d, k):
    n = NODES[k]; x, y, w = 1920 - CARD_W - 16, TOP_H + 16, CARD_W
    lines = [effect_line(e) for e in n["effects"]]
    others = [nn for kk, nn in NODES.items() if kk[0] == "spec" and nn.get("excludes") == n.get("excludes") and kk != k]
    h = 380
    dressed(C, d, x, y, w, h)
    X, W = x + 24, w - 48; yy = y + 48
    col = SEC.get(cat(n), "#C9C3D0")
    T(d, (X, yy), name(k[1]), K.ECZ(22), "#F4ECDC", "lm")
    yy += 30
    sub = f"{EN['st3_tier_' + n['tier']].capitalize()} · {EN['st3_sector_' + cat(n)]}"
    T(d, (X, yy), sub, K.NUN(13, 700), col, "lm", shadow=False)
    cost = EN["st3_cost_hrp"].replace("{n}", str(n["cost"]))
    T(d, (X + W, yy), cost, K.NUN(14, 800), RUNE, "rm", shadow=False)
    yy += 26
    def sec(label):
        nonlocal yy
        T(d, (X, yy), label.upper(), K.NUN(11, 800), "#8C8590", "lm", shadow=False)
        d.line([(X, yy + 11), (X + W, yy + 11)], fill="#2E2C3A"); yy += 24
    sec("What it does")
    for ln in lines:
        good = not ln.startswith("−")
        d.polygon([(X + 4, yy - 4), (X + 8, yy), (X + 4, yy + 4), (X, yy)], fill="#9ED46A" if good else "#F06A5A")
        T(d, (X + 16, yy), ln, K.NUN(14, 700), "#ECE6D6", "lm", shadow=False); yy += 22
    yy += 6
    sec("Needs")
    T(d, (X, yy), name(n["prerequisites"][0]), K.NUN(14, 700), "#C4BEB0", "lm", shadow=False)
    P(C, icon("check", 14, "#9ED46A"), X + W - 14, yy - 7); yy += 22
    if others:
        T(d, (X, yy), EN["st3_err_exclusive"].replace("{other}", ", ".join(name(o["id"]) for o in others)), K.NUN(14, 700), "#E07A6E", "lm", shadow=False); yy += 22
    yy += 6
    sec("Your build")
    T(d, (X, yy), "Tick rate", K.NUN(14, 700), "#8C8590", "lm", shadow=False)
    T(d, (X + W, yy), "1.0×  ›  2.0×", K.NUN(14, 800), "#ECE6D6", "rm", shadow=False); yy += 22
    T(d, (X, yy), "Damage per tick (DoT)", K.NUN(14, 700), "#8C8590", "lm", shadow=False)
    T(d, (X + W, yy), "100%  ›  60%", K.NUN(14, 800), "#ECE6D6", "rm", shadow=False); yy += 30
    button(C, d, X, yy, W, 44, "primary", EN["st3_alloc"])
    print("card content bottom", yy + 44, "card bottom", y + h)

def fit_zoom(area_w, area_h):
    xs = [n["ui"]["pos"][0] * XS for n in NODES.values()]; ys = [n["ui"]["pos"][1] for n in NODES.values()]
    x0, x1, y0, y1 = min(xs) - 40, max(xs) + 40, min(ys) - 40, max(ys) + 40
    z = min((area_w - 120) / (x1 - x0), (area_h - 110) / (y1 - y0))
    return z, (area_w / 2 - (x0 + x1) / 2 * z, area_h / 2 - (y0 + y1) / 2 * z)

if __name__ == "__main__":
    from PIL import ImageFilter
    globals()["ImageFilter"] = ImageFilter
    z, pan = fit_zoom(1920 - CARD_W - 32, 1080 - TOP_H)
    C, d = tree_view(z, pan)
    K.stamp(C, d, "MOCKUP · round 9: skill tree mix (Specialization up, Grace down) · real node positions and names · example build · not a game capture")
    C.convert("RGB").save(OUT + "mock9_skill_tree.png")
    # close zoom around the decay sector and the selected keystone
    z2 = 0.72; sp = NODES[SEL]["ui"]["pos"]
    pan2 = (1330 - sp[0] * XS * z2, 600 - TOP_H - sp[1] * z2)
    C, d = tree_view(z2, pan2)
    K.stamp(C, d, "MOCKUP · round 9: skill tree mix, close zoom with the node card · real names and effects · not a game capture")
    C.convert("RGB").save(OUT + "mock9_skill_tree_zoom.png")
    print("fit zoom", round(z, 3), "ok")
