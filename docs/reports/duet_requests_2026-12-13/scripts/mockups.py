import sys, json
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
PUB = "/home/claude/pub2"; R = "/home/claude/rcw"; OUT = sys.argv[1]
def P(id, st="default", s=1): return Image.open(f"{PUB}/{id}/{st}{'' if s == 1 else '@2x'}.png").convert("RGBA")
F = lambda n, sz: ImageFont.truetype(f"{R}/fonts/{n}", sz)
def nine(img, w, h, m):
    l, t, r, b = m; W, H = img.size; out = Image.new("RGBA", (w, h))
    xs = [(0, l, 0, l), (l, W - r, l, w - r), (W - r, W, w - r, w)]; ys = [(0, t, 0, t), (t, H - b, t, h - b), (H - b, H, h - b, h)]
    for sx0, sx1, dx0, dx1 in xs:
        for sy0, sy1, dy0, dy1 in ys:
            if dx1 > dx0 and dy1 > dy0:
                out.paste(img.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.NEAREST), (dx0, dy0))
    return out
def text(d, xy, s, font, fill=(244, 236, 220), anchor="la"): d.text(xy, s, font=font, fill=fill, anchor=anchor)

# 1 loading screen
bg = Image.open(sys.argv[2]).convert("RGBA").resize((1280, 720), Image.LANCZOS)
vig = Image.new("RGBA", (1280, 720), (0, 0, 0, 0)); vd = ImageDraw.Draw(vig)
for k in range(60): vd.rectangle((k * 4, k * 3, 1280 - k * 4, 720 - k * 3), outline=(10, 10, 20, max(0, 120 - k * 2)), width=4)
bg.alpha_composite(vig.filter(ImageFilter.GaussianBlur(30)))
plate = nine(P("hudv3.load_plate"), 560, 200, (40, 36, 40, 36)); bg.alpha_composite(plate, (360, 470))
wm = P("hudv3.load_title").resize((448, 84), Image.LANCZOS); bg.alpha_composite(wm, (416, 492))
track = nine(P("hudv3.load_bar", "track"), 420, 22, (11, 10, 11, 10)); bg.alpha_composite(track, (430, 592))
fill = nine(P("hudv3.load_bar", "fill"), 412, 14, (7, 6, 7, 6)).crop((0, 0, 260, 14)); bg.alpha_composite(fill, (434, 596))
bg.alpha_composite(P("hudv3.load_bar", "glint").resize((40, 14)), (434 + 260 - 34, 596))
d = ImageDraw.Draw(bg); text(d, (640, 634), "Harita kuruluyor…", F("NotoSans-Medium.ttf", 16), anchor="ma")
bg.convert("RGB").save(f"{OUT}/mock_loading.png")

# 2 relic choice: the bead row replaced by the rarity mark
W, H = 760, 420; im = Image.new("RGBA", (W, H), (20, 22, 33, 255)); d = ImageDraw.Draw(im)
text(d, (W // 2, 24), "BİR KAMP DÜŞTÜ", F("Cinzel-Variable.ttf", 24), (255, 216, 107), "ma")
card = Image.open(f"{R}/assets/ui/rune/panel__card__normal.png").convert("RGBA")
cols = {"common": (139, 144, 156), "rare": (59, 149, 234), "epic": (163, 94, 233), "legendary": (233, 161, 43)}
for k, (rar, icon, name) in enumerate((("rare", "c02", "Kırık Pusula"), ("epic", "c03", "Kan Mührü"), ("legendary", "c01", "Taç Taşı"))):
    x = 40 + k * 240; y = 74
    im.alpha_composite(nine(card, 200, 300, (24, 24, 24, 24)), (x, y))
    sock = P("hudv3.craft_socket", "host_70").resize((96, 96), Image.LANCZOS); im.alpha_composite(sock, (x + 52, y + 22))
    try: ic = P(f"icon.artifact.{icon}"); ic = ic.resize((52, 52), Image.LANCZOS); im.alpha_composite(ic, (x + 74, y + 40))
    except Exception: pass
    mark = P("hudv3.rarity_mark", rar); im.alpha_composite(mark, (x + 100 - 36, y + 106))
    text(d, (x + 100, y + 156), name.upper(), F("NotoSans-Bold.ttf", 16), cols[rar], "ma")
    text(d, (x + 100, y + 184), "+%12 rün hasarı", F("NotoSans-Regular.ttf", 13), (196, 204, 220), "ma")
text(d, (W // 2, 392), "Derece: taşın rengi + iki yandaki çivi sayısı (1-4). Boncuk sırası yok.", F("NotoSans-Regular.ttf", 13), (172, 184, 204), "ma")
im.convert("RGB").save(f"{OUT}/mock_relic.png")

# 3 HUD: next-wave mix + castle letter rows
W, H = 760, 300; im = Image.new("RGBA", (W, H), (26, 28, 42, 255)); d = ImageDraw.Draw(im)
text(d, (20, 16), "Sonraki dalga", F("NotoSans-Bold.ttf", 14))
cell = P("hudv3.cell")
for k, (en, n, kind) in enumerate((("gruk", 5, "default"), ("fast", 8, "default"), ("brute", 2, "elite"), ("boss", 1, "boss"))):
    x = 20 + k * 60; y = 40
    im.alpha_composite(cell.resize((52, 52)), (x, y))
    try: im.alpha_composite(P("render.enemy32", en), (x + 10, y + 6))
    except Exception: im.alpha_composite(P("render.enemy32", "brute"), (x + 10, y + 6))
    b = nine(P("hudv3.count_badge", kind), 22, 16, (7, 6, 7, 6)); im.alpha_composite(b, (x + 32, y + 38))
    text(d, (x + 43, y + 46), str(n), F("NotoSans-Bold.ttf", 11), anchor="mm")
text(d, (20, 120), "Kale mektubu", F("NotoSans-Bold.ttf", 14))
rows = (("trade", False, "Tüccar loncası: vergi indirimi"), ("military", True, "Garnizon: asker istiyor (riskli)"),
        ("temple", False, "Tapınak: kutsama teklifi"), ("blood", True, "Kan tarikatı: kurban (riskli)"))
for k, (g, risky, label) in enumerate(rows):
    y = 146 + k * 36
    d.rounded_rectangle((20, y, 380, y + 32), 6, fill=(36, 39, 58))
    im.alpha_composite(P("hudv3.letter_badge", f"{g}_{'risky' if risky else 'ordinary'}"), (24, y + 1))
    text(d, (62, y + 16), label, F("NotoSans-Medium.ttf", 13), (240, 106, 90) if risky else (244, 236, 220), "lm")
x0 = 420
text(d, (x0, 16), "Kamp çıkışı + yol işareti", F("NotoSans-Bold.ttf", 14))
for k, kind in enumerate(("next", "later", "boss")): im.alpha_composite(P("hudv3.camp_exit_badge", kind), (x0 + k * 54, 44))
for k, kind in enumerate(("chevron", "chevron_double", "dot")):
    a = P("world.path_arrow", kind); tint = Image.new("RGBA", a.size, (240, 106, 90, 255)); tint.putalpha(a.getchannel("A"))
    im.alpha_composite(tint.resize((48, 48)), (x0 + 170 + k * 52, 44))
text(d, (x0, 120), "Koşuyu bitir", F("NotoSans-Bold.ttf", 14))
for k, st in enumerate(("default", "hover", "pressed")):
    btn = nine(P("hudv3.button_end_run", st), 200, 48, (18, 14, 18, 14)); im.alpha_composite(btn, (x0 + (k % 2) * 0, 146 + k * 50) if False else (x0, 146 + k * 50))
    im.alpha_composite(P("icon.ui.end_run", "default_22"), (x0 + 16, 146 + k * 50 + 12 + (1 if st == "pressed" else 0)))
    text(d, (x0 + 120, 146 + k * 50 + 22), "KOŞUYU BİTİR", F("NotoSans-Bold.ttf", 14), anchor="mm")
im.convert("RGB").save(f"{OUT}/mock_hud.png")

# 4 faith tree
fb = P("hudv3.faith_bg").resize((960, 540), Image.LANCZOS); d = ImageDraw.Draw(fb)
nodes = {"trunk": (480, 270, "trunk", "owned"), "a": (330, 170, "notable", "owned"), "b": (630, 170, "keystone", "available"),
         "c": (250, 330, "small", "maxed"), "d": (380, 410, "mechanic", "available"), "e": (600, 400, "small", "locked"),
         "f": (720, 300, "small", "locked"), "g": (200, 120, "small", "owned")}
edges = (("trunk", "a", "owned"), ("trunk", "b", "available"), ("trunk", "d", "available"), ("a", "c", "owned"), ("a", "g", "owned"),
         ("trunk", "e", "locked"), ("b", "f", "locked"))
import math
for a, b, st in edges:
    (x0, y0), (x1, y1) = nodes[a][:2], nodes[b][:2]
    strip = P("hudv3.faith_edge", st); L = int(math.hypot(x1 - x0, y1 - y0))
    tile = Image.new("RGBA", (L, 12))
    for x in range(0, L, 32): tile.paste(strip, (x, 0))
    rot = tile.rotate(-math.degrees(math.atan2(y1 - y0, x1 - x0)), expand=True, resample=Image.BICUBIC)
    fb.alpha_composite(rot, (int((x0 + x1) / 2 - rot.width / 2), int((y0 + y1) / 2 - rot.height / 2)))
glyph = {"trunk": "icon.ui.faith", "notable": "icon.ui.tw_hunter", "keystone": "icon.ui.tw_support_core", "small": "icon.ui.st_burn", "mechanic": "icon.ability.chain"}
gsz = {"trunk": 52, "notable": 16, "keystone": 22, "small": 10, "mechanic": 16}
for key, (x, y, shape, st) in nodes.items():
    n = P("hudv3.faith_node", f"{shape}_{st}"); fb.alpha_composite(n, (x - n.width // 2, y - n.height // 2))
    gid = glyph[shape]; sz = gsz[shape]
    try: g = P(gid, f"default_{sz}")
    except Exception: g = P(gid).resize((sz * 2, sz * 2))
    if shape in ("small", "notable", "mechanic"): g = g.resize((g.width * 2, g.height * 2), Image.LANCZOS)
    if st == "locked": g = ImageEnhance.Brightness(g).enhance(0.45)
    fb.alpha_composite(g, (x - g.width // 2, y - g.height // 2))
    if shape in ("small", "notable") and st != "locked":
        for r in range(3):
            mk = P("hudv3.faith_rank", "max" if st == "maxed" else ("filled" if r < 2 else "empty"))
            fb.alpha_composite(mk, (x - 16 + r * 12, y + n.height // 2 - 4))
btn = nine(P("hudv3.button_end_run"), 200, 48, (18, 14, 18, 14)); fb.alpha_composite(btn, (740, 470))
fb.alpha_composite(P("icon.ui.end_run", "default_22"), (756, 482)); d = ImageDraw.Draw(fb)
text(d, (860, 494), "KOŞUYU BİTİR", F("NotoSans-Bold.ttf", 14), anchor="mm")
fb.convert("RGB").save(f"{OUT}/mock_faith.png")
