#!/usr/bin/env python3
"""RuneCraft icon set v8 (user, 2026-11-02: "in every other game icons are single colour and match the rest of the UI").
Monochrome glyphs on a 24 x 24 grid: one colour (token icon.fg), filled silhouettes and 2 px round strokes, no inner
colour. Rune family colour lives in the context (socket frame, chip), never inside the icon. Source of truth for the
Penpot page "02 Icons" (each glyph becomes component icon/<group>/<id>); this file only renders local previews.
    python3 production/ui_design/icons_v8.py [out.png]     # preview sheet at 24 px and 48 px
"""
import subprocess
import sys
from pathlib import Path

FG = "#ECE6D6"
def st(w=2):
    return 'fill="none" stroke="{c}" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"' % w


S = st()
F = 'fill="{c}"'

# speed lines: "this is an attack hit" mark shared by every *_hit glyph (bottom-left)
HIT = '<path d="M2 21 L6 17 M2 16.5 L4.5 14 M6.5 22 L9 19.5" ' + S + '/>'
# tick dots: "damage over time" mark (bottom row)
TICKS = '<circle cx="7" cy="21" r="1.6" ' + F + '/><circle cx="12" cy="21" r="1.6" ' + F + '/><circle cx="17" cy="21" r="1.6" ' + F + '/>'


def flame(x=12, y=1.5, s=1.0):
    """Filled flame with an inner tongue cut out (even-odd), top at (x, y), height ~19 * s."""
    def p(dx, dy):
        return "%.2f %.2f" % (x + dx * s, y + dy * s)
    outer = ("M{} C{} {} {} A{:.2f} {:.2f} 0 0 1 {} C{} {} {} C{} {} {} C{} {} {} Z").format(
        p(0, 0), p(1.6, 3.6), p(6.2, 6), p(6.2, 12.2), 6.2 * s, 6.2 * s, p(-6.2, 12.2),
        p(-6.2, 9), p(-4.6, 7), p(-2.6, 5.4), p(-2.8, 8), p(-1.8, 9.6), p(-0.2, 10.2), p(-1.1, 6.6), p(-0.9, 3), p(0, 0))
    inner = ("M{} C{} {} {} A{:.2f} {:.2f} 0 0 1 {} C{} {} {} Z").format(
        p(0, 12.4), p(1.3, 13.6), p(2.2, 14.4), p(2.2, 15.8), 2.2 * s, 2.2 * s, p(-2.2, 15.8), p(-2.2, 14.4), p(-1.1, 13.4), p(0, 12.4))
    return '<path fill-rule="evenodd" d="%s %s" {fc}/>' % (outer, inner)


def snowflake(cx=12, cy=12, r=8, w=2):
    out = []
    import math
    for k in range(3):
        a = math.pi / 3 * k + math.pi / 2
        dx, dy = math.cos(a) * r, math.sin(a) * r
        out.append("M%.2f %.2f L%.2f %.2f" % (cx - dx, cy - dy, cx + dx, cy + dy))
        for sgn in (1, -1):                       # small V at both arm ends
            ex, ey = cx + sgn * dx, cy + sgn * dy
            bx, by = cx + sgn * dx * 0.62, cy + sgn * dy * 0.62
            for t in (1, -1):
                aa = a + t * math.pi / 4 * (1 if sgn > 0 else 1)
                out.append("M%.2f %.2f L%.2f %.2f" % (bx, by, bx + math.cos(a + t * 0.7) * r * 0.32 * sgn, by + math.sin(a + t * 0.7) * r * 0.32 * sgn))
    return '<path d="%s" fill="none" stroke="{c}" stroke-width="%s" stroke-linecap="round"/>' % (" ".join(out), w)


ICONS = {
    # ---- Fire
    "ability/fire_hit": flame(13.5, 1.5, 0.95) + HIT,
    "ability/burn": flame(12, 0.8, 0.78) + TICKS,
    "ability/fire_trail": flame(18, 6.5, 0.62) + flame(11.2, 11.5, 0.42) + flame(5.6, 15.6, 0.26)
        + '<path d="M3 22.5 H21" ' + S + ' stroke-opacity="0.5"/>',
    # ---- Ice
    "ability/ice_hit": '<path d="M12.6 4.6 L20.6 2.8 L10.4 16.4 L6.4 13.4 Z" ' + F + '/>'
        + '<path d="M21.4 3.8 L19.6 11.8 L11.6 17.2 Z" ' + F + ' fill-opacity="0.72"/>' + HIT,
    "ability/chill": snowflake(12, 10, 8) + '<path d="M8 21 L12 23 L16 21" ' + S + '/>',
    "ability/freeze": '<path d="M5 3 H19 L21 5 V19 L19 21 H5 L3 19 V5 Z" ' + S + '/>' + snowflake(12, 12, 5.2, 1.8),
    # a cracked block (bottom left) bursting into three flying shards
    "ability/ice_shards": '<path d="M3 13 H11 V21 H3 Z" ' + st(1.8) + '/><path d="M5.5 15 L7 17 L6 19.5 M7 17 L9 16.5" ' + st(1.4) + '/>'
        + '<path d="M13 9.5 L16.5 2.5 L17.5 8 Z M15 13 L22.5 10.5 L18.5 15 Z M12 6.5 L11 1.5 L14 4.5 Z" ' + F + '/>',
    # a snowflake with two broken rings expanding from it
    "ability/frost_nova": snowflake(12, 12, 4.4, 1.7)
        + '<path d="M12 4.2 A7.8 7.8 0 0 1 19.8 12 M12 19.8 A7.8 7.8 0 0 1 4.2 12" ' + st(1.8) + '/>'
        + '<path d="M21.5 9 A10 10 0 0 1 15 21.5 M2.5 15 A10 10 0 0 1 9 2.5" ' + st(1.5) + ' stroke-opacity="0.7"/>',
}


def svg(body: str, c: str = FG) -> str:
    body = body.replace("{c}", c).replace("{fc}", 'fill="%s"' % c)
    return '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">%s</svg>' % body


def preview(out: Path) -> None:
    tmp = out.parent / "_icons_tmp"
    tmp.mkdir(parents=True, exist_ok=True)
    tiles = []
    for name, body in ICONS.items():
        f = tmp / (name.replace("/", "__") + ".svg")
        f.write_text(svg(body))
        for px in (24, 48):
            png = tmp / ("%s_%d.png" % (f.stem, px))
            subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px), str(f), "-o", str(png)], check=True)
            tiles.append(png)
    # sheet: per icon a 24 px and a 48 px tile on the panel colour, label underneath
    cells = []
    for name in ICONS:
        stem = name.replace("/", "__")
        cell = tmp / ("cell_" + stem + ".png")
        subprocess.run(["magick", "-size", "120x96", "xc:#141418",
                        str(tmp / (stem + "_24.png")), "-geometry", "+12+20", "-composite",
                        str(tmp / (stem + "_48.png")), "-geometry", "+50+8", "-composite",
                        "-fill", "#8C877D", "-pointsize", "10", "-annotate", "+6+88", name.split("/")[-1], str(cell)], check=True)
        cells.append(str(cell))
    subprocess.run(["magick", "montage", *cells, "-tile", "8x", "-geometry", "+2+2", "-background", "#0C0C0F", str(out)], check=True)


if __name__ == "__main__":
    preview(Path(sys.argv[1] if len(sys.argv) > 1 else "tests/artifacts/icons_v8/preview.png"))
