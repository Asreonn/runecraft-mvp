#!/usr/bin/env python3
"""Build labeled contact sheets and Markdown acceptance tables from world_metrics.gd + world_accept_shots.gd."""
import argparse
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont


def load_font(size: int):
    for p in [
        "/usr/share/fonts/TTF/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/noto/NotoSans-Bold.ttf",
    ]:
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def make_grid_sheet(shots_dir: Path, layout: str, zoom: str, seeds: list[int], out_path: Path, cols: int = 4):
    cell_w, cell_h = 560, 315
    pad, header_h, label_h = 12, 42, 24
    rows = (len(seeds) + cols - 1) // cols
    w = pad + cols * (cell_w + pad)
    h = header_h + pad + rows * (cell_h + label_h + pad)
    canvas = Image.new("RGB", (w, h), (22, 24, 28))
    draw = ImageDraw.Draw(canvas)
    f_title = load_font(22)
    f_lbl = load_font(15)
    draw.text((pad, 10), f"Layout {layout.upper()} — {zoom} zoom ({len(seeds)} seeds, 52x52, reveal=all)", fill=(240, 242, 245), font=f_title)
    for idx, s in enumerate(seeds):
        r, c = divmod(idx, cols)
        x = pad + c * (cell_w + pad)
        y = header_h + pad + r * (cell_h + label_h + pad)
        p = shots_dir / layout / f"{s}_{zoom}.png"
        if p.exists():
            im = Image.open(p).convert("RGB").resize((cell_w, cell_h), Image.Resampling.LANCZOS)
            canvas.paste(im, (x, y + label_h))
        draw.rectangle([x, y, x + cell_w, y + label_h], fill=(38, 42, 50))
        draw.text((x + 8, y + 4), f"seed {s} ({layout} {zoom})", fill=(230, 235, 240), font=f_lbl)
    canvas.save(out_path, optimize=True)


def make_pair_sheet(shots_dir: Path, zoom: str, seeds: list[int], out_path: Path):
    """Side-by-side Before (v3) vs After (v4) contact sheet (2 pairs per row = 4 cols)."""
    cell_w, cell_h = 460, 259
    pad, pair_gap, header_h, label_h = 10, 22, 42, 24
    pairs_per_row = 2
    rows = (len(seeds) + pairs_per_row - 1) // pairs_per_row
    pair_w = cell_w * 2 + pad
    w = pad + pairs_per_row * pair_w + (pairs_per_row - 1) * pair_gap + pad
    h = header_h + pad + rows * (cell_h + label_h + pad)
    canvas = Image.new("RGB", (w, h), (20, 22, 26))
    draw = ImageDraw.Draw(canvas)
    f_title = load_font(22)
    f_lbl = load_font(15)
    draw.text((pad, 10), f"Before (v3) vs After (v4) — {zoom} zoom ({len(seeds)} seeds, 52x52)", fill=(245, 245, 248), font=f_title)
    for idx, s in enumerate(seeds):
        r, pc = divmod(idx, pairs_per_row)
        x0 = pad + pc * (pair_w + pair_gap)
        y0 = header_h + pad + r * (cell_h + label_h + pad)
        for j, (lv, color) in enumerate([("v3", (245, 195, 120)), ("v4", (130, 235, 170))]):
            x = x0 + j * (cell_w + pad)
            p = shots_dir / lv / f"{s}_{zoom}.png"
            if p.exists():
                im = Image.open(p).convert("RGB").resize((cell_w, cell_h), Image.Resampling.LANCZOS)
                canvas.paste(im, (x, y0 + label_h))
            draw.rectangle([x, y0, x + cell_w, y0 + label_h], fill=(36, 40, 48))
            tag = "BEFORE v3" if lv == "v3" else "AFTER v4"
            draw.text((x + 8, y0 + 4), f"seed {s} — {tag}", fill=color, font=f_lbl)
    canvas.save(out_path, optimize=True)


def fmt(stat: dict, digits: int = 2) -> str:
    return f"{stat['mean']:.{digits}f} ({stat['min']:.{digits}f}..{stat['max']:.{digits}f})"


def write_report(metrics_path: Path, out_md: Path, sheet_names: list[str]):
    data = json.loads(metrics_path.read_text())
    layouts = [k for k in ["v2", "v3", "v4"] if k in data["layouts"]]
    rows_spec = [
        ("Path length (tiles)", "path_len", 1),
        ("Castle → nearest camp (tiles)", "camp_dist_near", 1),
        ("Castle → farthest camp (tiles)", "camp_dist_far", 1),
        ("Castle → camp mean dist (tiles)", "camp_dist_mean", 1),
        ("River count", "river_count", 2),
        ("Bridge count", "bridge_count", 2),
        ("Buildable tower cells (total)", "buildable_total", 1),
        ("Buildable cells in path range", "buildable_in_range", 1),
        ("Buildable in range (%)", "buildable_in_range_pct", 1),
        ("High-ground buildable in range", "buildable_high_in_range", 1),
        ("POI / structure count", "poi_count", 2),
        ("Exploration mana (all POIs)", "explore_mana_all_pois", 1),
        ("Exploration wisp distance (tiles)", "explore_tiles_flown", 1),
        ("Exploration fog cells revealed", "explore_fog_cells_revealed", 1),
        ("River total length (cells)", "river_length", 1),
        ("River turns (corners total)", "river_turn_count", 2),
        ("River turns per river", "river_turns_per_river", 2),
        ("River longest straight (cells)", "river_longest_straight", 1),
        ("River mean segment len (cells)", "river_mean_segment", 2),
        ("River segment len CV (irregularity)", "river_segment_cv", 2),
        ("River max X-span (cells)", "river_max_x_span", 1),
        ("River bend period autocorr (lag 3..12)", "river_bend_autocorr", 3),
        ("River X-detrend autocorr (lag 4..16)", "river_x_detrend_autocorr", 3),
        ("Plateau count", "plateau_count", 2),
        ("Plateau total area (cells)", "plateau_total_area", 1),
        ("Plateau mean area (cells)", "plateau_mean_area", 1),
        ("Plateau size ratio (max/min)", "plateau_area_ratio", 2),
        ("Plateau level-2 cells", "plateau_level2_cells", 1),
        ("Plateau non-rect share (%)", "plateau_non_rect_pct", 1),
        ("Trees on plateaus (per plateau)", "plateau_trees_per_plateau", 2),
        ("Camp blueprint identical pairs (%)", "camp_blueprint_identical_pair_pct", 1),
        ("Camp blueprint adjacent identical (%)", "camp_blueprint_adj_identical_pct", 1),
        ("Camp blueprint distinct sets / 6", "camp_blueprint_distinct_sets", 2),
        ("Camp placed identical pairs (%)", "camp_identical_pair_pct", 1),
        ("Camp placed adjacent identical (%)", "camp_adjacent_identical_pct", 1),
        ("Camp placed distinct sets / 6", "camp_distinct_sets", 2),
        ("Camp pairwise Jaccard similarity", "camp_mean_jaccard", 3),
        ("Camps with red command tent / 6", "camp_command_tent_count", 2),
        ("Camp min piece count", "camp_piece_min", 1),
        ("Camp max piece count", "camp_piece_max", 1),
        ("Generation time (ms)", "gen_ms", 1),
    ]
    lines = [
        f"# World Layout Acceptance Report (v2 / v3 / v4)",
        "",
        f"Map size: **{data['w']}×{data['h']}** (spread={data['spread']}), **{len(data['seeds'])} seeds** (`{data['seeds']}`).",
        "Each cell reports **mean (min..max)** across all measured seeds.",
        "",
        "| Metric | " + " | ".join(l.upper() for l in layouts) + " |",
        "|---|" + "|".join("---:" for _ in layouts) + "|",
    ]
    for label, key, digits in rows_spec:
        vals = [fmt(data["layouts"][l]["summary"][key], digits) for l in layouts]
        lines.append(f"| {label} | " + " | ".join(vals) + " |")
    lines += ["", "## Plateau Shape Mix", "", "| Layout | Shape breakdown (% of plateaus) |", "|---|---|"]
    for l in layouts:
        pct = data["layouts"][l]["summary"].get("plateau_shape_pct", {})
        cnt = data["layouts"][l]["summary"].get("plateau_shape_counts", {})
        desc = ", ".join(f"`{k}`: {cnt[k]} ({pct[k]:.1f}%)" for k in sorted(pct.keys()))
        lines.append(f"| **{l.upper()}** | {desc} |")
    lines += ["", "## Contact Sheets", ""]
    for sn in sheet_names:
        lines.append(f"- `{sn}`")
    out_md.write_text("\n".join(lines) + "\n")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--metrics", required=True)
    ap.add_argument("--shots", required=True)
    ap.add_argument("--out-dir", required=True)
    ap.add_argument("--seeds", default="1,3,7,11,17,23,31,42,55,68,84,101")
    args = ap.parse_args()
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    shots_dir = Path(args.shots)
    seeds = [int(x) for x in args.seeds.split(",") if x.strip()]
    sheets = []
    for lv in ["v2", "v3", "v4"]:
        if (shots_dir / lv).exists():
            fn = f"sheet_{lv}_far.png"
            make_grid_sheet(shots_dir, lv, "far", seeds, out_dir / fn, cols=4)
            sheets.append(fn)
    if (shots_dir / "v3").exists() and (shots_dir / "v4").exists():
        for zoom in ["far", "mid"]:
            fn = f"sheet_v3_vs_v4_{zoom}.png"
            make_pair_sheet(shots_dir, zoom, seeds, out_dir / fn)
            sheets.append(fn)
    write_report(Path(args.metrics), out_dir / "REPORT.md", sheets)
    print(f"REPORT_OK {out_dir / 'REPORT.md'} sheets={sheets}")


if __name__ == "__main__":
    main()
