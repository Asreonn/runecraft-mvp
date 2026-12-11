#!/usr/bin/env python3
"""Cut the user's reference sheets into one image per model (Claude, 9 Dec 2026).

The sheets in production/references/sheets/ are grids of voxel assets on a flat light background. Objects are found
as connected blobs on a coarse grid (colourful or dark pixels, dilated so a model's parts and its ground slab merge),
ordered row by row, and saved as production/references/models/<id>.png with a small margin.

    python3 tools/ref_crop.py            # all sheets in SHEETS
    python3 tools/ref_crop.py --debug    # also writes <sheet>_boxes.png next to the sheets
"""
from __future__ import annotations

import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
REF = ROOT / "production/references"

# sheet -> ids in reading order (row by row, left to right)
SHEETS = {
    "castle_court.jpg": ["castle5", "castle5_temple", "castle5_mine",
                         "castle5_house_a", "castle5_house_b", "castle5_booth_smith", "castle5_booth_runesmith",
                         "castle5_booth_packer", "castle5_booth_keeper", "castle5_path", "castle5_lamp"],
    "camp.jpg": ["camp_gate", "camp_wall", "camp_tower", "camp_tent_big",
                 "camp_tent_small", "camp_tent_round", "camp_command_tent", "camp_fire",
                 "camp_barricade", "camp_banner", "camp_rack", "camp_supplies",
                 "camp_cage", "camp_drum", "camp_siege", "camp_totem"],
    "world.jpg": ["altar2", "cave2", "caravan3", "tribe3", "runestone2", "seraph_standard"],
    "stalls.jpg": ["stall_castle", "stall_rune_trader", "stall_tower_architect", "stall_relic_dealer",
                   "stall_gambler", "stall_money_changer", "stall_priest", "stall_blacksmith"],
    "chests.jpg": ["chest_tower_s", "chest_tower_l", "chest_tower_m", "chest_rune_s", "chest_rune_l", "chest_rune_m",
                   "chest_artifact_s", "chest_artifact_l", "chest_artifact_m",
                   "chest_gambler_s", "chest_gambler_l", "chest_gambler_m"],
}
# items per row (the sheets are loose grids); splitting runs along the widest empty bands of the object mask
ROWS = {"castle_court.jpg": [3, 4, 4], "camp.jpg": [4, 4, 4, 4], "world.jpg": [3, 3], "stalls.jpg": [4, 4],
        "chests.jpg": [3, 3, 3, 3]}
# hand boxes (fractions of the sheet) where rows overlap in height and no clean band exists
MANUAL = {"castle_court.jpg": [(.125, .035, .355, .40), (.385, .06, .615, .39), (.645, .09, .875, .40),
                               (.085, .31, .265, .675), (.30, .33, .48, .685), (.515, .41, .70, .685), (.73, .425, .915, .685),
                               (.085, .70, .265, .95), (.30, .69, .48, .95), (.51, .80, .70, .96), (.775, .735, .865, .935)]}
CELL = 6          # coarse grid cell in px
DILATE = 3        # cells


def blobs(img: Image.Image) -> list[tuple[int, int, int, int]]:
    a = np.asarray(img.convert("RGB")).astype(np.float32) / 255.0
    bg = np.median(np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3)]), axis=0)
    mx, mn = a.max(axis=2), a.min(axis=2)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    dist = np.abs(a - bg).sum(axis=2)
    mask = (sat > 0.14) | (mx < 0.55) | (dist > 0.35)
    H, W = mask.shape
    gh, gw = H // CELL, W // CELL
    g = mask[:gh * CELL, :gw * CELL].reshape(gh, CELL, gw, CELL).mean(axis=(1, 3)) > 0.18
    d = g.copy()
    for _ in range(DILATE):
        e = d.copy()
        e[1:] |= d[:-1]; e[:-1] |= d[1:]; e[:, 1:] |= d[:, :-1]; e[:, :-1] |= d[:, 1:]
        d = e
    seen = np.zeros_like(d)
    out = []
    for y in range(gh):
        for x in range(gw):
            if d[y, x] and not seen[y, x]:
                q = deque([(y, x)]); seen[y, x] = True
                y0 = y1 = y; x0 = x1 = x; n = 0
                while q:
                    cy, cx = q.popleft(); n += 1
                    y0, y1, x0, x1 = min(y0, cy), max(y1, cy), min(x0, cx), max(x1, cx)
                    for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                        if 0 <= ny < gh and 0 <= nx < gw and d[ny, nx] and not seen[ny, nx]:
                            seen[ny, nx] = True; q.append((ny, nx))
                if n >= 60:
                    out.append((x0 * CELL, y0 * CELL, (x1 + 1) * CELL, (y1 + 1) * CELL))
    return out


def objmask(img: Image.Image) -> np.ndarray:
    a = np.asarray(img.convert("RGB")).astype(np.float32) / 255.0
    bg = np.median(np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3)]), axis=0)
    mx, mn = a.max(axis=2), a.min(axis=2)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    return (sat > 0.2) | (mx < 0.45) | (np.abs(a - bg).sum(axis=2) > 0.55)


def split(profile: np.ndarray, n: int) -> list[tuple[int, int]]:
    """n spans along a 1-D occupancy profile, cut in the n-1 widest empty gaps."""
    occ = profile > max(2, profile.max() * 0.02)
    idx = np.flatnonzero(occ)
    lo, hi = int(idx[0]), int(idx[-1]) + 1
    gaps, x = [], lo
    while x < hi:
        if not occ[x]:
            y = x
            while y < hi and not occ[y]:
                y += 1
            gaps.append((y - x, x, y)); x = y
        else:
            x += 1
    cuts = sorted(sorted(gaps, reverse=True)[:n - 1], key=lambda g: g[1])
    spans, a = [], lo
    for _, g0, g1 in cuts:
        spans.append((a, g0)); a = g1
    spans.append((a, hi))
    return spans


def grid_boxes(img: Image.Image, rows: list[int]) -> list[tuple[int, int, int, int]]:
    m = objmask(img)
    out = []
    for (y0, y1), k in zip(split(m.sum(axis=1), len(rows)), rows):
        band = m[y0:y1]
        for x0, x1 in split(band.sum(axis=0), k):
            cell = band[:, x0:x1]
            ys = np.flatnonzero(cell.sum(axis=1) > 1)
            out.append((x0, y0 + int(ys[0]), x1, y0 + int(ys[-1]) + 1))
    return out


def reading_order(boxes):
    boxes = sorted(boxes, key=lambda b: (b[1] + b[3]) / 2)
    rows, cur = [], []
    for b in boxes:
        cy = (b[1] + b[3]) / 2
        if cur and cy - (sum((c[1] + c[3]) / 2 for c in cur) / len(cur)) > (b[3] - b[1]) * 0.55:
            rows.append(cur); cur = []
        cur.append(b)
    if cur:
        rows.append(cur)
    return [b for r in rows for b in sorted(r, key=lambda b: b[0])]


def main() -> int:
    debug = "--debug" in sys.argv
    (REF / "models").mkdir(parents=True, exist_ok=True)
    bad = 0
    for sheet, ids in SHEETS.items():
        p = REF / "sheets" / sheet
        if not p.exists():
            continue
        img = Image.open(p).convert("RGB")
        if sheet in MANUAL:
            boxes = [(int(a * img.width), int(b * img.height), int(c * img.width), int(d * img.height)) for a, b, c, d in MANUAL[sheet]]
        else:
            boxes = grid_boxes(img, ROWS[sheet]) if sheet in ROWS else reading_order(blobs(img))
        print(f"{sheet}: {len(boxes)} blobs for {len(ids)} ids")
        if len(boxes) != len(ids):
            bad += 1
        if debug:
            dbg = img.copy(); dr = ImageDraw.Draw(dbg)
            for i, b in enumerate(boxes):
                dr.rectangle(b, outline=(255, 0, 0), width=3); dr.text((b[0] + 4, b[1] + 4), str(i), fill=(255, 0, 0))
            dbg.save(REF / "sheets" / (p.stem + "_boxes.png"))
        for uid, b in zip(ids, boxes):
            m = 14
            crop = img.crop((max(0, b[0] - m), max(0, b[1] - m), min(img.width, b[2] + m), min(img.height, b[3] + m)))
            crop.save(REF / "models" / f"{uid}.png")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
