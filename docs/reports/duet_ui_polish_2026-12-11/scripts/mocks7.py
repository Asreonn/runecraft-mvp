"""Round 7 craft (asrin 11 Dec 21:12): the craft circle stays as it was (centre rune + six graft sockets on the altar);
the grafted runes show as arcs on a band well outside the altar's outermost ring, their own grafts on a thinner band
outside that. No recipe line. Mockup, not a game capture."""
import sys; sys.path.insert(0, "/home/claude/work")
from mocks6 import *

# socket index -> (family, grade, [sub grafts per donor socket, None = empty])
GRAFTS7 = {0: ("fire", 3, [("poison", 2), None, None]), 1: ("electric", 2, [None, None]), 3: ("water", 2, [("wind", 1), None])}
R1, W1, R2, W2 = 194, 10, 207, 6

def craft_page7(C, d, mode="craft"):
    X, Y, W, H = 1424, 112, 472, 944
    dressed(C, d, X, Y, W, H)
    D = 368; cx, cy = X + W / 2, Y + 233; ax, ay = cx - D / 2, cy - D / 2
    K.put(C, fr.render("hudv3.altar", "charged", {"d": D}), ax, ay)
    AD = 2 * (R2 + W2) + 8; bx, by = cx - AD / 2, cy - AD / 2      # arc canvas, centred on the altar
    for i in range(6):
        mid = -90 + i * 60; a0, a1 = mid - 26, mid + 26
        g = GRAFTS7.get(i)
        if g:
            fam, gr, subs = g
            arc(C, bx, by, AD, fam, a0, a1, R1, W1)
            m = len(subs); sp = (a1 - a0) / m
            for j, sg in enumerate(subs):
                b0 = a0 + j * sp + (1.5 if j else 0); b1 = a0 + (j + 1) * sp - (1.5 if j < m - 1 else 0)
                arc(C, bx, by, AD, sg[0] if sg else "default", b0, b1, R2, W2)
        else:
            arc(C, bx, by, AD, "hover" if (mode == "drag" and i == 2) else "default", a0, a1, R1, W1)
    slot(C, d, cx - 42, cy - 42, 84, ("rune", "ice", 4), "selected")
    for i in range(6):
        a = -math.pi / 2 + i * math.tau / 6; r = D * 0.27
        g = GRAFTS7.get(i)
        st = "drop_ok" if (mode == "drag" and i == 2) else None
        slot(C, d, cx + r * math.cos(a) - 24, cy + r * math.sin(a) - 24, 48, ("rune", g[0], g[1]) if g else None, st)
    if mode == "drag":
        slot(C, d, cx + 150, cy + 150, 48, ("rune", "light", 5), "drop_ok")
    yy = cy + R2 + W2 + 12          # no recipe line under the circle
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
    print("bottom", yy + 48, "panel bottom", Y + H)

if __name__ == "__main__":
    C, d = base_hud(); craft_page7(C, d, "craft"); event_letter(C, d)
    K.stamp(C, d, "MOCKUP · round 7: craft circle as before; grafts as arcs outside the altar, their grafts on the outer band · not a game capture")
    C.convert("RGB").save(OUT + "mock7_hud_craft.png")
    C.crop((1424, 112, 1896, 680)).save("/tmp/craft7.png")
    C, d = base_hud(); craft_page7(C, d, "drag")
    C.convert("RGB").save(OUT + "mock7_craft_drag.png")
    C.crop((1424, 112, 1896, 680)).save("/tmp/craft7d.png")
    print("ok")
