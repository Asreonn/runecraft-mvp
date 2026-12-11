"""Export Penpot 13 Rün Dili · Kit `rune / slot / tower / r-<rarity>` boards WITHOUT the baked glyph and grade beads
(hidden only for the export, then restored) → assets/ui/rune/slot__tower__plate__r-<rarity>.png @2x.
The game draws the tower's own rune glyph (icon_tw_<id>) carved on the stone plate and the grade beads itself
(user 2026-11-22: "the shape around the glyph in that design, as if the tower carries a rune")."""
import json, subprocess, base64, re, os, hashlib
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
out = {}
for r in ["common", "uncommon", "rare", "epic", "legendary"]:
    js = """
const p = penpot.currentFile.pages.find(x => x.name.startsWith("13 "));
let b = null;
for (const t of p.root.children) { if (t.children) { const f = t.children.find(c => c.name === "rune / slot / tower / r-%s"); if (f) { b = f; break; } } }
if (!b) return "nf";
const art = b.children.find(c => c.name === "art");
const kids = art.children;
const plateIdx = kids.findIndex(c => c.type === "group" && c.children && c.children.some(k => k.type === "group"));
const plate = kids[plateIdx];
const hide = plate.children.filter(k => k.type === "group").concat(kids.slice(plateIdx + 1));
const was = hide.map(h => h.hidden);
hide.forEach(h => h.hidden = true);
let d;
try { d = await b.export({type: "png", scale: 2}); } finally { hide.forEach((h, i) => h.hidden = was[i]); }
let s = ""; for (let k = 0; k < d.length; k++) s += String.fromCharCode(d[k]);
return btoa(s);
""" % r
    res = subprocess.run(["python3", os.path.join(ROOT, "tools/agents/penpot_mcp.py"), "call", "execute_code", json.dumps({"code": js})],
                         capture_output=True, text=True, timeout=118, cwd=ROOT)
    m = re.search(r'"result": "([A-Za-z0-9+/=]{100,})"', res.stdout)
    if not m:
        print(r, "FAILED", res.stdout[:300]); continue
    path = os.path.join(ROOT, "assets/ui/rune/slot__tower__plate__r-%s.png" % r)
    open(path, "wb").write(base64.b64decode(m.group(1)))
    out["assets/ui/rune/slot__tower__plate__r-%s.png" % r] = hashlib.sha256(open(path, "rb").read()).hexdigest()
    print(r, "ok")
json.dump({"date": "2026-11-22", "source": "Penpot 13 Rün Dili · Kit rune / slot / tower / r-* (glyph + beads hidden for export)",
           "tool": "production/ui_design/tools/export_tower_plates.py", "files": out},
          open(os.path.join(ROOT, "production/ui_design/receipts/tower_plates_2026-11-22.json"), "w"), indent=1, ensure_ascii=False)
