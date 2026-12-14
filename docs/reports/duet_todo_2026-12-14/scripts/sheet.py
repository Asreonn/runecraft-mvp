"""Render sigil specs straight from their compound paths (48 canvas, centre 24) for review."""
import json, subprocess, sys, pathlib
from PIL import Image, ImageDraw, ImageFont
import shutil
ROOT=pathlib.Path(__file__).resolve().parents[4]
R=shutil.which("resvg") or "resvg"; F=ROOT/"tools/asset_factory_2d/icons/sigil/artifact"
def svg(id, px, col):
    spec=json.loads((F/f"{id}.json").read_text()); out=[]
    def walk(L):
        for l in L:
            if l.get("type")=="compound_path": out.append((" ".join(l["d"]), l.get("opacity",1)))
            walk(l.get("layers",[]))
    walk(spec["layers"])
    body="".join(f'<path d="{d}" fill="{col}" fill-opacity="{o}" fill-rule="evenodd"/>' for d,o in out)
    s=f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{px}" viewBox="0 0 48 48"><g transform="translate(24 24)">{body}</g></svg>'
    return Image.open(__import__("io").BytesIO(subprocess.run([R,"-","-c"],input=s.encode(),capture_output=True,check=True).stdout)).convert("RGBA")
def sheet(ids, out, cols=8, names=None):
    cell=130; rows=(len(ids)+cols-1)//cols
    im=Image.new("RGBA",(cols*cell+20,rows*cell+20),(34,30,44,255)); d=ImageDraw.Draw(im)
    f=ImageFont.truetype(str(ROOT/"fonts/Nunito.ttf"),12)
    for i,id in enumerate(ids):
        x,y=10+(i%cols)*cell,10+(i//cols)*cell
        d.rectangle((x+3,y+3,x+cell-3,y+cell-3),fill=(48,42,60))
        im.alpha_composite(svg(id,88,"#F4ECDC"),(x+8,y+8)); im.alpha_composite(svg(id,32,"#F2C14E"),(x+cell-38,y+cell-58))
        d.text((x+8,y+cell-20),(names or {}).get(id,id.replace("v3_","")),fill=(200,190,210),font=f)
    im.save(out)
if __name__=="__main__":
    ids=sys.argv[2].split(","); sheet(ids, sys.argv[1], int(sys.argv[3]) if len(sys.argv)>3 else 8)
