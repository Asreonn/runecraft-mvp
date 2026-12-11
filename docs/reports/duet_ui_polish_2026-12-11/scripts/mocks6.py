"""Round 4 mockups: every part is a published f2d PNG (re-skinned in place), laid out with the live game's geometry
(ui/hudv3_parts.gd dress/title, ui/hud.gd tab band, ui/hud_status.gd event letter). Text in the game's fonts.
Mockups, NOT captures of the running game (Godot cannot run here)."""
import sys; sys.path.insert(0, "/home/claude/work")
import compose as K, fr, topbar6 as topbar, math
from PIL import Image, ImageDraw, ImageOps
OUT = "/home/claude/work/"
A = K.asset; N = K.nine; P = K.paste; T = K.text

def box(C, id, st, x, y, w, h):
    im, m = A(id, st); P(C, N(im, m, int(w), int(h)) if m else im, x, y)
def icon(name, s, col=None):
    im, _ = A("icon.ui." + name); im = im.crop(im.getbbox()); k = s / max(im.size)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    pad = Image.new("RGBA", (s, s)); pad.alpha_composite(im, ((s - im.width) // 2, (s - im.height) // 2)); im = pad
    if col:
        t = Image.new("RGBA", im.size, col); t.putalpha(im.split()[3]); im = t
    return im

def dressed(C, d, x, y, w, h, title=None, tone="stone"):
    """hudv3.band + V3.dress (channel halves from the centre, studs at 6/-34, pips at 4/-14) + V3.place_title."""
    box(C, "hudv3.band", "default", x, y, w, h)
    ch, _ = A("hudv3.channel")
    gap = 0
    if title:
        f = K.ECZ(22); tw = d.textlength(title, font=f) + 40; gap = tw + 24
    half_l = (x + 24, x + w / 2 - gap / 2); half_r = (x + w / 2 + gap / 2, x + w - 24)
    for (a, b), flip in ((half_l, True), (half_r, False)):
        L = int(b - a)
        if L <= 0: continue
        strip = Image.new("RGBA", (L, ch.height))
        for xx in range(0, L, ch.width): strip.alpha_composite(ch.crop((0, 0, min(ch.width, L - xx), ch.height)), (xx, 0))
        if flip: strip = ImageOps.mirror(strip)
        P(C, strip, a, y + 7)
    if title:
        col = {"stone": "#F4ECDC", "red": "#FF9EA8", "gold": "#F2C14E"}[tone]
        T(d, (x + w / 2, y + 14), title, K.ECZ(22), col, "mm")

def button(C, d, x, y, w, h, kind, label, ico=None):
    box(C, "hudv3.button", kind, x, y, w, h)
    ink = "#F4ECDC" if kind == "danger" else ("#1E1D24" if kind != "disabled" else "#1E1D2499")
    dy = 2 if kind.endswith("pressed") else 0
    T(d, (x + w / 2, y + h / 2 - 2 + dy), label, K.NUN(17, 800), ink, "mm", shadow=kind == "danger")

def key(C, d, x, y, w, h, st, label=None, ico=None):
    box(C, "hudv3.key", st, x, y, w, h)
    col = "#1E1D24" if st == "active" else "#F4ECDC"
    if ico: P(C, icon(ico, 22, col), x + w / 2 - 11, y + h / 2 - 12)
    if label: T(d, (x + w / 2, y + h / 2 - 1), label, K.NUN(18, 800), col, "mm", shadow=st != "active")

def top_keys(C, d, active=0):
    """ui/hud.gd round 5: TopKeys band 472x76 at (1424, 28); tabs fill it: 8 px inset, 194x60, menu 52x60 at 412."""
    X, Y = 1920 - 24 - 472, 28
    box(C, "hudv3.band", "default", X, Y, 472, 76)
    for i, (name, ico, hk) in enumerate((("Craft", "hammer", "C"), ("Merchant", "scales", "V"))):
        tx = X + 8 + i * (194 + 8); on = i == active
        box(C, "hudv3.key", "active" if on else "default", tx, Y + 8, 194, 60)
        col = "#1E1D24" if on else "#F4ECDC"
        P(C, icon(ico, 22, col), tx + 17, Y + 8 + 19)
        T(d, (tx + 45, Y + 8 + 30), name, K.ECZ(21), col, "lm", shadow=not on)
        T(d, (tx + 194 - 15, Y + 8 + 30), hk, K.NUN(15, 800), "#1E1D24" if on else "#ACB8CC", "rm", shadow=False)
    key(C, d, X + 412, Y + 8, 52, 60, "default", ico="menu")

def slot(C, d, x, y, s, content=None, state=None, shape="rune"):
    kind = content[0] if content else shape
    comp = {"rune": "hudv3.rune_slot", "tower": "hudv3.tower_slot", "artifact": "hudv3.relic_slot"}[kind]
    if kind == "artifact": base = state if state and (state.startswith("r_") or state in ("locked", "cursed")) else "default"
    else: base = "locked" if state == "locked" else (f"g{content[2]}" if content else "default")
    K.put(C, fr.render(comp, base, {"s": s}), x, y)
    if content and kind == "rune":
        K.put(C, fr.render("hudv3.rune_tint", content[1], {"s": s}), x, y)
    if content:
        _, a, g = content
        if kind == "rune": side = int(s * 0.66); P(C, K.rune_img(a, g, side), x + (s - side) / 2, y + (s - side) / 2 - 1)
        elif kind == "tower":
            im = Image.open(K.R + f"assets/ui/bodies/{a}_g{g}.png").convert("RGBA"); side = int(s * 0.62)
            P(C, im.resize((side, side), Image.LANCZOS), x + (s - side) / 2, y + (s - side) / 2)
        else:
            im, _ = A(f"icon.artifact.{a}"); side = int(s * 0.5); P(C, im.resize((side, side), Image.LANCZOS), x + (s - side) / 2, y + (s - side) / 2)
        if s >= 64 and kind != "artifact": K.put(C, fr.render("hudv3.grade_tab", f"g{g}"), x + (s - 30) / 2, y + s - 13)
    if state in ("hover", "selected", "drop_ok", "drop_bad", "new"):
        lshape = {"rune": "rune", "tower": "tower", "artifact": "relic"}[kind]
        K.put(C, fr.render("hudv3.slot_light", f"{lshape}_{state}", {"s": s}), x, y)

def section(C, d, x, y, w, label, count, st="default"):
    K.put(C, fr.render("hudv3.section", st, {"w": w}), x, y)
    T(d, (x + 16, y + 12), label, K.NUN(14, 900), K.BONE, "lm"); T(d, (x + w - 10, y + 12), count, K.NUN(13, 700), K.BONE3, "rm")

def event_letter(C, d, text="A letter from the castle"):
    x, y, w = 24, 116, 330
    box(C, "hudv3.toast", "info", x, y, w, 52)
    P(C, icon("castle", 22, "#D8A43C"), x + 16, y + 14)
    T(d, (x + 48, y + 25), text, K.NUN(15, 700), "#F4ECDC", "lm")

RUNES = K.RUNES
def craft_page(C, d, mode="craft"):
    X, Y, W, H = 1424, 112, 472, 944
    dressed(C, d, X, Y, W, H)
    D = 392; ax, ay = X + (W - D) / 2, Y + 26; cx, cy = ax + D / 2, ay + D / 2
    charged = mode == "craft"
    K.put(C, fr.render("hudv3.altar", "charged" if charged else "default", {"d": D}), ax, ay)
    slot(C, d, cx - 42, cy - 42, 84, ("rune", "ice", 4), "selected" if charged else None)
    grafts = [("rune", "fire", 3), ("rune", "electric", 2), None, ("rune", "water", 2), None, None] if charged else [None] * 6
    for i, g in enumerate(grafts):
        a = -math.pi / 2 + i * math.tau / 6; r = D * 0.27
        slot(C, d, cx + r * math.cos(a) - 24, cy + r * math.sin(a) - 24, 48, g)
    yy = ay + D + 10
    box(C, "hudv3.well", "default", X + 23, yy, 426, 28)
    T(d, (X + 36, yy + 14), "Ice IV · Freeze   Fire III · Trail   Electric II · Chain" if charged else "Ice IV · Freeze", K.NUN(13, 700), "#A6E2F7", "lm")
    yy += 40
    button(C, d, X + 23, yy, 270, 44, "primary" if charged else "disabled", "")
    T(d, (X + 23 + 120, yy + 20), "Craft", K.NUN(17, 800), "#1E1D24", "rm", shadow=False)
    P(C, icon("mana", 18, "#1E1D24"), X + 23 + 140, yy + 11); T(d, (X + 23 + 162, yy + 20), "46", K.NUN(17, 800), "#1E1D24", "lm", shadow=False)
    button(C, d, X + 23 + 278, yy, 148, 44, "secondary", "Cancel")
    yy += 58
    states = {2: "selected", 14: "new"} if mode == "inventory" else {}
    section(C, d, X + 23, yy, 426, "RUNES", f"{len(RUNES)} / 24", "rune"); yy += 30
    inv = list(RUNES) + [None] * 9
    for i in range(24):
        gx, gy = X + 23 + (i % 8) * 54, yy + (i // 8) * 54
        slot(C, d, gx, gy, 48, ("rune", *inv[i]) if inv[i] else None, "locked" if i >= 21 else states.get(i))
    yy += 3 * 54 + 8
    section(C, d, X + 23, yy, 426, "TOWERS", "2 / 8", "gold"); yy += 30
    for i, t in enumerate([("bell", 2), ("current", 3)] + [None] * 6):
        slot(C, d, X + 23 + i * 54, yy, 48, ("tower", *t) if t else None, "locked" if i >= 5 else ("drop_bad" if mode == "inventory" and i == 2 else None), shape="tower")
    yy += 62
    section(C, d, X + 23, yy, 426, "ARTIFACTS", "4 / 8"); yy += 30
    arts = [("r01", "r_rare"), ("e02", "r_epic"), ("l01", "r_legendary"), ("c01", "r_common")]
    for i in range(8):
        slot(C, d, X + 23 + i * 54, yy, 48, ("artifact", arts[i][0], 1) if i < 4 else None, arts[i][1] if i < 4 else None, shape="artifact")

def base_hud(active_tab=0):
    C, d = K.background("")
    for nx in (744, 1180):   # the backdrop capture still shows two old HUD pins here: cover them with clean ground
        C.alpha_composite(C.crop((nx - 40, 8, nx - 16, 36)), (nx, 8))
    topbar.keeper_today(C, d); topbar.crest_today(C, d)
    top_keys(C, d, active_tab)
    return C, d

# ======================================================================= round 6
F = {"fire": "#FF9A3C", "ice": "#A6E2F7", "electric": "#B9A4FF", "poison": "#A6E35C", "water": "#5AA9F0", "wind": "#9FE6D2"}
def ab_icon(name, s, alpha=1.0):
    im, _ = A("icon.ability." + name); im = im.crop(im.getbbox()); k = s / max(im.size)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    if alpha < 1: a = im.split()[3].point(lambda v: int(v * alpha)); im.putalpha(a)
    return im
def at(cx, cy, r, deg): return cx + r * math.cos(math.radians(deg)), cy + r * math.sin(math.radians(deg))
def centred(C, im, x, y): P(C, im, x - im.width / 2, y - im.height / 2)
def arc(C, ax, ay, D, st, a0, a1, r, w):
    K.put(C, fr.render("hudv3.graft_arc", st, {"d": D, "r": r, "w": w, "start": a0, "end": a1}), ax, ay)

# Ice IV: sockets = its abilities G1..G4; each graft = (donor family, grade, donor ability, [sub grafts or None per donor socket])
SOCKETS = [("ice_hit", ("fire", 3, "fire_trail", [("poison", 2), None, None])),
           ("chill", ("electric", 2, "chain", [None, None])),
           ("freeze", None),
           ("ice_shards", ("water", 2, "wet", [("wind", 1), None]))]
def sunburst(C, d, ax, ay, D, sockets=SOCKETS, hover=None, ghost=None):
    cx, cy = ax + D / 2, ay + D / 2; n = len(sockets); span = 360 / n; GAP = 3
    for i, (ab, g) in enumerate(sockets):
        mid = -90 + i * span; a0, a1 = mid - span / 2 + GAP, mid + span / 2 - GAP
        st = g[0] if g else ("hover" if hover == i else "default")
        arc(C, ax, ay, D, st, a0, a1, 82, 44)
        if g:
            fam, gr, dab, subs = g
            x, y = at(cx, cy, 82, mid); centred(C, K.rune_img(fam, gr, 36), x, y - 1)
            x, y = at(cx, cy, 82, a1 - 13); centred(C, ab_icon(dab, 15), x, y)
            m = len(subs); sspan = (a1 - a0) / m
            for j, sg in enumerate(subs):
                b0, b1 = a0 + j * sspan + (1.2 if j else 0), a0 + (j + 1) * sspan - (1.2 if j < m - 1 else 0)
                arc(C, ax, ay, D, sg[0] if sg else "default", b0, b1, 126, 22)
                if sg:
                    x, y = at(cx, cy, 126, (b0 + b1) / 2); centred(C, K.rune_img(sg[0], sg[1], 20), x, y)
        else:
            x, y = at(cx, cy, 82, mid); centred(C, ab_icon(ab, 22, 0.45 if hover != i else 0.8), x, y)
    if ghost:
        fam, gr, gx, gy = ghost
        slot(C, d, gx - 24, gy - 24, 48, ("rune", fam, gr), "drop_ok")

def craft_page6(C, d, mode="craft"):
    X, Y, W, H = 1424, 112, 472, 944
    dressed(C, d, X, Y, W, H)
    D = 392; ax, ay = X + (W - D) / 2, Y + 26; cx, cy = ax + D / 2, ay + D / 2
    K.put(C, fr.render("hudv3.altar", "charged", {"d": D}), ax, ay)
    sunburst(C, d, ax, ay, D, hover=2 if mode == "drag" else None,
             ghost=("light", 3, cx + 8, cy + 128) if mode == "drag" else None)
    slot(C, d, cx - 42, cy - 42, 84, ("rune", "ice", 4), "selected")
    yy = ay + D + 12          # round 6: the recipe line under the circle is gone; the arcs say it
    button(C, d, X + 23, yy, 270, 44, "primary", "")
    T(d, (X + 23 + 120, yy + 20), "Craft", K.NUN(17, 800), "#1E1D24", "rm", shadow=False)
    P(C, icon("mana", 18, "#1E1D24"), X + 23 + 140, yy + 11); T(d, (X + 23 + 162, yy + 20), "46", K.NUN(17, 800), "#1E1D24", "lm", shadow=False)
    button(C, d, X + 23 + 278, yy, 148, 44, "secondary", "Cancel")
    yy += 58
    section(C, d, X + 23, yy, 426, "RUNES", f"{len(RUNES)} / 24", "rune"); yy += 30
    inv = list(RUNES) + [None] * 9
    for i in range(24):
        gx, gy = X + 23 + (i % 8) * 54, yy + (i // 8) * 54
        hid = mode == "drag" and inv[i] == ("light", 5)
        slot(C, d, gx, gy, 48, ("rune", *inv[i]) if inv[i] and not hid else None, "locked" if i >= 21 else None)
    yy += 3 * 54 + 8
    section(C, d, X + 23, yy, 426, "TOWERS", "2 / 8", "gold"); yy += 30
    for i, t in enumerate([("bell", 2), ("current", 3)] + [None] * 6):
        slot(C, d, X + 23 + i * 54, yy, 48, ("tower", *t) if t else None, "locked" if i >= 5 else None, shape="tower")
    yy += 62
    section(C, d, X + 23, yy, 426, "ARTIFACTS", "4 / 8"); yy += 30
    arts = [("r01", "r_rare"), ("e02", "r_epic"), ("l01", "r_legendary"), ("c01", "r_common")]
    for i in range(8):
        slot(C, d, X + 23 + i * 54, yy, 48, ("artifact", arts[i][0], 1) if i < 4 else None, arts[i][1] if i < 4 else None, shape="artifact")
    return ax, ay, D

if __name__ == "__main__":
    C, d = base_hud(); craft_page6(C, d, "craft"); event_letter(C, d)
    K.stamp(C, d, "MOCKUP · round 6: grafts as arcs around the rune, their own grafts as the outer ring; no recipe line · not a game capture")
    C.convert("RGB").save(OUT + "mock6_hud_craft.png")
    C, d = base_hud(); ax, ay, D = craft_page6(C, d, "drag")
    C.crop((1424, 112, 1896, 112 + 480)).save("/tmp/craft_drag.png")
    C.convert("RGB").save(OUT + "mock6_craft_drag.png")
    print("ok")
