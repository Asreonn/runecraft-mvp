"""Export Penpot 02 Icons `icon / tower / <id>` boards at @2x (48x48) to OUTDIR/icon_tw_<id>.png."""
import json, subprocess, sys, base64, os, re
ids, outdir = sys.argv[1].split(","), sys.argv[2]
os.makedirs(outdir, exist_ok=True)
for i in ids:
    js = ('const b=penpot.currentPage.root.children.find(c=>c.name=="icon / tower / %s"); const d=await b.export({type:"png", scale:2}); '
          'let s=""; for(let k=0;k<d.length;k++) s+=String.fromCharCode(d[k]); return btoa(s);' % i)
    r = subprocess.run(["python3", "tools/agents/penpot_mcp.py", "call", "execute_code", json.dumps({"code": js})], capture_output=True, text=True, timeout=118)
    m = re.search(r'"result": "([A-Za-z0-9+/=]+)"', r.stdout)
    if not m: print(i, "FAILED", r.stdout[:200]); continue
    open(os.path.join(outdir, "icon_tw_%s.png" % i), "wb").write(base64.b64decode(m.group(1)))
    print(i, "ok")
