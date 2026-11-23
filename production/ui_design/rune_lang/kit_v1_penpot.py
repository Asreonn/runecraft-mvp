#!/usr/bin/env python3
"""Emit the Penpot import scripts for the Rün Dili kit (kit_v1.py → manifest.json/sheets.json/screens.json).
    python3 production/ui_design/rune_lang/kit_v1_penpot.py KIT_DIR JS_DIR
Writes JS_DIR/helpers.js (storage.RK), JS_DIR/fam_<family>_<n>.js (≤ CHUNK components each: one family sheet board,
every component = a board with the svg art + editable texts t0.., registered as a Penpot component named by its id)
and JS_DIR/scr_<n>.js (screens assembled from component instances + art + texts). Run each with
    python3 tools/agents/penpot_mcp.py js FILE.js       (page "13 Rün Dili · Kit" must be the active page)."""
import hashlib
import json
import sys
from pathlib import Path

PAGE = "13 Rün Dili · Kit"
PAGE_SCREENS = "14 Rün Dili · Ekranlar"
SHEET_BG = {"vfx": "#1E1C22", "story": "#3A4A36"}
CHUNK = 12
HELPERS = r"""
const RK = {};
RK.page = () => penpot.currentPage;
RK.fonts = {};
RK.font = (head) => {
  const k = head ? "Cinzel" : "Open Sans";
  if (!RK.fonts[k]) RK.fonts[k] = penpot.fonts.findByName(k);
  return RK.fonts[k];
};
RK.upper = (s) => s.replace(/i/g, "İ").replace(/ı/g, "I").toUpperCase();
RK.text = (parent, t, cw, i) => {
  const head = t.font === "head";
  const tt = penpot.createText(t.s || " ");
  tt.name = "t" + i;
  parent.appendChild(tt);
  const f = RK.font(head);
  if (f) {
    const want = String(t.weight);
    const v = f.variants.find(x => String(x.fontWeight) === want && (x.fontStyle || "normal") === "normal")
      || f.variants.find(x => String(x.fontWeight) === "700") || f.variants[0];
    f.applyToText(tt, v);
  }
  tt.fontSize = String(t.size);
  tt.fills = [{fillColor: t.col.toUpperCase(), fillOpacity: 1}];
  tt.lineHeight = "1.2";
  if (t.fx === "lip" || t.fx === "groove")      // carved capitals: 1 px light lip / dark groove below (kit_v1 text_svg)
    tt.shadows = [{style: "drop-shadow", offsetX: 0, offsetY: 1, blur: 0, spread: 0, hidden: false,
                   color: {color: t.fx === "lip" ? "#FFFFFF" : "#000000", opacity: t.fx === "lip" ? 0.45 : 0.6}}];
  const top = t.y - 0.99 * t.size;
  let x0, w;
  if (t.anchor === "middle") { const half = Math.max(8, Math.min(t.x, cw - t.x)); x0 = t.x - half; w = 2 * half; tt.align = "center"; }
  else if (t.anchor === "end") { x0 = 0; w = t.x; tt.align = "right"; }
  else { x0 = t.x; w = Math.max(8, cw - t.x); tt.align = "left"; }
  tt.growType = "fixed";
  tt.resize(w, Math.ceil(t.size * 1.25));
  tt.x = parent.x + x0; tt.y = parent.y + top;
  return tt;
};
RK.sheet = (name, x, y, w, h, bg) => {
  let b = RK.page().root.children.find(c => c.name === name);
  if (!b) {
    b = penpot.createBoard(); b.name = name; RK.page().root.appendChild(b);
    b.x = x; b.y = y; b.resize(w, h); b.fills = [{fillColor: bg || "#5F7A55", fillOpacity: 1}];
  }
  return b;
};
RK.label = (sheet, str, x, y) => {
  const t = penpot.createText(str); t.name = "label"; sheet.appendChild(t);
  const f = RK.font(false); if (f) { const v = f.variants.find(x => String(x.fontWeight) === "600") || f.variants[0]; f.applyToText(t, v); }
  t.fontSize = "12"; t.fills = [{fillColor: "#E8F0DF", fillOpacity: 1}];
  t.x = sheet.x + x; t.y = sheet.y + y;
};
RK.comp = (sheet, c) => {
  const existing = sheet.children.find(k => k.name === c.id);
  if (existing) {          // re-sync: the main component keeps its id (instances follow); art + texts are rebuilt
    if (storage.RK_SIG && storage.RK_SIG[c.id] === c.sig) return {same: c.id};
    for (const k of [...existing.children]) k.remove();
    if (existing.width !== c.w || existing.height !== c.h) existing.resize(c.w, c.h);
    const g = penpot.createShapeFromSvg(c.svg); g.name = "art"; existing.appendChild(g); g.x = existing.x; g.y = existing.y;
    c.texts.forEach((t, i) => RK.text(existing, Object.assign({}, t, {s: t.font === "head" ? RK.upper(t.s) : t.s}), c.w, i));
    storage.RK_SIG = storage.RK_SIG || {}; storage.RK_SIG[c.id] = c.sig;
    return {synced: c.id};
  }
  const b = penpot.createBoard(); b.name = c.id; sheet.appendChild(b);
  b.x = sheet.x + c.x; b.y = sheet.y + c.y; b.resize(c.w, c.h); b.fills = []; b.clipContent = false;
  const g = penpot.createShapeFromSvg(c.svg);
  g.name = "art"; b.appendChild(g); g.x = b.x; g.y = b.y;
  c.texts.forEach((t, i) => RK.text(b, Object.assign({}, t, {s: t.font === "head" ? RK.upper(t.s) : t.s}), c.w, i));
  storage.RK_SIG = storage.RK_SIG || {}; storage.RK_SIG[c.id] = c.sig;
  const lc = penpot.library.local.createComponent([b]);
  // createComponent derives path + name from the board name ("rune / fam / name / state")
  RK.label(sheet, c.label, c.x + 4, c.y + c.h + 3);
  return {id: c.id, gx: Math.round(g.x - b.x), gy: Math.round(g.y - b.y), gw: Math.round(g.width), gh: Math.round(g.height)};
};
RK.findComp = (id) => penpot.library.local.components.find(k => (k.path ? k.path + " / " + k.name : k.name) === id);
storage.RK = RK;
return {page: penpot.currentPage.name, cinzel: !!RK.font(true), open: !!RK.font(false)};
"""


def main():
    kit, js = Path(sys.argv[1]), Path(sys.argv[2])
    js.mkdir(parents=True, exist_ok=True)
    man = json.loads((kit / "manifest.json").read_text())
    # optional 3rd arg: the manifest already in Penpot → only changed / new components are emitted (sync)
    prev = {}
    if len(sys.argv) > 3:
        prev = {m["id"]: m["svg"] + json.dumps(m["texts"]) for m in json.loads(Path(sys.argv[3]).read_text())}
    sheets = json.loads((kit / "sheets.json").read_text())
    (js / "helpers.js").write_text(HELPERS)
    # sheet origins on the page: two columns, packed by height
    origin, cols = {}, [0, 0]
    colx = [0, 1700]
    for sh in sheets:
        ci = 0 if cols[0] <= cols[1] else 1
        if sh["w"] > 1650:
            ci = 0
        origin[sh["family"]] = (colx[ci], cols[ci])
        cols[ci] += sh["h"] + 120
    files = []
    # round 7: a re-sync against the previous manifest also re-lays the page: every sheet board moves to its new origin
    # (moving a board moves its components), and every family whose component set changed gets a relayout script that
    # removes obsolete components (+ all sheet labels), moves the kept ones to their new sheet positions and relabels them;
    # the chunk scripts that follow create the new components (with labels) and re-sync the changed ones.
    if prev:
        prev_m = json.loads(Path(sys.argv[3]).read_text())
        moves = [dict(name="rune / " + sh["family"] + " (kit)", x=origin[sh["family"]][0], y=origin[sh["family"]][1], w=sh["w"], h=sh["h"])
                 for sh in sheets]
        code = (f"if (penpot.currentPage.name !== {json.dumps(PAGE)}) return {{error: 'wrong page ' + penpot.currentPage.name}};\n"
                f"const M = {json.dumps(moves, ensure_ascii=False)}; const done = [];\n"
                "for (const m of M) { const b = penpot.currentPage.root.children.find(c => c.name === m.name); if (!b) continue;\n"
                "  b.x = m.x; b.y = m.y; if (b.width < m.w || b.height < m.h) b.resize(Math.max(b.width, m.w), Math.max(b.height, m.h)); done.push(m.name); }\n"
                "return {moved: done};\n")
        (js / "relayout_00_sheets.js").write_text(code)
        files.append("relayout_00_sheets.js")
        new_ids = {m["id"] for m in man}
        for sh in sheets:
            fam = sh["family"]
            old_ids = {m["id"] for m in prev_m if m["family"] == fam}
            cur = [m for m in man if m["family"] == fam]
            if old_ids == {m["id"] for m in cur}:
                continue
            gone = sorted(i for i in old_ids if i not in new_ids)
            keep = [dict(id=m["id"], x=m["x"], y=m["y"], h=m["h"], label=m["label"]) for m in cur if m["id"] in old_ids]
            code = (f"if (penpot.currentPage.name !== {json.dumps(PAGE)}) return {{error: 'wrong page ' + penpot.currentPage.name}};\n"
                    "const RK = storage.RK; if (!RK) return {error: 'helpers not loaded'};\n"
                    f"const sheet = penpot.currentPage.root.children.find(c => c.name === {json.dumps('rune / ' + fam + ' (kit)')});\n"
                    "if (!sheet) return {error: 'no sheet'};\n"
                    f"const GONE = {json.dumps(gone, ensure_ascii=False)}; const KEEP = {json.dumps(keep, ensure_ascii=False)};\n"
                    "let removed = 0, moved = 0;\n"
                    "for (const k of [...sheet.children]) { if (k.name === 'label' || GONE.includes(k.name)) { k.remove(); removed++; } }\n"
                    f"if (sheet.width < {sh['w']} || sheet.height < {sh['h']}) sheet.resize(Math.max(sheet.width, {sh['w']}), Math.max(sheet.height, {sh['h']}));\n"
                    "for (const c of KEEP) { const b = sheet.children.find(k => k.name === c.id); if (!b) continue;\n"
                    "  b.x = sheet.x + c.x; b.y = sheet.y + c.y; moved++; RK.label(sheet, c.label, c.x + 4, c.y + c.h + 3); }\n"
                    "return {family: sheet.name, removed, moved};\n")
            f = js / f"relayout_{fam}.js"
            f.write_text(code)
            files.append(f.name)
    for sh in sheets:
        fam = sh["family"]
        comps = [m for m in man if m["family"] == fam]
        ox, oy = origin[fam]
        for n in range(0, len(comps), CHUNK):
            chunk = comps[n:n + CHUNK]
            data = [dict(id=m["id"], w=m["w"], h=m["h"], x=m["x"], y=m["y"], svg=m["svg"], texts=m["texts"], label=m["label"],
                         sig=hashlib.sha1((m["svg"] + json.dumps(m["texts"])).encode()).hexdigest()[:12])
                    for m in chunk if m["id"] not in prev or prev[m["id"]] != m["svg"] + json.dumps(m["texts"])]
            if not data:
                continue
            code = (f"if (penpot.currentPage.name !== {json.dumps(PAGE)}) return {{error: 'wrong page ' + penpot.currentPage.name}};\n"
                    f"const RK = storage.RK; if (!RK) return {{error: 'helpers not loaded'}};\n"
                    f"const sheet = RK.sheet({json.dumps('rune / ' + fam + ' (kit)')}, {ox}, {oy}, {sh['w']}, {sh['h']}, {json.dumps(SHEET_BG.get(fam, '#5F7A55'))});\n"
                    + (f"if (!sheet.children.find(c => c.name === 'title')) {{ const t = RK.text(sheet, {json.dumps(dict(x=24, y=40, s='RÜN DİLİ · ' + fam.upper(), size=24, col='#ECE6D6', font='head', weight=800, anchor='start'))}, {sh['w']}, 0); t.name = 'title'; }}\n" if n == 0 else "")
                    + f"const data = {json.dumps(data, ensure_ascii=False)};\n"
                    "return data.map(c => RK.comp(sheet, c));\n")
            f = js / f"fam_{fam}_{n // CHUNK:02d}.js"
            f.write_text(code)
            files.append(f.name)
    scr = json.loads((kit / "screens.json").read_text())
    y0, x, rowh = 0, 0, 0
    for i, S in enumerate(scr):
        if x + S["w"] > 5200:
            x, y0, rowh = 0, y0 + rowh + 160, 0
        rowh = max(rowh, S["h"])
        # ROUND_6: merge consecutive art runs into one svg (same z-order, far fewer Penpot shapes per board)
        els = []
        for e in S["els"]:
            if e["k"] == "art" and els and els[-1]["k"] == "art":
                els[-1] = dict(k="art", svg=els[-1]["svg"] + e["svg"])
            else:
                els.append(e)
        S = dict(S, els=els)
        code = (f"if (penpot.currentPage.name !== {json.dumps(PAGE_SCREENS)}) return {{error: 'wrong page ' + penpot.currentPage.name}};\n"
                "const RK = storage.RK;\n"
                f"const S = {json.dumps(S, ensure_ascii=False)};\n"
                f"let b = RK.page().root.children.find(c => c.name === S.name); if (b) b.remove();\n"
                f"b = penpot.createBoard(); b.name = S.name; RK.page().root.appendChild(b); b.x = {x}; b.y = {y0}; b.resize(S.w, S.h);\n"
                "b.fills = [{fillColor: '#5F7A55', fillOpacity: 1}];\n"
                "const miss = []; let ti = 0, ai = 0;\n"
                "for (const e of S.els) {\n"
                "  if (e.k === 'art') { const g = penpot.createShapeFromSvg(`<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"${S.w}\" height=\"${S.h}\" viewBox=\"0 0 ${S.w} ${S.h}\"><rect width=\"${S.w}\" height=\"${S.h}\" fill=\"#000000\" fill-opacity=\"0\"/>${e.svg}</svg>`); g.name = 'art ' + (ai++); b.appendChild(g); g.x = b.x; g.y = b.y; }\n"
                "  else if (e.k === 'inst') { const lc = RK.findComp(e.id); if (!lc) { miss.push(e.id); continue; }\n"
                "    const i = lc.instance(); b.appendChild(i); i.x = b.x + e.x; i.y = b.y + e.y;\n"
                "    for (const [k, v] of Object.entries(e.over)) { const t = penpotUtils.findShape(s => s.name === 't' + k && s.type === 'text', i); if (t) t.characters = (t.fontFamily === 'Cinzel') ? RK.upper(v) : v; }\n"
                "  } else { RK.text(b, Object.assign({}, e.t), S.w, 'x' + (ti++)); }\n"
                "}\n"
                "return {screen: S.name, missing: miss};\n")
        f = js / f"scr_{i}.js"
        f.write_text(code)
        files.append(f.name)
        x += S["w"] + 120
    print("\n".join(files))


if __name__ == "__main__":
    main()
