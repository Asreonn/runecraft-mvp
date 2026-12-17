#!/usr/bin/env python3
"""Contact sheets for tools/duet_render (Claude, 2026-12-18).

  python3 tools/duet_render/sheet.py DIR

DIR/sheets/<biome>_<seed>.jpg: every shot of one map in a 3-column grid with labels.
DIR/sheets/compare_<biome>_<seed>.jpg: old models (DIR/old) left, Duet right, one row per shot (when DIR/old has it).
"""
import collections, pathlib, re, sys
from PIL import Image, ImageDraw

ORDER = ["far", "overview", "castle", "spawn", "path", "bridge", "plateau", "mountain", "forest",
         "battle", "battle_close", "towers"]


def shots(d: pathlib.Path):
    maps = collections.defaultdict(dict)
    for f in d.glob("*.png"):
        m = re.match(r"([a-z]+)_(\d+)_(.+)\.png$", f.name)
        if m:
            maps[(m[1], m[2])][m[3]] = f
    return maps


def key(name):
    return (ORDER.index(name) if name in ORDER else len(ORDER), name)


def label(im, text):
    dr = ImageDraw.Draw(im)
    dr.rectangle([0, 0, 8 + 7 * len(text), 18], fill=(0, 0, 0))
    dr.text((4, 3), text, fill=(255, 255, 255))


def main():
    d = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "tests/artifacts/duet_render")
    out = d / "sheets"
    out.mkdir(parents=True, exist_ok=True)
    new, old = shots(d), shots(d / "old")
    w, h = 640, 360
    for (b, s), m in sorted(new.items()):
        names = sorted(m, key=key)
        sheet = Image.new("RGB", (w * 3, h * ((len(names) + 2) // 3)))
        for i, n in enumerate(names):
            im = Image.open(m[n]).convert("RGB").resize((w, h))
            label(im, f"{b} {s} {n}")
            sheet.paste(im, ((i % 3) * w, (i // 3) * h))
        sheet.save(out / f"{b}_{s}.jpg", quality=86)
        if (b, s) in old:
            o = old[(b, s)]
            both = [n for n in names if n in o]
            cmp = Image.new("RGB", (w * 2, h * len(both)))
            for i, n in enumerate(both):
                a = Image.open(o[n]).convert("RGB").resize((w, h)); label(a, f"{b} {n} old")
                c = Image.open(m[n]).convert("RGB").resize((w, h)); label(c, f"{b} {n} Duet")
                cmp.paste(a, (0, i * h)); cmp.paste(c, (w, i * h))
            cmp.save(out / f"compare_{b}_{s}.jpg", quality=86)
    print("sheets:", out)


if __name__ == "__main__":
    main()
