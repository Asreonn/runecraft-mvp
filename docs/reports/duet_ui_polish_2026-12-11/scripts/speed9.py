"""Round 9 speed control (asrin 11 Dec 22:13: "1x 5x çok daha farklı ve polish"). Today vs two options, drawn in the
live wave crest (ui/hud_status.gd geometry: band 700x76 at x 610, control centred on x 142 of the band).
A = tempo rail (factory hudv3.speed_groove / speed_stop / speed_knob), B = chevron segments. Mockup, not a capture."""
import sys; sys.path.insert(0, "/home/claude/work")
from mocks6 import *
import topbar6 as TB
from PIL import Image, ImageDraw
SPEEDS = ["1×", "2×", "3×", "5×"]
GAP = 62

def crest_body(C, d, wave=5, last=12, kinds=(("normal", 8), ("fast", 3), ("brute", 1)), to_boss=5):
    """The crest without its speed control (everything right of the left wing is the round 6 crest as published)."""
    x0 = 610; TB.band(C, x0, TB.BAND_Y, 700, TB.BAND_H)
    im, _ = TB.f2("hudv3.cell", "boss"); bx = x0 + 446; P(C, im, bx, TB.BAND_Y + 12)
    T(d, (bx + 26, TB.BAND_Y + 12 + 39), str(to_boss), K.NUN(16, 800), K.BONE, "mm")
    sk, _ = TB.f2("icon.ui.skull"); sk = sk.resize((22, 22), Image.LANCZOS)
    tint = Image.new("RGBA", sk.size, "#FF9EA8"); tint.putalpha(sk.split()[3]); P(C, tint, bx + 15, TB.BAND_Y + 12 + 6)
    cx = x0 + 506
    for k, n in kinds:
        im, _ = TB.f2("hudv3.cell"); P(C, im, cx, TB.BAND_Y + 12)
        en = Image.open(K.R + f"assets/ui/enemy_{k}.png").convert("RGBA").resize((44, 44), Image.LANCZOS); P(C, en, cx + 4, TB.BAND_Y + 13)
        for dx, dy in ((-2, 0), (2, 0), (0, -2), (0, 2)): d.text((cx + 46 + dx, TB.BAND_Y + 52 + dy), str(n), font=K.NUN(16, 800), fill="#14131A", anchor="rm")
        d.text((cx + 46, TB.BAND_Y + 52), str(n), font=K.NUN(16, 800), fill=K.BONE, anchor="rm")
        cx += 60
    im, _ = TB.f2("hudv3.medallion_wave"); P(C, im, 960 - im.width // 2, TB.CY - im.height // 2)
    T(d, (960, TB.CY - 6), str(wave), K.ECZ(30), "#F7E7B4", "mm")
    T(d, (960, TB.CY + 22), f"/ {last}", K.NUN(13, 700), K.BONE, "mm")
    box(C, "hudv3.button", "primary", 960 - 122, TB.CY + TB.BAND_H // 2 + 14, 244, 44)
    T(d, (960, TB.CY + TB.BAND_H // 2 + 36), "Start wave", K.NUN(18, 800), K.INK, "mm", shadow=False)

def rail(C, d, active=0, n=4, hover=-1, cx_band=142):
    """Option A. Stops 56 px apart, centred on the band's left wing; groove lit from the first stop to the gem."""
    x0 = 610; cy = TB.CY
    span = (n - 1) * GAP; sx = x0 + cx_band - span / 2
    xs = [sx + i * GAP for i in range(n)]
    box(C, "hudv3.speed_groove", "default", xs[0] - 4, cy - 8, span + 8, 16)
    if active > 0:
        box(C, "hudv3.speed_groove", "lit", xs[0] - 4, cy - 8, xs[active] - xs[0] + 8, 16)
    for i, x in enumerate(xs):
        if i == active: continue
        st = "hover" if i == hover else ("passed" if i < active else "default")
        im, _ = A("hudv3.speed_stop", st) if ("hudv3.speed_stop" in K.MAN) else (fr.render("hudv3.speed_stop", st)[0], None)
        P(C, im, x - im.width / 2, cy - im.height / 2)
        T(d, (x, cy), SPEEDS[i] if i < 3 or n == 4 else SPEEDS[i], K.NUN(13, 800), "#E9DFC4" if i != hover else "#FBF3D8", "mm", shadow=False)
    im = fr.render("hudv3.speed_knob", "hover" if hover == active else "default")[0]
    P(C, im, xs[active] - im.width / 2, cy - im.height / 2)
    T(d, (xs[active], cy), SPEEDS[active], K.NUN(17, 900), "#14131A", "mm", shadow=False)

def chevrons(C, d, active=0, n=4, hover=-1):
    """Option B. The joined segments stay, but each shows tempo as chevrons with a small number under them."""
    x0 = 610
    tw, th = 6 + n * 52 + (n - 1) * 2, 48
    tx, ty = x0 + round(142 - tw / 2), TB.BAND_Y + round(38 - th / 2)
    TB.band(C, tx, ty, tw, th, "hudv3.speed_track")
    ch = icon("chev_r", 14)
    for i in range(n):
        st = "active" if i == active else ("hover" if i == hover else "default")
        sx = tx + 3 + i * 54
        TB.band(C, sx, ty + 3, 52, 42, "hudv3.speed_seg", st)
        cnt = i + 1
        col = "#FBF3D8" if i == active else "#B9B2C4"
        tint = Image.new("RGBA", ch.size, col); tint.putalpha(ch.split()[3])
        if i == active:
            cy_ = Image.new("RGBA", ch.size, "#7FE3F0"); cy_.putalpha(ch.split()[3]); tint = cy_
        wv = cnt * 8 + 6; bx = sx + 26 - wv / 2
        for j in range(cnt): P(C, tint, bx + j * 8 - 4, ty + 9)
        T(d, (sx + 26, ty + 34), SPEEDS[i], K.NUN(12, 800), col, "mm", shadow=False)

def crest(C, d, mode, active, hover=-1, n=4):
    crest_body(C, d)
    if mode == "today":
        TB.crest_today.__wrapped__ if False else None
        tw, th = 6 + n * 52 + (n - 1) * 2, 44
        tx, ty = 610 + round(142 - tw / 2), TB.BAND_Y + round(38 - th / 2)
        TB.band(C, tx, ty, tw, th, "hudv3.speed_track")
        for i in range(n):
            st = "active" if i == active else ("hover" if i == hover else "default")
            sx = tx + 3 + i * 54
            TB.band(C, sx, ty + 3, 52, 38, "hudv3.speed_seg", st)
            T(d, (sx + 26, ty + 22), SPEEDS[i], K.NUN(17, 800), "#FBF3D8" if i == active else "#E9DFC4", "mm", shadow=False)
    elif mode == "rail": rail(C, d, active, n, hover)
    else: chevrons(C, d, active, n, hover)

if __name__ == "__main__":
    bg = Image.open(K.R + "tools/asset_factory_2d/screens/preview/backdrops/bg_clean.png").convert("RGBA")
    rows = [("Today", "today"), ("A · Tempo rail (my pick)", "rail"), ("B · Chevron segments", "chev")]
    cases = [(0, -1), (2, -1), (1, 3)]
    CW, CH = 720, 128; Z = 2
    sheet = Image.new("RGBA", (24 + 2 * (290 * Z + 12) + 12, 70 + 3 * (34 + 88 * Z + 26)), "#1C1B22")
    sd = ImageDraw.Draw(sheet)
    sd.text((24, 22), "Speed control · round 9 · 1:1 parts shown at 2x · mockup, not a game capture", font=K.NUN(22, 800), fill=K.BONE)
    y = 70
    for title, mode in rows:
        sd.text((24, y), title, font=K.NUN(20, 800), fill="#F2C14E" if "pick" in title else K.BONE)
        y += 34
        for j, (act, hov) in enumerate(cases):
            C = bg.copy(); d = ImageDraw.Draw(C); crest(C, d, mode, act, hov)
            crop = C.crop((610 + 10, 28 - 6, 610 + 300, 28 + 82)).resize((290 * Z, 88 * Z), Image.NEAREST)
            sheet.alpha_composite(crop, (24 + j * (290 * Z + 12) // 1, y)) if j < 2 else None
            if j == 2:
                small = crop.resize((290 * Z // 2 * 1, 88 * Z // 2 * 1), Image.LANCZOS)
        y += 88 * Z + 26
    sheet.convert("RGB").save(OUT + "mock9_speed_options.png")
    C, d = base_hud(); crest(C, d, "rail", 1, -1)
    C.convert("RGB").save("/tmp/hud_rail.png")
    print("ok", sheet.size)
