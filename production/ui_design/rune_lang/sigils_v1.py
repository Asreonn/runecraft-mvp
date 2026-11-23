#!/usr/bin/env python3
"""RuneCraft "rune language" v1 (user 2026-11-19: tower icons redesigned as runic, collectible; mana and mana stone
reworked; every UI component on one concept language). Source SVGs for the Penpot page "12 Rün Dili (konsept)":
- tower sigils: every tower body is a rune STAVE (one vertical stave = the shared spine of the set) with angular
  branches that say its mechanic; square caps, mitred joins, one weight; drawn on a 24 grid.
- token: the collectible frame — a carved stone tablet (chamfered octagon), glyph carved into it (bone ink + dark
  inset), rarity read from the rim inlay and the gem under the glyph (gem = rarity, as decided for cards).
- mana: a faceted drop; mana stone: a faceted crystal; both carry a small carved stave (same language).
    python3 production/ui_design/rune_lang/sigils_v1.py OUT_DIR      # writes <id>.svg + preview.png
"""
import subprocess
import sys
from pathlib import Path

INK = "#ECE6D6"
W = 2.2
RARITY = {"common": "#8B909C", "uncommon": "#58C153", "rare": "#3B95EA", "epic": "#A35EE9", "legendary": "#E9A12B"}


def stroke(d, w=W, c=INK):
    return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="square" stroke-linejoin="miter"/>'


def fill(d, c=INK):
    return f'<path d="{d}" fill="{c}"/>'


STAVE = "M12 3 V21"
# one stave per tower; branches are the mechanic
SIGILS = {
    "hunter":      [STAVE, "M6 8 L12 12 L18 8", "M6 16 L12 12 L18 16"] ,              # focus: lines converge on one point
    "ricochet":    [STAVE, "M5 6 L19 10 L5 14 L19 18"],                             # bounce: a zig-zag across the stave
    "prism":       [STAVE, "M12 11 L6 5", "M12 11 L18 5", "M12 11 V3"],              # split: one becomes three
    "bell":        [STAVE, "M7 7 L12 12 L7 17", "M4 9 L7 12 L4 15"],                 # echo: the strike and its echo
    "piercer":     [STAVE, "M7 8 L12 3 L17 8", "M7 13 L12 8 L17 13"],                # pierce: double arrow through
    "marker":      [STAVE, "M12 5 L17 9 L12 13", "M12 5 L7 9 L12 13"],               # mark: the open diamond (an eye)
    "resonance":   [STAVE, "M5 8 L12 4 L19 8", "M5 16 L12 20 L19 16", "M5 8 V16", "M19 8 V16"],  # aura: a ring on the stave
    "harvest":     [STAVE, "M12 6 L17 6 L19 9", "M12 14 L7 14 L5 17"],              # reap: two hooks
    "trapper":     [STAVE, "M6 13 L12 19 L18 13", "M8 11 L12 15 L16 11"],           # trap: closing jaws at the foot
    "sentinel":    [STAVE, "M6 6 H18 V12 L12 17 L6 12 Z"],                          # guard: a shield on the stave
    "rhythm":      [STAVE, "M12 6 H17", "M12 11 H17", "M12 16 H17"],                 # beat: three even notches
    "current":     [STAVE, "M12 7 L17 10", "M12 12 L17 15", "M7 10 L12 7", "M7 15 L12 12"],  # flow: chevrons downstream
    "disruptor":   ["M12 3 V10", "M12 14 V21", "M8 10 L16 14", "M7 6 L10 8", "M14 16 L17 18"],  # break: the cracked stave
    "executioner": [STAVE, "M12 4 L19 2 V13 L12 11 Z", "M12 4 L5 2 V13 L12 11 Z"],  # blade: a double axe on the haft
}
RARITY_OF = {"hunter": "uncommon", "ricochet": "rare", "prism": "rare", "bell": "epic", "piercer": "uncommon",
             "marker": "common", "resonance": "epic", "harvest": "uncommon", "trapper": "uncommon", "sentinel": "common",
             "rhythm": "common", "current": "common", "disruptor": "rare", "executioner": "legendary"}


def glyph(id_, c=INK, w=W):
    out = []
    for d in SIGILS[id_]:
        if d.endswith("Z") and id_ == "executioner":
            out.append(fill(d, c))
        else:
            out.append(stroke(d, w, c))
    return "".join(out)


def svg(body, size=24, view="0 0 24 24"):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="{view}">{body}</svg>'


# User 2026-11-19: the first (plain) token style is the one; the studded/crowned variant was rejected. Rarity and
# grade must not share the loot colour ladder (grade = the coloured light behind the icon). Two rarity proposals:
#   "metal": the tablet's rim + gem are a material ladder (stone, bronze, silver, gold, rune-glass);
#   "pips":  one neutral rim, rarity = number of bone gems under the glyph (1..5).
METAL = {"common": ("#8E8A96", "#5E5A66"), "uncommon": ("#C07A3E", "#7A4620"), "rare": ("#DCE3EC", "#8C96A6"),
         "epic": ("#F2C14E", "#9C6F12"), "legendary": ("#9FF3E6", "#2F8F86")}


def _detail(id_):
    """Kit-style surface detail (user 2026-11-19: "add detail like the general design"): stone speckle, one hairline
    crack, a chipped-edge highlight and a small moss tuft on the upper chamfer — deterministic per tower."""
    import random
    rnd = random.Random(id_)
    out = []
    for _ in range(14):
        x, y = rnd.uniform(16, 80), rnd.uniform(16, 80)
        if 30 < x < 66 and 20 < y < 76:
            continue                                   # keep the glyph field clean
        r = rnd.uniform(0.8, 1.8)
        out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{rnd.choice(["#3A3744", "#5E5A6B", "#403C49"])}"/>')
    corner = rnd.choice([(74, 70, 1), (22, 70, -1)])
    cx, cy, sgn = corner
    out.append(f'<path d="M{cx} {cy} l{-5 * sgn} 4 l{2 * sgn} 4 l{-4 * sgn} 5" fill="none" stroke="#2A2830" stroke-width="1.3" stroke-linecap="round"/>')
    out.append('<path d="M31 11 H50" stroke="#8C8798" stroke-width="1.4" stroke-linecap="round"/>')      # lit top edge
    out.append('<path d="M65 85 H44" stroke="#1E1C22" stroke-width="1.4" stroke-linecap="round" opacity="0.7"/>')
    # moss (user 2026-11-19: the small, quiet, randomized tufts read best — not one big clump): a thin tuft along an
    # upper chamfer, side / length / bud count vary per tower; some towers carry a second tiny tuft low down
    side = rnd.choice([0, 1])
    k = rnd.uniform(0.75, 1.1)
    tuft = (f'<g transform="translate(7 30) scale({k:.2f}) translate(-7 -30)">'
            '<path d="M7 30 Q9 22 15 18 Q19 14 26 9 Q22 15 20 19 Q14 24 12 31 Z" fill="#4F7A3A"/>'
            '<path d="M9 27 Q12 21 17 17 Q21 14 24 11 Q20 17 16 21 Q12 25 11 29 Z" fill="#7FB24E"/>'
            + "".join(f'<circle cx="{x}" cy="{y}" r="1.3" fill="#B7DB7A"/>' for x, y in rnd.sample([(14, 20), (19, 16), (11, 25)], rnd.randint(1, 2)))
            + '</g>')
    out.append(tuft if side == 0 else f'<g transform="translate(96 0) scale(-1 1)">{tuft}</g>')
    if rnd.random() < 0.35:
        low = '<path d="M6 66 Q8 71 13 74 Q10 70 9 66 Z" fill="#4F7A3A"/><path d="M7 67 Q9 70 12 72 Q10 69 9 67 Z" fill="#7FB24E"/>'
        out.append(low if side == 1 else f'<g transform="translate(96 0) scale(-1 1)">{low}</g>')
    return "".join(out)


def token(id_, rarity=None, mode="metal"):
    """Collectible tower token, 96 px: chamfered stone tablet with a carved glyph (the first, plain style)."""
    rar = rarity or RARITY_OF[id_]
    tier = list(RARITY).index(rar)
    rim, rim_dark = METAL[rar] if mode == "metal" else ("#8E8A96", "#5E5A66")
    oct_ = "M28 4 H68 L92 28 V68 L68 92 H28 L4 68 V28 Z"
    inner = "M31 11 H65 L85 31 V65 L65 85 H31 L11 65 V31 Z"
    parts = [
        f'<path d="{oct_}" fill="#2A2830"/>',
        f'<path d="M28 6 H68 L90 28 V68 L68 90 H28 L6 68 V28 Z" fill="none" stroke="{rim}" stroke-width="3"/>',
        f'<path d="M28 6 H68 L90 28 V48 H6 V28 Z" fill="none" stroke="#FFFFFF" stroke-opacity="0.18" stroke-width="1"/>',
        f'<path d="{inner}" fill="#4A4655"/>',
        '<path d="M31 11 H65 L85 31 V40 L11 40 V31 Z" fill="#55515F"/>',
        f'<path d="{inner}" fill="none" stroke="#1E1C22" stroke-width="2"/>',
        _detail(id_),
        f'<g transform="translate(20 17) scale(2.33)">{glyph(id_, "#1E1C22")}</g>',
        f'<g transform="translate(19 16) scale(2.33)">{glyph(id_)}</g>',
    ]
    if mode == "metal":
        parts.append(f'<path d="M48 78 L54 84 L48 90 L42 84 Z" fill="{rim}" stroke="{rim_dark}" stroke-width="1.5"/>')
        parts.append('<path d="M48 78 L54 84 L48 84 Z" fill="#FFFFFF" fill-opacity="0.45"/>')
    else:
        n = tier + 1
        x0 = 48 - (n - 1) * 5.5
        for i in range(n):
            x = x0 + i * 11
            parts.append(f'<path d="M{x} 79 L{x + 4.5} 84 L{x} 89 L{x - 4.5} 84 Z" fill="#ECE6D6" stroke="#1E1C22" stroke-width="1.2"/>')
    return svg("".join(parts), 96, "0 0 96 96")


def graded(id_, grade, rarity=None, mode="metal"):
    """The token in its slot: the grade is the coloured light BEHIND it (user 2026-11-19: "the light from behind the
    tower is a good idea; make it more visible, bigger"). A wide halo that spills past the token, rays behind it that
    grow with the grade (G1 none, G5 eight), a bright rim right behind the stone, and a big G badge."""
    col = ["#9AA0AC", "#5FD35A", "#3FA2FF", "#B266FF", "#FFB02E"][grade - 1]
    tok = token(id_, rarity, mode)
    inner = tok[tok.index(">") + 1:tok.rindex("</svg>")]
    rays = ""
    n_rays = [0, 4, 4, 8, 8][grade - 1]
    import math
    for i in range(n_rays):
        a0 = math.radians(i * 360 / n_rays + (22.5 if n_rays == 4 else 0) - 90)
        w = math.radians(7 if i % 2 == 0 else 5)
        L = 76 if i % 2 == 0 else 62
        p1 = (80 + L * math.cos(a0 - w), 80 + L * math.sin(a0 - w))
        p2 = (80 + L * math.cos(a0 + w), 80 + L * math.sin(a0 + w))
        rays += f'<path d="M80 80 L{p1[0]:.1f} {p1[1]:.1f} L{p2[0]:.1f} {p2[1]:.1f} Z" fill="url(#r{grade})"/>'
    strength = [0.55, 0.75, 0.85, 0.95, 1.0][grade - 1]
    body = (f'<defs><radialGradient id="g{grade}" cx="50%" cy="50%" r="50%"><stop offset="0.35" stop-color="{col}" stop-opacity="{strength}"/>'
            f'<stop offset="0.7" stop-color="{col}" stop-opacity="{strength * 0.4:.2f}"/><stop offset="1" stop-color="{col}" stop-opacity="0"/></radialGradient>'
            f'<radialGradient id="r{grade}" cx="80" cy="80" r="78" gradientUnits="userSpaceOnUse"><stop offset="0.4" stop-color="{col}" stop-opacity="0.9"/>'
            f'<stop offset="1" stop-color="{col}" stop-opacity="0"/></radialGradient></defs>'
            f'<rect x="8" y="8" width="144" height="144" rx="12" fill="#24222A" stroke="#4A4752" stroke-width="2"/>'
            f'<circle cx="80" cy="80" r="78" fill="url(#g{grade})"/>'
            f'{rays}'
            f'<path d="M58 34 H102 L128 60 V100 L102 126 H58 L32 100 V60 Z" fill="{col}" opacity="0.85"/>'
            f'<g transform="translate(32 32)">{inner}</g>'
            f'<rect x="12" y="120" width="40" height="28" rx="6" fill="#1E1C22" stroke="{col}" stroke-width="2"/>'
            f'<text x="32" y="141" text-anchor="middle" font-family="Cinzel, serif" font-weight="800" font-size="20" fill="{col}">G{grade}</text>')
    return svg(body, 160, "0 0 160 160")


def mana():
    """Faceted drop: a light and a dark facet each side, a carved stave mark."""
    body = (
        '<path d="M12 1.5 L19.5 13 L17 20 L12 22.5 L7 20 L4.5 13 Z" fill="#2D7FD0"/>'
        '<path d="M12 1.5 L12 22.5 L7 20 L4.5 13 Z" fill="#5BB4F5"/>'
        '<path d="M12 1.5 L8.2 13 L12 15.5 Z" fill="#A6DCFF"/>'
        '<path d="M12 15.5 L16 13 L19.5 13 L17 20 L12 22.5 Z" fill="#1F5E9E"/>'
        '<path d="M12 1.5 L19.5 13 L17 20 L12 22.5 L7 20 L4.5 13 Z" fill="none" stroke="#14273A" stroke-width="1.2" stroke-linejoin="round"/>'
        '<path d="M12 9 V18 M12 12 L14.5 10.5 M12 15 L9.5 13.5" fill="none" stroke="#ECF7FF" stroke-width="1.4" stroke-linecap="square"/>'
    )
    return svg(body)


def stone():
    """Faceted crystal (octahedral cut): crown facets light, pavilion dark, carved stave."""
    body = (
        '<path d="M6 3 H18 L22 9 L12 22.5 L2 9 Z" fill="#7C4CC4"/>'
        '<path d="M6 3 L2 9 H22 L18 3 Z" fill="#C9A6FF"/>'
        '<path d="M6 3 L9 9 H15 L18 3 Z" fill="#E4D2FF"/>'
        '<path d="M2 9 L12 22.5 L9 9 Z" fill="#9A6BE0"/>'
        '<path d="M15 9 L12 22.5 L22 9 Z" fill="#5B3497"/>'
        '<path d="M6 3 H18 L22 9 L12 22.5 L2 9 Z" fill="none" stroke="#24163A" stroke-width="1.2" stroke-linejoin="round"/>'
        '<path d="M12 11 V18 M12 13.5 L14 12 M12 13.5 L10 12" fill="none" stroke="#F3EAFF" stroke-width="1.3" stroke-linecap="square"/>'
    )
    return svg(body)


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "tests/artifacts/rune_lang")
    out.mkdir(parents=True, exist_ok=True)
    rows = []
    rows.append([("token_" + k, token(k)) for k in SIGILS][:7])
    rows.append([("token_" + k, token(k)) for k in SIGILS][7:])
    rows.append([("metal_" + r, token("hunter", r, "metal")) for r in RARITY])
    rows.append([("pips_" + r, token("hunter", r, "pips")) for r in RARITY])
    rows.append([("graded_%d" % g, graded("hunter", g, "uncommon")) for g in range(1, 6)])
    rows.append([("mana", mana()), ("stone", stone())])
    from PIL import Image
    sheet = Image.new("RGBA", (7 * 170 + 10, len(rows) * 170 + 10), (95, 122, 85, 255))
    for ri, row in enumerate(rows):
        for ci, (name, src) in enumerate(row):
            f = out / f"{name}.svg"
            f.write_text(src)
            png = f.with_suffix(".png")
            size = 160 if name.startswith("graded") else 96
            subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), str(f), "-o", str(png)], check=True)
            sheet.alpha_composite(Image.open(png).convert("RGBA"), (10 + ci * 170, 10 + ri * 170))
    sheet.save(out / "preview.png")
    print(out / "preview.png")


if __name__ == "__main__":
    main()
