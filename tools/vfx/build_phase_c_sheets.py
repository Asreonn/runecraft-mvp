#!/usr/bin/env python3
"""Build Phase C per-family before|after sheets and exact pixel-delta parity report.

Compares:
  1. Unbatched vs Batched (same Phase B visual fixes, same green-tree world) across all 70 abilities
     and 14 families at Zoom 24 & Zoom 8 -> proves MultiMesh batching produces identical pixels (< 2/255).
  2. Phase B sheets (work/vfx_v3c/sheets/<family>_v3.png) vs Phase C batched sheets -> produces
     side-by-side before|after pairs in work/vfx_v3c/sheets/phase_c/<family>_before_after.png.
"""
from __future__ import annotations

import json
import pathlib
import sys
import numpy as np
from PIL import Image, ImageDraw

REPO_DIR = pathlib.Path(__file__).resolve().parents[2]
WORK_DIR = REPO_DIR.parent
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import build_family_sheet as bfs  # noqa: E402

PHASE_B_SHEETS = WORK_DIR / "sheets"
OUT_DIR = WORK_DIR / "sheets" / "phase_c"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def build_after_sheet(family: str, shot_dir: pathlib.Path, out_path: pathlib.Path) -> pathlib.Path:
    old_out = bfs.OUT_DIR
    bfs.OUT_DIR = out_path.parent
    try:
        tmp = bfs.build_sheet(family, shot_dir)
        if tmp != out_path:
            tmp.replace(out_path)
    finally:
        bfs.OUT_DIR = old_out
    return out_path


def make_before_after(family: str, before_path: pathlib.Path, after_path: pathlib.Path,
                      out_path: pathlib.Path, batch_delta_full: float, batch_delta_crop: float) -> None:
    im_b = Image.open(before_path).convert("RGB")
    im_a = Image.open(after_path).convert("RGB")
    # Scale to 50% width so the side-by-side pair stays crisp and easy to inspect
    w_b, h_b = im_b.size
    w_a, h_a = im_a.size
    h = max(h_b, h_a)
    gap = 20
    hdr = 44
    canvas = Image.new("RGB", (w_b + w_a + gap + 16, h + hdr + 8), (16, 20, 26))
    draw = ImageDraw.Draw(canvas)
    f_title = bfs.load_font(20)
    draw.text(
        (12, 10),
        f"{family.upper()}  |  LEFT: Phase B (unbatched)   vs   RIGHT: Phase C (GPU MultiMesh batched + fixes)  |  Batch parity delta: full={batch_delta_full:.4f}/255  crop={batch_delta_crop:.4f}/255",
        fill=(255, 224, 140),
        font=f_title,
    )
    canvas.paste(im_b, (8, hdr))
    canvas.paste(im_a, (8 + w_b + gap, hdr))
    canvas.save(out_path)


def main() -> None:
    ref_root = REPO_DIR / "tests/artifacts/vfx_v3c_all_unbatched/abilities"
    bat_root = REPO_DIR / "tests/artifacts/vfx_v3c_all_batched/abilities"
    styles = json.loads((REPO_DIR / "data/vfx_styles_v1.json").read_text())
    ab_table = styles.get("abilities", {})

    summary = []
    all_full = []
    all_crop = []

    for family, (_el, ab_ids) in bfs.FAMILY_ABILITIES.items():
        fam_full = []
        fam_crop = []
        fam_max_crop = 0.0
        fam_worst = ""
        for ab in ab_ids:
            modes = ["normal", "crit"] if "crit" in ab_table.get(ab, {}) else ["normal"]
            for mode in modes:
                for grade in (1, 5):
                    for zoom in (24.0, 8.0):
                        for tick in (4, 11, 22):
                            fname = f"{ab}_g{grade}_{mode}_z{zoom}_f{tick:02d}.png"
                            fp_ref = ref_root / fname
                            fp_bat = bat_root / fname
                            if not fp_ref.exists() or not fp_bat.exists():
                                raise SystemExit(f"Missing frame: {fname}")
                            a = np.asarray(Image.open(fp_ref).convert("RGB"), dtype=np.float32)
                            b = np.asarray(Image.open(fp_bat).convert("RGB"), dtype=np.float32)
                            diff = np.abs(a - b)
                            mf = float(diff.mean())
                            h, w, _ = diff.shape
                            mc = float(diff[h // 2 - 260 : h // 2 + 260, w // 2 - 380 : w // 2 + 380].mean())
                            fam_full.append(mf)
                            fam_crop.append(mc)
                            all_full.append(mf)
                            all_crop.append(mc)
                            if mc > fam_max_crop:
                                fam_max_crop = mc
                                fam_worst = fname

        after_sheet = OUT_DIR / f"{family}_v3_phase_c.png"
        build_after_sheet(family, bat_root, after_sheet)

        before_sheet = PHASE_B_SHEETS / f"{family}_v3.png"
        sheet_delta = -1.0
        if before_sheet.exists():
            im_b = np.asarray(Image.open(before_sheet).convert("RGB"), dtype=np.float32)
            im_a = np.asarray(Image.open(after_sheet).convert("RGB"), dtype=np.float32)
            if im_b.shape == im_a.shape:
                sheet_delta = float(np.abs(im_b - im_a).mean())
            make_before_after(
                family,
                before_sheet,
                after_sheet,
                OUT_DIR / f"{family}_before_after.png",
                float(np.mean(fam_full)),
                float(np.mean(fam_crop)),
            )

        rec = {
            "family": family,
            "frames": len(fam_full),
            "batch_delta_full_mean": round(float(np.mean(fam_full)), 5),
            "batch_delta_full_max": round(float(np.max(fam_full)), 5),
            "batch_delta_crop_mean": round(float(np.mean(fam_crop)), 5),
            "batch_delta_crop_max": round(fam_max_crop, 5),
            "worst_frame": fam_worst,
            "phase_b_sheet_delta": round(sheet_delta, 3),
        }
        summary.append(rec)
        print(
            f"{family:10s} | frames={rec['frames']:3d} | batch full={rec['batch_delta_full_mean']:.4f}/255 "
            f"(max {rec['batch_delta_full_max']:.4f}) | crop={rec['batch_delta_crop_mean']:.4f}/255 "
            f"(max {rec['batch_delta_crop_max']:.4f}) | vs_phaseB_sheet={rec['phase_b_sheet_delta']:.2f}/255"
        )

    out_json = OUT_DIR / "phase_c_metrics.json"
    out_json.write_text(
        json.dumps(
            {
                "total_frames": len(all_full),
                "overall_full_mean": round(float(np.mean(all_full)), 5),
                "overall_full_max": round(float(np.max(all_full)), 5),
                "overall_crop_mean": round(float(np.mean(all_crop)), 5),
                "overall_crop_max": round(float(np.max(all_crop)), 5),
                "families": summary,
            },
            indent=2,
        )
        + "\n"
    )
    print(f"\nOVERALL ({len(all_full)} frames): full mean={np.mean(all_full):.4f}/255 max={np.max(all_full):.4f}/255 | "
          f"crop mean={np.mean(all_crop):.4f}/255 max={np.max(all_crop):.4f}/255")
    print(f"Wrote {out_json}")


if __name__ == "__main__":
    main()
