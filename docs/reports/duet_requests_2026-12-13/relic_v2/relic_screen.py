"""'Bir kamp düştü' relic choice, v2 mockup (asrin 13 Dec: "bir kamp düştü ekranı güzel değil sıkıntılı").

Built only from the game's own pieces: the published hudv3 parts (new: hudv3.relic_card / relic_crest / relic_socket /
title_plate; existing: well, button, key, relic_slot, loot_glow), the real relic icons (icon.artifact.*), the real
relic names and card texts (data/artifacts_v3.json 'new' tr strings with their params, artifact_L0x_* in tr.json),
keyword colours from data/keywords_v1.json, the loading v2 game still as the world behind the screen.
Usage: python3 relic_screen.py REPO PUB OUT_DIR
"""
import sys, json, re, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance

REPO, PUB, OUT = sys.argv[1:4]
os.makedirs(OUT, exist_ok=True)
TR = json.load(open(f"{REPO}/scripts/locale/tr.json")); TR = TR.get("ui", TR)
V3 = json.load(open(f"{REPO}/data/artifacts_v3.json"))["new"]
V1 = json.load(open(f"{REPO}/data/artifacts_v1.json")); V1 = V1.get("artifacts", V1)
KW = json.load(open(f"{REPO}/data/keywords_v1.json"))
RAR = {"common": "#8B909C", "rare": "#3B95EA", "epic": "#A35EE9", "legendary": "#E9A12B"}
FAMILY = {"fire": "#ff6a2b", "ice": "#8fd8ff", "water": "#3f8cff", "electric": "#ffe14a", "poison": "#7ed957", "blood": "#d9314a",
          "meteor": "#ff9a3c", "volcano": "#e0482a", "stone": "#c8b8a0", "golem": "#b0a08a", "wind": "#bfeee0", "hive": "#f2c14e",
          "light": "#fff3b0", "mana": "#6fa8ff"}
INK, BONE, GOLD, DARK = "#ECE6D6", "#F4ECDC", "#F2C14E", "#1C1C20"


def part(pid, st, s2=False):
    return Image.open(f"{PUB}/{pid}/{st}{'@2x' if s2 else ''}.png").convert("RGBA")


def nine(img, w, h, m, scale=1):
    l, t, r, b = [int(x * scale) for x in m]; W, H = img.size; w, h = int(w), int(h); out = Image.new("RGBA", (w, h))
    for sx0, sx1, dx0, dx1 in ((0, l, 0, l), (l, W - r, l, w - r), (W - r, W, w - r, w)):
        for sy0, sy1, dy0, dy1 in ((0, t, 0, t), (t, H - b, t, h - b), (H - b, H, h - b, h)):
            if dx1 > dx0 and dy1 > dy0:
                out.paste(img.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.LANCZOS), (dx0, dy0))
    return out


def nine2(img2x, w, h, m):
    """nine-slice a @2x part at its true 1x margins, then downsample (crisp corners, right rim weight)."""
    return nine(img2x, w * 2, h * 2, [x * 2 for x in m]).resize((int(w), int(h)), Image.LANCZOS)


def font(size, w=800):
    f = ImageFont.truetype(f"{REPO}/fonts/Nunito.ttf", int(size))
    try: f.set_variation_by_axes([w])
    except Exception: pass
    return f


def rgb(h, a=255):
    h = h.lstrip("#"); return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def num(v): return (f"{float(v):.3f}".rstrip("0").rstrip(".")).replace(".", ",")


def relic(rid):
    """name, card text, rarity, icon id: the same sources Artifacts.card_text() reads."""
    if rid in V3:
        e = V3[rid]; name, text = e["tr"]
        vals = {}
        for k, v in (e.get("params") or {}).items():
            vals[k] = num(v); vals[k + "_pct"] = num(v * 100)
        return name, re.sub(r"\{(\w+)\}", lambda m: vals.get(m.group(1), m.group(0)), text), e["rarity"], "icon.artifact." + rid.lower()
    e = V1[rid]; vals = {}
    for k, v in (e.get("params") or {}).items():
        if isinstance(v, (int, float)) and not isinstance(v, bool): vals[k] = num(v); vals[k + "_pct"] = num(v * 100)
    txt = TR.get(f"artifact_{rid}_short") or TR.get(f"artifact_{rid}_desc", rid)
    return TR[f"artifact_{rid}_name"], re.sub(r"\{(\w+)\}", lambda m: vals.get(m.group(1), m.group(0)), txt), e["rarity"], "icon.artifact." + rid.lower()


# keyword colouring as ui/keyword_text.gd: keyword words in their colour, numbers in number_color
_terms = []
for k, v in KW["keywords"].items():
    col = v.get("color") or FAMILY.get(v.get("family") or "", None)
    if not col: continue
    for a in set([v["tr"]["name"]] + v["tr"].get("aliases", [])):
        _terms.append((a, col))
        if a.endswith("k"): _terms.append((a[:-1] + "ğ", col))      # Turkish k -> ğ before a vowel suffix (Islaklığı)
_terms.sort(key=lambda t: -len(t[0]))


def runs(text):
    """[(word, colour)] with keyword phrases and numbers coloured."""
    out = []; i = 0
    while i < len(text):
        hit = None
        for term, col in _terms:
            if text.startswith(term, i) and (i == 0 or not text[i - 1].isalpha()):
                hit = (term, col); break
        if hit:
            j = i + len(hit[0])
            while j < len(text) and text[j].isalpha(): j += 1        # Turkish suffixes keep the colour (Islaklığı)
            out.append((text[i:j], hit[1])); i = j; continue
        m = re.match(r"[×%+\-−]?\d+(?:[.,]\d+)?%?", text[i:])
        if m and (i == 0 or not text[i - 1].isalpha()):
            out.append((m.group(0), KW["number_color"])); i += len(m.group(0)); continue
        out.append((text[i], INK)); i += 1
    merged = []
    for t, c in out:
        if merged and merged[-1][1] == c: merged[-1] = (merged[-1][0] + t, c)
        else: merged.append((t, c))
    return merged


def draw_rich(d, text, box, size):
    """centred, wrapped, coloured runs inside box; shrinks to fit."""
    x0, y0, x1, y1 = box
    while True:
        f = font(size, 700); words = []
        for t, c in runs(text):
            parts = re.split(r"(\s+)", t)
            for p in parts:
                if p: words.append((p, c))
        lines = [[]]; w = 0
        for p, c in words:
            pw = d.textlength(p, font=f)
            if p.isspace():
                if lines[-1]: lines[-1].append((p, c)); w += pw
                continue
            if w + pw > (x1 - x0) and lines[-1]:
                while lines[-1] and lines[-1][-1][0].isspace(): lines[-1].pop()
                lines.append([]); w = 0
            lines[-1].append((p, c)); w += pw
        lh = int(size * 1.38)
        if len(lines) * lh <= (y1 - y0) or size <= 12: break
        size -= 1
    y = y0 + ((y1 - y0) - len(lines) * lh) / 2
    for ln in lines:
        lw = sum(d.textlength(p, font=f) for p, _ in ln); x = (x0 + x1) / 2 - lw / 2
        for p, c in ln:
            d.text((x + 1, y + 1), p, font=f, fill=(6, 7, 12, 200)); d.text((x, y), p, font=f, fill=c); x += d.textlength(p, font=f)
        y += lh


def tinted(im, col):
    a = im.getchannel("A"); L = im.convert("L")
    c = rgb(col) if isinstance(col, str) else col
    out = Image.merge("RGBA", [L.point(lambda v, k=k: int(v * k / 255)) for k in c[:3]] + [a]); return out


CW, CH = 268, 392          # proposed card size (today 212x330): room for a larger socket and text


def card(rid, index, selected=False, dim=False, hover=False):
    name, text, rar, icon = relic(rid); col = RAR[rar]
    W, H = CW + 120, CH + 140       # canvas with room for glow
    C = Image.new("RGBA", (W, H)); ox, oy = 60, 70
    rank = ["common", "rare", "epic", "legendary"].index(rar)
    fl = Image.new("RGBA", (W, H)); ImageDraw.Draw(fl).ellipse((ox + 10, oy + CH - 14, ox + CW - 10, oy + CH + 26), fill=(0, 0, 0, 150))
    C.alpha_composite(fl.filter(ImageFilter.GaussianBlur(12)))
    # light behind the card, sized by rarity (common none); stronger when selected
    if rank > 0 or selected:
        g = part("hudv3.loot_glow", f"card_{rar}", True)
        gs = int(CW * (1.25 + 0.12 * rank + (0.15 if selected else 0)))
        g = g.resize((gs, gs), Image.LANCZOS)
        a = g.getchannel("A").point(lambda v: int(v * (0.35 + 0.13 * rank + (0.2 if selected else 0))))
        g.putalpha(a); C.alpha_composite(g, (ox + CW // 2 - gs // 2, oy + 150 - gs // 2))
    # body
    C.alpha_composite(nine2(part("hudv3.relic_card", rar, True), CW, CH, (22, 22, 22, 22)), (ox, oy))
    # socket + icon
    S = 150; sx, sy = ox + (CW - S) // 2, oy + 36
    HS = 236; C.alpha_composite(part("hudv3.relic_halo", rar, True).resize((HS, HS), Image.LANCZOS), (ox + CW // 2 - HS // 2, sy + S // 2 - HS // 2))
    C.alpha_composite(part("hudv3.relic_socket", rar, True).resize((S, S), Image.LANCZOS), (sx, sy))
    if selected:
        il = Image.new("RGBA", C.size); ImageDraw.Draw(il).ellipse((sx + 30, sy + 30, sx + S - 30, sy + S - 30), fill=rgb(col, 120))
        C.alpha_composite(il.filter(ImageFilter.GaussianBlur(14)))
    ic = part(icon, "default", True).resize((88, 88), Image.LANCZOS)
    sh = Image.new("RGBA", C.size); sh.alpha_composite(tinted(ic, "#000000"), (sx + 31, sy + 36))
    C.alpha_composite(sh.filter(ImageFilter.GaussianBlur(3)))
    ict = tuple(int(a + (b - a) * 0.14) for a, b in zip(rgb(BONE)[:3], rgb(col)[:3])) + (255,)
    C.alpha_composite(tinted(ic, ict if not selected else "#FFFFFF"), (sx + 31, sy + 31))
    # crest on the top rim
    cr = part("hudv3.relic_crest", rar, True).resize((144, 60), Image.LANCZOS)
    C.alpha_composite(cr, (ox + CW // 2 - 72, oy - 34))
    d = ImageDraw.Draw(C)
    # name
    ny = sy + S + 14
    ncol = INK if rar == "common" else tuple(int(a + (b - a) * 0.35) for a, b in zip(rgb(col)[:3], rgb(INK)[:3]))
    nf = font(21, 900); label = name.upper().replace("i", "İ")
    while d.textlength(label, font=nf) > CW - 36: nf = font(nf.size - 1, 900)
    d.text((ox + CW / 2 + 1, ny + 2), label, font=nf, fill=(6, 7, 12, 220), anchor="ma")
    d.text((ox + CW / 2, ny), label, font=nf, fill=ncol, anchor="ma")
    rule = part("hudv3.relic_rule", rar, True).resize((170, 13), Image.LANCZOS)
    C.alpha_composite(rule, (ox + CW // 2 - 85, ny + 31))
    # description well
    wy = ny + 52; wh = CH - (wy - oy) - 54
    C.alpha_composite(nine2(part("hudv3.well", "default", True), CW - 40, wh, (8, 8, 8, 8)), (ox + 20, wy))
    d = ImageDraw.Draw(C)
    draw_rich(d, text, (ox + 34, wy + 10, ox + CW - 34, wy + wh - 10), 18)
    # hotkey cap at the bottom rim
    k = nine2(part("hudv3.key", "active" if selected else "default", True), 34, 32, (10, 8, 10, 8))
    C.alpha_composite(k, (ox + CW // 2 - 17, oy + CH - 40))
    d = ImageDraw.Draw(C); d.text((ox + CW / 2, oy + CH - 25), str(index + 1), font=font(16, 900), fill=DARK if selected else INK, anchor="mm")
    if selected or hover:
        sel = nine2(part("hudv3.relic_card", "selected", True), CW + 16, CH + 16, (22, 22, 22, 22))
        if hover and not selected: sel.putalpha(sel.getchannel("A").point(lambda v: v // 2))
        C.alpha_composite(sel, (ox - 8, oy - 8))
    if dim:
        C = Image.alpha_composite(Image.new("RGBA", C.size), ImageEnhance.Brightness(C).enhance(0.62))
    return C


def screen(ids, sel, owned, slots, path, kind_line, full=False, hover=None):
    bg = Image.open(f"{REPO}/assets/ui/loading/loading_bg_1920x1080.png").convert("RGBA").resize((1920, 1080))
    bg = bg.filter(ImageFilter.GaussianBlur(6))
    shade = Image.new("RGBA", bg.size, (10, 11, 18, 205)); bg.alpha_composite(shade)
    vg = Image.new("L", bg.size, 0); vd = ImageDraw.Draw(vg); vd.ellipse((-200, -260, 2120, 1340), fill=255)
    vg = vg.filter(ImageFilter.GaussianBlur(160)); dark = Image.new("RGBA", bg.size, (6, 6, 10, 255))
    bg = Image.composite(bg, dark, vg)
    C = bg; d = ImageDraw.Draw(C)
    # title plate with a soft gold light behind it
    gl = Image.new("RGBA", C.size); ImageDraw.Draw(gl).ellipse((960 - 420, 70, 960 + 420, 250), fill=(242, 193, 78, 46))
    C.alpha_composite(gl.filter(ImageFilter.GaussianBlur(50)))
    title = TR["director_camp_fell"].upper().replace("i", "İ")
    tf = font(30, 900); tw = d.textlength(title, font=tf)
    pw = int(tw + 190)
    C.alpha_composite(nine2(part("hudv3.title_plate", "victory", True), pw, 72, (72, 16, 72, 16)), (960 - pw // 2, 112))
    d = ImageDraw.Draw(C)
    d.text((960, 148), title, font=tf, fill=DARK, anchor="mm")
    sf = font(17, 700); sw = d.textlength(kind_line, font=sf)
    for sgn in (-1, 1):
        x_a = 960 + sgn * (sw / 2 + 16); x_b = 960 + sgn * (sw / 2 + 110)
        d.line([(x_a, 210), (x_b, 210)], fill=(242, 193, 78, 150), width=2)
        d.polygon([(x_a + sgn * 6, 210), (x_a, 206), (x_a - sgn * 6, 210), (x_a, 214)], fill=GOLD)
    d.text((960, 210), kind_line, font=sf, fill=(236, 230, 214, 220), anchor="mm")
    # cards
    gap = 44; n = len(ids); total = n * CW + (n - 1) * gap; x0 = 960 - total // 2
    for i, rid in enumerate(ids):
        c = card(rid, i, selected=(i == sel), dim=(sel is not None and i != sel and hover != i), hover=(hover == i))
        sc = 1.05 if i == sel else (0.97 if sel is not None and hover != i else 1.0)
        lift = -18 if i == sel else (-8 if hover == i else 0)
        cw, ch = c.size; c = c.resize((int(cw * sc), int(ch * sc)), Image.LANCZOS)
        cx_ = x0 + i * (CW + gap) + CW / 2; cy_ = 266 + CH / 2 + lift
        C.alpha_composite(c, (int(cx_ - (60 + CW / 2) * sc), int(cy_ - (70 + CH / 2) * sc)))
    d = ImageDraw.Draw(C)
    # actions
    by = 266 + CH + 42
    for lab, st, x, w in ((TR["artifact_take"], "primary", 960 - 186, 176), (TR["artifact_leave"], "secondary", 960 + 10, 176)):
        b = nine2(part("hudv3.button", st, True), w, 48, (16, 14, 16, 14))
        if st == "primary" and sel is None: b = ImageEnhance.Brightness(b).enhance(0.55)
        C.alpha_composite(b, (x, by))
        ImageDraw.Draw(C).text((x + w / 2, by + 24), lab.upper(), font=font(18, 900), fill=DARK if st == "primary" else "#232534", anchor="mm")
    d = ImageDraw.Draw(C)
    hint = "1 · 2 · 3 seç   ·   Enter al   ·   Esc ayrıl"
    d.text((960, by + 72), hint, font=font(14, 700), fill=(236, 230, 214, 130), anchor="mm")
    # relic belt: what you already carry, so a full belt is visible before taking
    belt_y = by + 110
    lab = "ESERLERİN"; d.text((960 - 200, belt_y + 24), lab, font=font(14, 900), fill=(236, 230, 214, 170), anchor="rm")
    for j in range(slots):
        sx = 960 - 180 + j * 64
        if j < len(owned):
            rr = relic(owned[j])
            C.alpha_composite(part("hudv3.relic_slot", "r_" + rr[2], True).resize((52, 52), Image.LANCZOS), (sx, belt_y - 2))
            ic = tinted(part(rr[3], "default", True).resize((28, 28), Image.LANCZOS), BONE); C.alpha_composite(ic, (sx + 12, belt_y + 10))
        else:
            C.alpha_composite(part("hudv3.relic_slot", "default", True).resize((52, 52), Image.LANCZOS), (sx, belt_y - 2))
            if j == len(owned) and sel is not None:           # where the picked relic will land
                rr = relic(ids[sel]); gl2 = Image.new("RGBA", C.size)
                ImageDraw.Draw(gl2).ellipse((sx - 8, belt_y - 10, sx + 60, belt_y + 58), fill=rgb(RAR[rr[2]], 110))
                C.alpha_composite(gl2.filter(ImageFilter.GaussianBlur(10)))
                C.alpha_composite(part("hudv3.relic_slot", "r_" + rr[2], True).resize((52, 52), Image.LANCZOS), (sx, belt_y - 2))
                ic = tinted(part(rr[3], "default", True).resize((28, 28), Image.LANCZOS), BONE)
                ic.putalpha(ic.getchannel("A").point(lambda v: int(v * 0.6))); C.alpha_composite(ic, (sx + 12, belt_y + 10))
    d = ImageDraw.Draw(C)
    d.text((960 - 180 + slots * 64 + 6, belt_y + 24), f"{len(owned)} / {slots}", font=font(16, 900),
           fill="#F06A5A" if full else (236, 230, 214, 200), anchor="lm")
    if full:
        d.text((960, belt_y + 70), TR["artifact_slots_full"], font=font(15, 700), fill="#F06A5A", anchor="mm")
    d.text((20, 1062), "MOCKUP · 'Bir kamp düştü' v2 · gerçek eser adları, metinleri ve ikonları (data/artifacts_v3.json, tr.json) · arka plan oyun sahnesi",
           font=font(13, 600), fill=(236, 230, 214, 140), anchor="lm")
    C.convert("RGB").save(path)


if __name__ == "__main__":
    line_camp = f"{TR['director_archetype_camp']} yenildi · bir eser seç ya da {TR['artifact_leave'].lower()}"
    screen(["V3_DEEP_WOUND", "V3_STEAM", "V3_GROUNDING"], 1, ["V3_FLOOD_BED", "V3_BLIND_AIM", "V3_WIDE_RINGS"], 5,
           f"{OUT}/relic_v2_camp.png", line_camp)
    line_fort = f"{TR['director_archetype_fortress']} yenildi · bir eser seç ya da {TR['artifact_leave'].lower()}"
    screen(["V3_HOT_GROUND", "L05", "V3_HEAVY_HAMMER"], None, ["V3_FLOOD_BED", "V3_BLIND_AIM", "V3_WIDE_RINGS", "V3_STEAM", "V3_QUEEN_BEE"], 5,
           f"{OUT}/relic_v2_fortress.png", line_fort, full=True, hover=1)
    print("ok")
