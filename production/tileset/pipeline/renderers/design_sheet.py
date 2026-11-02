#!/usr/bin/env python3
"""Per-asset Godot renders + labelled design sheet / contact sheets.

  python production/tileset/pipeline/renderers/design_sheet.py

Every catalog asset (tone A + props) is placed alone on its own spaced plinth in
one Godot scene, captured individually (orthographic, 50 deg mid-top view,
yaw 45), then composed with PIL into design/tile_design_sheet.png and
previews/contact_sheets/*.png. Full-resolution originals stay in previews/individual/.
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import cli  # noqa: E402
import assemble  # noqa: E402

ROOT = cli.ROOT
IND = ROOT / "previews" / "individual"
SPACING = 4                       # cells between assets


def font(size):
    for f in ("/usr/share/fonts/TTF/DejaVuSans.ttf", "/usr/share/fonts/dejavu/DejaVuSans.ttf",
              "/usr/share/fonts/noto/NotoSans-Regular.ttf"):
        if Path(f).exists():
            return ImageFont.truetype(f, size)
    return ImageFont.load_default()


def main():
    entries = [e for e in cli.all_entries() if e["tone"] in ("a", None)]
    layout = {"name": "catalog", "size": [1, 1], "tile_world_units": 2.0, "voxel_world_units": cli.VOX_UNIT,
              "tiles": [], "props": [], "towers": []}
    shots = []
    IND.mkdir(parents=True, exist_ok=True)
    for i, e in enumerate(entries):
        gx, gy = (i % 8) * SPACING, (i // 8) * SPACING
        if e["kind"] == "tile":
            layout["tiles"].append({"glb": str(assemble.EXPORT / f"{e['id']}.glb"), "x": gx * 2.0, "z": -gy * 2.0,
                                    "rot_y_deg": 0, "id": e["id"]})
            px = 300
        else:
            layout["tiles"].append({"glb": str(assemble.EXPORT / "grass.glb"), "x": gx * 2.0, "z": -gy * 2.0,
                                    "rot_y_deg": 0, "id": "grass"})
            layout["props"].append({"glb": str(assemble.EXPORT / f"{e['id']}.glb"), "x": gx * 2.0, "z": -gy * 2.0,
                                    "y": 0.0, "rot_y_deg": 0, "id": e["id"]})
            px = 300
        for view, pitch, yaw, res in (("inspect", 50, 45, (640, 480)), ("top", 89.9, 0, (480, 480))):
            shots.append({"name": f"{e['id']}_{view}", "out": str(IND / f"{e['id']}_{view}.png"), "res": list(res),
                          "pitch": pitch, "yaw": yaw, "px_per_tile": px, "center": [gx, gy], "lighting": "balanced"})
        shots.append({"name": f"{e['id']}_game", "out": str(IND / f"{e['id']}_game80px.png"), "res": [200, 160],
                      "pitch": 50, "yaw": 45, "px_per_tile": 80, "center": [gx, gy], "lighting": "balanced"})
    gdir = cli.PROJECT / "docs" / "reports" / "tileset" / "godot"
    (cli.GEN / "assemblies" / "catalog.godot.json").write_text(json.dumps(layout, indent=1))
    (gdir / "catalog.shots.json").write_text(json.dumps(shots, indent=1))
    log = gdir / "catalog.capture.log"
    cmd = ["gamescope", "--backend", "headless", "-w", "640", "-h", "360", "--", "godot", "--path",
           str(cli.PROJECT), "res://tools/production_preview/tileset/preview.tscn", "--", "--layout", str(cli.GEN / "assemblies" / "catalog.godot.json"),
           "--shots", str(gdir / "catalog.shots.json"), "--log", str(log)]
    subprocess.run(cmd, capture_output=True, text=True, timeout=900)
    missing = [s["out"] for s in shots if not Path(s["out"]).exists()]
    print(f"{len(shots) - len(missing)}/{len(shots)} individual renders")
    compose(entries)


def label_lines(e):
    m = json.loads(cli.path_for(e).with_suffix(".json").read_text())
    dims = "x".join(map(str, m["dimensions_voxels"]))
    if e["kind"] == "tile":
        def bits(d):
            return "".join(k[0].upper() for k, v in d.items() if v) or "-"
        return [e["id"], f"{dims} vox | {e['family']}",
                f"land {bits(m['path_connections'])}", f"water {bits(m['water_connections'])}"]
    return [e["id"], f"{dims} vox | prop", m.get("placement", "")[:22]]


def compose(entries, cols=6):
    cw, ch = 400, 470
    fams = {}
    for e in entries:
        fams.setdefault(e["family"], []).append(e)
    f1, f2 = font(17), font(13)

    def sheet(items, title, out):
        rows = (len(items) + cols - 1) // cols
        im = Image.new("RGB", (cols * cw + 40, rows * ch + 90), (238, 240, 244))
        d = ImageDraw.Draw(im)
        d.text((24, 22), title, fill=(30, 34, 40), font=font(26))
        d.text((24, 56), "Godot 4.7.2 GL Compatibility render of exported GLB | ortho 50 deg, yaw 45 | balanced lighting | "
               "small image: true 80 px/tile game scale", fill=(90, 96, 105), font=f2)
        for i, e in enumerate(items):
            x, y = 20 + (i % cols) * cw, 90 + (i // cols) * ch
            p = IND / f"{e['id']}_inspect.png"
            if p.exists():
                im.paste(Image.open(p).convert("RGB").resize((cw - 16, (cw - 16) * 3 // 4)), (x, y))
            g = IND / f"{e['id']}_game80px.png"
            if g.exists():   # true game-scale crop (80 px per tile), below the inspection render
                im.paste(Image.open(g).convert("RGB"), (x + cw - 16 - 200, y + 294))
                d.text((x + cw - 16 - 200, y + 456), "80 px/tile", fill=(110, 116, 125), font=font(11))
            for j, line in enumerate(label_lines(e)):
                d.text((x + 4, y + 298 + j * 20), line, fill=(30, 34, 40) if j == 0 else (80, 86, 95), font=f1 if j == 0 else f2)
        im.save(out)
        return out

    cs = ROOT / "previews" / "contact_sheets"
    cs.mkdir(parents=True, exist_ok=True)
    for fam, items in fams.items():
        print("sheet", sheet(items, f"RuneCraft terrain v11 - {fam}", cs / f"{fam}_family.png").relative_to(ROOT))
    key = ["grass", "path_straight", "path_corner", "path_t", "path_cross", "path_end", "river_straight", "river_corner",
           "river_t", "bridge_crossing", "river_landing", "plateau_grass_l1", "stairs_stone", "deco_tree_box_big_warm", "deco_tree_box_big_cool",
           "deco_tree_cubes_a", "deco_tree_cubes_b_warm", "deco_tree_box_big", "deco_tree_box_side", "deco_rock_mountain_a",
           "deco_rock_mountain_b", "deco_rock_outcrop", "deco_bush_block_a", "deco_grass_tiny", "deco_flower_tiny_white", "deco_flower_clover_white", "deco_flower_clover_red", "deco_flower_clover_blue"]
    by = {e["id"]: e for e in entries}
    print("sheet", sheet([by[k] for k in key], "RuneCraft terrain - design sheet (strict grid, palette v2)",
                         ROOT / "design" / "tile_design_sheet.png").relative_to(ROOT))
    print("sheet", sheet(entries, "RuneCraft terrain v11 - full catalog (tone A)", cs / "full_catalog.png").relative_to(ROOT))


if __name__ == "__main__":
    if "--compose-only" in sys.argv:
        compose([e for e in cli.all_entries() if e["tone"] in ("a", None)])
    else:
        main()
