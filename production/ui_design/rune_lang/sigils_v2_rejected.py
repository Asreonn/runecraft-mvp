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
W = 2.6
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


def token(id_, rarity=None):
    """Collectible tower token, 96 px: chamfered stone tablet, carved glyph, gem = rarity. The frame grows richer
    with rarity (a collection reads as tiers): common plain stone rim; uncommon + coloured inlay; rare + corner
    studs; epic + an inner notched rune border; legendary + gold crown points and a bigger gem."""
    rar = rarity or RARITY_OF[id_]
    r = RARITY[rar]
    tier = list(RARITY).index(rar)
    oct_ = "M28 4 H68 L92 28 V68 L68 92 H28 L4 68 V28 Z"
    inner = "M31 11 H65 L85 31 V65 L65 85 H31 L11 65 V31 Z"
    parts = []
    if tier >= 4:   # crown points top and bottom
        parts.append(f'<path d="M40 6 L48 -1 L56 6 Z M40 90 L48 97 L56 90 Z" fill="{r}" stroke="#1E1C22" stroke-width="1.5"/>')
    parts.append(f'<path d="{oct_}" fill="#2A2830" stroke="#1E1C22" stroke-width="1.5"/>')
    parts.append(f'<path d="M28 6.5 H68 L89.5 28 V68 L68 89.5 H28 L6.5 68 V28 Z" fill="none" stroke="{r if tier >= 1 else "#8E8A96"}" stroke-width="{3.5 if tier >= 1 else 3}"/>')
    parts.append(f'<path d="{inner}" fill="#4A4655"/>')
    parts.append('<path d="M31 11 H65 L85 31 V40 L11 40 V31 Z" fill="#55515F"/>')
    parts.append(f'<path d="{inner}" fill="none" stroke="#1E1C22" stroke-width="2"/>')
    if tier >= 3:   # notched inner rune border
        parts.append(f'<path d="M33 15 H63 L81 33 V63 L63 81 H33 L15 63 V33 Z" fill="none" stroke="{r}" stroke-opacity="0.75" stroke-width="1.6" stroke-dasharray="5 3"/>')
    if tier >= 2:   # corner studs
        for x, y in [(16, 16), (80, 16), (16, 80), (80, 80)]:
            parts.append(f'<rect x="{x - 3.5}" y="{y - 3.5}" width="7" height="7" transform="rotate(45 {x} {y})" fill="{r}" stroke="#1E1C22" stroke-width="1.2"/>')
    parts.append(f'<g transform="translate(17.5 14.5) scale(2.55)">{glyph(id_, "#1E1C22")}</g>')
    parts.append(f'<g transform="translate(16.5 13.5) scale(2.55)">{glyph(id_)}</g>')
    gs = 9 if tier >= 4 else 7
    parts.append(f'<path d="M48 {84 - gs} L{48 + gs} 84 L48 {84 + gs} L{48 - gs} 84 Z" fill="{r if tier >= 1 else "#8E8A96"}" stroke="#1E1C22" stroke-width="1.5"/>')
    parts.append(f'<path d="M48 {84 - gs} L{48 + gs} 84 L48 84 Z" fill="#FFFFFF" fill-opacity="0.4"/>')
    return svg("".join(parts), 96, "0 -2 96 100")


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
    files = []
    for k in SIGILS:
        (out / f"sigil_{k}.svg").write_text(svg(glyph(k)))
        (out / f"token_{k}.svg").write_text(token(k))
        files.append(out / f"token_{k}.svg")
    for rar in RARITY:
        (out / f"ladder_{rar}.svg").write_text(token("hunter", rar))
        files.append(out / f"ladder_{rar}.svg")
    (out / "mana.svg").write_text(mana())
    (out / "stone.svg").write_text(stone())
    # preview: tokens at 96, then mana / stone at 72
    pngs = []
    for f in files + [out / "mana.svg", out / "stone.svg"]:
        p = f.with_suffix(".png")
        subprocess.run(["rsvg-convert", "-w", "96", "-h", "96", str(f), "-o", str(p)], check=True)
        pngs.append(p)
    from PIL import Image
    sheet = Image.new("RGBA", (8 * 108 + 8, 3 * 108 + 8), (95, 122, 85, 255))
    for i, p in enumerate(pngs):
        im = Image.open(p).convert("RGBA")
        sheet.alpha_composite(im, (8 + (i % 8) * 108, 8 + (i // 8) * 108))
    sheet.save(out / "preview.png")
    print(out / "preview.png")


if __name__ == "__main__":
    main()
