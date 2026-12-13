"""Rebuilds the game's real top-left keeper band and top-centre wave crest 1:1 from ui/hud_status.gd,
ui/hud_run_meta.gd and ui/hudv3_parts.gd geometry, with the published f2d PNGs."""
import sys; sys.path.insert(0, "/home/claude/work")
from compose import *
import math
SK = R + "assets/ui/rune/"
def tex(p, s=None):
    im = Image.open(SK + p + ".png").convert("RGBA")
    if s: im = im.resize(s, Image.LANCZOS)
    return im
def f2(id, st="default"):
    im, m = asset(id, st); return im, m
def band(C, x, y, w, h, id="hudv3.band", st="default"):
    im, m = f2(id, st); C.alpha_composite(nine(im, m, w, h), (int(x), int(y)))
def poly(cx, cy, r, n, rot):
    return [(cx + r * math.cos(math.radians(rot + 360 * i / n)), cy + r * math.sin(math.radians(rot + 360 * i / n))) for i in range(n)]
def progress(d, cx, cy, r, n, rot, frac, col, w=4.5):
    pts = poly(cx, cy, r, n, rot) ; pts.append(pts[0])
    # clockwise from the top vertex
    total = n; done = frac * total
    for i in range(n):
        a, b = pts[i], pts[i + 1]
        if done <= 0: break
        t = min(1.0, done); done -= 1
        d.line([a, (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)], fill=col, width=int(w))

CY, BAND_Y, BAND_H = 66, 28, 76
def keeper_today(C, d, faith_lv=7, faith_frac=0.55, mana="1 240", rate="+1.5/s", stones="83", hrp="+2"):
    band(C, 84, BAND_Y, 268, BAND_H)
    for i, (icon, val, col) in enumerate((("resource__icon__mana", mana, "#9FD6FF"), ("resource__icon__mana-stone", stones, "#E2C8FF"))):
        wy = BAND_Y + 12 + i * 28
        band(C, 84 + 36, wy, 220, 24, "hudv3.well")
        paste(C, tex(icon, (18, 18)), 84 + 36 + 6, wy + 3)
        text(d, (84 + 36 + 28, wy + 12), val, NUN(16, 800), col, "lm")
        if i == 0: text(d, (84 + 36 + 212, wy + 12), rate, NUN(13, 600), BONE3, "rm")
        else:
            paste(C, tex("resource__icon__krp-24", (18, 18)), 84 + 36 + 220 - 58, wy + 3)
            text(d, (84 + 36 + 220 - 8, wy + 12), hrp, NUN(14, 700), BONE, "rm")
    im, _ = f2("hudv3.medallion_level"); paste(C, im, 68 - im.width // 2, CY - im.height // 2)
    progress(d, 68, CY, 38 - 5, 6, -90, faith_frac, "#FBF3D8")
    text(d, (68, CY), str(faith_lv), NUN(28, 800), BONE, "mm")

def crest_today(C, d, wave=5, last=12, kinds=(("normal", 8), ("fast", 3), ("brute", 1)), to_boss=5, active_speed=0, frac=0.0, speed5=True, hover_speed=-1):
    x0 = 610; band(C, x0, BAND_Y, 700, BAND_H)
    n = 4 if speed5 else 3
    tw, th = 6 + n * 52 + (n - 1) * 2, 44
    tx, ty = x0 + round(142 - tw / 2), BAND_Y + round(38 - th / 2)
    band(C, tx, ty, tw, th, "hudv3.speed_track")
    for i, lab in enumerate(["1×", "2×", "3×", "5×"][:n]):
        st = "active" if i == active_speed else ("hover" if i == hover_speed else "default")
        sx = tx + 3 + i * 54
        band(C, sx, ty + 3, 52, 38, "hudv3.speed_seg", st)
        text(d, (sx + 26, ty + 3 + 19), lab, NUN(17, 800), "#FBF3D8" if i == active_speed else "#E9DFC4", "mm", shadow=False)
    im, _ = f2("hudv3.cell", "boss"); bx = x0 + 446; paste(C, im, bx, BAND_Y + 12)
    text(d, (bx + 26, BAND_Y + 12 + 39), str(to_boss), NUN(16, 800), BONE, "mm")
    sk, _ = f2("icon.ui.skull"); sk = sk.resize((22, 22), Image.LANCZOS)
    tint = Image.new("RGBA", sk.size, "#FF9EA8"); tint.putalpha(sk.split()[3]); paste(C, tint, bx + 15, BAND_Y + 12 + 6)
    cx = x0 + 506
    for k, n in kinds:
        im, _ = f2("hudv3.cell"); paste(C, im, cx, BAND_Y + 12)
        try: en = Image.open(R + f"assets/ui/enemy_{k}.png").convert("RGBA").resize((44, 44), Image.LANCZOS); paste(C, en, cx + 4, BAND_Y + 13)
        except Exception: pass
        for dx, dy in ((-2,0),(2,0),(0,-2),(0,2)): d.text((cx + 46 + dx, BAND_Y + 12 + 40 + dy), str(n), font=NUN(16, 800), fill="#14131A", anchor="rm")
        d.text((cx + 46, BAND_Y + 12 + 40), str(n), font=NUN(16, 800), fill=BONE, anchor="rm")
        cx += 60
    im, _ = f2("hudv3.medallion_wave"); side = 96; paste(C, im, 960 - im.width // 2, CY - im.height // 2)
    progress(d, 960, CY, 44 - 5, 8, -67.5, frac, "#7FE3F0")
    text(d, (960, CY - 6), str(wave), ECZ(30), "#F7E7B4", "mm")
    text(d, (960, CY + 22), f"/ {last}", NUN(13, 700), BONE, "mm")
    im, m = f2("hudv3.button", "primary") if "hudv3.button" in MAN and "primary" in MAN["hudv3.button"] else f2("hudv3.button")
    C.alpha_composite(nine(im, m, 244, 44) if m else im, (960 - 122, CY + BAND_H // 2 + 14))
    text(d, (960, CY + BAND_H // 2 + 14 + 22), "Start wave", NUN(18, 800), INK, "mm", shadow=False)

if __name__ == "__main__":
    C, d = background("today")
    keeper_today(C, d); crest_today(C, d)
    C.crop((0, 0, 1400, 200)).save("/tmp/top6.png")
    print(list(MAN["hudv3.button"]))
