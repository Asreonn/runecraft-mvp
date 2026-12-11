#!/usr/bin/env python3
"""Audit every hard-coded style literal in the current UI code (colours, font sizes, font kinds, sizes, margins,
durations) with file:line evidence. Output: docs/asset_factory/data/style_literals.json (+ a short stdout summary).
Evidence source for EXISTING_STYLE_ANALYSIS.md, COMPONENT_DUPLICATION.md and the primitive token layer."""
import json, re, sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
FILES = sorted(list((ROOT / "ui").glob("*.gd")) + [ROOT / "scripts" / f for f in (
    "vfx.gd", "structures.gd", "game.gd")] + list((ROOT / "scripts" / "vfx").glob("status_skin.gd")))
HEX = re.compile(r'Color\("(#[0-9A-Fa-f]{6,8})"(?:\s*,\s*([0-9.]+))?\)')
FLT = re.compile(r'Color\(\s*([0-9.]+)\s*,\s*([0-9.]+)\s*,\s*([0-9.]+)\s*(?:,\s*([0-9.]+))?\s*\)')
FSIZE = re.compile(r'"font_size"\s*,\s*(\d+)|\blabel\([^)]*?,\s*(\d+)\s*[,)]|font_size\s*[:=]\s*(\d+)')
FKIND = re.compile(r'font\("(head|body|bold|medium|story)"\)')
TWEEN = re.compile(r'tween_property\([^)]*?,\s*([0-9.]+)\s*\)')
CONST = re.compile(r'^const\s+([A-Z_][A-Z0-9_]*)\s*(?::=|:\s*\w+\s*=|=)\s*(.+)$')

def hexnorm(h, a=None):
    h = h.upper()
    if a is not None and len(h) == 7:
        h += "%02X" % round(float(a) * 255)
    return h

def main():
    colors, fsizes, fkinds, tweens = defaultdict(list), defaultdict(list), defaultdict(list), defaultdict(list)
    consts = []
    for f in FILES:
        if not f.exists():
            continue
        rel = str(f.relative_to(ROOT))
        for i, line in enumerate(f.read_text().splitlines(), 1):
            code = line.split("#", 1)[0] if not line.strip().startswith("##") else ""
            code = line if "Color(\"#" in line else code
            for m in HEX.finditer(code):
                colors[hexnorm(m.group(1), m.group(2))].append(f"{rel}:{i}")
            for m in FLT.finditer(code):
                r, g, b = (float(m.group(k)) for k in (1, 2, 3))
                if max(r, g, b) <= 1.0:
                    a = float(m.group(4)) if m.group(4) else 1.0
                    colors["#%02X%02X%02X%02X" % (round(r*255), round(g*255), round(b*255), round(a*255))
                           if a < 1 else "#%02X%02X%02X" % (round(r*255), round(g*255), round(b*255))].append(f"{rel}:{i}")
            for m in FSIZE.finditer(code):
                v = next(x for x in m.groups() if x)
                fsizes[int(v)].append(f"{rel}:{i}")
            for m in FKIND.finditer(code):
                fkinds[m.group(1)].append(f"{rel}:{i}")
            for m in TWEEN.finditer(code):
                tweens[float(m.group(1))].append(f"{rel}:{i}")
            m = CONST.match(line.strip())
            if m and ("Color" in m.group(2) or re.match(r"^-?[0-9.]+$", m.group(2).strip())):
                consts.append({"file": rel, "line": i, "name": m.group(1), "value": m.group(2).strip()[:120]})
    out = {
        "files_scanned": len(FILES),
        "colors": {k: {"count": len(v), "where": v[:12]} for k, v in sorted(colors.items(), key=lambda kv: -len(kv[1]))},
        "font_sizes": {str(k): {"count": len(v), "where": v[:12]} for k, v in sorted(fsizes.items())},
        "font_kinds": {k: len(v) for k, v in fkinds.items()},
        "tween_durations_s": {str(k): {"count": len(v), "where": v[:8]} for k, v in sorted(tweens.items())},
        "named_constants": consts,
        "per_file_color_literals": dict(sorted(Counter(w.split(":")[0] for v in colors.values() for w in v).items(),
                                                key=lambda kv: -kv[1])),
    }
    dst = ROOT / "docs/asset_factory/data/style_literals.json"
    dst.write_text(json.dumps(out, indent=1))
    print(f"{len(colors)} distinct colours in {sum(len(v) for v in colors.values())} literals; "
          f"{len(fsizes)} font sizes in {sum(len(v) for v in fsizes.values())} uses; {len(tweens)} tween durations; "
          f"{len(consts)} named style constants")
    print("top colours:", [(k, len(v)) for k, v in sorted(colors.items(), key=lambda kv: -len(kv[1]))[:25]])
    print("font sizes:", {k: len(v) for k, v in sorted(fsizes.items())})
    print("font kinds:", out["font_kinds"])
    print("tweens:", {k: len(v) for k, v in sorted(tweens.items())})
    print("files by colour literals:", list(out["per_file_color_literals"].items())[:15])

if __name__ == "__main__":
    main()
