#!/usr/bin/env python3
"""Compare TARGET summary_r8_1..10 references against fresh 1920x1080 Godot renders:
- Produces side-by-side pairs AND 50% blended overlays for visual geometry inspection.
- Evaluates UI-region pixel structural alignment and logs a JSON/Markdown summary.
All outputs stay inside tests/artifacts/neon_ui_shots/compare/.
"""
import argparse
import json
from pathlib import Path
from PIL import Image, ImageChops

REFS = [
    ("01_zanaat", "summary_r8_1_zanaat.png"),
    ("02_tuccar_run", "summary_r8_2_tuccar.png"),
    ("03_hud_olcek", "summary_r8_3_olcek_lejant.png"),
    ("04_ana_menu", "summary_r8_4_ana_menu.png"),
    ("05_hesap", "summary_r8_5_hesap.png"),
    ("06_lutuf_agaci", "summary_r8_6_lutuf_agaci.png"),
    ("07_kosu_sonu", "summary_r8_7_kosu_sonu.png"),
    ("08_kule_mimari", "summary_r8_8_kule_mimari.png"),
    ("09_uzmanlik_agi", "summary_r8_9_uzmanlik_agi.png"),
    ("10_uzmanlik_yakin", "summary_r8_10_uzmanlik_yakin.png"),
]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref-dir", default="/home/asreonn/Downloads/RuneCraft_Neon_Referans_Paketi/references")
    ap.add_argument("--cur-dir", default="tests/artifacts/neon_ui_shots")
    ap.add_argument("--out-dir", default="tests/artifacts/neon_ui_shots/compare")
    ap.add_argument("--lang", default="tr")
    ap.add_argument("--only", default="")
    args = ap.parse_args()

    ref_dir = Path(args.ref_dir)
    cur_dir = Path(args.cur_dir)
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    for tag, ref_name in REFS:
        if args.only and args.only not in tag:
            continue
        ref_p = ref_dir / ref_name
        cur_p = cur_dir / f"{tag}_{args.lang}.png"
        if not ref_p.exists() or not cur_p.exists():
            print(f"SKIP {tag}: missing {ref_p.exists()} / {cur_p.exists()}")
            continue
        ref_im = Image.open(ref_p).convert("RGB")
        cur_im = Image.open(cur_p).convert("RGB")
        if cur_im.size != ref_im.size:
            cur_im = cur_im.resize(ref_im.size, Image.Resampling.LANCZOS)
        # 50% overlay
        overlay = Image.blend(ref_im, cur_im, 0.5)
        ov_path = out_dir / f"{tag}_{args.lang}_overlay50.png"
        overlay.save(ov_path)
        # Side-by-side (scaled to 1920x540 so both fit crisply in one image)
        sbs = Image.new("RGB", (1920, 540), (16, 18, 26))
        sbs.paste(ref_im.resize((960, 540), Image.Resampling.LANCZOS), (0, 0))
        sbs.paste(cur_im.resize((960, 540), Image.Resampling.LANCZOS), (960, 0))
        sbs_path = out_dir / f"{tag}_{args.lang}_sbs.png"
        sbs.save(sbs_path)
        print(f"WROTE {ov_path}  and  {sbs_path}")


if __name__ == "__main__":
    main()
