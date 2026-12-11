"""Round 6: merchant panel design in the right panel (ui/merchant_panel.gd: 472 px panel, 426 inner, 98x134 tiles)."""
import sys; sys.path.insert(0, "/home/claude/work")
from mocks6 import *
from chest6 import RC, NAMES, card_back
STALLS = [("castle", "castle"), ("rune_trader", "gem"), ("tower_architect", "hammer"), ("relic_dealer", "crown"), ("gambler", "scales")]
def res(name, s):
    im = Image.open(K.R + f"assets/ui/rune/resource__icon__{name}.png").convert("RGBA"); return im.resize((s, s), Image.LANCZOS)
def price(C, d, x, y, n, cur="mana-stone", poor=False):
    box(C, "hudv3.price", "poor" if poor else "default", x, y, 86, 26)
    P(C, res(cur, 16), x + 18, y + 5)
    T(d, (x + 40, y + 13), str(n), K.NUN(15, 800), "#FF9EA8" if poor else K.BONE, "lm")
def tile_rune(C, d, x, y, fam, g, n, st="default", poor=False):
    box(C, "hudv3.tile", st, x, y, 98, 134)
    if st == "sold":
        P(C, icon("check", 26, "#8FD18A"), x + 36, y + 46); return
    K.put(C, fr.render("hudv3.rune_tint", fam, {"s": 56}), x + 21, y + 12)
    centred(C, K.rune_img(fam, g, 44), x + 49, y + 40)
    K.put(C, fr.render("hudv3.grade_tab", f"g{g}"), x + 34, y + 66)
    T(d, (x + 49, y + 90), f"{NAMES.get(fam, fam.title())} {K.ROMAN[g]}", K.NUN(13, 800), K.BONE, "mm")
    price(C, d, x + 6, y + 102, n, cur="mana", poor=poor)
def tile_chest(C, d, x, y, kind, rar, n, st="default"):
    box(C, "hudv3.tile", st, x, y, 98, 134)
    K.put(C, fr.render("hudv3.card_tell", "default" if rar == "common" else rar), x, y)
    r = fr.render("hudv3.loot_rays", "default" if rar == "common" else rar); im = r[0].resize((120, 120), Image.LANCZOS); im.putalpha(im.split()[3].point(lambda v: int(v * 0.6)))
    P(C, im, x + 49 - 60, y + 44 - 60)
    ch, _ = A("merchant.chest", f"{kind}_{rar}"); P(C, ch, x + 21, y + 22)
    T(d, (x + 49, y + 84), {"rune_small": "4 runes", "rune_big": "6 runes", "tower_small": "3 towers"}[kind.split("_")[0] + "_" + kind.split("_")[1]], K.NUN(13, 800), K.BONE, "mm")
    price(C, d, x + 6, y + 102, n)

def merchant_page(C, d, sel=1):
    X, Y, W, H = 1424, 112, 472, 944
    dressed(C, d, X, Y, W, H)
    aw, _ = A("hudv3.awning", STALLS[sel][0]); P(C, aw, X + 8, Y + 8)
    # stall switcher: the same joined control as the speeds (trough + flush segments), one segment per stall
    n = len(STALLS); sw, sh = 82, 44; tw = 6 + n * sw + (n - 1) * 2
    tx, ty = X + (W - tw) / 2, Y + 48
    box(C, "hudv3.speed_track", "default", tx, ty, tw, sh + 6)
    for i, (sid, ic) in enumerate(STALLS):
        sx = tx + 3 + i * (sw + 2)
        box(C, "hudv3.speed_seg", "active" if i == sel else "default", sx, ty + 3, sw, sh)
        st, _ = A("render.stall56" if "render.stall56" in K.MAN else "render.stall64", sid) if False else (None, None)
        P(C, icon(ic, 22, "#FBF3D8" if i == sel else "#B9B2C4"), sx + sw / 2 - 11, ty + 3 + sh / 2 - 11)
    # merchant head: portrait, name, trait, add-to-castle
    hy = ty + sh + 22
    K.put(C, fr.render("hudv3.portrait"), X + 23, hy)
    st, _ = A("render.stall72", STALLS[sel][0]); P(C, st, X + 23 + 2, hy + 2)
    if sel == 0:
        T(d, (X + 112, hy + 24), "Castle Market", K.ECZ(22), "#F4ECDC", "lm")
        P(C, icon("refresh", 16, "#F2C14E"), X + 112, hy + 44); T(d, (X + 134, hy + 52), "New stock at wave 6", K.NUN(14, 700), "#F2C14E", "lm")
        for k in range(3):        # resident merchants, one gem each
            K.put(C, fr.render("hudv3.gem", "lit" if k < 2 else "default"), X + W - 23 - 18 - k * 22, hy + 16)
    else:
        T(d, (X + 112, hy + 20), "Rune Trader", K.ECZ(22), "#F4ECDC", "lm")
        P(C, res("mana", 16), X + 112, hy + 40); T(d, (X + 132, hy + 48), "+2 mana each wave", K.NUN(14, 700), "#F2C14E", "lm")
        button(C, d, X + 112, hy + 66 - 6, 200, 34, "secondary", "")
        T(d, (X + 112 + 14, hy + 60 + 16), "Add to castle", K.NUN(15, 800), "#1E1D24", "lm", shadow=False)
        P(C, res("mana-stone", 16), X + 112 + 150, hy + 60 + 8); T(d, (X + 112 + 170, hy + 60 + 16), "6", K.NUN(15, 800), "#1E1D24", "lm", shadow=False)
    yy = hy + (100 if sel == 0 else 112)
    if sel == 0:
        section(C, d, X + 23, yy, 426, "TOWERS", "5 / 8", "gold"); yy += 32
        for i, (b, g, pr, st) in enumerate((("hunter", 2, 7, "selected"), ("prism", 1, 7, "default"), ("bell", 3, 12, "default"), (None, 0, 0, "default"))):
            tx = X + 23 + i * 109
            if b is None:
                box(C, "hudv3.tile", "default", tx, yy, 98, 134); P(C, icon("lock", 22, "#6F7484"), tx + 38, yy + 52); continue
            box(C, "hudv3.tile", st, tx, yy, 98, 134)
            im = Image.open(K.R + f"assets/ui/bodies/{b}_g{g}.png").convert("RGBA").resize((64, 64), Image.LANCZOS); P(C, im, tx + 17, yy + 6)
            K.put(C, fr.render("hudv3.grade_tab", f"g{g}"), tx + 34, yy + 66)
            T(d, (tx + 49, yy + 90), f"{b.title()} {K.ROMAN[g]}", K.NUN(13, 800), K.BONE, "mm")
            price(C, d, tx + 6, yy + 102, pr)
        yy += 134 + 16
    section(C, d, X + 23, yy, 426, "RUNES", "4", "rune"); yy += 32
    for i, (fam, g, pr, st, poor) in enumerate((("fire", 2, 40, "default", False), ("ice", 3, 60, "hover", False),
                                                  ("blood", 1, 40, "sold", False), ("light", 4, 120, "default", True))):
        tile_rune(C, d, X + 23 + i * 109, yy, fam, g, pr, st, poor)
    yy += 134 + 16
    section(C, d, X + 23, yy, 426, "CHESTS", "3", "gold"); yy += 32
    for i, (kind, rar, pr) in enumerate((("rune_small", "common", 9), ("rune_big", "rare", 16), ("tower_small", "epic", 24))):
        tile_chest(C, d, X + 23 + i * 109, yy, kind, rar, pr)
    yy += 134 + 16
    section(C, d, X + 23, yy, 426, "EXCHANGE", "2 / 4"); yy += 32
    box(C, "hudv3.well", "default", X + 23, yy, 426, 52)
    P(C, res("mana", 22), X + 40, yy + 15); T(d, (X + 68, yy + 26), "40", K.NUN(18, 800), "#9FD6FF", "lm")
    P(C, icon("arrow", 20, "#B9B2C4"), X + 118, yy + 16)
    P(C, res("mana-stone", 22), X + 152, yy + 15); T(d, (X + 180, yy + 26), "1", K.NUN(18, 800), "#E2C8FF", "lm")
    button(C, d, X + 23 + 426 - 128, yy + 8, 116, 36, "primary", "Trade")

if __name__ == "__main__":
    C, d = base_hud(1); merchant_page(C, d, 0); event_letter(C, d)
    K.stamp(C, d, "MOCKUP · round 6 merchant: stall switcher as one joined control, head with trait, tiles with price wells · not a game capture")
    C.convert("RGB").save(OUT + "mock6_merchant.png"); print("ok")
