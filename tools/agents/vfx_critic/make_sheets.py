"""Paginated, uncropped GPU evidence from showcase index.json files.

Usage: python3 -I tools/agents/vfx_critic/make_sheets.py SHOTS_ROOT OUT_DIR
No filename age heuristics: every indexed shot appears exactly once in the manifest.
"""
import json
from pathlib import Path
import sys
from PIL import Image, ImageDraw, ImageOps


def collect_shots(root):
    root = Path(root).resolve()
    records = []
    seen = set()
    for index_path in sorted(root.rglob("index.json")):
        data = json.loads(index_path.read_text())
        for shot in data.get("shots", []):
            path = (index_path.parent / shot["file"]).resolve()
            if not path.is_relative_to(root):
                raise ValueError(f"Shot outside input directory: {path}")
            # Filtered capture runs can overlap; retain distinct cameras/ages and
            # deduplicate only the exact indexed file, never effect names.
            if path in seen:
                continue
            if not path.is_file():
                raise FileNotFoundError(path)
            seen.add(path)
            records.append(dict(shot, path=path, stage=str(index_path.parent.relative_to(root)) or "."))
    return records


def make_sheets(root, out, page_size=12):
    records = collect_shots(root)
    if not records:
        raise ValueError("No indexed GPU captures found")
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    groups = {}
    for record in records:
        groups.setdefault(record.get("group", "unknown"), []).append(record)
    manifest = []
    for group, shots in sorted(groups.items()):
        shots.sort(key=lambda s: (s["stage"], s.get("name", ""), s.get("camera", "close"), float(s.get("age", 0))))
        for start in range(0, len(shots), page_size):
            page = shots[start:start + page_size]
            tile_w, tile_h, label_h, cols = 640, 360, 48, 3
            sheet = Image.new("RGB", (cols * tile_w, ((len(page) + cols - 1) // cols) * (tile_h + label_h)), (12, 12, 16))
            draw = ImageDraw.Draw(sheet)
            name = f"{group}_{start // page_size + 1:03d}.jpg"
            for i, shot in enumerate(page):
                x, y = (i % cols) * tile_w, (i // cols) * (tile_h + label_h)
                with Image.open(shot["path"]) as source:
                    frame = ImageOps.contain(source.convert("RGB"), (tile_w, tile_h), Image.Resampling.LANCZOS)
                sheet.paste(frame, (x + (tile_w - frame.width) // 2, y + (tile_h - frame.height) // 2))
                age = f'{float(shot["age"]):.3f}s' if "age" in shot else "live"
                draw.text((x + 6, y + tile_h + 4), f'{shot["stage"]} / {group} / {shot.get("camera", "close")}', fill=(235, 235, 235))
                draw.text((x + 6, y + tile_h + 24), f'{shot.get("name", "")} / age {age}', fill=(235, 235, 235))
                manifest.append({"sheet": name, "tile": i, "source": str(shot["path"].relative_to(Path(root).resolve())),
                                 "stage": shot["stage"], "group": group, "name": shot.get("name"), "age": shot.get("age"), "camera": shot.get("camera", "close")})
            sheet.save(out / name, quality=90)
            print(name, len(page))
    (out / "manifest.json").write_text(json.dumps({"frames": len(records), "tiles": manifest}, indent=2) + "\n")
    return manifest


if __name__ == "__main__":
    make_sheets(sys.argv[1], sys.argv[2])
