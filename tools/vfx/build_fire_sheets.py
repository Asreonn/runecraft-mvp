#!/usr/bin/env python3
"""Build Fire v3 review sheets:
  1) work/vfx_v3/sheets/fire_abilities_v3.png  — all 5 Fire abilities (G1 left, G5 right, 3 ticks, zoom 24 & 8)
  2) work/vfx_v3/sheets/fire_v3_vs_v2.png      — direct side-by-side comparison (v2 left vs v3 right, same case/time)
"""
from __future__ import annotations

import pathlib
from PIL import Image, ImageDraw, ImageFont

WORK_DIR = pathlib.Path("/home/asreonn/uwu/Scripts/games/godot/project-TD/work/vfx_v3")
REPO_DIR = WORK_DIR / "repo"
V2_DIR = REPO_DIR / "tests/artifacts/vfx-v2-host/shots/fire"
V3_EL_DIR = REPO_DIR / "tests/artifacts/vfx_v3/fire"
V3_AB_DIR = REPO_DIR / "tests/artifacts/vfx_v3_abilities/abilities"
OUT_DIR = WORK_DIR / "sheets"
OUT_DIR.mkdir(parents=True, exist_ok=True)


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


def build_abilities_sheet():
    rows = [
        ("fire_hit", "normal"),
        ("fire_hit", "crit"),
        ("burn", "normal"),
        ("fire_trail", "normal"),
        ("ember_splash", "normal"),
        ("ember_splash", "crit"),
        ("heat_wave", "normal"),
        ("heat_wave", "crit"),
    ]
    ticks = [4, 11, 22]
    tile_w, tile_h = 340, 220
    pad = 8
    header_h = 44
    section_h = 34
    cols = 6  # G1 f04, f11, f22 | G5 f04, f11, f22

    total_w = pad + cols * (tile_w + pad)
    section_block_h = section_h + len(rows) * (tile_h + pad + 22)
    total_h = header_h + 2 * section_block_h + pad

    canvas = Image.new("RGB", (total_w, total_h), (20, 24, 30))
    draw = ImageDraw.Draw(canvas)
    f_title = load_font(22)
    f_sec = load_font(17)
    f_row = load_font(14)
    f_lbl = load_font(12)

    draw.text((16, 10), "RuneCraft VFX v3 — Fire Abilities (Gatekeeper 3D Mesh + MV Flipbook + Vertex Offset + APB)", fill=(255, 210, 130), font=f_title)

    y_cur = header_h
    for zoom, crop_wh in [(24.0, (560, 360)), (8.0, (1100, 710))]:
        draw.rectangle([0, y_cur, total_w, y_cur + section_h - 4], fill=(32, 38, 48))
        draw.text((16, y_cur + 6), f"Zoom {int(zoom)}  |  G1 (left 3 frames: 0.07s, 0.18s, 0.37s)  vs  G5 (right 3 frames: 0.07s, 0.18s, 0.37s)", fill=(220, 230, 245), font=f_sec)
        y_cur += section_h

        for ab, mode in rows:
            draw.text((pad, y_cur + 2), f"{ab} / {mode}", fill=(255, 195, 110), font=f_row)
            y_cur += 22
            for gi, grade in enumerate([1, 5]):
                for ti, tick in enumerate(ticks):
                    col = gi * 3 + ti
                    x = pad + col * (tile_w + pad)
                    fp = V3_AB_DIR / f"{ab}_g{grade}_{mode}_z{zoom}_f{tick:02d}.png"
                    if fp.exists():
                        im = crop_center(Image.open(fp), crop_wh[0], crop_wh[1], tile_w, tile_h)
                        canvas.paste(im, (x, y_cur))
                    else:
                        draw.rectangle([x, y_cur, x + tile_w, y_cur + tile_h], fill=(50, 20, 20))
                    t_s = tick / 60.0
                    draw_label(draw, x + 4, y_cur + 4, f"G{grade} {t_s:.2f}s", f_lbl)
            y_cur += tile_h + pad

    out_path = OUT_DIR / "fire_abilities_v3.png"
    canvas.save(out_path)
    print(f"Wrote {out_path} ({canvas.size[0]}x{canvas.size[1]})")


def build_v3_vs_v2_sheet():
    # Direct comparison: v2 left vs v3 right at same case & tick (zoom 24, matching vfx-v2-host)
    # Plus zoom 8 v3 showcase of the same cases + 5 Fire abilities summary at the bottom!
    v2_cases = [
        ("hit_after", "Fire Hit (normal)"),
        ("crit", "Fire Hit (crit)"),
        ("area_g1", "Fire Area G1 (heat_wave G1)"),
        ("area_g5", "Fire Area G5 (heat_wave G5)"),
        ("death_normal", "Death Normal"),
        ("spawn_boss", "Spawn Boss"),
    ]
    ticks = [4, 11, 22]
    tile_w, tile_h = 340, 220
    pad = 8
    gap = 18
    header_h = 50
    cols = 6  # v2 f04, f11, f22 | v3 f04, f11, f22

    # Check if V3_EL_DIR has files
    if not any(V3_EL_DIR.glob("*.png")):
        print("Skipping fire_v3_vs_v2.png (no V3 element captures yet)")
        return

    # Section 1: Zoom 24 v2 (left) vs v3 (right)
    # Section 2: Zoom 8 v3 (left: G1 abilities / right: G5 abilities for the 5 Fire abilities at peak tick f11 & f04)
    ab_rows = [
        ("fire_hit", "normal", "fire_hit (normal)"),
        ("fire_hit", "crit", "fire_hit (crit)"),
        ("burn", "normal", "burn (MV torch mantle)"),
        ("fire_trail", "normal", "fire_trail (MV road strip)"),
        ("ember_splash", "normal", "ember_splash (3D arcing droplets)"),
        ("heat_wave", "normal", "heat_wave (Echo_Pulse 3D rings)"),
    ]

    total_w = pad * 2 + cols * tile_w + (cols - 1) * pad + gap
    h_sec1 = 36 + len(v2_cases) * (tile_h + pad + 24)
    h_sec2 = 36 + len(ab_rows) * (tile_h + pad + 24)
    total_h = header_h + h_sec1 + h_sec2 + pad

    canvas = Image.new("RGB", (total_w, total_h), (18, 22, 28))
    draw = ImageDraw.Draw(canvas)
    f_title = load_font(22)
    f_sec = load_font(17)
    f_row = load_font(14)
    f_lbl = load_font(12)

    draw.text((16, 12), "RuneCraft VFX v3 vs v2 — Fire Direct Comparison (v2 LEFT vs v3 RIGHT, same case/time) + 5 Fire Abilities", fill=(255, 215, 130), font=f_title)

    y_cur = header_h
    draw.rectangle([0, y_cur, total_w, y_cur + 32], fill=(32, 38, 48))
    draw.text((16, y_cur + 6), "SECTION 1: Direct v2 vs v3 at Game Zoom 24  |  LEFT = v2 (tests/artifacts/vfx-v2-host)   |   RIGHT = v3 (Gatekeeper 3D)", fill=(220, 235, 250), font=f_sec)
    y_cur += 36

    for case, label in v2_cases:
        draw.text((pad, y_cur + 2), f"{label}  [{case}]", fill=(255, 195, 110), font=f_row)
        y_cur += 24
        for side, src_dir, tag in [(0, V2_DIR, "v2"), (1, V3_EL_DIR, "v3")]:
            for ti, tick in enumerate(ticks):
                col = side * 3 + ti
                x = pad + col * (tile_w + pad) + (gap if side == 1 else 0)
                fp = src_dir / f"{case}_z24.0_f{tick:02d}.png"
                if fp.exists():
                    im = crop_center(Image.open(fp), 520, 340, tile_w, tile_h)
                    canvas.paste(im, (x, y_cur))
                else:
                    draw.rectangle([x, y_cur, x + tile_w, y_cur + tile_h], fill=(45, 25, 25))
                draw_label(draw, x + 4, y_cur + 4, f"{tag.upper()} z24 {tick/60.0:.2f}s", f_lbl,
                           color=(170, 210, 255) if tag == "v2" else (255, 220, 120))
        y_cur += tile_h + pad

    draw.rectangle([0, y_cur, total_w, y_cur + 32], fill=(32, 38, 48))
    draw.text((16, y_cur + 6), "SECTION 2: All 5 Fire Abilities (v3, Zoom 8 close-up)  |  LEFT = G1 (0.07s, 0.18s, 0.37s)   |   RIGHT = G5 (0.07s, 0.18s, 0.37s)", fill=(220, 235, 250), font=f_sec)
    y_cur += 36

    for ab, mode, label in ab_rows:
        draw.text((pad, y_cur + 2), label, fill=(255, 195, 110), font=f_row)
        y_cur += 24
        for side, grade in [(0, 1), (1, 5)]:
            for ti, tick in enumerate(ticks):
                col = side * 3 + ti
                x = pad + col * (tile_w + pad) + (gap if side == 1 else 0)
                fp = V3_AB_DIR / f"{ab}_g{grade}_{mode}_z8.0_f{tick:02d}.png"
                if fp.exists():
                    im = crop_center(Image.open(fp), 1080, 700, tile_w, tile_h)
                    canvas.paste(im, (x, y_cur))
                else:
                    draw.rectangle([x, y_cur, x + tile_w, y_cur + tile_h], fill=(45, 25, 25))
                draw_label(draw, x + 4, y_cur + 4, f"G{grade} z8 {tick/60.0:.2f}s", f_lbl)
        y_cur += tile_h + pad

    out_path = OUT_DIR / "fire_v3_vs_v2.png"
    canvas.save(out_path)
    print(f"Wrote {out_path} ({canvas.size[0]}x{canvas.size[1]})")


if __name__ == "__main__":
    build_abilities_sheet()
    build_v3_vs_v2_sheet()
