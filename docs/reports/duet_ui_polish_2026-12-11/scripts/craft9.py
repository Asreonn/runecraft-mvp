"""Round 9 craft info (asrin 11 Dec 22:13: "rün craft kısmını da: seçildi, hangi rünler, hangi mekanikler gösterilsin").
The craft page keeps the round 7 circle (altar, one socket per ability of the rune on it, graft arcs outside), and
gains a recipe readout under it: one row per ability, the rune grafted into it and what that graft adds, with the
game's own names and numbers (data/rune_mechanics_v1.json + scripts/locale/en.json). The inventory below becomes one
grid with tabs (Runes / Towers / Relics) so the readout fits. Mockup, not a game capture."""
import sys; sys.path.insert(0, "/home/claude/work")
from mocks6 import *
import gdata as G
import speed9

HOST = ("ice", 4)
# ability id of the host -> (donor family, grade, donor ability it brings, [its own sockets: (family, grade) or None])
RECIPE = {"ice_hit": ("fire", 3, "fire_trail", [("poison", 2), None]),
          "chill": ("electric", 2, "chain", [None]),
          "freeze": None,
          "ice_shards": ("water", 2, "wet", [("wind", 1)])}
FAM = {"fire": "#FF9A3C", "ice": "#A6E2F7", "electric": "#B9A4FF", "poison": "#A6E35C", "water": "#5AA9F0", "wind": "#9FE6D2",
       "stone": "#C9B79A", "light": "#FFE58A", "blood": "#FF6A6A", "meteor": "#FFB07A", "volcano": "#FF7A3C", "golem": "#B8A88A",
       "hive": "#E8C14E", "mana": "#7FE3F0"}

def wrap(d, s, f, w):
    out, cur = [], ""
    for word in s.split():
        t = (cur + " " + word).strip()
        if d.textlength(t, font=f) <= w: cur = t
        else: out.append(cur); cur = word
    if cur: out.append(cur)
    return out

def mini_rune(C, x, y, fam, g, s=26):
    """In a row the rune is its icon alone (the game's RuneIcon at row size), no slot frame."""
    P(C, K.rune_img(fam, g, s), x, y)

def circle(C, d, X, Y, W, sel=0, mode="craft"):
    fam, gr = HOST
    abil = G.abilities(fam)
    D = 352; cx, cy = X + W / 2, Y + 208
    K.put(C, fr.render("hudv3.altar", "charged", {"d": D}), cx - D / 2, cy - D / 2)
    R1, W1, R2, W2 = 184, 10, 197, 6
    AD = 2 * (R2 + W2) + 8; bx, by = cx - AD / 2, cy - AD / 2
    n = len(abil); span = 360 / n
    for i, a in enumerate(abil):
        mid = -90 + i * span; a0, a1 = mid - span / 2 + 6, mid + span / 2 - 6
        locked = a["grade"] > gr
        if locked: continue
        g = RECIPE.get(a["id"])
        if g:
            df, dg, dab, subs = g
            arc(C, bx, by, AD, df, a0, a1, R1, W1)
            m = len(subs); sp = (a1 - a0) / m
            for j, sg in enumerate(subs):
                b0 = a0 + j * sp + (1.5 if j else 0); b1 = a0 + (j + 1) * sp - (1.5 if j < m - 1 else 0)
                arc(C, bx, by, AD, sg[0] if sg else "default", b0, b1, R2, W2)
        else:
            arc(C, bx, by, AD, "hover" if i == sel else "default", a0, a1, R1, W1)
    slot(C, d, cx - 42, cy - 42, 84, ("rune", fam, gr))
    for i, a in enumerate(abil):
        ang = math.radians(-90 + i * span); r = D * 0.29
        sx, sy = cx + r * math.cos(ang) - 24, cy + r * math.sin(ang) - 24
        locked = a["grade"] > gr
        g = RECIPE.get(a["id"])
        st = "locked" if locked else ("selected" if i == sel else None)
        if g and not locked:
            slot(C, d, sx, sy, 48, ("rune", g[0], g[1]), st)
        else:
            slot(C, d, sx, sy, 48, None, st)
            if not locked:
                P(C, ab_icon(a["id"], 22, 0.55), sx + 13, sy + 13)
    return cy + R2 + W2

def readout(C, d, X, y, W, sel=0):
    """The recipe: rune name, then one row per ability. The selected socket's row opens to its two lines."""
    fam, gr = HOST
    mini_rune(C, X, y, fam, gr, 30)
    T(d, (X + 40, y + 15), f"{G.rune_name(fam)} {G.ROMAN[gr]}", K.ECZ(20), "#F4ECDC", "lm")
    filled = sum(1 for a in G.abilities(fam) if a["grade"] <= gr and RECIPE.get(a["id"]))
    open_ = sum(1 for a in G.abilities(fam) if a["grade"] <= gr)
    T(d, (X + W, y + 15), f"{filled} / {open_}", K.NUN(14, 800), K.BONE3, "rm")
    P(C, icon("hammer", 14, "#B9B2C4"), X + W - 52, y + 8)
    y += 38
    for i, a in enumerate(G.abilities(fam)):
        locked = a["grade"] > gr
        g = RECIPE.get(a["id"])
        h = 56 if (i == sel and not locked) else 32
        st = "locked" if locked else ("selected" if i == sel else "default")
        box(C, "hudv3.recipe_row", st, X, y, W, h)
        P(C, ab_icon(a["id"], 20, 0.4 if locked else 1.0), X + 10, y + 6)
        name = G.ab_name(fam, a["id"])
        T(d, (X + 38, y + 16), name, K.NUN(14, 800), "#6E6A78" if locked else "#F4ECDC", "lm", shadow=False)
        tw = d.textlength(name, font=K.NUN(14, 800))
        T(d, (X + 38 + tw + 8, y + 16), G.ROMAN[a["grade"]], K.NUN(12, 800), "#6E6A78" if locked else "#8C8590", "lm", shadow=False)
        if locked:
            P(C, icon("lock", 14, "#6E6A78"), X + W - 26, y + 9)
            T(d, (X + W - 34, y + 16), f"at {G.rune_name(fam)} {G.ROMAN[a['grade']]}", K.NUN(12, 700), "#6E6A78", "rm", shadow=False)
        elif g:
            df, dg, dab, subs = g
            mini_rune(C, X + W - 34, y + 3, df, dg, 26)
            for j, sg in enumerate(subs):      # its own sockets, as small diamonds left of the donor
                dx = X + W - 48 - j * 14
                col = FAM[sg[0]] if sg else "#3A3A4A"
                d.polygon([(dx, y + 10), (dx + 5, y + 16), (dx, y + 22), (dx - 5, y + 16)], fill=col, outline="#14131A")
            lab = G.ab_name(df, dab)
            T(d, (X + W - 56 - len(subs) * 14, y + 16), "+ " + lab, K.NUN(13, 800), FAM[df], "rm", shadow=False)
        else:
            T(d, (X + W - 12, y + 16), "Empty", K.NUN(13, 700), "#8C8590", "rm", shadow=False)
        if h > 32:
            if g:
                line = G.ab_short(g[0], g[2], g[1])
            else:
                line = G.ab_short(fam, a["id"], gr)
            T(d, (X + 38, y + 39), line, K.NUN(13, 600), "#C4BEB0", "lm", shadow=False)
        y += h + 4
    return y

def inventory_tabs(C, d, X, y, W, active=0, mode="craft"):
    tabs = [("Runes", "15 / 24"), ("Towers", "2 / 8"), ("Relics", "4 / 8")]
    tw = (W - 8) / 3
    for i, (lab, cnt) in enumerate(tabs):
        tx = X + i * (tw + 4)
        box(C, "hudv3.tab", "active" if i == active else "default", tx, y, tw, 36)
        col = "#F6F0DF" if i == active else "#C9C0AC"
        T(d, (tx + 14, y + 18), lab, K.NUN(15, 800), col, "lm", shadow=True)
        T(d, (tx + tw - 12, y + 18), cnt, K.NUN(12, 800), "#9FE6F2" if i == active else "#8C8590", "rm", shadow=False)
    y += 44
    inv = list(RUNES) + [None] * 9
    for i in range(24):
        gx, gy = X + (i % 8) * 54, y + (i // 8) * 54
        slot(C, d, gx, gy, 48, ("rune", *inv[i]) if inv[i] else None, "locked" if i >= 21 else None)
    return y + 3 * 54

def craft_page9(C, d, sel=0, mode="craft"):
    X, Y, W, H = 1424, 112, 472, 944
    dressed(C, d, X, Y, W, H)
    yy = circle(C, d, X, Y, W, sel, mode) + 10
    yy = readout(C, d, X + 23, yy, 426, sel)
    yy += 4
    button(C, d, X + 23, yy, 270, 44, "primary", "")
    T(d, (X + 23 + 120, yy + 20), "Craft", K.NUN(17, 800), "#1E1D24", "rm", shadow=False)
    P(C, icon("mana", 18, "#1E1D24"), X + 23 + 140, yy + 11); T(d, (X + 23 + 162, yy + 20), "46", K.NUN(17, 800), "#1E1D24", "lm", shadow=False)
    button(C, d, X + 23 + 278, yy, 148, 44, "secondary", "Cancel")
    yy += 58
    bottom = inventory_tabs(C, d, X + 23, yy, 426)
    print("bottom", bottom, "panel bottom", Y + H)

if __name__ == "__main__":
    for sel, name in ((0, "mock9_craft_info.png"), (2, "mock9_craft_info_empty.png")):
        C, d = base_hud(); speed9.crest(C, d, "rail", 0); craft_page9(C, d, sel); event_letter(C, d)
        K.stamp(C, d, "MOCKUP · round 9: craft recipe readout (selected socket, grafted runes, what each adds) + tempo rail · not a game capture")
        C.convert("RGB").save(OUT + name)
        C.crop((1424, 112, 1896, 1056)).save(f"/tmp/craft9_{sel}.png")
    print("ok")
