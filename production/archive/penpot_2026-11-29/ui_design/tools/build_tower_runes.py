"""Rebuild Penpot 02 Icons `icon / tower / <id>` boards from the Rune Language tower collection glyphs
(page 12 'konsept v1', rune / token / <id> light #ece6d6 group) — user 2026-11-22: tower icons = this rune design."""
import json, subprocess, sys, os
G = json.load(open(os.path.join(os.path.dirname(__file__), "tower_rune_glyphs.json")))
ids = sys.argv[1].split(",")
data = {i: G[i] for i in ids}
js = """
const G = %s;
const page = penpot.currentPage;
if (!page.name.startsWith("02 ")) return "wrong page " + page.name;
const out = [];
const S = 19.0 / 41.94, SW = 1.5;
for (const id of Object.keys(G)) {
  const g = G[id];
  const b = page.root.children.find(c => c.name === "icon / tower / " + id);
  if (!b) { out.push(id + ": no board"); continue; }
  for (const c of [...b.children]) c.remove();
  const cx = g.box[0] + g.box[2] / 2, cy = g.box[1] + g.box[3] / 2;
  const tx = b.x + b.width / 2, ty = b.y + b.height / 2;
  const tf = d => { let k = 0; return d.replace(/-?\\d+(\\.\\d+)?(e-?\\d+)?/g, m => { const v = parseFloat(m); const r = (k++ %% 2 === 0) ? tx + (v - cx) * S : ty + (v - cy) * S; return r.toFixed(3); }); };
  const shapes = [];
  for (const p of g.parts) {
    const s = penpot.createPath();
    s.d = tf(p.d);
    if (p.stroke) { s.strokes = [{strokeColor: "#ECE6D6", strokeOpacity: 1, strokeWidth: SW, strokeStyle: "solid", strokeAlignment: "center", strokeCapStart: "square", strokeCapEnd: "square"}]; s.fills = []; }
    else { s.fills = [{fillColor: "#ECE6D6", fillOpacity: 1}]; s.strokes = []; }
    b.appendChild(s);
    shapes.push(s);
  }
  const grp = penpot.group(shapes);
  grp.name = "glyph";
  out.push(id + ": " + shapes.length);
}
return out;
""" % json.dumps(data)
r = subprocess.run(["python3", "tools/agents/penpot_mcp.py", "call", "execute_code", json.dumps({"code": js})], capture_output=True, text=True, timeout=118)
print(r.stdout[-800:], r.stderr[-300:])
