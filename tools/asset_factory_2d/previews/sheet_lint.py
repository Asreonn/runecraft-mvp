#!/usr/bin/env python3
"""Objective layout lint for a generated review sheet (SVG): text sizes, measured text boxes, overlaps, off-section
text, left-edge alignment clusters. Writes a compact JSON dump usable by text-only reviewers.

    python3 tools/asset_factory_2d/previews/sheet_lint.py SHEET.svg sheet_meta.json OUT.json [--min-text 24]
"""
import html
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from design_sheet import measure  # noqa: E402  (same font files as the renderer)

TEXT = re.compile(r'<text x="([-0-9.]+)" y="([-0-9.]+)" font-family="([^"]+)" font-size="([0-9.]+)" font-weight="(\d+)" '
                  r'text-anchor="(\w+)"(?: letter-spacing="([-0-9.]+)")?[^>]*>(.*?)</text>', re.S)


def main(argv):
    svg, meta, out = Path(argv[0]), json.loads(Path(argv[1]).read_text()), Path(argv[2])
    min_text = float(argv[argv.index("--min-text") + 1]) if "--min-text" in argv else 24.0
    secs = meta["sections"]
    items = []
    for m in TEXT.finditer(svg.read_text()):
        x, y, fam, size, wt, anchor, ls, txt = m.groups()
        txt = html.unescape(txt)
        x, y, size, wt = float(x), float(y), float(size), int(wt)
        w = measure(txt, fam, wt, size) + (float(ls or 0) * max(0, len(txt) - 1))
        x0 = x - w / 2 if anchor == "middle" else (x - w if anchor == "end" else x)
        box = [round(x0), round(y - size * 0.8), round(x0 + w), round(y + size * 0.25)]
        sec = next((s["n"] for s in secs if s["x"] <= x0 <= s["x"] + s["w"] and s["y"] <= y <= s["y"] + s["h"]), 0)
        items.append({"s": sec, "t": txt[:60], "size": size, "font": fam, "box": box})
    # overlaps (text vs text, same section)
    by = defaultdict(list)
    for i, it in enumerate(items):
        by[it["s"]].append(i)
    overlaps = []
    for s, idx in by.items():
        for a in range(len(idx)):
            A = items[idx[a]]["box"]
            for b in range(a + 1, len(idx)):
                B = items[idx[b]]["box"]
                ix = min(A[2], B[2]) - max(A[0], B[0])
                iy = min(A[3], B[3]) - max(A[1], B[1])
                if ix > 2 and iy > 2 and items[idx[a]]["t"] != items[idx[b]]["t"]:   # same text = intentional outline/shadow copy
                    overlaps.append({"section": s, "a": items[idx[a]]["t"], "b": items[idx[b]]["t"], "overlap_px": [ix, iy]})
    # escapes: text box leaving its section
    escapes = []
    for it in items:
        s = next((x for x in secs if x["n"] == it["s"]), None)
        if s and (it["box"][2] > s["x"] + s["w"] or it["box"][0] < s["x"]):
            escapes.append({"section": it["s"], "t": it["t"], "box": it["box"], "section_right": s["x"] + s["w"]})
    small = [it for it in items if it["size"] < min_text]
    sizes = Counter(it["size"] for it in items)
    lefts = defaultdict(Counter)
    for it in items:
        lefts[it["s"]][it["box"][0] // 4 * 4] += 1
    report = {
        "canvas": [meta["width"], meta["height"]], "sections": [{k: s[k] for k in ("n", "title", "x", "y", "w", "h")} for s in secs],
        "text_items": len(items), "min_text_rule_px": min_text,
        "font_size_histogram": dict(sorted(sizes.items())),
        "text_below_min": {"count": len(small), "by_section": dict(Counter(it["s"] for it in small))},
        "overlaps": overlaps[:80], "overlap_count": len(overlaps),
        "escapes": escapes[:40], "escape_count": len(escapes),
        "left_edges_top": {s: c.most_common(6) for s, c in lefts.items()},
        "items_by_section": {s: [items[i] for i in idx][:70] for s, idx in by.items()},
    }
    out.write_text(json.dumps(report, ensure_ascii=False))
    print(f"{len(items)} texts · below {min_text}px: {len(small)} · overlaps: {len(overlaps)} · escapes: {len(escapes)}")


if __name__ == "__main__":
    main(sys.argv[1:])
