import sys, json; sys.path.insert(0, "/home/claude/work")
import sheet10 as S
from PIL import Image, ImageDraw, ImageFont
d = json.load(open("/home/claude/runecraft-mvp/data/rune_mechanics_v1.json"))["runes"]
COL = {"fire": (255,138,82), "ice": (150,218,255), "electric": (255,226,104), "poison": (150,228,108), "water": (104,186,255), "stone": (214,196,160),
       "light": (255,238,160), "blood": (240,92,104), "meteor": (255,170,96), "volcano": (255,110,70), "golem": (196,178,150), "hive": (240,196,90),
       "mana": (156,150,255), "wind": (176,236,214)}
f = ImageFont.truetype(S.NUN, 14); fb = ImageFont.truetype(S.NUN, 17)
CW, RH = 118, 128; GW = 5*CW + 110
im = Image.new("RGBA", (2*GW + 30, 7*RH + 70), (34, 30, 44, 255)); dr = ImageDraw.Draw(im)
dr.text((20, 16), "14 rün × 5 mekanik  ·  yeni ikon dili (A, oyma gölgeli)  ·  80 px ve 26 px", fill=(236,226,205), font=fb)
for i, (rk, rv) in enumerate(d.items()):
    gx, gy = 20 + (i // 7)*GW, 56 + (i % 7)*RH
    col = COL.get(rk, (240,214,150))
    dr.text((gx, gy+46), rv["tr"], fill=col, font=fb)
    for j, av in enumerate(rv["abilities"]):
        ak = av["id"] if isinstance(av, dict) else av
        x = gx + 104 + j*CW
        dr.rectangle((x, gy, x+CW-8, gy+RH-12), fill=(54, 47, 66, 255))
        src = S.render("icon.sigil.ability." + ak)
        im.alpha_composite(S.tint(src, col).resize((80, 80), Image.LANCZOS), (x+6, gy+6))
        im.alpha_composite(S.tint(src, col).resize((26, 26), Image.LANCZOS), (x+CW-38, gy+60))
        name = av.get("tr", ak) if isinstance(av, dict) else ak
        dr.text((x+5, gy+RH-32), name, fill=(206,196,214), font=f)
im.save(sys.argv[1])
