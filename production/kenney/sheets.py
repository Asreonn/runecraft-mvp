#!/usr/bin/env python3
"""Contact sheets of production/kenney/game_objects.json: one row per game object, its main parts (then alts) as
Kenney preview thumbnails. Nature Kit uses its bundled isometric sprites (nk_iso/, *_SE). Output: sheets/<cat>.png"""
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
HERE = Path(__file__).resolve().parent
g = json.loads((HERE / "game_objects.json").read_text())
inv = json.loads((HERE / "inventory.json").read_text())
root = Path(inv["source"])
TH, LW, MAXP = 96, 260, 9
try:
    font = ImageFont.truetype("/usr/share/fonts/TTF/DejaVuSans.ttf", 13)
except OSError:
    font = ImageFont.load_default()
def thumb(ref):
    a, m = ref.split(":", 1)
    if a == "NK":
        p = HERE / "nk_iso" / f"{m}_SE.png"
    else:
        f = root / g["used_parts"][ref]
        pack = root / "3D assets" / g["packs"][a]
        p = pack / "Previews" / f"{m}.png"
    if not p.exists():
        return None
    im = Image.open(p).convert("RGBA"); bb = im.getbbox(); im = im.crop(bb) if bb else im
    k = min((TH - 4) / im.width, (TH - 16) / im.height); return im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)
(HERE / "sheets").mkdir(exist_ok=True)
cats = {}
for ob in g["objects"]:
    cats.setdefault(ob["cat"], []).append(ob)
for cat, obs in cats.items():
    W = LW + MAXP * (TH + 6); H = len(obs) * (TH + 10) + 10
    out = Image.new("RGB", (W, H), (40, 44, 52)); d = ImageDraw.Draw(out)
    for i, ob in enumerate(obs):
        y = 8 + i * (TH + 10)
        d.text((8, y + 4), ob["id"] + ("  [YENI]" if ob["new"] else ""), fill=(255, 220, 90), font=font)
        words, line, ly = ob["logic"].split(), "", y + 24
        for w in words:
            if len(line) + len(w) > 34:
                d.text((8, ly), line, fill=(200, 200, 200), font=font); ly += 15; line = ""
            line += w + " "
        d.text((8, ly), line, fill=(200, 200, 200), font=font)
        x = LW
        for k, ref in enumerate((ob["parts"] + ob["alt"])[:MAXP]):
            im = thumb(ref)
            bg = (70, 90, 70) if k < len(ob["parts"]) else (60, 60, 70)
            d.rectangle([x, y, x + TH, y + TH], fill=bg)
            if im: out.paste(im, (x + (TH - im.width) // 2, y + (TH - im.height) // 2), im)
            else: d.text((x + 4, y + 40), "no preview", fill=(255, 120, 120), font=font)
            d.text((x + 2, y + TH - 14), ref[:16], fill=(255, 255, 255), font=font)
            x += TH + 6
        d.line([0, y + TH + 5, W, y + TH + 5], fill=(60, 64, 72))
    out.save(HERE / "sheets" / f"{cat}.png"); print(cat, out.size)
