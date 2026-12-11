"""Round 6: loot chest opening storyboard (ui/pack_stage.gd: 1100x820 centred panel, chest 128 px 1:1, cards 98x134)."""
import sys; sys.path.insert(0, "/home/claude/work")
from mocks7 import *
RC = {"common": "#8B909C", "uncommon": "#58C153", "rare": "#3B95EA", "epic": "#A35EE9", "legendary": "#E9A12B"}
NAMES = {"fire": "Fire", "ice": "Ice", "poison": "Poison", "light": "Light", "blood": "Blood", "electric": "Electric", "water": "Water", "wind": "Wind"}
CARDS = [("rune", "poison", 1, "common"), ("rune", "water", 2, "uncommon"), ("rune", "electric", 3, "rare"), ("rune", "light", 5, "legendary")]
PX, PY, PW, PH = 550, 220, 820, 620    # round 7 proposal: a tighter frame than today's 1100x820, so the 1:1 cards fill it
def rot(im, deg):
    return im.rotate(deg, resample=Image.BICUBIC, expand=True)
def card_back(rar, glow=True):
    c = Image.new("RGBA", (98, 134)); K.put(c, fr.render("hudv3.card_back"), 0, 0)
    K.put(c, fr.render("hudv3.card_tell", "default" if rar == "common" else rar), 0, 0); return c
def card_face(C, d, x, y, card, selected=False):
    kind, fam, g, rar = card
    box(C, "hudv3.tile", "selected" if selected else "default", x, y, 98, 134)
    K.put(C, fr.render("hudv3.rune_tint", fam, {"s": 64}), x + 17, y + 18)
    centred(C, K.rune_img(fam, g, 50), x + 49, y + 49)
    K.put(C, fr.render("hudv3.grade_tab", f"g{g}"), x + 34, y + 80)
    T(d, (x + 49, y + 108), f"{NAMES[fam]} {K.ROMAN[g]}", K.NUN(14, 800), K.BONE, "mm")
    d.rectangle((x + 30, y + 122, x + 68, y + 124), fill=RC[rar])
def pity(C, d, x, y, n, N=10):
    box(C, "hudv3.slider_track", "default", x, y, 220, 14)
    if n: box(C, "hudv3.slider_fill", "default", x, y, max(14, int(220 * n / N)), 14)
    im, _ = A("render.chest56", "rune_l"); P(C, im, x - 62, y - 22)
    T(d, (x + 232, y + 7), f"{n} / {N}", K.NUN(14, 800), K.BONE, "lm")
def frame(step):
    C, d = base_hud(); craft_page7(C, d, "craft")
    C.alpha_composite(Image.new("RGBA", C.size, (10, 10, 18, 160)))
    dressed(C, d, PX, PY, PW, PH, "Rune Chest", "gold")
    cx = PX + PW / 2
    if step in (1, 2):
        sy = PY + 230
        K.put(C, fr.render("hudv3.stage"), cx - 150, sy - 20)
        rays = fr.render("hudv3.loot_glow", "legendary")
        im = rays[0].copy()
        if step == 1: im.putalpha(im.split()[3].point(lambda v: int(v * 0.75)))
        P(C, im, cx - 220 - rays[1][0], sy - 220 - rays[1][1] + 10)
        chest, _ = A("render.chest128", "rune_l")
        if step == 2: chest = rot(chest, -6)
        P(C, chest, cx - chest.width / 2, sy - 64 + 6)
        if step == 1:
            D = 236
            arc(C, cx - D / 2, sy - D / 2 + 10, D, "default", -90, 269.9, 104, 10)
            arc(C, cx - D / 2, sy - D / 2 + 10, D, "hover", -90, 130, 104, 10)
            for k in range(3):     # the chests waiting behind this one
                im2, _ = A("render.chest56", "rune_m"); P(C, im2, PX + PW - 110 - k * 18, PY + 50 + k * 6)
            T(d, (PX + PW - 44, PY + 104), "×3", K.NUN(18, 900), K.BONE, "mm")
        else:
            fan = [(-150, 40, -14), (-60, 6, -5), (60, 6, 5), (150, 40, 14)]
            for (dx, dy, a), card in zip(fan, CARDS):
                im2 = rot(card_back(card[3]), -a); P(C, im2, cx + dx * 1.5 - im2.width / 2, PY + 410 + dy - im2.height / 2)
    if step in (3, 4):
        y0 = PY + 190; gap = 34; x0 = cx - (4 * 98 + 3 * gap) / 2
        for i, card in enumerate(CARDS):
            x = x0 + i * (98 + gap)
            if i < 3 or step == 4:
                if card[3] in ("rare", "legendary") and (step == 4 or i == 2):
                    r = fr.render("hudv3.loot_glow", card[3]); im = r[0].copy()
                    if card[3] == "rare": im.putalpha(im.split()[3].point(lambda v: int(v * 0.5)))
                    P(C, im, x + 49 - 220 - r[1][0], y0 + 67 - 220 - r[1][1])
                card_face(C, d, x, y0, card, selected=step == 4 and i == 3)
            else:
                r = fr.render("hudv3.loot_glow", "legendary"); im = r[0].copy(); im.putalpha(im.split()[3].point(lambda v: int(v * 0.55)))
                P(C, im, x + 49 - 220 - r[1][0], y0 + 67 - 220 - r[1][1])
                P(C, card_back("legendary"), x, y0)
        if step == 4:
            T(d, (cx, y0 - 46), "Light V", K.ECZ(22), "#F2C14E", "mm")
            button(C, d, cx - 236, PY + PH - 84, 230, 52, "primary", "Keep Light V")
            button(C, d, cx + 6, PY + PH - 84, 230, 52, "secondary", "Open next  ×2")
    pity(C, d, cx - 110, PY + PH - (130 if step == 4 else 60), {1: 7, 2: 7, 3: 7, 4: 0}[step])
    return C, d

if __name__ == "__main__":
    labels = {1: "1  Hold to open; light leaks in the best card's colour",
              2: "2  Burst: face-down cards, edges tell the rarity",
              3: "3  Turn them worst first; the legendary waits",
              4: "4  Last turn: full glow, title, keep, next chest"}
    frames = []
    for s in (1, 2, 3, 4):
        C, d = frame(s)
        K.stamp(C, d, f"MOCKUP · round 7 chest opening, step {labels[s]} · not a game capture")
        C.convert("RGB").save(OUT + f"mock7_chest_{s}.png"); frames.append(C.crop((PX - 20, PY - 20, PX + PW + 20, PY + PH + 20)))
    w, h = frames[0].size; S = 0.5
    sheet = Image.new("RGB", (int(w * S) * 2 + 60, int(h * S) * 2 + 140), (24, 23, 32)); dd = ImageDraw.Draw(sheet)
    for i, f in enumerate(frames):
        x, y = 20 + (i % 2) * (int(w * S) + 20), 20 + (i // 2) * (int(h * S) + 50)
        sheet.paste(f.resize((int(w * S), int(h * S)), Image.LANCZOS).convert("RGB"), (x, y + 30))
        dd.text((x, y + 12), labels[i + 1], font=K.NUN(15, 800), fill="#F4ECDC", anchor="lm")
    sheet.save(OUT + "mock7_chest_storyboard.png"); print("ok")
