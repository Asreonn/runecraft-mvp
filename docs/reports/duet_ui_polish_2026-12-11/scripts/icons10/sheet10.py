import sys, io, json; sys.path.insert(0, "/home/claude/work"); sys.path.insert(0, "/home/claude/runecraft-mvp/tools")
from PIL import Image, ImageDraw, ImageFont
from asset_factory_2d.core.service import Service
from asset_factory_2d.core.errors import ROOT
from asset_factory_2d.renderer.svg import SVG
REPO = "/home/claude/runecraft-mvp/"
s = Service(jobs=4); s.refresh(); s.fonts.refresh()
def render(id, scale=2):
    s.refresh()
    sc = s.compiler.compile(id, params={"color": "#FFFFFF"})
    svg = SVG(s.fonts, ROOT).compile(sc | {"id": id}, (48, 48), scale, include_bleed=False)
    return Image.open(io.BytesIO(s._runner().render(svg).png)).convert("RGBA")
def before(id):
    key = id.replace("icon.sigil.", "icon.")
    return Image.open(f"{REPO}assets/ui/f2d/{key}/default@2x.png").convert("RGBA")
def tint(im, col):
    r, g, b = col; a = im.split()[3]
    out = Image.new("RGBA", im.size, (r, g, b, 0)); out.putalpha(a); return out
NUN = "/home/claude/runecraft-mvp/fonts/Nunito.ttf"
def sheet(ids, out, cols=9, cols_col=None):
    cell = 150; rows = (len(ids)+cols-1)//cols
    W, H = cols*cell+40, rows*(cell*2-20)+90
    im = Image.new("RGBA", (W, H), (34, 30, 44, 255)); d = ImageDraw.Draw(im)
    try: f = ImageFont.truetype(NUN, 13); fb = ImageFont.truetype(NUN, 18)
    except Exception: f = fb = ImageFont.load_default()
    d.text((20, 18), "Önce (üst, ince çizgi)  ›  Sonra (alt, dolu 45° oyma)   ·   büyük 96 px, küçük 28 px", fill=(236, 226, 205), font=fb)
    for i, id in enumerate(ids):
        c, r = i % cols, i // cols; x, y = 20 + c*cell, 60 + r*(cell*2-20)
        col = cols_col(id) if cols_col else (240, 214, 150)
        for j, src in enumerate((before(id), render(id))):
            yy = y + j*(cell-10)
            d.rectangle((x+4, yy, x+cell-6, yy+cell-18), fill=(48, 42, 60, 255) if j == 0 else (58, 50, 70, 255))
            big = tint(src, col).resize((96, 96), Image.LANCZOS)
            im.alpha_composite(big, (x+10, yy+12))
            sm = tint(src, col).resize((28, 28), Image.LANCZOS)
            im.alpha_composite(sm, (x+cell-40, yy+cell-60))
        d.text((x+8, y+2*(cell-10)-2), id.split(".")[-1], fill=(190, 180, 200), font=f)
    im.save(out)
FAM = {"fire_hit": (255,140,80), "freeze": (150,220,255), "chain": (190,170,255), "meteor_strike": (255,170,90), "poison_tick": (150,230,110),
       "stone_hit": (220,200,160), "wind_hit": (190,240,220), "light_beam": (255,236,150), "water_hit": (110,190,255), "electric_hit": (255,230,110)}
if __name__ == "__main__":
    ids = [l.strip() for l in open(sys.argv[1]) if l.strip()]
    sheet(ids, sys.argv[2], cols=int(sys.argv[3]) if len(sys.argv) > 3 else 9, cols_col=lambda i: FAM.get(i.split(".")[-1], (240, 214, 150)))
