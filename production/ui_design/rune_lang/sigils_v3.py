#!/usr/bin/env python3
"""RuneCraft "rune language" icons v3 (round 7, 2026-11-20). sigils_v1 stays the read-only anchor; this file only ADDS
what the user decisions of 2026-11-20 need (v2 = the rejected studded variant):
- token_plain(): the v1 tower token WITHOUT the in-tablet rarity gem/pips and WITHOUT moss. User decision: rarity =
  colour (the item's light behind the token), grade = the bead row UNDER the item — the tablet itself carries neither,
  and the kit has no moss any more.
- krp(): the Holy Rune Piece (Kutsal Rün Parçası, KRP/HRP) account currency — a shard broken off a holy rune stone:
  pale ivory stone, one jagged break edge, the stump of a carved stave glowing warm gold. Distinct from mana (blue
  faceted drop) and mana stone (purple octahedral crystal): irregular, ivory + gold, a broken tablet piece.
    python3 production/ui_design/rune_lang/sigils_v3.py OUT_DIR      # writes krp/token svgs + preview_v3.png
"""
import random
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sigils_v1 as SG  # noqa: E402  (anchor — read only)

INK = SG.INK
svg = SG.svg


def _detail_plain(id_):
    """v1 surface detail minus moss: speckle, one hairline crack, the lit top edge, the dark bottom edge."""
    rnd = random.Random(id_)
    out = []
    for _ in range(14):
        x, y = rnd.uniform(16, 80), rnd.uniform(16, 80)
        if 30 < x < 66 and 20 < y < 76:
            continue
        r = rnd.uniform(0.8, 1.8)
        out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{rnd.choice(["#3A3744", "#5E5A6B", "#403C49"])}"/>')
    cx, cy, sgn = rnd.choice([(74, 70, 1), (22, 70, -1)])
    out.append(f'<path d="M{cx} {cy} l{-5 * sgn} 4 l{2 * sgn} 4 l{-4 * sgn} 5" fill="none" stroke="#2A2830" stroke-width="1.3" stroke-linecap="round"/>')
    out.append('<path d="M31 11 H50" stroke="#8C8798" stroke-width="1.4" stroke-linecap="round"/>')
    out.append('<path d="M65 85 H44" stroke="#1E1C22" stroke-width="1.4" stroke-linecap="round" opacity="0.7"/>')
    return "".join(out)


def token_plain(id_):
    """Tower token, 96 px: the v1 chamfered stone tablet + carved glyph; neutral rim, no gem, no pips, no moss. The glyph
    sits 4 px lower than v1 (the freed gem row) so it is optically centred."""
    oct_ = "M28 4 H68 L92 28 V68 L68 92 H28 L4 68 V28 Z"
    inner = "M31 11 H65 L85 31 V65 L65 85 H31 L11 65 V31 Z"
    parts = [
        f'<path d="{oct_}" fill="#2A2830"/>',
        '<path d="M28 6 H68 L90 28 V68 L68 90 H28 L6 68 V28 Z" fill="none" stroke="#8E8A96" stroke-width="3"/>',
        '<path d="M28 6 H68 L90 28 V48 H6 V28 Z" fill="none" stroke="#FFFFFF" stroke-opacity="0.18" stroke-width="1"/>',
        f'<path d="{inner}" fill="#4A4655"/>',
        '<path d="M31 11 H65 L85 31 V40 L11 40 V31 Z" fill="#55515F"/>',
        f'<path d="{inner}" fill="none" stroke="#1E1C22" stroke-width="2"/>',
        _detail_plain(id_),
        f'<g transform="translate(20 21) scale(2.33)">{SG.glyph(id_, "#1E1C22")}</g>',
        f'<g transform="translate(19 20) scale(2.33)">{SG.glyph(id_)}</g>',
    ]
    return svg("".join(parts), 96, "0 0 96 96")


KRP_GOLD = "#FFC94A"        # the holy stave light (warm gold; ≠ legendary rarity #FFB02E light, ≠ button gold face)
KRP = dict(outline="#2A2416", face="#F1E9D2", lit="#FFF9EA", side="#C9BC98", dark="#9C8F6E")


def krp():
    """Holy Rune Piece, 24 grid. Outline: the original tablet edge (left + bottom, one 45° chamfer) and a jagged break
    across the top-right; the break shows the stone's thickness as a darker band; a carved stave stump glows gold."""
    k = KRP
    shard = "M3.5 9 L8 4 L10.5 6 L13 2.5 L16 5 L18.5 3.5 L21 8 L19 10.5 L21.5 14 L18 21.5 L7.5 21.5 L3.5 17.5 Z"
    body = (
        f'<path d="{shard}" fill="{k["outline"]}" stroke="{k["outline"]}" stroke-width="1.6" stroke-linejoin="round"/>'
        f'<path d="{shard}" fill="{k["face"]}"/>'
        # break thickness: the jagged top-right edge shown as a darker inner band (the fracture face)
        f'<path d="M8 4 L10.5 6 L13 2.5 L16 5 L18.5 3.5 L21 8 L19 10.5 L21.5 14 L20 15.5 L17.6 11 L19.2 8.6 L17.8 6.3 '
        f'L15.6 7.4 L13 5.4 L10.6 8.3 L8 6.8 L5.4 9.6 L3.5 9 Z" fill="{k["side"]}"/>'
        # lit upper-left of the face, dark lower-right facet (the anchor's light/dark facet language)
        f'<path d="M5.4 9.6 L8 6.8 L10.6 8.3 L13 5.4 L15.6 7.4 L12 12 L4.8 12.5 Z" fill="{k["lit"]}"/>'
        f'<path d="M20 15.5 L18 21.5 L11.5 21.5 L17.6 14.6 Z" fill="{k["dark"]}" fill-opacity="0.55"/>'
        # carved holy stave: soft gold glow, dark groove offset, gold core
        '<path d="M11 8.5 V19 M11 12 L14.8 9.3 M11 15.4 L8 13" fill="none" stroke="#FFD86B" stroke-width="4.6" '
        'stroke-opacity="0.35" stroke-linecap="square"/>'
        # round 8: a dark bronze carved channel around the gold stave so it still reads at 16–24 px on the ivory face
        '<path d="M11 8.5 V19 M11 12 L14.8 9.3 M11 15.4 L8 13" fill="none" stroke="#5A3A10" stroke-width="3.9" stroke-linecap="square"/>'
        f'<path d="M11.6 9.1 V19.6 M11.6 12.6 L15.4 9.9 M11.6 16 L8.6 13.6" fill="none" stroke="{k["outline"]}" stroke-width="1.9" stroke-linecap="square" stroke-opacity="0.55"/>'
        f'<path d="M11 8.5 V19 M11 12 L14.8 9.3 M11 15.4 L8 13" fill="none" stroke="{KRP_GOLD}" stroke-width="1.9" stroke-linecap="square"/>'
        '<path d="M11 9.5 V18" fill="none" stroke="#FFF6D2" stroke-width="0.7"/>'
        # one chip of light on the tablet's original (smooth) left edge
        '<path d="M4.4 11 V16.6" stroke="#FFFFFF" stroke-width="0.9" stroke-opacity="0.8"/>'
    )
    return svg(body)


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "work/vn3_ui_redesign/kit/sigils_v3")
    out.mkdir(parents=True, exist_ok=True)
    from PIL import Image
    items = [("krp", krp(), 96, 24), ("mana", SG.mana(), 96, 24), ("stone", SG.stone(), 96, 24)] + \
            [("token_" + k, token_plain(k), 96, 96) for k in ("hunter", "bell", "executioner")]
    items += [("krp24", krp(), 24, 24), ("mana24", SG.mana(), 24, 24), ("stone24", SG.stone(), 24, 24), ("krp16", krp(), 16, 16)]
    sheet = Image.new("RGBA", (len(items) * 116 + 20, 136), (35, 38, 58, 255))
    for i, (name, src, size, native) in enumerate(items):
        f = out / f"{name}.svg"
        f.write_text(src)
        png = f.with_suffix(".png")
        subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), str(f), "-o", str(png)], check=True)
        sheet.alpha_composite(Image.open(png).convert("RGBA"), (20 + i * 116, 20))
    sheet.save(out / "preview_v3.png")
    print(out / "preview_v3.png")


if __name__ == "__main__":
    main()
