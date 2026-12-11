#!/usr/bin/env python3
"""Rune Language UI kit → game textures (2026-11-20, handoff to Argon: work/vn3_ui_redesign/ARGON_TASK.md).

    python3 tools/ui/rune_kit_export.py batches   # names.json + export batch JS files (25 boards each)
    python3 tools/ui/rune_kit_export.py pull      # copy the newest Penpot media 'rune__<slug>' into assets/ui/rune/
    python3 tools/ui/rune_kit_export.py verify    # every kit state present at exactly 2x canvas size

Source of truth: work/vn3_ui_redesign/kit7/manifest.json (438 states). Penpot board name = manifest `id`
("rune / <family> / <name>[ / <state>]") on page "13 Rün Dili · Kit". Output name = slug (ASCII, lower case, '__' between parts).
"""
import hashlib
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
KIT = ROOT / "work/vn3_ui_redesign/kit7/manifest.json"
OUT = ROOT / "work/vn3_ui_redesign/handoff"
ASSETS = ROOT / "assets/ui/rune"
TR = str.maketrans({"ç": "c", "ğ": "g", "ı": "i", "ö": "o", "ş": "s", "ü": "u", "Ç": "c", "Ğ": "g", "İ": "i", "Ö": "o",
                    "Ş": "s", "Ü": "u"})
PAGE = "13 Rün Dili · Kit"


def slug_part(s: str) -> str:
    s = s.translate(TR).lower()
    out = "".join(ch if ch.isalnum() or ch == "-" else "_" for ch in s)
    while "__" in out:
        out = out.replace("__", "_")
    return out.strip("_")


def entries():
    rows = []
    for c in json.loads(KIT.read_text()):
        board = c["id"]                                    # already "rune / <family> / <name>[ / <state>]"
        parts = [c["family"], c["name"]] + ([c["state"]] if c["state"] else [])
        rows.append({"board": board, "slug": "__".join(slug_part(p) for p in parts), "w": c["w"], "h": c["h"],
                     "pad": c.get("pad", 8), "slice": c.get("slice")})
    slugs = [r["slug"] for r in rows]
    assert len(set(slugs)) == len(slugs), "duplicate slug"
    return rows


JS_BODY = r"""
const page = penpotUtils.getPages().find(p => p.name === PAGE);
if (!page) throw new Error('Sayfa yok: ' + PAGE);
if (penpot.currentPage.name !== PAGE) {
  penpot.openPage(page.id);
  await new Promise(r => setTimeout(r, 3000));          // openPage is asynchronous
}
if (penpot.currentPage.name !== PAGE) throw new Error('page did not open: ' + penpot.currentPage.name);
const all = penpot.currentPage.findShapes({type: 'board'});
const exports = [], errors = [];
for (const [boardName, slug] of Object.entries(MAP)) {
  const hits = all.filter(b => b.name === boardName);
  if (hits.length !== 1) { errors.push({board: boardName, error: 'found ' + hits.length}); continue; }
  try {
    const bytes = await hits[0].export({type: 'png', scale: 2});
    if (!bytes || !bytes.length) throw new Error('empty export');
    const media = await penpot.uploadMediaData('rune__' + slug, bytes, 'image/png');
    exports.push({slug, image_id: media.id, size: [hits[0].width * 2, hits[0].height * 2], bytes: bytes.length});
  } catch (e) { errors.push({board: boardName, error: String(e)}); }
}
return {exports: exports.length, errors};
"""


def batches():
    rows = entries()
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "names.json").write_text(json.dumps(rows, ensure_ascii=False, indent=1))
    bdir = OUT / "export"
    bdir.mkdir(exist_ok=True)
    for old in bdir.glob("batch_*.js"):
        old.unlink()
    n = 0
    for i in range(0, len(rows), 25):
        chunk = {r["board"]: r["slug"] for r in rows[i:i + 25]}
        js = f"const PAGE = {json.dumps(PAGE, ensure_ascii=False)};\nconst MAP = {json.dumps(chunk, ensure_ascii=False)};\n" + JS_BODY
        (bdir / f"batch_{n:02d}.js").write_text(js)
        n += 1
    print(f"{len(rows)} states, {n} batches in {bdir.relative_to(ROOT)}")


def pull():
    rows = entries()
    ASSETS.mkdir(parents=True, exist_ok=True)
    receipts, missing = [], []
    for r in rows:
        name = "rune__" + r["slug"]
        media = subprocess.check_output(["docker", "exec", "penpot-penpot-postgres-1", "psql", "-U", "penpot", "-d", "penpot",
                                          "-At", "-c", f"select media_id from file_media_object where name = '{name}' "
                                          "order by created_at desc limit 1"], text=True).strip()
        if not media:
            missing.append(r["slug"])
            continue
        key = media.replace("-", "")
        target = ASSETS / (r["slug"] + ".png")
        subprocess.run(["docker", "cp", "-q", f"penpot-penpot-backend-1:/opt/data/assets/{key[:2]}/{key[2:4]}/{key[4:]}",
                        str(target)], check=True)
        receipts.append({"output": str(target.relative_to(ROOT)), "media": name, "media_id": media,
                         "sha256": hashlib.sha256(target.read_bytes()).hexdigest()})
    (ASSETS / "receipt.json").write_text(json.dumps(receipts, indent=1))
    print(f"pulled {len(receipts)}, missing {len(missing)} {missing[:10]}")
    sys.exit(1 if missing else 0)


def verify():
    from PIL import Image
    bad = []
    for r in entries():
        p = ASSETS / (r["slug"] + ".png")
        if not p.exists():
            bad.append((r["slug"], "missing"))
            continue
        size = Image.open(p).size
        if size != (r["w"] * 2, r["h"] * 2):
            bad.append((r["slug"], size, (r["w"] * 2, r["h"] * 2)))
    print(f"verify: {len(entries()) - len(bad)}/{len(entries())} ok", bad[:10])
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    {"batches": batches, "pull": pull, "verify": verify}[sys.argv[1]]()
