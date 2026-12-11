"""Round 9 rune inspector mock (asrin 11 Dec 22:13: "rün inceleme ekranı var, onun da SS'ini al, yani yapı olmalı").
Geometry from ui/rune_inspector.gd (panel w=min(1060, vp-64), h=max(560, vp*0.62); icon 76 at 36,30; title at 128,48;
graph at 30,120; plaque pw=clamp(w*0.34,300,380) at w-pw-30,124). Graph drawn the way ui/rune_inspector_graph.gd
draws it: host in the middle, a spoke to each ability socket, the grafted rune hanging off its ability, nested runes
on an orbital arc further out. The plaque gets a structure instead of one text run: what it does, abilities, grafted
runes with what each adds, key numbers. Names and numbers from the game's data. Mockup, not a game capture."""
import sys; sys.path.insert(0, "/home/claude/work")
from mocks6 import *
import gdata as G
import speed9
from craft9 import HOST, RECIPE, FAM, wrap, mini_rune

INK, MUTED, DIM, BODY = "#F4ECDC", "#8C8590", "#6E6A78", "#C4BEB0"
LINE_DARK = "#141520"

def well(d, x, y, w, h):
    d.rounded_rectangle((x, y, x + w, y + h), 4, fill="#121119", outline="#2E2C3A", width=1)

def spoke(d, a, b, col, w=2):
    d.line([a, b], fill=LINE_DARK, width=w + 5)
    d.line([a, b], fill=col, width=w)

def orbit(d, cx, cy, r, a0, a1, col):
    box = (cx - r, cy - r, cx + r, cy + r)
    d.arc(box, a0, a1, fill=LINE_DARK, width=7)
    d.arc(box, a0, a1, fill="#1B1D2A", width=4)
    d.arc(box, a0, a1, fill=col, width=2)

def graph(C, d, gx, gy, gw, gh, picked="host"):
    fam, gr = HOST
    cx, cy = gx + gw / 2, gy + gh / 2
    ring, _ = A("hudv3.altar", "default") if False else (None, None)
    abil = G.abilities(fam); n = len(abil)
    R_AB, R_DON, R_SUB = 108, 176, 238
    # faint ritual ring behind the spokes (the game reuses the craft circle here at 0.68)
    D = 2 * (R_AB + 34)
    K.put(C, fr.render("hudv3.altar", "default", {"d": D}), cx - D / 2, cy - D / 2)
    pos = {}
    for i, a in enumerate(abil):
        ang = -90 + i * 360 / n
        ax, ay = at(cx, cy, R_AB, ang)
        pos[a["id"]] = (ax, ay, ang)
        locked = a["grade"] > gr
        spoke(d, at(cx, cy, 44, ang), at(cx, cy, R_AB - 24, ang), "#3A3A4A" if locked else FAM[fam], 2)
        g = RECIPE.get(a["id"])
        if g and not locked:
            df, dg, dab, subs = g
            spoke(d, at(cx, cy, R_AB + 24, ang), at(cx, cy, R_DON - 26, ang), FAM[df], 2)
            m = len(subs); sp = 26
            angs = [ang + (j - (m - 1) / 2) * sp for j in range(m)]
            if m > 1: orbit(d, cx, cy, R_SUB - 22, min(angs), max(angs), FAM[df])
            spoke(d, at(cx, cy, R_DON + 26, ang), at(cx, cy, R_SUB - 22, ang), FAM[df], 2)
            for j, sg in enumerate(subs):
                sx, sy = at(cx, cy, R_SUB, angs[j])
                spoke(d, at(cx, cy, R_SUB - 22, angs[j]), at(cx, cy, R_SUB - 17, angs[j]), FAM[sg[0]] if sg else "#3A3A4A", 2)
                if sg: slot(C, d, sx - 17, sy - 17, 34, ("rune", *sg))
                else:
                    slot(C, d, sx - 17, sy - 17, 34, None)
    # nodes on top of the lines
    slot(C, d, cx - 42, cy - 42, 84, ("rune", fam, gr), "selected" if picked == "host" else None)
    for i, a in enumerate(abil):
        ax, ay, ang = pos[a["id"]]
        locked = a["grade"] > gr
        st = "locked" if locked else ("selected" if picked == a["id"] else None)
        slot(C, d, ax - 22, ay - 22, 44, None, st)
        P(C, ab_icon(a["id"], 22, 0.35 if locked else 1.0), ax - 11, ay - 11)
        g = RECIPE.get(a["id"])
        if g and not locked:
            dx, dy = at(cx, cy, R_DON, ang)
            slot(C, d, dx - 26, dy - 26, 52, ("rune", g[0], g[1]))
    return cx, cy

def section(d, x, y, w, label, right=None):
    T(d, (x, y), label.upper(), K.NUN(11, 800), MUTED, "lm", shadow=False)
    if right: T(d, (x + w, y), right, K.NUN(11, 800), MUTED, "rm", shadow=False)
    d.line([(x, y + 11), (x + w, y + 11)], fill="#2E2C3A", width=1)
    return y + 22

def plaque_host(C, d, x, y, w, h):
    fam, gr = HOST
    well(d, x, y, w, h)
    X, W = x + 22, w - 44; yy = y + 26
    yy = section(d, X, yy, W, "What it does")
    for ln in wrap(d, G.identity(fam), K.NUN(14, 600), W):
        T(d, (X, yy), ln, K.NUN(14, 600), BODY, "lm", shadow=False); yy += 19
    yy += 12
    abil = G.abilities(fam)
    open_ = sum(1 for a in abil if a["grade"] <= gr); filled = sum(1 for a in abil if a["grade"] <= gr and RECIPE.get(a["id"]))
    yy = section(d, X, yy, W, "Abilities", f"{filled} grafted · {open_} open")
    for a in abil:
        locked = a["grade"] > gr; g = RECIPE.get(a["id"])
        P(C, ab_icon(a["id"], 16, 0.35 if locked else 1.0), X, yy - 8)
        nm = G.ab_name(fam, a["id"])
        T(d, (X + 24, yy), nm, K.NUN(14, 800), DIM if locked else INK, "lm", shadow=False)
        T(d, (X + 24 + d.textlength(nm, font=K.NUN(14, 800)) + 6, yy), G.ROMAN[a["grade"]], K.NUN(11, 800), DIM if locked else MUTED, "lm", shadow=False)
        if locked: T(d, (X + W, yy), f"at {G.ROMAN[a['grade']]}", K.NUN(12, 700), DIM, "rm", shadow=False)
        elif g: mini_rune(C, X + W - 20, yy - 10, g[0], g[1], 20)
        else: T(d, (X + W, yy), "Empty", K.NUN(12, 700), MUTED, "rm", shadow=False)
        yy += 24
    yy += 8
    yy = section(d, X, yy, W, "Grafted runes")
    for a in abil:
        g = RECIPE.get(a["id"])
        if not g or a["grade"] > gr: continue
        df, dg, dab, subs = g
        mini_rune(C, X, yy - 10, df, dg, 20)
        T(d, (X + 26, yy), f"{G.rune_name(df)} {G.ROMAN[dg]}", K.NUN(14, 800), INK, "lm", shadow=False)
        T(d, (X + W, yy), "in " + G.ab_name(fam, a["id"]), K.NUN(12, 700), MUTED, "rm", shadow=False)
        yy += 18
        T(d, (X + 26, yy), "+ " + G.ab_short(df, dab, dg), K.NUN(13, 600), FAM[df], "lm", shadow=False)
        yy += 24
    yy += 4
    st = G.stats(fam, gr)
    yy = section(d, X, yy, W, "Numbers at grade " + G.ROMAN[gr])
    cells = [("Hit", f"{st['hit']:g}"), ("Slow", f"{int(st['slow'] * 100)}% · {st['slow_dur']:g} s"),
             ("Freeze", f"{st['freeze']:g} s"), ("Shards", f"{st['shards']} × {st['shard_dmg']:g}")]
    cw = W / 2
    for k, (lab, val) in enumerate(cells):
        cx0, cy0 = X + (k % 2) * cw, yy + (k // 2) * 22
        T(d, (cx0, cy0), lab, K.NUN(13, 700), MUTED, "lm", shadow=False)
        T(d, (cx0 + cw - 12, cy0), val, K.NUN(14, 800), INK, "rm", shadow=False)
    return yy + 44

def plaque_ability(C, d, x, y, w, h, aid="ice_hit"):
    """Picked node: one ability, its trigger, and each rune grafted into it with what it adds."""
    fam, gr = HOST
    well(d, x, y, w, h)
    X, W = x + 22, w - 44; yy = y + 30
    a = next(a for a in G.abilities(fam) if a["id"] == aid)
    P(C, ab_icon(aid, 24), X, yy - 12)
    T(d, (X + 32, yy), G.ab_name(fam, aid), K.NUN(17, 800), INK, "lm", shadow=False)
    T(d, (X + W, yy), f"{G.rune_name(fam)} · {G.ROMAN[a['grade']]}", K.NUN(12, 700), MUTED, "rm", shadow=False)
    yy += 30
    yy = section(d, X, yy, W, "Effect")
    for ln in wrap(d, G.ab_short(fam, aid, gr), K.NUN(14, 600), W):
        T(d, (X, yy), ln, K.NUN(14, 600), BODY, "lm", shadow=False); yy += 19
    yy += 12
    g = RECIPE[aid]; df, dg, dab, subs = g
    yy = section(d, X, yy, W, "Grafted here", "1 rune")
    mini_rune(C, X, yy - 12, df, dg, 24)
    T(d, (X + 32, yy), f"{G.rune_name(df)} {G.ROMAN[dg]}", K.NUN(15, 800), INK, "lm", shadow=False)
    T(d, (X + W, yy), "brings " + G.ab_name(df, dab), K.NUN(12, 700), FAM[df], "rm", shadow=False)
    yy += 22
    for ln in wrap(d, G.ab_short(df, dab, dg), K.NUN(14, 600), W - 32):
        T(d, (X + 32, yy), ln, K.NUN(14, 600), BODY, "lm", shadow=False); yy += 19
    yy += 12
    yy = section(d, X, yy, W, f"Inside {G.rune_name(df)} {G.ROMAN[dg]}", f"{sum(1 for s in subs if s)} / {len(subs)}")
    sub_ab = {"poison": "poison_tick", "wind": "wind_hit"}
    for sg in subs:
        if sg:
            mini_rune(C, X, yy - 10, sg[0], sg[1], 20)
            T(d, (X + 26, yy), f"{G.rune_name(sg[0])} {G.ROMAN[sg[1]]}", K.NUN(14, 800), INK, "lm", shadow=False)
            yy += 18
            for ln in wrap(d, "+ " + G.ab_short(sg[0], sub_ab[sg[0]], sg[1]), K.NUN(13, 600), W - 26):
                T(d, (X + 26, yy), ln, K.NUN(13, 600), FAM[sg[0]], "lm", shadow=False); yy += 18
            yy += 6
        else:
            d.polygon([(X + 10, yy - 6), (X + 16, yy), (X + 10, yy + 6), (X + 4, yy)], outline="#4A4858")
            T(d, (X + 26, yy), "Empty socket", K.NUN(14, 700), MUTED, "lm", shadow=False)
            yy += 24
    return yy

def inspector(C, d, mode="host"):
    VW, VH = 1920, 1080
    w = min(1060, VW - 64); h = min(VH - 64, max(560, VH * 0.62))
    h = int(h); px, py = (VW - w) // 2, (VH - h) // 2
    dressed(C, d, px, py, w, h)
    fam, gr = HOST
    slot(C, d, px + 36, py + 30, 76, ("rune", fam, gr))
    T(d, (px + 128, py + 68), f"{G.rune_name(fam)} {G.ROMAN[gr]}", K.ECZ(22), "#CFEFFA", "lm")
    key(C, d, px + w - 58, py + 22, 36, 36, "default", None, "cross")
    pw = int(max(300, min(380, w * 0.34)))
    gw, gh = w - pw - 64, h - 150
    graph(C, d, px + 30, py + 120, gw, gh, "host" if mode == "host" else "ice_hit")
    if mode == "host": bot = plaque_host(C, d, px + w - pw - 30, py + 124, pw, h - 156)
    else: bot = plaque_ability(C, d, px + w - pw - 30, py + 124, pw, h - 156)
    print(mode, "plaque content bottom", bot, "plaque bottom", py + 124 + h - 156)
    return (px, py, w, h)

if __name__ == "__main__":
    for mode, name in (("host", "mock9_rune_inspector.png"), ("ability", "mock9_rune_inspector_picked.png")):
        C, d = base_hud(); speed9.crest(C, d, "rail", 0)
        r = inspector(C, d, mode)
        K.stamp(C, d, "MOCKUP · round 9: rune inspector with a structured plaque (game geometry + game data) · not a game capture")
        C.convert("RGB").save(OUT + name)
        C.crop((r[0] - 8, r[1] - 8, r[0] + r[2] + 8, r[1] + r[3] + 8)).save(f"/tmp/insp9_{mode}.png")
    print("ok")
