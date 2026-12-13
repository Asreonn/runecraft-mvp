import sys, pathlib; sys.path.insert(0, "/home/claude/work")
import sheet10 as S
from PIL import Image, ImageDraw, ImageFont
def grid(ids, out, title, cols=12, col=(240, 214, 150), labels=None):
    f = ImageFont.truetype(S.NUN, 12); fb = ImageFont.truetype(S.NUN, 17)
    cw, rh = 100, 104; rows = (len(ids)+cols-1)//cols
    im = Image.new("RGBA", (cols*cw+30, rows*rh+60), (34, 30, 44, 255)); d = ImageDraw.Draw(im)
    d.text((16, 14), title, fill=(236, 226, 205), font=fb)
    for i, id in enumerate(ids):
        x, y = 15+(i % cols)*cw, 48+(i//cols)*rh
        d.rectangle((x, y, x+cw-6, y+rh-8), fill=(54, 47, 66, 255))
        src = S.render(id); c = col(id) if callable(col) else col
        im.alpha_composite(S.tint(src, c).resize((64, 64), Image.LANCZOS), (x+4, y+4))
        im.alpha_composite(S.tint(src, c).resize((22, 22), Image.LANCZOS), (x+cw-30, y+48))
        d.text((x+4, y+rh-24), (labels or {}).get(id, id.split(".")[-1])[:15], fill=(206, 196, 214), font=f)
    im.save(out)
if __name__ == "__main__":
    d = pathlib.Path("/home/claude/runecraft-mvp/tools/asset_factory_2d/icons/ui")
    ids = sorted("icon.ui." + p.stem for p in d.glob("*.json"))
    grid(ids, sys.argv[1], f"Arayüz ikonları ({len(ids)})  ·  64 px ve 22 px", cols=13)
