"""Parts for the 14 Dec Duet list (production/duet/TODO_DUET.md "Durum ve kalanlar"), authored as parametric SVG so
every seat is drawn at its own pixels (1:1, never resampled):

* `hudv3.runic_disc` (request 24 itself): the craft table's runic disc in the old `craft_circle.png` language (rune
  letters on a carved rim band, hexagram and inner ring in the field), drawn at the wheel's real size.
  `default` 256 (r 128, craft wheel / inspector), `default_220` (graft ring), `default_250` (craft ritual), and
  `glyphs` / `glyphs_250`: the letter band and the hexagram alone on a transparent canvas, white, for the ritual's
  tinted light pass (the game modulates it with the host colour).
* `hudv3.count_badge` `tall_default/tall_elite/tall_boss`: the next-wave count plate at 22x18 (was 22x16), nine-slice.
* Legacy Penpot replacements (TODO "Hâlâ eski görsel kullanan yerler"): see `plan_legacy()`.

Colours are the hudv3 kit tokens (copied from duet_parts.KIT).
"""
import math

from .duet_parts import KIT, _doc, _grad, _oct

# ----------------------------------------------------------------------------------------------- rune letters
# Twenty-four runic letters as stroke lists in a 0..1 box (x right, y down): straight staves and branches only, the
# same carved-stick alphabet as the old craft_circle art. Never real words; order is fixed so the disc is stable.
LETTERS = [
    [((0.3, 0), (0.3, 1)), ((0.3, 0.15), (0.75, 0.0)), ((0.3, 0.42), (0.75, 0.27))],          # fehu-like
    [((0.25, 0), (0.25, 1)), ((0.25, 0), (0.75, 0.35)), ((0.75, 0.35), (0.75, 1))],           # uruz-like
    [((0.3, 0), (0.3, 1)), ((0.3, 0.25), (0.72, 0.5)), ((0.72, 0.5), (0.3, 0.75))],           # thurisaz-like
    [((0.3, 0), (0.3, 1)), ((0.3, 0.05), (0.72, 0.3)), ((0.3, 0.35), (0.72, 0.6))],           # ansuz-like
    [((0.28, 0), (0.28, 1)), ((0.28, 0), (0.72, 0.25)), ((0.72, 0.25), (0.28, 0.5)), ((0.28, 0.5), (0.74, 1))],
    [((0.3, 0), (0.7, 0.5)), ((0.7, 0.5), (0.3, 1))],                                          # kaunan-like
    [((0.2, 0.05), (0.8, 0.95)), ((0.8, 0.05), (0.2, 0.95))],                                  # gebo-like
    [((0.25, 0), (0.25, 1)), ((0.25, 0.05), (0.62, 0.32)), ((0.62, 0.32), (0.25, 0.6))],      # wunjo-like
    [((0.25, 0), (0.25, 1)), ((0.75, 0), (0.75, 1)), ((0.25, 0.35), (0.75, 0.6))],            # hagalaz-like
    [((0.5, 0), (0.5, 1)), ((0.22, 0.25), (0.78, 0.6))],                                       # naudiz-like
    [((0.5, 0), (0.5, 1))],                                                                    # isaz
    [((0.5, 0), (0.5, 0.45)), ((0.25, 0.25), (0.5, 0.45)), ((0.75, 0.25), (0.5, 0.45)),
     ((0.5, 0.55), (0.5, 1)), ((0.25, 0.75), (0.5, 0.55)), ((0.75, 0.75), (0.5, 0.55))],       # jera-like
    [((0.5, 0), (0.5, 1)), ((0.5, 0.0), (0.78, 0.22)), ((0.5, 1), (0.22, 0.78))],             # eihwaz-like
    [((0.28, 0), (0.28, 1)), ((0.28, 0.0), (0.72, 0.25)), ((0.28, 1), (0.72, 0.75)), ((0.72, 0.25), (0.72, 0.4))],
    [((0.5, 0.3), (0.5, 1)), ((0.5, 0.45), (0.2, 0.0)), ((0.5, 0.45), (0.8, 0.0))],           # algiz-like
    [((0.25, 0.0), (0.7, 0.35)), ((0.7, 0.35), (0.3, 0.65)), ((0.3, 0.65), (0.75, 1.0))],     # sowilo-like
    [((0.5, 0), (0.5, 1)), ((0.5, 0), (0.22, 0.3)), ((0.5, 0), (0.78, 0.3))],                 # tiwaz
    [((0.28, 0), (0.28, 1)), ((0.28, 0.0), (0.7, 0.25)), ((0.7, 0.25), (0.28, 0.5)),
     ((0.28, 0.5), (0.7, 0.75)), ((0.7, 0.75), (0.28, 1.0))],                                  # berkanan-like
    [((0.25, 0), (0.25, 1)), ((0.75, 0), (0.75, 1)), ((0.25, 0), (0.75, 0.4)), ((0.75, 0), (0.25, 0.4))],
    [((0.28, 0), (0.28, 1)), ((0.28, 0.0), (0.72, 0.28))],                                     # laguz-like
    [((0.5, 0.0), (0.8, 0.5)), ((0.8, 0.5), (0.5, 1.0)), ((0.5, 1.0), (0.2, 0.5)), ((0.2, 0.5), (0.5, 0.0))],
    [((0.2, 0.0), (0.8, 1.0)), ((0.8, 0.0), (0.2, 1.0)), ((0.2, 0.0), (0.2, 1.0)), ((0.8, 0.0), (0.8, 1.0))],
    [((0.5, 0.2), (0.85, 0.6)), ((0.85, 0.6), (0.5, 1.0)), ((0.5, 1.0), (0.15, 0.6)), ((0.15, 0.6), (0.5, 0.2)),
     ((0.15, 0.6), (0.15, 0.0)), ((0.85, 0.6), (0.85, 0.0))],                                  # othala-like
    [((0.5, 0), (0.5, 1)), ((0.5, 0.3), (0.2, 0.55)), ((0.5, 0.3), (0.8, 0.55))],
]


def _letter_path(idx, cx, cy, h, ang):
    """Stroke path of letter `idx` centred on (cx, cy), height h, rotated so its top points outward (ang radians)."""
    w = h * 0.62
    rot = ang + math.pi / 2          # letter "up" = radial outward
    cs, sn = math.cos(rot), math.sin(rot)
    d = []
    for (x0, y0), (x1, y1) in LETTERS[idx % len(LETTERS)]:
        pts = []
        for x, y in ((x0, y0), (x1, y1)):
            lx, ly = (x - 0.5) * w, (y - 0.5) * h
            pts.append((cx + lx * cs - ly * sn, cy + lx * sn + ly * cs))
        d.append(f"M{pts[0][0]:.2f} {pts[0][1]:.2f} L{pts[1][0]:.2f} {pts[1][1]:.2f}")
    return " ".join(d)


def _ring(cx, cy, r, stroke, width, opacity=1.0):
    return (f'<circle cx="{cx:.2f}" cy="{cy:.2f}" r="{r:.2f}" fill="none" stroke="{stroke}" stroke-width="{width:.2f}" '
            f'stroke-opacity="{opacity:.2f}"/>')


def _hexagram(cx, cy, r):
    d = ""
    for a0 in (-90, 90):
        pts = [(cx + r * math.cos(math.radians(a0 + 120 * i)), cy + r * math.sin(math.radians(a0 + 120 * i))) for i in range(3)]
        d += "M" + " L".join(f"{x:.2f} {y:.2f}" for x, y in pts) + " Z "
    return d.strip()


def runic_disc(s, scale, glyphs_only=False):
    """The craft table disc at s px (r = s/2). Old craft_circle language at native size: dark stone disc with a carved
    rim, a rune band between two engraved rings with 24 cyan letters, a hexagram inscribed in the field and an inner
    ring under the centre socket. Every line keeps a 1 px carved shadow under it (light from the top left)."""
    k = s / 256
    cx = cy = s / 2
    R = s / 2
    letters_n = 24
    band_o, band_i = R - 9 * k, R - 33 * k          # the rune band
    letter_r = (band_o + band_i) / 2
    letter_h = 12.5 * k
    hex_r = band_i - 3.5 * k
    inner_r = hex_r * 0.6
    lw = max(1.3, 1.7 * k)                           # letter stroke
    line = max(1.0, 1.35 * k)                        # engraved line
    sh = max(0.8, 1.0 * k)                           # carved shadow offset
    letters = " ".join(_letter_path(i * 7, cx + letter_r * math.cos(a), cy + letter_r * math.sin(a), letter_h, a)
                       for i, a in enumerate(math.radians(-90 + 360 * j / letters_n) for j in range(letters_n)))
    hexd = _hexagram(cx, cy, hex_r)
    if glyphs_only:
        # light pass for the ritual: the same letters and lines, white, no stone (the game tints and adds it)
        body = (f'<path d="{letters}" fill="none" stroke="#FFFFFF" stroke-width="{lw:.2f}" stroke-linecap="round"/>'
                f'<path d="{hexd}" fill="none" stroke="#FFFFFF" stroke-opacity="0.55" stroke-width="{line:.2f}" '
                f'stroke-linejoin="round"/>'
                + _ring(cx, cy, inner_r, "#FFFFFF", line, 0.55)
                + _ring(cx, cy, band_o, "#FFFFFF", line, 0.4) + _ring(cx, cy, band_i, "#FFFFFF", line, 0.4))
        return _doc(s, s, scale, body)
    defs = (_grad("rim", "#2C2E3C", "#121319")
            + f'<radialGradient id="field" cx="0.5" cy="0.42" r="0.6"><stop offset="0" stop-color="#22232E"/>'
              f'<stop offset="1" stop-color="#17181F"/></radialGradient>'
            + f'<radialGradient id="band" cx="0.5" cy="0.5" r="0.5"><stop offset="0.7" stop-color="#1D1F2B"/>'
              f'<stop offset="1" stop-color="#191A24"/></radialGradient>'
            + f'<radialGradient id="glow" cx="0.5" cy="0.5" r="0.5"><stop offset="0.72" stop-color="#7FE3F0" stop-opacity="0"/>'
              f'<stop offset="0.86" stop-color="#7FE3F0" stop-opacity="0.07"/><stop offset="1" stop-color="#7FE3F0" stop-opacity="0"/>'
              f'</radialGradient>')
    teal, teal_lit = "#2E4C55", "#4A7883"
    body = (
        # stone body: ink edge, carved rim lit from the top left, rune band, field
        f'<circle cx="{cx}" cy="{cy}" r="{R - 0.5:.2f}" fill="{KIT["ink"]}"/>'
        f'<circle cx="{cx}" cy="{cy}" r="{R - 2 * k:.2f}" fill="url(#rim)"/>'
        f'<circle cx="{cx}" cy="{cy}" r="{band_o:.2f}" fill="url(#band)"/>'
        f'<circle cx="{cx}" cy="{cy}" r="{band_o:.2f}" fill="url(#glow)"/>'
        f'<circle cx="{cx}" cy="{cy}" r="{band_i:.2f}" fill="url(#field)"/>'
        # lit arc on the rim's top-left (bevel highlight)
        f'<path d="M{cx - (R - 4 * k) * math.cos(math.radians(20)):.2f} {cy + (R - 4 * k) * math.sin(math.radians(20)):.2f} '
        f'A{R - 4 * k:.2f} {R - 4 * k:.2f} 0 0 1 {cx + (R - 4 * k) * math.cos(math.radians(70)):.2f} '
        f'{cy - (R - 4 * k) * math.sin(math.radians(70)):.2f}" fill="none" stroke="#FFFFFF" stroke-opacity="0.16" '
        f'stroke-width="{1.2 * k:.2f}"/>'
        # engraved rings of the band: dark groove + teal line
        + _ring(cx + sh, cy + sh, band_o, KIT["ink"], line + 0.6)
        + _ring(cx, cy, band_o, teal_lit, line)
        + _ring(cx + sh, cy + sh, band_i, KIT["ink"], line + 0.6)
        + _ring(cx, cy, band_i, teal_lit, line)
        + _ring(cx, cy, band_i - 3.2 * k, teal, line * 0.8, 0.8)
        # hexagram and inner ring, carved
        + f'<path d="{hexd}" fill="none" stroke="{KIT["ink"]}" stroke-width="{line + 1.0:.2f}" stroke-linejoin="round" '
          f'transform="translate({sh:.2f} {sh:.2f})"/>'
          f'<path d="{hexd}" fill="none" stroke="{teal}" stroke-width="{line:.2f}" stroke-linejoin="round"/>'
        + _ring(cx + sh, cy + sh, inner_r, KIT["ink"], line + 1.0)
        + _ring(cx, cy, inner_r, teal_lit, line)
        + _ring(cx, cy, inner_r - 3 * k, teal, line * 0.8, 0.7)
        # rune letters: ink shadow, then cyan
        + f'<path d="{letters}" fill="none" stroke="{KIT["ink"]}" stroke-width="{lw + 0.6:.2f}" stroke-linecap="round" '
          f'transform="translate({sh:.2f} {sh:.2f})"/>'
          f'<path d="{letters}" fill="none" stroke="{KIT["cyan"]}" stroke-width="{lw:.2f}" stroke-linecap="round"/>'
    )
    # small cyan studs on the hexagram's six points
    for i in range(6):
        a = math.radians(-90 + 60 * i)
        x, y = cx + hex_r * math.cos(a), cy + hex_r * math.sin(a)
        body += (f'<circle cx="{x + sh:.2f}" cy="{y + sh:.2f}" r="{2.2 * k:.2f}" fill="{KIT["ink"]}"/>'
                 f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{1.8 * k:.2f}" fill="{KIT["cyan"]}" fill-opacity="0.75"/>')
    return _doc(s, s, scale, body, defs)


def plan_disc():
    for state, s in (("default", 256), ("default_220", 220), ("default_250", 250)):
        yield "hudv3.runic_disc", state, s, s, (lambda sc, s=s: runic_disc(s, sc)), None, None
    for state, s in (("glyphs", 256), ("glyphs_250", 250)):
        yield "hudv3.runic_disc", state, s, s, (lambda sc, s=s: runic_disc(s, sc, True)), None, None


def count_badge_tall(kind, scale):
    """Next-wave count plate at 22x18 (TODO 14 Dec: the 11 px digit sat tight on the 22x16 plate). Same look as
    duet_parts.count_badge, two pixels taller with the digit well centred; nine-slice margins 7/7/7/7."""
    w, h, c = 22, 18, 5
    rim, top, bot = {"default": (KIT["stone_300"], KIT["night_450"], KIT["night_800"]),
                     "elite": (KIT["red_400"], "#5A2830", KIT["red_900"]),
                     "boss": (KIT["gold_300"], "#4A3A1C", "#241A0C")}[kind]
    defs = _grad("f", top, bot)
    body = (f'<path d="{_oct(0.5, 0.5, w - 1, h - 1, c)}" fill="{KIT["ink"]}"/>'
            f'<path d="{_oct(1.5, 1.5, w - 3, h - 3, c - 0.6)}" fill="url(#f)" stroke="{rim}" stroke-width="1.2"/>'
            f'<path d="M{c + 1:.2f} 2.9 H{w - c - 1:.2f}" stroke="#FFFFFF" stroke-opacity="0.18" stroke-width="0.8"/>'
            f'<path d="M{c:.2f} {h - 2.6:.2f} H{w - c:.2f}" stroke="#000000" stroke-opacity="0.30" stroke-width="0.8"/>')
    return _doc(w, h, scale, body, defs)


def plan_badge():
    for kind in ("default", "elite", "boss"):
        yield ("hudv3.count_badge", f"{kind}_tall", 22, 18, (lambda sc, k=kind: count_badge_tall(k, sc)),
               (7, 7, 7, 7), (5, 2, 5, 2))


# ------------------------------------------------------------------------------------- legacy Penpot replacements
# Penpot-era PNGs the game still loads through ui/skin.gd UISkin.tex (TODO "Hâlâ eski görsel kullanan yerler").
# Those with a factory part already are only re-mapped (see docs/reports/DUET_HANDOFF_TODO_2026-12-14.md); the ones
# below had none, so they are drawn here at their real draw sizes.

def tree_ring(s, scale):
    """Rune tree glyph ring (replaces tree_ring.png, 480). rune_tree.gd draws it at d = rr*2*240/220, so the band's
    centre line sits at 220/240 of the half size: a thin carved band with 40 cyan letters, centre transparent."""
    k = s / 480
    cx = cy = s / 2
    mid = s / 2 * 220 / 240
    half = 12 * k
    band_o, band_i = mid + half, mid - half
    line = max(1.0, 1.4 * k)
    sh = max(0.8, 1.0 * k)
    n = 40
    letters = " ".join(_letter_path(i * 5, cx + mid * math.cos(a), cy + mid * math.sin(a), 13.5 * k, a)
                       for i, a in enumerate(math.radians(-90 + 360 * j / n) for j in range(n)))
    lw = max(1.3, 1.9 * k)
    body = (_ring(cx + sh, cy + sh, mid, KIT["ink"], 2 * half + 1.0)
            + _ring(cx, cy, mid, "#363848", 2 * half)
            + _ring(cx, cy, band_o - 0.6, "#4A7883", line) + _ring(cx, cy, band_i + 0.6, "#4A7883", line)
            + f'<path d="{letters}" fill="none" stroke="{KIT["ink"]}" stroke-width="{lw + 0.6:.2f}" '
              f'stroke-linecap="round" transform="translate({sh:.2f} {sh:.2f})"/>'
              f'<path d="{letters}" fill="none" stroke="{KIT["cyan"]}" stroke-width="{lw:.2f}" stroke-linecap="round"/>')
    return _doc(s, s, scale, body)


def groove(lit, scale):
    """Chiselled groove between rune-tree sockets (replaces groove/groove_lit.png). rune_tree.gd stretches it to the
    edge length at 12 px tall; drawn 32x12 with flat ends so stretching keeps the profile."""
    w, h = 32, 12
    body = (f'<rect x="0" y="2" width="{w}" height="8" fill="{KIT["ink"]}"/>'
            f'<rect x="0" y="3" width="{w}" height="6" fill="#15161E"/>'
            f'<rect x="0" y="3" width="{w}" height="1.2" fill="#000000" fill-opacity="0.45"/>'
            f'<rect x="0" y="9" width="{w}" height="1" fill="#FFFFFF" fill-opacity="0.12"/>')
    if lit:
        body += (f'<rect x="0" y="4.6" width="{w}" height="2.8" fill="{KIT["cyan"]}" fill-opacity="0.35"/>'
                 f'<rect x="0" y="5.4" width="{w}" height="1.2" fill="{KIT["cyan_hot"]}"/>')
    else:
        body += f'<rect x="0" y="5.5" width="{w}" height="1" fill="#2E434A"/>'
    return _doc(w, h, scale, body)


NODE_RIM = {"empty": (KIT["stone_500"], KIT["night_450"]), "active": (KIT["cyan"], "#24414A"),
            "selected": (KIT["gold_300"], "#4A3A1C"), "locked": (KIT["stone_700"], KIT["night_600"])}


def tree_node(state, s, scale):
    """Ability socket of the rune tree (node_active/empty/locked/selected were never exported: the tree drew
    nothing). Octagon plate, carved rim in the state colour, dark round well where the game draws its rune gem."""
    k = s / 48
    c = s * 0.29
    rim, top = NODE_RIM[state]
    defs = _grad("f", top, KIT["night_800"])
    cx = s / 2
    wr = s * 0.30
    body = (f'<path d="{_oct(0.5, 0.5, s - 1, s - 1, c)}" fill="{KIT["ink"]}"/>'
            f'<path d="{_oct(1.5, 1.5, s - 3, s - 3, c - 0.6)}" fill="url(#f)" stroke="{rim}" stroke-width="{max(1.2, 1.6 * k):.2f}"/>'
            f'<path d="M{c + 1.5:.2f} {2.8 * k + 0.4:.2f} H{s - c - 1.5:.2f}" stroke="#FFFFFF" stroke-opacity="0.18" '
            f'stroke-width="{max(0.8, k):.2f}"/>'
            f'<circle cx="{cx:.2f}" cy="{cx:.2f}" r="{wr + 1.2 * k:.2f}" fill="#FFFFFF" fill-opacity="0.08"/>'
            f'<circle cx="{cx:.2f}" cy="{cx:.2f}" r="{wr:.2f}" fill="#0E0F15"/>'
            f'<path d="M{cx - wr * 0.86:.2f} {cx - wr * 0.5:.2f} A{wr:.2f} {wr:.2f} 0 0 1 {cx + wr * 0.86:.2f} '
            f'{cx - wr * 0.5:.2f}" fill="none" stroke="#000000" stroke-opacity="0.6" stroke-width="{max(1.0, 1.4 * k):.2f}"/>')
    if state == "locked":
        body += f'<path d="{_oct(1.5, 1.5, s - 3, s - 3, c - 0.6)}" fill="#000000" fill-opacity="0.25"/>'
    return _doc(s, s, scale, body, defs)


BADGE = {"dark": (KIT["stone_700"], KIT["night_500"], KIT["night_800"]),
         "rune": (KIT["cyan"], "#24414A", "#122127"),
         "gold": (KIT["gold_300"], "#4A3A1C", "#241A0C")}


def value_badge(kind, scale):
    """Small value badge (replaces badge_dark / badge_rune / badge8): widgets.gd draws it 16 px tall at any width,
    nine-slice margins 5."""
    w, h, c = 16, 16, 4
    rim, top, bot = BADGE[kind]
    defs = _grad("f", top, bot)
    body = (f'<path d="{_oct(0.5, 0.5, w - 1, h - 1, c)}" fill="{KIT["ink"]}"/>'
            f'<path d="{_oct(1.5, 1.5, w - 3, h - 3, c - 0.6)}" fill="url(#f)" stroke="{rim}" stroke-width="1"/>'
            f'<path d="M{c + 0.5:.2f} 2.7 H{w - c - 0.5:.2f}" stroke="#FFFFFF" stroke-opacity="0.16" stroke-width="0.8"/>')
    return _doc(w, h, scale, body, defs)


def fx_glow(s, scale):
    """Soft white light disc for tinted glows (replaces vfx_glow.png): the game modulates colour and alpha."""
    defs = ('<radialGradient id="g" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#FFFFFF" stop-opacity="1"/>'
            '<stop offset="0.25" stop-color="#FFFFFF" stop-opacity="0.55"/><stop offset="0.6" stop-color="#FFFFFF" '
            'stop-opacity="0.14"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></radialGradient>')
    return _doc(s, s, scale, f'<rect width="{s}" height="{s}" fill="url(#g)"/>', defs)


def fx_spark(s, scale):
    """Four-point rune spark (replaces vfx_spark.png / vfx8_spark.png), white for tinting: a thin 45-degree star with
    a short cross and a soft core."""
    c = s / 2
    L, t, l2 = s * 0.48, s * 0.07, s * 0.24
    star = (f"M{c:.2f} {c - L:.2f} L{c + t:.2f} {c - t:.2f} L{c + L:.2f} {c:.2f} L{c + t:.2f} {c + t:.2f} "
            f"L{c:.2f} {c + L:.2f} L{c - t:.2f} {c + t:.2f} L{c - L:.2f} {c:.2f} L{c - t:.2f} {c - t:.2f} Z")
    small = (f"M{c - l2:.2f} {c - l2:.2f} L{c:.2f} {c - t * 0.6:.2f} L{c + l2:.2f} {c - l2:.2f} L{c + t * 0.6:.2f} {c:.2f} "
             f"L{c + l2:.2f} {c + l2:.2f} L{c:.2f} {c + t * 0.6:.2f} L{c - l2:.2f} {c + l2:.2f} L{c - t * 0.6:.2f} {c:.2f} Z")
    defs = ('<radialGradient id="g" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.8"/>'
            '<stop offset="0.35" stop-color="#FFFFFF" stop-opacity="0.2"/><stop offset="1" stop-color="#FFFFFF" '
            'stop-opacity="0"/></radialGradient>')
    body = (f'<circle cx="{c}" cy="{c}" r="{c * 0.6:.2f}" fill="url(#g)"/>'
            f'<path d="{small}" fill="#FFFFFF" fill-opacity="0.55"/><path d="{star}" fill="#FFFFFF"/>')
    return _doc(s, s, scale, body, defs)


def die(s, scale):
    """Bone die of the die pack (replaces rune/pack__die__idle and die16): front face with four carved pips round a gold rune diamond (the old die's mark) and a
    narrow top face catching the light, 45-degree chamfers like every other plate. card_v8.gd shows it at 60,
    pack_stage.gd's blank die at about 128."""
    k = s / 60
    c = 9 * k
    top_h = 9 * k
    defs = (_grad("face", "#F4ECDC", "#CDBFA4") + _grad("top", "#FFF8EA", "#E6DAC2")
            + _grad("side", "#B9AA8C", "#8E8068"))
    fx, fy, fw, fh = 4 * k, 4 * k + top_h, s - 8 * k, s - 8 * k - top_h
    top = (f"M{fx + c:.2f} {fy:.2f} L{fx + c + top_h * 0.7:.2f} {fy - top_h:.2f} H{fx + fw - c + top_h * 0.7:.2f} "
           f"L{fx + fw - c:.2f} {fy:.2f} Z")
    side = (f"M{fx + fw - c:.2f} {fy:.2f} L{fx + fw - c + top_h * 0.7:.2f} {fy - top_h:.2f} L{fx + fw + top_h * 0.5:.2f} "
            f"{fy + c - top_h * 0.6:.2f} V{fy + fh - c - top_h * 0.4:.2f} L{fx + fw:.2f} {fy + fh - c:.2f} V{fy + c:.2f} Z")
    pr = 4.2 * k
    pips = ((0.25, 0.25), (0.75, 0.25), (0.25, 0.75), (0.75, 0.75))
    body = (f'<path d="{_oct(fx + 2 * k, fy + 3 * k, fw, fh, c)}" fill="#000000" fill-opacity="0.35"/>'
            f'<path d="{side}" fill="url(#side)" stroke="{KIT["ink"]}" stroke-width="{max(1.0, 1.2 * k):.2f}" stroke-linejoin="round"/>'
            f'<path d="{top}" fill="url(#top)" stroke="{KIT["ink"]}" stroke-width="{max(1.0, 1.2 * k):.2f}" stroke-linejoin="round"/>'
            f'<path d="{_oct(fx, fy, fw, fh, c)}" fill="url(#face)" stroke="{KIT["ink"]}" stroke-width="{max(1.0, 1.4 * k):.2f}"/>'
            f'<path d="M{fx + c:.2f} {fy + 2 * k:.2f} H{fx + fw - c:.2f}" stroke="#FFFFFF" stroke-opacity="0.6" '
            f'stroke-width="{max(0.8, 1.0 * k):.2f}"/>')
    for u, v in pips:
        x, y = fx + fw * u, fy + fh * v
        body += (f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{pr + 0.8 * k:.2f}" fill="#FFFFFF" fill-opacity="0.5"/>'
                 f'<circle cx="{x:.2f}" cy="{y - 0.5 * k:.2f}" r="{pr:.2f}" fill="#3A2A1C"/>'
                 f'<circle cx="{x - 0.6 * k:.2f}" cy="{y - 1.2 * k:.2f}" r="{pr * 0.55:.2f}" fill="#1C140C"/>')
    # gold rune diamond in the middle of the face, carved: the die belongs to the rune merchants
    cx, cy, r = fx + fw / 2, fy + fh / 2, 9 * k
    dia = lambda rr: f"M{cx:.2f} {cy - rr:.2f} L{cx + rr:.2f} {cy:.2f} L{cx:.2f} {cy + rr:.2f} L{cx - rr:.2f} {cy:.2f} Z"
    body += (f'<path d="{dia(r + 1.4 * k)}" fill="#3A2A1C"/><path d="{dia(r)}" fill="{KIT["gold_300"]}"/>'
             f'<path d="{dia(r * 0.45)}" fill="{KIT["bone"]}"/>')
    return _doc(s, s, scale, body, defs)


def plan_legacy():
    for state, s in (("default", 480), ("default_320", 320)):
        yield "hudv3.tree_ring", state, s, s, (lambda sc, s=s: tree_ring(s, sc)), None, None
    for state in ("default", "lit"):
        yield "hudv3.groove", state, 32, 12, (lambda sc, lit=state == "lit": groove(lit, sc)), (4, 0, 4, 0), (0, 0, 0, 0)
    for size in (48, 40, 32):
        for state in ("empty", "active", "selected", "locked"):
            name = state if size == 48 else f"{state}_{size}"
            yield "hudv3.tree_node", name, size, size, (lambda sc, st=state, s=size: tree_node(st, s, sc)), None, None
    for kind in ("dark", "rune", "gold"):
        yield "hudv3.value_badge", kind, 16, 16, (lambda sc, k=kind: value_badge(k, sc)), (5, 5, 5, 5), (5, 2, 5, 2)
    for state, s in (("default", 128), ("default_64", 64)):
        yield "hudv3.fx_glow", state, s, s, (lambda sc, s=s: fx_glow(s, sc)), None, None
    for state, s in (("default", 32), ("default_16", 16), ("default_128", 128)):
        yield "hudv3.fx_spark", state, s, s, (lambda sc, s=s: fx_spark(s, sc)), None, None
    for state, s in (("default", 60), ("default_128", 128)):
        yield "hudv3.die", state, s, s, (lambda sc, s=s: die(s, sc)), None, None


def plan():
    yield from plan_disc()
    yield from plan_badge()
    yield from plan_legacy()


def publish(runner, output, entries, write_entry):
    jobs = []
    for id, state, w, h, make, margins, content in plan():
        for scale in (1, 2):
            jobs.append((id, state, w, h, scale, make(scale), margins, content))
    rasters = runner.batch([job[5] for job in jobs])
    for (id, state, w, h, scale, _, margins, content), raster in zip(jobs, rasters):
        dims = [w * scale, h * scale]
        meta = {}
        rect = [0, 0, *dims]
        if margins is not None:
            meta = {"margins": [m * scale for m in margins], "edges": "tile"}
            l, t, r, b = (m * scale for m in content)
            rect = [l, t, dims[0] - l - r, dims[1] - t - b]
        write_entry(output, entries, id, state, scale, raster.png, dims, rect, **meta)
    return len(jobs)
