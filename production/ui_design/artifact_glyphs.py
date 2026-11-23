"""Artifact (relic) glyphs — 24x24 Rune Language bodies, same ink/stroke language as icons_v8.py.

Claude, 2026-11-23 (C12): all 27 artifacts used the placeholder `icon_pa_harvest`. Each glyph shows what the artifact
DOES (pouch = choose a reward, hourglass = statuses last longer, path tile + arrow = fields reach further ...).
Geometry is authored here, pushed to Penpot page "02 Icons" as boards `icon / artifact / <id>` by
`tools/artifact_glyphs_penpot.py push`, and the runtime PNGs come only from Penpot `Board.export` (@2x) via
`tools/artifact_glyphs_penpot.py export`. `python3 production/ui_design/artifact_glyphs.py OUT.png` renders a
local REVIEW sheet only (never shipped).
"""
from pathlib import Path
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from icons_v8 import st, svg, snowflake, STAR  # noqa: E402

S = st()
DARK = 'stroke="#000" stroke-opacity="0.45" stroke-width="1.6" fill="none" stroke-linecap="round" stroke-linejoin="round"'


def L(d: str, w: float = 2) -> str:
    return '<path d="%s" %s/>' % (d, st(w))


def F(d: str) -> str:
    return '<path d="%s" {fc}/>' % d


def D(d: str) -> str:
    return '<path d="%s" %s/>' % (d, DARK)


def dot(x, y, r) -> str:
    return '<circle cx="%s" cy="%s" r="%s" {fc}/>' % (x, y, r)


ARTIFACTS = {
    # Journey Pouch: a tied travel pouch (pick one of three rewards per map)
    "C01": L("M9 3.5 L12 6 L15 3.5") + F("M8.6 6 H15.4 L14.2 8.8 C18.6 10.6 20.6 14.4 19.8 18 C19.2 20.8 16.8 22 12 22 C7.2 22 4.8 20.8 4.2 18 C3.4 14.4 5.4 10.6 9.8 8.8 Z")
        + D("M9.6 8.9 H14.4 M8.5 15.5 H15.5"),
    # Trader's Seal: a wax seal with ribbon tails, a down chevron = lower prices
    "C02": F("M7.5 15.5 L5.6 22.5 L8.6 21 L10.2 23 L11.4 17.5 Z M16.5 15.5 L18.4 22.5 L15.4 21 L13.8 23 L12.6 17.5 Z")
        + dot(12, 10, 7.6) + D("M8.6 8.4 L12 11.8 L15.4 8.4"),
    # Aftershock Hammer: hammer striking, shock arcs (first tower attacks faster)
    "C03": F("M14.6 5 L12 0.7 L3.4 5.8 L6 10.1 Z") + L("M10 8.2 L19.6 22", 2.8)
        + L("M17.6 3.6 A6 6 0 0 1 21.8 9.2") + L("M1.8 12.4 A6 6 0 0 0 5.4 18.2", 1.8),
    # Cracked Chalice: a goblet with a crack (bosses spill mana stones)
    "C04": F("M5 2.5 H19 C19 8.6 16.2 12.4 13.2 13.2 V18 H16.5 V21.5 H7.5 V18 H10.8 V13.2 C7.8 12.4 5 8.6 5 2.5 Z")
        + D("M12.6 2.8 L10.8 6 L13.2 8 L11.6 11"),
    # Rune Balance: a scale beam, a rune on the lighter pan (graft discount)
    "R01": L("M12 3 V20 M7.5 21 H16.5 M3.5 7 H20.5") + L("M3.5 7 L1.4 13 M3.5 7 L5.6 13 M20.5 7 L18.4 11 M20.5 7 L22.6 11", 1.5)
        + F("M0.8 13 H6.2 A2.7 2.7 0 0 1 0.8 13 Z M17.8 11 H23.2 A2.7 2.7 0 0 1 17.8 11 Z") + F("M3.5 8.6 L5.4 10.8 L3.5 13 L1.6 10.8 Z"),
    # Long Breath: an hourglass with a long tail of sand (statuses last longer)
    "R02": L("M5 2 H15 M5 22 H15") + F("M6.4 3.6 H13.6 C13.6 7.2 10.8 9.6 10 12 C9.2 9.6 6.4 7.2 6.4 3.6 Z M10 13.6 C11 15.6 13.2 17.2 13.6 20.4 H6.4 C6.8 17.2 9 15.6 10 13.6 Z")
        + L("M17.5 8 H22.5 M17.5 12 H22.5 M17.5 16 H22.5", 1.8),
    # Path Carver: a path tile and the field pushed one tile forward along the route
    "R03": F("M1.5 17.5 L7.5 14.5 L13.5 17.5 L7.5 20.5 Z") + L("M10.5 22 L16.5 19 L22.5 22", 1.6)
        + L("M9 12 L17.6 7.6") + F("M15.6 5 L21.8 5.4 L18.6 10.6 Z"),
    # Lasting Trace: a ground ring and a clock above it (fields last longer)
    "R04": '<ellipse cx="12" cy="18" rx="10" ry="4" ' + S + '/>' + '<ellipse cx="12" cy="18" rx="4.4" ry="1.8" {fc}/>'
        + '<circle cx="12" cy="7" r="5.6" ' + S + '/>' + L("M12 4.2 V7 L14.2 8.4", 1.8),
    # Wandering Caster: a coin coming back (tower sell refund)
    "R05": dot(14.5, 13.5, 7.4) + D("M14.5 9.6 V17.4 M12.4 11.2 H16.2 M12.8 15.8 H16.6")
        + L("M2.5 12.5 A9 9 0 0 1 9.4 3.6") + F("M8 1 L12.6 3.6 L8.4 6.8 Z"),
    # Second Breath: castle battlement with a heal cross (boss restores castle HP)
    "R06": F("M3 22.5 V8 H6.6 V10.6 H9.6 V8 H14.4 V10.6 H17.4 V8 H21 V22.5 Z")
        + '<path d="M12 12.6 V20.4 M8.1 16.5 H15.9" stroke="#000" stroke-opacity="0.5" stroke-width="2.6" fill="none" stroke-linecap="round"/>'
        + L("M12 1.4 V5 M10.2 3.2 H13.8", 1.6),
    # Shared Target: two shots converge on one ringed target
    "R07": '<circle cx="13.4" cy="13.4" r="5.2" ' + S + '/>' + dot(13.4, 13.4, 2)
        + L("M0.8 13.4 H3.4 M13.4 0.8 V3.4") + F("M7.4 13.4 L3.2 10.2 V16.6 Z M13.4 7.4 L10.2 3.2 H16.6 Z"),
    # Sacred Bargain: a fanned hand of pack cards plus one more
    "R08": F("M3.6 7.4 L9 5.6 L12.4 18.8 L7 20.6 Z") + '<path d="M8.6 5 H15.4 V20 H8.6 Z" fill="#000" fill-opacity="0.45"/>'
        + F("M9.6 4 H15.6 V19 H9.6 Z") + L("M19.5 4.5 V11.5 M16 8 H23", 2.2),
    # Legacy of Death: a skull passes its status on to a neighbour
    "E01": F("M7.2 3.5 A5.6 5.6 0 0 1 12.8 9.1 C12.8 11 11.8 12.2 10.8 12.8 V15 H3.6 V12.8 C2.6 12.2 1.6 11 1.6 9.1 A5.6 5.6 0 0 1 7.2 3.5 Z")
        + '<circle cx="5.2" cy="9" r="1.4" fill="#000" fill-opacity="0.5"/><circle cx="9.2" cy="9" r="1.4" fill="#000" fill-opacity="0.5"/>'
        + L("M10.5 18.5 C13 22.5 18 22.5 19.6 17.6", 1.8) + F("M17 16.6 L22 15.6 L20.6 20.4 Z") + dot(19, 9, 3.2),
    # Echo Seed: a seed with echo rings (every third graft repeats)
    "E02": F("M12 5 C15.6 8.6 16 12.4 14.6 15 C13.4 17.2 10.6 17.2 9.4 15 C8 12.4 8.4 8.6 12 5 Z")
        + L("M5.6 6 A9 9 0 0 0 5.6 18 M18.4 6 A9 9 0 0 1 18.4 18", 1.8) + L("M2 3.4 A13 13 0 0 0 2 20.6 M22 3.4 A13 13 0 0 1 22 20.6", 1.4)
        + L("M12 17.4 V22", 1.8),
    # Memory of the Path: an expiring field leaves a copy on the next tile
    "E03": F("M1.5 16 L7 13.2 L12.5 16 L7 18.8 Z") + '<path d="M11.5 9.6 L17 6.8 L22.5 9.6 L17 12.4 Z" ' + st(1.8) + ' stroke-opacity="0.7"/>'
        + L("M7.6 11 C8.6 7.6 10.6 5.8 13.2 5.2", 1.8) + F("M11.8 3 L15.8 4.8 L12.2 7.4 Z"),
    # Scales of Reward: a star prize above three boss pips
    "E04": STAR(12, 9.5, 8.2) + dot(5, 21, 1.9) + dot(12, 21, 1.9) + dot(19, 21, 1.9),
    # Last Spark: a status runs out and a spark fires the tower again
    "E05": F("M15 1.5 L16.8 7.2 L22.5 9 L16.8 10.8 L15 16.5 L13.2 10.8 L7.5 9 L13.2 7.2 Z")
        + dot(8, 17, 1.9) + dot(4.4, 20.2, 1.4) + dot(1.9, 22.4, 1) + L("M11 13.2 L9.6 14.8", 1.6),
    # Venomous Winter: a poison drop carrying a frost star
    "L01": F("M12 1.8 C15.4 6.4 19 9.6 19 14 A7 7 0 0 1 5 14 C5 9.6 8.6 6.4 12 1.8 Z")
        + '<path d="M12 9.6 V18.4 M8.2 11.8 L15.8 16.2 M15.8 11.8 L8.2 16.2" stroke="#000" stroke-opacity="0.5" stroke-width="1.7" fill="none" stroke-linecap="round"/>',
    # Absolute Winter: a full snowflake sealed in a hexagon
    "L02": '<path d="M12 1 L21.5 6.5 V17.5 L12 23 L2.5 17.5 V6.5 Z" ' + st(1.8) + '/>' + snowflake(12, 12, 6.8, 2),
    # Broken Legion: one summon split into three small units
    "L03": dot(12, 4.4, 2.6) + F("M8.4 8.2 H15.6 L14.6 12.4 H9.4 Z") + D("M12 13.4 V15")
        + dot(4.6, 15.8, 2.1) + F("M1.8 18.6 H7.4 L6.6 22 H2.6 Z") + dot(12, 16.6, 2.1) + F("M9.2 19.4 H14.8 L14 22.8 H10 Z")
        + dot(19.4, 15.8, 2.1) + F("M16.6 18.6 H22.2 L21.4 22 H17.4 Z"),
    # Shared Fate: four status stacks joined into one ring
    "L04": '<circle cx="12" cy="12" r="8.4" ' + st(1.8) + '/>' + dot(12, 3.6, 2.6) + dot(20.4, 12, 2.6) + dot(12, 20.4, 2.6) + dot(3.6, 12, 2.6)
        + dot(12, 12, 2.4) + L("M12 6.6 V9.4 M14.6 12 H17.4 M12 14.6 V17.4 M6.6 12 H9.4", 1.4),
    # Garden of Death: a flower rising from a ground field
    "L05": '<ellipse cx="12" cy="19.5" rx="10" ry="3.4" ' + st(1.8) + '/>' + L("M12 19.5 V10.5")
        + F("M12 1.6 C14.2 3 14.2 5.6 12 7 C9.8 5.6 9.8 3 12 1.6 Z M6.8 5.6 C9.2 5 11 6.6 11.2 8.4 C9 9.4 6.8 8 6.8 5.6 Z M17.2 5.6 C14.8 5 13 6.6 12.8 8.4 C15 9.4 17.2 8 17.2 5.6 Z")
        + F("M12 14.6 C14.2 12.2 17.4 12.4 18.4 13.8 C16.6 16 13.6 16 12 14.6 Z"),
    # Spacious Satchel: a backpack with an open flap (more tower slots)
    "S01": L("M9 5 V3.4 A1.6 1.6 0 0 1 10.6 1.8 H13.4 A1.6 1.6 0 0 1 15 3.4 V5", 1.8)
        + F("M5 8.6 A3.6 3.6 0 0 1 8.6 5 H15.4 A3.6 3.6 0 0 1 19 8.6 V20 A2.4 2.4 0 0 1 16.6 22.4 H7.4 A2.4 2.4 0 0 1 5 20 Z")
        + D("M5.4 11.4 H18.6 M9.6 15.2 H14.4 V18.4 H9.6 Z"),
    # Charm Bag: a small bag with a star charm (more tower slots)
    "S02": F("M4.6 9 H13.4 L12.4 11.4 C15.6 12.8 16.8 15.6 16.2 18.4 C15.8 20.6 14 21.6 9 21.6 C4 21.6 2.2 20.6 1.8 18.4 C1.2 15.6 2.4 12.8 5.6 11.4 Z")
        + L("M6.2 6.8 L9 9 L11.8 6.8", 1.6) + L("M13.4 10.4 C16 9.4 17.4 7.6 18 5.4", 1.4) + STAR(18.2, 4.6, 4),
    # Seal Breaker: an opened, cracked padlock
    "S03": L("M7.4 10 V6.4 A4.6 4.6 0 0 1 16.4 5.2", 2.4) + F("M4 10 H20 V21.5 A1.5 1.5 0 0 1 18.5 23 H5.5 A1.5 1.5 0 0 1 4 21.5 Z")
        + D("M12.6 10.4 L10.6 14.4 L13.4 16.4 L11.4 22.6"),
    # Sturdy Wall: a brick wall (more castle HP)
    "S04": F("M2 4 H22 V21 H2 Z")
        + '<path d="M2 9.6 H22 M2 15.4 H22 M8 4 V9.6 M16 4 V9.6 M12 9.6 V15.4 M4.8 9.6 V15.4 M19.2 9.6 V15.4 M8 15.4 V21 M16 15.4 V21" stroke="#000" stroke-opacity="0.45" stroke-width="1.5" fill="none"/>',
    # Mana Spring: a mana drop welling up from a basin, rising streams
    "S05": F("M12 2 C14.8 5.8 17.4 8.4 17.4 11.6 A5.4 5.4 0 0 1 6.6 11.6 C6.6 8.4 9.2 5.8 12 2 Z")
        + L("M2.5 19 C5 17 7.6 17 9.4 18.6 M14.6 18.6 C16.4 17 19 17 21.5 19") + L("M4 22.6 H20", 2.2)
        + L("M3.6 9 V13 M20.4 9 V13", 1.6) + F("M1.6 10 L3.6 6.8 L5.6 10 Z M18.4 10 L20.4 6.8 L22.4 10 Z"),
}


def review_sheet(out: Path) -> None:
    tmp = out.parent / "_artifact_glyphs_tmp"
    tmp.mkdir(parents=True, exist_ok=True)
    cells = []
    for aid, body in ARTIFACTS.items():
        f = tmp / ("%s.svg" % aid)
        f.write_text(svg(body))
        png = tmp / ("%s_96.png" % aid)
        subprocess.run(["rsvg-convert", "-w", "96", "-h", "96", str(f), "-o", str(png)], check=True)
        small = tmp / ("%s_24.png" % aid)
        subprocess.run(["rsvg-convert", "-w", "28", "-h", "28", str(f), "-o", str(small)], check=True)
        cell = tmp / ("cell_%s.png" % aid)
        subprocess.run(["magick", "-size", "150x120", "xc:#1A1F2A", str(png), "-geometry", "+6+6", "-composite",
                        str(small), "-geometry", "+112+40", "-composite",
                        "-fill", "#8C877D", "-pointsize", "12", "-annotate", "+8+116", aid, str(cell)], check=True)
        cells.append(str(cell))
    subprocess.run(["magick", "montage", *cells, "-tile", "7x", "-geometry", "+2+2", "-background", "#0C0C0F", str(out)], check=True)


if __name__ == "__main__":
    review_sheet(Path(sys.argv[1] if len(sys.argv) > 1 else "tests/artifacts/claude_c12/artifact_glyphs.png"))
