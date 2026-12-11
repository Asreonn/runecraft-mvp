#!/usr/bin/env python3
"""Build per-family VFX v3 review sheet:
  work/vfx_v3/sheets/<family>_v3.png
Layout:
  - Zoom 24 section + Zoom 8 section
  - Each ability (plus crit row where authored):
    [v2 peak frame if v2 has matching case] | G1 (0.07s, 0.18s, 0.37s) | G5 (0.07s, 0.18s, 0.37s)
Usage:
  python3 tools/vfx/build_family_sheet.py ice
  python3 tools/vfx/build_family_sheet.py fire --also-fire-sheets
"""
from __future__ import annotations

import argparse
import json
import pathlib
from PIL import Image, ImageDraw, ImageFont

REPO_DIR = pathlib.Path(__file__).resolve().parents[2]
WORK_DIR = REPO_DIR.parent
V2_ROOT = REPO_DIR / "tests/artifacts/vfx-v2-host/shots"
OUT_DIR = WORK_DIR / "sheets"
OUT_DIR.mkdir(parents=True, exist_ok=True)

FAMILY_ABILITIES = {
    "fire": ("fire", ["fire_hit", "burn", "fire_trail", "ember_splash", "heat_wave"]),
    "ice": ("ice", ["ice_hit", "chill", "freeze", "ice_shards", "frost_nova"]),
    "electric": ("electric", ["electric_hit", "chain", "conductive", "overload", "fork_arc"]),
    "poison": ("poison", ["poison_tick", "toxic_stack", "heal_suppression", "contagion", "resistant_toxin"]),
    "water": ("water", ["water_hit", "wet", "hydrostatic_head", "decompression", "pressure_wave"]),
    "stone": ("physical", ["stone_hit", "armor_shred", "fragments", "fracture_line", "concussion"]),
    "light": ("light", ["light_beam", "dazzle", "pierce", "prism", "illuminate"]),
    "blood": ("blood", ["bleed", "intensity", "open_wound", "rupture", "arterial_link"]),
    "meteor": ("impact", ["meteor_strike", "meteor_area", "meteor_fragments", "aftershock", "meteor_shower"]),
    "volcano": ("lava", ["lava_blob", "splash", "wide_eruption", "lava_pool", "heating_crater"]),
    "golem": ("physical", ["golem_punch", "stone_skin", "ground_slam", "intercept", "quake_step"]),
    "hive": ("physical", ["beetle_bite", "brood", "swarm_focus", "swarm_relay", "mother_hive"]),
    "mana": ("arcane", ["mana_siphon", "harvest", "mana_mark", "mana_echo", "crystallize"]),
    "wind": ("wind", ["wind_hit", "confluence", "countercurrent", "wind_tunnel", "vortex"]),
}

# Which ability rows correspond to an existing v2 shot case (when V2_ROOT/<el> exists)
V2_CASE_MAP = {
    ("fire_hit", "normal"): "hit_after",
    ("fire_hit", "crit"): "crit",
    ("heat_wave", "normal"): "area_g5",
    ("ice_hit", "normal"): "hit_after",
    ("ice_hit", "crit"): "crit",
    ("frost_nova", "normal"): "area_g5",
    ("electric_hit", "normal"): "hit_after",
    ("electric_hit", "crit"): "crit",
    ("overload", "normal"): "area_g5",
    ("poison_tick", "normal"): "hit_after",
    ("poison_tick", "crit"): "crit",
    ("resistant_toxin", "normal"): "area_g5",
    ("water_hit", "normal"): "hit_after",
    ("water_hit", "crit"): "crit",
    ("decompression", "normal"): "area_g5",
    ("light_beam", "normal"): "hit_after",
    ("light_beam", "crit"): "crit",
    ("illuminate", "normal"): "area_g5",
    ("open_wound", "normal"): "hit_after",
    ("open_wound", "crit"): "crit",
    ("rupture", "normal"): "area_g5",
    ("lava_blob", "normal"): "hit_after",
    ("lava_blob", "crit"): "crit",
    ("wide_eruption", "normal"): "area_g5",
    ("wind_hit", "normal"): "hit_after",
    ("wind_hit", "crit"): "crit",
    ("vortex", "normal"): "area_g5",
}


def load_font(size: int):
    for p in [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/TTF/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/noto/NotoSans-Bold.ttf",
    ]:
        if pathlib.Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def crop_center(im: Image.Image, crop_w: int, crop_h: int, out_w: int, out_h: int) -> Image.Image:
    w, h = im.size
    cx, cy = w // 2, h // 2
    x0 = max(0, cx - crop_w // 2)
    y0 = max(0, cy - crop_h // 2)
    cropped = im.crop((x0, y0, x0 + crop_w, y0 + crop_h))
    return cropped.resize((out_w, out_h), Image.Resampling.LANCZOS)


def draw_label(draw: ImageDraw.ImageDraw, x: int, y: int, text: str, font, color=(255, 255, 255), bg=(18, 22, 28)):
    bbox = draw.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    draw.rectangle([x, y, x + tw + 10, y + th + 6], fill=bg)
    draw.text((x + 5, y + 2), text, fill=color, font=font)


def build_sheet(family: str, shot_dir: pathlib.Path | None = None) -> pathlib.Path:
    if family not in FAMILY_ABILITIES:
        raise SystemExit(f"Unknown family: {family}")
    el, ab_ids = FAMILY_ABILITIES[family]
    styles = json.loads((REPO_DIR / "data/vfx_styles_v1.json").read_text())
    ab_table = styles.get("abilities", {})

    if shot_dir is None:
        shot_dir = REPO_DIR / f"tests/artifacts/vfx_v3_{family}/abilities"

    v2_dir = V2_ROOT / el
    has_v2_family = v2_dir.is_dir() and any(v2_dir.glob("*.png"))

    rows = []
    for ab in ab_ids:
        rows.append((ab, "normal"))
        if ab in ab_table and "crit" in ab_table[ab]:
            rows.append((ab, "crit"))

    ticks = [4, 11, 22]
    tile_w, tile_h = 300, 196
    pad = 8
    gap = 16
    header_h = 46
    section_h = 34
    cols_v3 = 6  # G1 (3) + G5 (3)
    v2_col_w = (tile_w + gap) if has_v2_family else 0

    total_w = pad * 2 + v2_col_w + cols_v3 * tile_w + (cols_v3 - 1) * pad + gap
    section_block_h = section_h + len(rows) * (tile_h + pad + 22)
    total_h = header_h + 2 * section_block_h + pad

    canvas = Image.new("RGB", (total_w, total_h), (18, 22, 28))
    draw = ImageDraw.Draw(canvas)
    f_title = load_font(21)
    f_sec = load_font(16)
    f_row = load_font(14)
    f_lbl = load_font(12)

    title_extra = " | Col 0 = v2 baseline" if has_v2_family else ""
    draw.text(
        (16, 11),
        f"RuneCraft VFX v3 — {family.upper()} ({el})  |  5 Abilities (G1 left, G5 right, 3 ticks){title_extra}",
        fill=(255, 220, 145),
        font=f_title,
    )

    y_cur = header_h
    for zoom, crop_wh in [(24.0, (540, 352)), (8.0, (1060, 692))]:
        draw.rectangle([0, y_cur, total_w, y_cur + section_h - 4], fill=(32, 38, 48))
        sec_txt = f"Zoom {int(zoom)}  |  " + ("v2 (col 0)  |  " if has_v2_family else "") + "G1 (0.07s, 0.18s, 0.37s)  vs  G5 (0.07s, 0.18s, 0.37s)"
        draw.text((16, y_cur + 7), sec_txt, fill=(220, 232, 248), font=f_sec)
        y_cur += section_h

        for ab, mode in rows:
            prefabs = ab_table.get(ab, {}).get("prefabs", [])
            ptag = f"  [{', '.join(prefabs[:2])}]" if prefabs else ""
            draw.text((pad, y_cur + 2), f"{ab} / {mode}{ptag}", fill=(255, 200, 120), font=f_row)
            y_cur += 22

            if has_v2_family:
                v2_case = V2_CASE_MAP.get((ab, mode))
                x_v2 = pad
                if v2_case and zoom == 24.0:
                    fp_v2 = v2_dir / f"{v2_case}_z24.0_f11.png"
                    if not fp_v2.exists():
                        fp_v2 = v2_dir / f"{v2_case}_z24.0_f04.png"
                    if fp_v2.exists():
                        im = crop_center(Image.open(fp_v2), crop_wh[0], crop_wh[1], tile_w, tile_h)
                        canvas.paste(im, (x_v2, y_cur))
                        draw_label(draw, x_v2 + 4, y_cur + 4, f"v2 {v2_case} z24", f_lbl, color=(155, 210, 255))
                    else:
                        draw.rectangle([x_v2, y_cur, x_v2 + tile_w, y_cur + tile_h], fill=(30, 34, 42))
                        draw_label(draw, x_v2 + 8, y_cur + 84, "v2 missing", f_lbl, color=(150, 160, 175))
                else:
                    draw.rectangle([x_v2, y_cur, x_v2 + tile_w, y_cur + tile_h], fill=(26, 30, 38))
                    note = "v2 z24 only" if v2_case else "new in v3 (no v2)"
                    draw_label(draw, x_v2 + 8, y_cur + 84, note, f_lbl, color=(140, 150, 165))

            for gi, grade in enumerate([1, 5]):
                for ti, tick in enumerate(ticks):
                    col = gi * 3 + ti
                    x = pad + v2_col_w + col * (tile_w + pad) + (gap if gi == 1 else 0)
                    fp = shot_dir / f"{ab}_g{grade}_{mode}_z{zoom}_f{tick:02d}.png"
                    if fp.exists():
                        im = crop_center(Image.open(fp), crop_wh[0], crop_wh[1], tile_w, tile_h)
                        canvas.paste(im, (x, y_cur))
                    else:
                        draw.rectangle([x, y_cur, x + tile_w, y_cur + tile_h], fill=(55, 22, 22))
                    draw_label(draw, x + 4, y_cur + 4, f"G{grade} {tick/60.0:.2f}s", f_lbl,
                               color=(235, 240, 250) if grade == 1 else (255, 220, 125))
            y_cur += tile_h + pad

    out_path = OUT_DIR / f"{family}_v3.png"
    canvas.save(out_path)
    print(f"Wrote {out_path} ({canvas.size[0]}x{canvas.size[1]})")
    return out_path


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("family")
    ap.add_argument("--shot-dir", type=pathlib.Path, default=None)
    args = ap.parse_args()
    build_sheet(args.family, args.shot_dir)


if __name__ == "__main__":
    main()
