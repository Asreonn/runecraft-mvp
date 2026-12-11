"""Push the artifact glyphs (production/ui_design/artifact_glyphs.py) to Penpot and export them from Penpot.

  python3 tools/artifact_glyphs_penpot.py push      # boards `icon / artifact / <id>` (24x24, components) on 02 Icons
  python3 tools/artifact_glyphs_penpot.py export    # Board.export @2x -> assets/ui/icon_ar_<id>.png + receipt

Runtime PNGs come only from Penpot's exporter (UI art rule); the SVG bodies are the authored geometry.
"""
import base64
import hashlib
import json
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "production/ui_design"))
from artifact_glyphs import ARTIFACTS  # noqa: E402
from icons_v8 import svg  # noqa: E402

PAGE = "02 Icons"
ROW_Y = 1160
RECEIPT = ROOT / "production/ui_design/receipts/icons_artifacts_2026-11-23.json"


def call(code: str, timeout: int = 118):
    r = subprocess.run(["python3", str(ROOT / "tools/agents/penpot_mcp.py"), "call", "execute_code", json.dumps({"code": code})],
                       cwd=ROOT, capture_output=True, text=True, timeout=timeout)
    try:
        return json.loads(r.stdout)["result"]
    except (ValueError, KeyError) as e:
        raise RuntimeError(r.stdout[:600] + r.stderr[:600]) from e


def push() -> None:
    for i, (aid, body) in enumerate(ARTIFACTS.items()):
        name = "icon / artifact / %s" % aid
        code = """
const page = penpotUtils.getPageByName(%(page)s);
if (penpot.currentPage.id !== page.id) throw new Error('open 02 Icons first');
for (const old of page.root.children.filter(c => c.name === %(name)s)) old.remove();
const b = penpot.createBoard(); b.name = %(name)s; b.resize(24, 24); b.x = %(x)d; b.y = %(y)d; b.fills = [];
const g = penpot.createShapeFromSvg(%(svg)s);
if (!g) throw new Error('svg import failed');
g.name = 'glyph'; b.appendChild(g); g.x = b.x; g.y = b.y;
const ink = penpotUtils.findTokenByName('icon.fg');
for (const s of penpotUtils.findShapes(s => s.type === 'path' || s.type === 'ellipse' || s.type === 'circle', g)) {
  if (ink && s.fills.some(f => (f.fillColor || '').toUpperCase() === '#ECE6D6')) s.applyToken(ink, ['fill']);
  if (ink && s.strokes.some(k => (k.strokeColor || '').toUpperCase() === '#ECE6D6')) s.applyToken(ink, ['strokeColor']);
}
const c = penpot.library.local.createComponent([b]);
c.name = %(aid)s; c.path = 'icon / artifact';
return {id: b.id, name: b.name, x: b.x, y: b.y, component: c.name};
""" % {"page": json.dumps(PAGE), "name": json.dumps(name), "x": (i % 14) * 32, "y": ROW_Y + (i // 14) * 32,
       "svg": json.dumps(svg(body)), "aid": json.dumps(aid)}
        print(aid, call(code))


def export() -> None:
    out = ROOT / "assets/ui"
    files, boards = {}, []
    for aid in ARTIFACTS:
        name = "icon / artifact / %s" % aid
        res = call('const p=penpotUtils.getPageByName(%s);const bs=p.root.children.filter(b=>b.name===%s);'
                   'if(bs.length!==1)throw new Error("expected one board");const b=bs[0];'
                   'const d=await b.export({type:"png",scale:2});let s="";for(let k=0;k<d.length;k++)s+=String.fromCharCode(d[k]);'
                   'return {id:b.id,name:b.name,width:b.width,height:b.height,png:btoa(s)};' % (json.dumps(PAGE), json.dumps(name)))
        path = out / ("icon_ar_%s.png" % aid)
        path.write_bytes(base64.b64decode(res.pop("png")))
        sha = hashlib.sha256(path.read_bytes()).hexdigest()
        files["assets/ui/" + path.name] = sha
        res["sha256"] = sha
        boards.append(res)
        print(aid, "ok", sha[:12])
    RECEIPT.write_text(json.dumps({
        "date": "2026-11-23", "author": "Claude (C12)",
        "source": "Penpot page '02 Icons', boards 'icon / artifact / <id>' (24x24 components), y=%d; geometry production/ui_design/artifact_glyphs.py" % ROW_Y,
        "export": "Board.export({type:'png',scale:2}) via tools/artifact_glyphs_penpot.py export; no local rasterization",
        "approval": "candidate (no user approval yet)", "files": files, "boards": boards}, indent=1) + "\n")


if __name__ == "__main__":
    {"push": push, "export": export}[sys.argv[1]]()
