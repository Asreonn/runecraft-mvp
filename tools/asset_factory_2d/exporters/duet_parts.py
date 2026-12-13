"""New hudv3 parts for the open Duet requests (Duet, 13 Dec 2026), authored as parametric SVG so every size is drawn
crisp at its own pixels (never resampled):

* `hudv3.grade_strip` (request 5, replaces the legacy grade beads): a carved I-V plate in the grade colour,
  g1-g5 at 44x21 (default), 57x27, 72x34, 79x38 and 89x43,
* `hudv3.chip` (request 8): tiled nine-slice drag-hint chip, states ok / bad, any width,
* `hudv3.number_box` (request 14): tiled nine-slice number well, states accent / neutral / muted,
* `hudv3.craft_socket` (request 25): compact craft socket faces with the bottom lip, host_70, open_44, open_46,
  locked_42.

Colours are the hudv3 kit tokens (hex copied here so the parts render without the compiler).
"""
KIT = {"ink": "#1C1C20", "night_450": "#2D3044", "night_500": "#282C3C", "night_600": "#202438",
       "night_700": "#1B1D2A", "night_800": "#141520", "night_300": "#4A4655", "stone_50": "#F0F4F8",
       "stone_200": "#C4CCDC", "stone_300": "#ACB8CC", "stone_500": "#788098", "stone_700": "#545968",
       "bone": "#F4ECDC", "gold_50": "#FFD86B", "gold_300": "#D8A43C", "gold_600": "#8C6F30", "gold_900": "#3A240A",
       "cyan": "#7FE3F0", "cyan_hot": "#5CEBFF", "teal_dark": "#2E434A", "red_400": "#F06A5A", "red_700": "#8E353F",
       "red_900": "#4A2026"}
GRADE = {1: "#8B909C", 2: "#58C153", 3: "#3B95EA", 4: "#A35EE9", 5: "#E9A12B"}
NUMERAL = {1: "I", 2: "II", 3: "III", 4: "IV", 5: "V"}
STRIP_SIZES = ((44, 21), (57, 27), (72, 34), (79, 38), (89, 43))


def _oct(x, y, w, h, c):
    return (f"M{x + c:.2f} {y:.2f} H{x + w - c:.2f} L{x + w:.2f} {y + c:.2f} V{y + h - c:.2f} "
            f"L{x + w - c:.2f} {y + h:.2f} H{x + c:.2f} L{x:.2f} {y + h - c:.2f} V{y + c:.2f} Z")


def _doc(w, h, scale, body, defs=""):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{round(w * scale)}" height="{round(h * scale)}" '
            f'viewBox="0 0 {w} {h}" shape-rendering="geometricPrecision"><defs>{defs}</defs>{body}</svg>').encode()


def _grad(id, top, bottom, x2=0, y2=1):
    return (f'<linearGradient id="{id}" x1="0" y1="0" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{top}"/>'
            f'<stop offset="1" stop-color="{bottom}"/></linearGradient>')


def _numeral(text, cx, cy, h, color, shade):
    """Roman numeral as carved bars: I = upright bar, V = two slanted bars meeting at the foot."""
    bw = max(1.6, h * 0.24)
    vw = h * 0.62
    gap = max(1.0, h * 0.16)
    widths = [bw if ch == "I" else vw for ch in text]
    total = sum(widths) + gap * (len(text) - 1)
    x = cx - total / 2
    top, bot = cy - h / 2, cy + h / 2
    parts = []
    for ch, w in zip(text, widths):
        if ch == "I":
            parts.append(f"M{x:.2f} {top:.2f} H{x + w:.2f} V{bot:.2f} H{x:.2f} Z")
        else:
            t = bw * 1.05
            parts.append(f"M{x:.2f} {top:.2f} H{x + t:.2f} L{x + w / 2:.2f} {bot - t * 1.4:.2f} L{x + w - t:.2f} {top:.2f} "
                         f"H{x + w:.2f} L{x + w / 2 + t * 0.55:.2f} {bot:.2f} H{x + w / 2 - t * 0.55:.2f} Z")
        x += w + gap
    d = " ".join(parts)
    o = max(0.6, h * 0.09)
    return (f'<path d="{d}" fill="{shade}" transform="translate({o:.2f} {o:.2f})"/>'
            f'<path d="{d}" fill="{color}"/>'), total


def grade_strip(grade, w, h, scale):
    col = GRADE[grade]
    c = h * 0.30
    k = h / 21
    rim = 1.0 * k
    top, bottom = ("#4A3A1C", "#241A0C") if grade == 5 else (KIT["night_450"], KIT["night_700"])
    defs = _grad("f", top, bottom)
    numeral, nw = _numeral(NUMERAL[grade], w / 2, h / 2, h * 0.46, KIT["bone"] if grade < 5 else KIT["gold_50"],
                           KIT["ink"])
    wing_y = h / 2
    inset = 1.0 + rim + c * 0.55
    wing_l0, wing_l1 = inset, w / 2 - nw / 2 - 3.2 * k
    wing_r0, wing_r1 = w / 2 + nw / 2 + 3.2 * k, w - inset
    tick = 2.2 * k
    wings = ""
    for x0, x1, tip in ((wing_l0, wing_l1, wing_l1), (wing_r0, wing_r1, wing_r0)):
        if x1 - x0 > 2:
            wings += (f'<path d="M{x0:.2f} {wing_y - 0.7 * k:.2f} H{x1:.2f} V{wing_y + 0.7 * k:.2f} H{x0:.2f} Z" fill="{col}" '
                      f'opacity="0.85"/>'
                      f'<path d="M{tip - tick:.2f} {wing_y:.2f} L{tip:.2f} {wing_y - tick:.2f} L{tip + tick:.2f} {wing_y:.2f} '
                      f'L{tip:.2f} {wing_y + tick:.2f} Z" fill="{col}"/>')
    body = (f'<path d="{_oct(0.5, 0.5, w - 1, h - 1, c)}" fill="{KIT["ink"]}"/>'
            f'<path d="{_oct(0.5 + rim, 0.5 + rim, w - 1 - 2 * rim, h - 1 - 2 * rim, c - rim * 0.6)}" fill="url(#f)" '
            f'stroke="{col}" stroke-width="{rim * 1.2:.2f}"/>'
            f'<path d="M{c + rim:.2f} {1.2 + rim * 1.6:.2f} H{w - c - rim:.2f}" stroke="#FFFFFF" stroke-opacity="0.14" '
            f'stroke-width="{0.8 * k:.2f}"/>'
            f'{wings}{numeral}')
    return _doc(w, h, scale, body, defs)


def chip(state, scale):
    """Nine-slice drag-hint chip: 48x27, margins 10/9/10/9, centre and edges uniform along x so they tile."""
    w, h, c = 48, 27, 8
    col = KIT["cyan"] if state == "ok" else KIT["red_400"]
    glow = KIT["teal_dark"] if state == "ok" else KIT["red_900"]
    defs = _grad("f", glow, KIT["night_800"])
    body = (f'<path d="{_oct(0.5, 0.5, w - 1, h - 1, c)}" fill="{KIT["ink"]}"/>'
            f'<path d="{_oct(2, 2, w - 4, h - 4, c - 1.2)}" fill="url(#f)" stroke="{col}" stroke-width="1.6"/>'
            f'<path d="M{c + 1:.2f} 3.6 H{w - c - 1:.2f}" stroke="#FFFFFF" stroke-opacity="0.16" stroke-width="0.8"/>')
    return _doc(w, h, scale, body, defs)


def number_box(state, scale):
    """Nine-slice number well: 64x64, margins 16, flat centre (tiles both ways), lit top lip and shadow foot."""
    w = h = 64
    c = 10
    rim = {"accent": KIT["gold_300"], "neutral": KIT["stone_500"], "muted": KIT["night_300"]}[state]
    lip = {"accent": KIT["gold_50"], "neutral": KIT["stone_200"], "muted": KIT["stone_700"]}[state]
    fill = {"accent": KIT["night_450"], "neutral": KIT["night_500"], "muted": KIT["night_700"]}[state]
    body = (f'<path d="{_oct(0.5, 0.5, w - 1, h - 1, c)}" fill="{KIT["ink"]}"/>'
            f'<path d="{_oct(2, 2, w - 4, h - 4, c - 1.2)}" fill="{rim}"/>'
            f'<path d="{_oct(4, 4, w - 8, h - 8, c - 2.4)}" fill="{fill}"/>'
            f'<path d="M{c + 2:.2f} 5.2 H{w - c - 2:.2f}" stroke="{lip}" stroke-opacity="0.55" stroke-width="1.2"/>'
            f'<path d="M5 {h - 9:.2f} H{w - 5} V{h - 4.6:.2f} L{w - 7.4:.2f} {h - 4:.2f} H7.4 L5 {h - 4.6:.2f} Z" '
            f'fill="#000000" fill-opacity="0.28"/>')
    return _doc(w, h, scale, body)


def craft_socket(kind, s, scale):
    """Compact craft socket face: 45-degree octagon, stone rim lit from the top, darker bottom lip, deep well."""
    c = s * 0.27
    rim = max(3.0, s * 0.085)
    lip = max(2.0, s * 0.06)
    locked = kind == "locked"
    top, bottom = ((KIT["night_300"], KIT["night_600"]) if locked else (KIT["stone_200"], KIT["stone_500"]))
    lipc = KIT["night_700"] if locked else KIT["stone_700"]
    well_t, well_b = (KIT["night_800"], KIT["night_800"]) if locked else (KIT["night_700"], "#0E0F18")
    defs = _grad("r", top, bottom) + _grad("w", well_t, well_b)
    o = 0.5
    body = (f'<path d="{_oct(o, o, s - 2 * o, s - 2 * o, c)}" fill="{KIT["ink"]}"/>'
            f'<path d="{_oct(1.5, 1.5, s - 3, s - 3, c - 0.6)}" fill="url(#r)"/>'
            # bottom lip: the lower band of the rim in shadow
            f'<clipPath id="lip"><rect x="0" y="{s - 1.5 - rim - lip * 0.4:.2f}" width="{s}" height="{rim + lip}"/></clipPath>'
            f'<path d="{_oct(1.5, 1.5, s - 3, s - 3, c - 0.6)}" fill="{lipc}" clip-path="url(#lip)"/>'
            f'<path d="{_oct(1.5 + rim, 1.5 + rim, s - 3 - 2 * rim, s - 3 - 2 * rim - lip, c - rim * 0.55)}" '
            f'fill="url(#w)" stroke="{KIT["ink"]}" stroke-width="1"/>'
            f'<path d="M{c + 1:.2f} {2.6:.2f} H{s - c - 1:.2f}" stroke="#FFFFFF" stroke-opacity="{0.10 if locked else 0.45}" '
            f'stroke-width="1"/>')
    cx, cy = s / 2, 1.5 + rim + (s - 3 - 2 * rim - lip) / 2
    if kind == "open":
        r = s * 0.13
        body += (f'<path d="M{cx:.2f} {cy - r:.2f} L{cx + r:.2f} {cy:.2f} L{cx:.2f} {cy + r:.2f} L{cx - r:.2f} {cy:.2f} Z" '
                 f'fill="none" stroke="{KIT["cyan"]}" stroke-opacity="0.55" stroke-width="1.2"/>')
    elif locked:
        bw, bh = s * 0.36, max(2.0, s * 0.07)
        body += (f'<rect x="{cx - bw / 2:.2f}" y="{cy - bh / 2:.2f}" width="{bw:.2f}" height="{bh:.2f}" rx="{bh / 2:.2f}" '
                 f'fill="{KIT["stone_700"]}"/>')
    return _doc(s, s, scale, body, defs)


def plan():
    """(id, state, w, h, make(scale) -> svg bytes, nine-slice margins or None, content margins or None)."""
    for w, h in STRIP_SIZES:
        for g in range(1, 6):
            state = f"g{g}" if (w, h) == STRIP_SIZES[0] else f"g{g}_{w}"
            yield "hudv3.grade_strip", state, w, h, (lambda sc, g=g, w=w, h=h: grade_strip(g, w, h, sc)), None, None
    for state in ("ok", "bad"):
        yield "hudv3.chip", state, 48, 27, (lambda sc, st=state: chip(st, sc)), (10, 9, 10, 9), (12, 4, 12, 4)
    for state in ("accent", "neutral", "muted"):
        yield "hudv3.number_box", state, 64, 64, (lambda sc, st=state: number_box(st, sc)), (16, 16, 16, 16), (10, 8, 10, 10)
    for state, kind, s in (("host_70", "host", 70), ("open_44", "open", 44), ("open_46", "open", 46),
                           ("locked_42", "locked", 42)):
        yield "hudv3.craft_socket", state, s, s, (lambda sc, k=kind, s=s: craft_socket(k, s, sc)), None, None
    yield from plan_playtest()
    yield from plan_loading()
    yield from plan_relic()
    yield from plan_relic_polish()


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
    for scale in (1, 2):                  # raster-only: the wordmark needs the real Cinzel font
        dims = [640 * scale, 120 * scale]
        write_entry(output, entries, "hudv3.load_title", "default", scale, wordmark_png(scale), dims, [0, 0, *dims])
    return len(jobs) + 2


# --- 13 Dec playtest list (production/duet/TODO_DUET.md) ------------------------------------------------------------
import json as _json
import math as _math
from pathlib import Path as _Path

_ICONS = _Path(__file__).resolve().parents[1] / "icons/ui"
LETTER_GROUPS = ("city", "trade", "military", "rune", "temple", "mine", "blood", "merchants")   # data/events_v1.json
RARITY = {"common": "#8B909C", "rare": "#3B95EA", "epic": "#A35EE9", "legendary": "#E9A12B"}   # ui/style_v8.gd RARITY
RARITY_GEMS = {"common": 1, "rare": 2, "epic": 3, "legendary": 4}
FAITH_SHAPES = {"small": 50, "notable": 62, "mechanic": 62, "keystone": 78, "trunk": 104}          # faith_tree_view SIDE


def _glyph(name, cx, cy, size, lit, shade):
    """A carved 48 px glyph from icons/ui/<name>.json at `size` px, centred: lit layer + its shade layer."""
    spec = _json.loads((_ICONS / f"{name}.json").read_text())
    out = []
    def walk(layers):
        for layer in layers:
            if layer.get("type") == "compound_path":
                d = " ".join(layer["d"]) if isinstance(layer["d"], list) else layer["d"]
                out.append((d, layer.get("opacity", 1)))
            walk(layer.get("layers", []))
    walk(spec["layers"])
    k = size / 48
    body = ""
    for d, op in out:
        body += f'<path d="{d}" fill="{lit if op >= 1 else shade}" fill-rule="nonzero"/>'
    return f'<g transform="translate({cx:.2f} {cy:.2f}) scale({k:.4f})">{body}</g>'


def _wax(cx, cy, r, lobes=11, amp=0.07):
    pts = []
    for i in range(lobes * 6):
        a = 2 * _math.pi * i / (lobes * 6)
        rr = r * (1 - amp + amp * _math.cos(lobes * a))
        pts.append(f"{cx + rr * _math.cos(a):.2f} {cy + rr * _math.sin(a):.2f}")
    return "M" + " L".join(pts) + " Z"


def letter_badge(group, risky, s, scale):
    """Castle-letter source badge for the HUD list row: ordinary = parchment octagon with a gold rim and an ink glyph,
    risky = red wax seal (lobed edge, so it reads without colour) with a bone glyph."""
    cx = cy = s / 2
    if risky:
        defs = _grad("f", "#C24A44", "#6E2228")
        body = (f'<path d="{_wax(cx, cy + 0.6, s * 0.48)}" fill="{KIT["ink"]}"/>'
                f'<path d="{_wax(cx, cy, s * 0.46)}" fill="url(#f)"/>'
                f'<circle cx="{cx}" cy="{cy}" r="{s * 0.34:.2f}" fill="none" stroke="#000000" stroke-opacity="0.22" stroke-width="1"/>'
                f'<path d="M{s * 0.26:.2f} {s * 0.2:.2f} A{s * 0.36:.2f} {s * 0.36:.2f} 0 0 1 {s * 0.74:.2f} {s * 0.2:.2f}" '
                f'fill="none" stroke="#FFFFFF" stroke-opacity="0.25" stroke-width="1"/>'
                + _glyph(f"letter_{group}", cx, cy, s * 0.6, KIT["bone"], "#E0B8A8"))
    else:
        defs = _grad("f", "#EFE4CC", "#C9B48C")
        c = s * 0.29
        body = (f'<path d="{_oct(0.5, 0.5, s - 1, s - 1, c)}" fill="{KIT["ink"]}"/>'
                f'<path d="{_oct(1.5, 1.5, s - 3, s - 3, c - 0.6)}" fill="url(#f)" stroke="{KIT["gold_300"]}" stroke-width="1.6"/>'
                f'<path d="M{c + 1:.2f} 3 H{s - c - 1:.2f}" stroke="#FFFFFF" stroke-opacity="0.6" stroke-width="0.9"/>'
                + _glyph(f"letter_{group}", cx, cy, s * 0.6, "#3A2E22", "#7A6448"))
    return _doc(s, s, scale, body, defs)


def count_badge(kind, scale):
    """Wave-mix count plate (nine-slice, 22x16, margins 7/6/7/6): sits at the cell's bottom-right corner under the
    count label. default = stone, elite = red, boss = gold."""
    w, h, c = 22, 16, 5
    rim, top, bot = {"default": (KIT["stone_300"], KIT["night_450"], KIT["night_800"]),
                     "elite": (KIT["red_400"], "#5A2830", KIT["red_900"]),
                     "boss": (KIT["gold_300"], "#4A3A1C", "#241A0C")}[kind]
    defs = _grad("f", top, bot)
    body = (f'<path d="{_oct(0.5, 0.5, w - 1, h - 1, c)}" fill="{KIT["ink"]}"/>'
            f'<path d="{_oct(1.5, 1.5, w - 3, h - 3, c - 0.6)}" fill="url(#f)" stroke="{rim}" stroke-width="1.2"/>'
            f'<path d="M{c + 1:.2f} 2.9 H{w - c - 1:.2f}" stroke="#FFFFFF" stroke-opacity="0.18" stroke-width="0.8"/>')
    return _doc(w, h, scale, body, defs)


def rarity_mark(rarity, w, h, scale):
    """Replaces the bead row under the relic socket (TODO 'Bir kamp düştü'): a cut gem in the rarity colour on a
    carved bar, with 1-4 studs each side by rank so the rank reads without colour; epic and legendary glow."""
    col = RARITY[rarity]
    rank = RARITY_GEMS[rarity]
    k = h / 34
    cx, cy = w / 2, h / 2
    gr = h * 0.40
    defs = (_grad("g", "#FFFFFF", col) + _grad("b", KIT["night_450"], KIT["night_800"]))
    bar_h = 9 * k
    bar = (f'<path d="{_oct(2 * k, cy - bar_h / 2, w - 4 * k, bar_h, bar_h * 0.45)}" fill="{KIT["ink"]}"/>'
           f'<path d="{_oct(3 * k, cy - bar_h / 2 + k, w - 6 * k, bar_h - 2 * k, bar_h * 0.38)}" fill="url(#b)" '
           f'stroke="{col}" stroke-opacity="0.75" stroke-width="{1.0 * k:.2f}"/>')
    # rank studs along the bar, both sides of the gem (1-4)
    studs = ""
    for i in range(rank):
        for side in (-1, 1):
            x = cx + side * (gr + 6 * k + i * 6.5 * k)
            studs += (f'<path d="M{x:.2f} {cy - 2.6 * k:.2f} L{x + 2.6 * k:.2f} {cy:.2f} L{x:.2f} {cy + 2.6 * k:.2f} '
                      f'L{x - 2.6 * k:.2f} {cy:.2f} Z" fill="{col}"/>')
    wings = ""
    if rank >= 3:                         # epic / legendary: a soft light behind the gem instead of more ornament
        defs += (f'<radialGradient id="l" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="{col}" stop-opacity="0.7"/>'
                 f'<stop offset="1" stop-color="{col}" stop-opacity="0"/></radialGradient>')
        wings = f'<circle cx="{cx:.2f}" cy="{cy:.2f}" r="{h * 0.5:.2f}" fill="url(#l)"/>'
    gem = (f'<path d="M{cx:.2f} {cy - gr - k:.2f} L{cx + gr + k:.2f} {cy:.2f} L{cx:.2f} {cy + gr + k:.2f} L{cx - gr - k:.2f} {cy:.2f} Z" '
           f'fill="{KIT["ink"]}"/>'
           f'<path d="M{cx:.2f} {cy - gr:.2f} L{cx + gr:.2f} {cy:.2f} L{cx:.2f} {cy + gr:.2f} L{cx - gr:.2f} {cy:.2f} Z" fill="{col}"/>'
           f'<path d="M{cx:.2f} {cy - gr:.2f} L{cx + gr:.2f} {cy:.2f} L{cx:.2f} {cy:.2f} Z" fill="url(#g)" opacity="0.75"/>'
           f'<path d="M{cx:.2f} {cy - gr:.2f} L{cx - gr:.2f} {cy:.2f} L{cx:.2f} {cy:.2f} Z" fill="#FFFFFF" opacity="0.18"/>'
           f'<path d="M{cx:.2f} {cy + gr:.2f} L{cx + gr:.2f} {cy:.2f} L{cx:.2f} {cy:.2f} Z" fill="#000000" opacity="0.28"/>'
           f'<path d="M{cx - gr * 0.42:.2f} {cy:.2f} L{cx:.2f} {cy - gr * 0.42:.2f} L{cx + gr * 0.42:.2f} {cy:.2f} '
           f'L{cx:.2f} {cy + gr * 0.42:.2f} Z" fill="none" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="{0.8 * k:.2f}"/>')
    return _doc(w, h, scale, wings + bar + studs + gem, defs)


R9 = {"gold": "#F2C14E", "rune": "#7FE3F0", "groove": "#0E0F16", "well": "#14151E", "collar": "#C9C3D0",
      "collar_off": "#35394E", "inner": "#232534", "line_off": "#363B52", "key_off": "#5A6074", "key_on": "#C9A35A"}


def faith_node(shape, state, scale):
    """Faith-tree stone in the round 9 skill-tree look (asrin 13 Dec: "skill tree'yi zaten tasarlamamış mıydın"):
    a groove outline, a pale collar (dark when locked), an inner well and a thin inner rim, gold when owned and cyan
    when buyable; keystones get the extra outer ring, the trunk is the centre emblem. No state glows: selection is
    the code's light around the stone. Canvas = SIDE + 2 margin (unchanged), glyph on top as before."""
    s = FAITH_SHAPES[shape]
    m = {"keystone": 13, "trunk": 10}.get(shape, 6)
    W = s + 2 * m
    cx = cy = W / 2
    r = s / 2
    on = state in ("owned", "maxed")
    lit = state != "locked"

    def oc(rr, ch):
        return _oct(cx - rr, cy - rr, rr * 2, rr * 2, ch)
    body = ""
    if shape == "keystone":
        ob = r + 6
        body += (f'<path d="{oc(ob + 1.5, (ob + 1.5) * 0.58)}" fill="{R9["groove"]}"/>'
                 f'<path d="{oc(ob, ob * 0.58)}" fill="{R9["key_on"] if on else R9["key_off"]}"/>')
    collar = "#E6CF8E" if state == "maxed" else (R9["collar"] if lit else R9["collar_off"])
    body += (f'<path d="{oc(r + 1.6, r * 0.56 + 1)}" fill="{R9["groove"]}"/>'
             f'<path d="{oc(r, r * 0.56)}" fill="{collar}"/>'
             f'<path d="M{cx - r * 0.44:.2f} {cy - r + 0.9:.2f} H{cx + r * 0.44:.2f}" stroke="#FFFFFF" '
             f'stroke-opacity="{0.35 if lit else 0.08}" stroke-width="0.9"/>')
    ir = r - max(3.0, r * 0.2)
    body += f'<path d="{oc(ir, ir * 0.5)}" fill="{R9["inner"]}" stroke="{R9["groove"]}" stroke-width="1"/>'
    rim_w = 2.0 if shape == "trunk" else 1.8
    if on:
        body += f'<path d="{oc(r - 2.5, r * 0.56 * 0.85)}" fill="none" stroke="{R9["gold"]}" stroke-width="{rim_w}"/>'
    elif state == "available":
        body += f'<path d="{oc(r - 2.5, r * 0.56 * 0.85)}" fill="none" stroke="{R9["rune"]}" stroke-width="{rim_w}"/>'
    if state == "maxed":                  # a second gold line inside the well: every rank bought
        body += f'<path d="{oc(ir - 2.2, (ir - 2.2) * 0.5)}" fill="none" stroke="{R9["gold"]}" stroke-opacity="0.75" stroke-width="1.1"/>'
    if shape == "trunk":                  # centre emblem: gold line inside the well like the round 9 centre stone
        body += f'<path d="{oc(r - 6, r * 0.48)}" fill="none" stroke="{R9["gold"]}" stroke-width="2"/>'
    if shape == "mechanic":               # small rune-cyan gem set in the collar's top face
        gx, gy = cx, cy - r + (r - ir) / 2 + 0.3
        q = max(2.2, (r - ir) * 0.55)
        body += (f'<path d="M{gx} {gy - q - 0.8} L{gx + q + 0.8} {gy} L{gx} {gy + q + 0.8} L{gx - q - 0.8} {gy} Z" fill="{R9["groove"]}"/>'
                 f'<path d="M{gx} {gy - q} L{gx + q} {gy} L{gx} {gy + q} L{gx - q} {gy} Z" fill="{R9["rune"] if lit else "#3C4A52"}"/>')
    return _doc(W, W, scale, body), W


def faith_edge(state, scale):
    """Branch texture for Line2D (texture_mode TILE), 32x12, round 9 branch: a dark groove with a gold (owned),
    rune-cyan (buyable) or stone (locked) core; the core is about 3.2 / 2.4 / 2 px like round 9's prerequisite lines,
    so the Line2D width (12) stays and only the strip's middle shows."""
    w, h = 32, 12
    core, cw, op = {"locked": (R9["line_off"], 2.0, 1.0), "available": (R9["rune"], 2.4, 0.75),
                    "owned": (R9["gold"], 3.2, 1.0)}[state]
    gw = cw + 2.5
    body = (f'<rect x="0" y="{h / 2 - gw / 2:.2f}" width="{w}" height="{gw:.2f}" fill="{R9["groove"]}"/>'
            f'<rect x="0" y="{h / 2 - cw / 2:.2f}" width="{w}" height="{cw:.2f}" fill="{core}" fill-opacity="{op}"/>')
    return _doc(w, h, scale, body)


def faith_rank(state, scale):
    """Rank mark, round 9 stones in miniature: a tiny octagon, stone when empty, gold when bought, pale gold at max."""
    s = 10
    fill = {"empty": R9["inner"], "filled": R9["gold"], "max": "#FFE7A3"}[state]
    rim = R9["collar_off"] if state == "empty" else R9["collar"]
    body = (f'<path d="{_oct(0.4, 0.4, 9.2, 9.2, 2.7)}" fill="{R9["groove"]}"/>'
            f'<path d="{_oct(1.4, 1.4, 7.2, 7.2, 2.1)}" fill="{rim}"/>'
            f'<path d="{_oct(2.6, 2.6, 4.8, 4.8, 1.4)}" fill="{fill}"/>')
    return _doc(s, s, scale, body)


def faith_bg(scale):
    """Faith-tree backdrop 1280x720 in the round 9 look: the #14151E well, a soft cool glow over the canopy (upper
    half) and a faint warm one over the roots (lower half). Nothing else, so the branches and stones carry the screen."""
    w, h = 1280, 720
    defs = ('<radialGradient id="up" cx="0.5" cy="0.36" r="0.62"><stop offset="0" stop-color="#5670A8" stop-opacity="0.30"/>'
            '<stop offset="1" stop-color="#5670A8" stop-opacity="0"/></radialGradient>'
            '<radialGradient id="dn" cx="0.5" cy="0.78" r="0.55"><stop offset="0" stop-color="#F2C14E" stop-opacity="0.10"/>'
            '<stop offset="1" stop-color="#F2C14E" stop-opacity="0"/></radialGradient>'
            '<radialGradient id="v" cx="0.5" cy="0.5" r="0.75"><stop offset="0.7" stop-color="#000000" stop-opacity="0"/>'
            '<stop offset="1" stop-color="#000000" stop-opacity="0.35"/></radialGradient>')
    body = (f'<rect width="{w}" height="{h}" fill="{R9["well"]}"/><rect width="{w}" height="{h}" fill="url(#up)"/>'
            f'<rect width="{w}" height="{h}" fill="url(#dn)"/><rect width="{w}" height="{h}" fill="url(#v)"/>')
    return _doc(w, h, scale, body, defs)


def end_run_button(state, scale):
    """'Koşuyu bitir' button (nine-slice 200x48, margins 18/14/18/14): a darker, heavier danger plate than
    hudv3.button danger, with a carved notch at the left that holds icon.ui.end_run default_22."""
    w, h, c = 200, 48, 12
    top, bot, rim = {"default": ("#7A2E34", "#3E161C", "#D06A5A"), "hover": ("#8E363C", "#4A1A20", "#F08A72"),
                     "pressed": ("#4A1A20", "#5E2228", "#B05A4C"), "disabled": ("#3A3238", "#24202A", "#5A5058")}[state]
    defs = _grad("f", top, bot)
    dy = 1.5 if state == "pressed" else 0
    body = (f'<path d="{_oct(0.5, 2.5, w - 1, h - 3, c)}" fill="#000000" fill-opacity="0.35"/>'
            f'<path d="{_oct(0.5, 0.5 + dy, w - 1, h - 3, c)}" fill="{KIT["ink"]}"/>'
            f'<path d="{_oct(2, 2 + dy, w - 4, h - 6, c - 1.2)}" fill="url(#f)" stroke="{rim}" stroke-width="1.6"/>'
            f'<path d="M{c + 2} {4.2 + dy} H{w - c - 2}" stroke="#FFFFFF" stroke-opacity="{0.08 if state == "disabled" else 0.22}" stroke-width="1"/>'
            f'<path d="M{c + 2} {h - 6.5 + dy} H{w - c - 2}" stroke="#000000" stroke-opacity="0.3" stroke-width="1.2"/>')
    return _doc(w, h, scale, body, defs)


def camp_exit_badge(kind, scale):
    """World/HUD marker above the camp the next wave leaves from: a pin with icon.ui.camp_exit. next = red (pulse it),
    later = stone, boss = gold. 40x48, the tip is the anchor (bottom centre)."""
    w, h = 40, 48
    rim, top, bot, glyph = {"next": (KIT["red_400"], "#7A2E34", "#3E161C", KIT["bone"]),
                            "later": (KIT["stone_300"], KIT["night_450"], KIT["night_800"], KIT["stone_200"]),
                            "boss": (KIT["gold_50"], "#6A5024", "#2E2210", KIT["gold_50"])}[kind]
    defs = _grad("f", top, bot)
    pin = "M20 46 L12 34 H6 L1.5 29.5 V6.5 L6 2 H34 L38.5 6.5 V29.5 L34 34 H28 Z"
    pin_in = "M20 42.6 L13.4 32.4 H6.8 L3.4 29 V7.2 L6.8 3.8 H33.2 L36.6 7.2 V29 L33.2 32.4 H26.6 Z"
    body = (f'<path d="{pin}" fill="{KIT["ink"]}"/><path d="{pin_in}" fill="url(#f)" stroke="{rim}" stroke-width="1.6"/>'
            f'<path d="M8 5.6 H32" stroke="#FFFFFF" stroke-opacity="0.22" stroke-width="1"/>'
            + _glyph("camp_exit", 20, 18.5, 24, glyph, "#00000055"))
    return _doc(w, h, scale, body, defs)


def path_arrow(kind, scale):
    """Enemy-path decal for the ground (white, tint in the shader/modulate): 64x64, points to +x (rotate along the
    path). chevron / chevron_double / dot. Soft 2 px edge so it sits on the voxel ground without a hard outline."""
    s = 64
    defs = '<filter id="b"><feGaussianBlur stdDeviation="0.9"/></filter>'
    if kind == "chevron":
        d = "M18 12 L44 32 L18 52 L18 40 L30 32 L18 24 Z"
    elif kind == "chevron_double":
        d = "M8 14 L28 32 L8 50 L8 40 L18 32 L8 24 Z M30 14 L50 32 L30 50 L30 40 L40 32 L30 24 Z"
    else:
        d = "M32 22 L42 32 L32 42 L22 32 Z"
    body = (f'<path d="{d}" fill="#000000" fill-opacity="0.35" transform="translate(1.5 2)" filter="url(#b)"/>'
            f'<path d="{d}" fill="#FFFFFF" filter="url(#b)"/><path d="{d}" fill="#FFFFFF" fill-opacity="0.8"/>')
    return _doc(s, s, scale, body, defs)


def plan_playtest():
    for g in LETTER_GROUPS:
        for risky in (False, True):
            state = f"{g}_{'risky' if risky else 'ordinary'}"
            yield "hudv3.letter_badge", state, 30, 30, (lambda sc, g=g, r=risky: letter_badge(g, r, 30, sc)), None, None
    for kind in ("default", "elite", "boss"):
        yield "hudv3.count_badge", kind, 22, 16, (lambda sc, k=kind: count_badge(k, sc)), (7, 6, 7, 6), (5, 1, 5, 2)
    for (w, h) in ((72, 34), (89, 43)):
        for r in RARITY:
            state = r if w == 72 else f"{r}_{w}"
            yield "hudv3.rarity_mark", state, w, h, (lambda sc, r=r, w=w, h=h: rarity_mark(r, w, h, sc)), None, None
    for shape in FAITH_SHAPES:
        for st in ("locked", "available", "owned", "maxed"):
            _, W = faith_node(shape, st, 1)
            yield "hudv3.faith_node", f"{shape}_{st}", W, W, (lambda sc, sh=shape, st=st: faith_node(sh, st, sc)[0]), None, None
    for st in ("locked", "available", "owned"):
        yield "hudv3.faith_edge", st, 32, 12, (lambda sc, st=st: faith_edge(st, sc)), None, None
    for st in ("empty", "filled", "max"):
        yield "hudv3.faith_rank", st, 10, 10, (lambda sc, st=st: faith_rank(st, sc)), None, None
    yield "hudv3.faith_bg", "default", 1280, 720, faith_bg, None, None
    for st in ("default", "hover", "pressed", "disabled"):
        yield "hudv3.button_end_run", st, 200, 48, (lambda sc, st=st: end_run_button(st, sc)), (18, 14, 18, 14), (46, 6, 16, 8)
    for kind in ("next", "later", "boss"):
        yield "hudv3.camp_exit_badge", kind, 40, 48, (lambda sc, k=kind: camp_exit_badge(k, sc)), None, None
    for kind in ("chevron", "chevron_double", "dot"):
        yield "world.path_arrow", kind, 64, 64, (lambda sc, k=kind: path_arrow(k, sc)), None, None


# --- loading screen (TODO 'Yükleme ekranı'): plate, progress bar, wordmark -----------------------------------------
def load_plate(scale):
    """Loading card plate: 760x200 nine-slice (margins 40/36/40/36), dark carved stone, gold double trim, corner
    rune studs. Content area holds the wordmark, the bar and the status line."""
    w, h, c = 760, 200, 26
    defs = _grad("f", "#2A2E44", "#12131D") + _grad("t", KIT["gold_50"], KIT["gold_600"])
    body = (f'<path d="{_oct(0.5, 3.5, w - 1, h - 4, c)}" fill="#000000" fill-opacity="0.4"/>'
            f'<path d="{_oct(0.5, 0.5, w - 1, h - 4, c)}" fill="{KIT["ink"]}"/>'
            f'<path d="{_oct(3, 3, w - 6, h - 9, c - 2)}" fill="url(#f)" stroke="url(#t)" stroke-width="2.4"/>'
            f'<path d="{_oct(10, 10, w - 20, h - 23, c - 7)}" fill="none" stroke="{KIT["gold_300"]}" stroke-opacity="0.45" stroke-width="1.2"/>'
            f'<path d="M{c + 4} 6.5 H{w - c - 4}" stroke="#FFFFFF" stroke-opacity="0.12" stroke-width="1.2"/>')
    for x, y in ((c * 0.62, c * 0.62), (w - c * 0.62, c * 0.62), (c * 0.62, h - 4 - c * 0.62), (w - c * 0.62, h - 4 - c * 0.62)):
        body += (f'<path d="M{x} {y - 5} L{x + 5} {y} L{x} {y + 5} L{x - 5} {y} Z" fill="{KIT["gold_300"]}" stroke="{KIT["ink"]}" '
                 f'stroke-width="1"/>')
    return _doc(w, h, scale, body, defs)


def load_bar(part, scale):
    """Progress bar, both nine-slice 320x22 (margins 11/10/11/10): track = sunken carved groove, fill = molten gold
    with a lit top edge. Draw the fill inside the track's content rect, clipped to the progress."""
    w, h, c = 320, 22, 8
    if part == "track":
        defs = _grad("f", "#0C0D14", "#1E2130")
        body = (f'<path d="{_oct(0.5, 0.5, w - 1, h - 1, c)}" fill="{KIT["ink"]}"/>'
                f'<path d="{_oct(2, 2, w - 4, h - 4, c - 1.2)}" fill="url(#f)" stroke="{KIT["stone_700"]}" stroke-width="1.2"/>'
                f'<path d="M{c} {h - 2.6} H{w - c}" stroke="#FFFFFF" stroke-opacity="0.10" stroke-width="1"/>')
    else:
        defs = _grad("f", "#FFE9A0", "#C98A24")
        body = (f'<path d="{_oct(0.5, 0.5, w - 1, h - 1, c - 1)}" fill="url(#f)"/>'
                f'<path d="M{c - 1} 3 H{w - c + 1}" stroke="#FFFFFF" stroke-opacity="0.55" stroke-width="1.4"/>'
                f'<path d="M{c - 1} {h - 3} H{w - c + 1}" stroke="{KIT["gold_900"]}" stroke-opacity="0.45" stroke-width="1.2"/>')
    return _doc(w, h, scale, body, defs)


def load_glint(scale):
    """Soft moving highlight for the fill's leading edge (additive, 48x22)."""
    w, h = 48, 22
    defs = ('<linearGradient id="g" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0"/>'
            '<stop offset="0.7" stop-color="#FFFFFF" stop-opacity="0.55"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/>'
            '</linearGradient>')
    return _doc(w, h, scale, f'<rect x="0" y="2" width="{w}" height="{h - 4}" rx="6" fill="url(#g)"/>', defs)


def wordmark_png(scale):
    """'RUNECRAFT' wordmark 640x120: Cinzel Bold, carved gold face, dark rim and drop shadow (fonts/Cinzel-Variable.ttf)."""
    from io import BytesIO
    from PIL import Image, ImageDraw, ImageFilter, ImageFont
    root = _Path(__file__).resolve().parents[3]
    W, H = 640 * scale, 120 * scale
    font = ImageFont.truetype(str(root / "fonts/Cinzel-Variable.ttf"), 84 * scale)
    try:
        font.set_variation_by_name("Bold")
    except Exception:
        try: font.set_variation_by_axes([800])
        except Exception: pass
    text = "RUNECRAFT"
    probe = ImageDraw.Draw(Image.new("L", (1, 1)))
    x0, y0, x1, y1 = probe.textbbox((0, 0), text, font=font)
    ox, oy = (W - (x1 - x0)) / 2 - x0, (H - (y1 - y0)) / 2 - y0 - 2 * scale
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).text((ox, oy), text, font=font, fill=255)
    rim = mask.filter(ImageFilter.MaxFilter(2 * (2 * scale) + 1))
    shadow = rim.filter(ImageFilter.GaussianBlur(3 * scale))
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 200)); out.paste(sh, (0, int(4 * scale)), shadow)
    out.paste(Image.new("RGBA", (W, H), (28, 20, 10, 255)), (0, 0), rim)
    # vertical gold gradient face with a lit upper half
    grad = Image.new("RGBA", (W, H))
    top, mid, bot = (255, 236, 160), (232, 176, 64), (150, 96, 30)
    gd = ImageDraw.Draw(grad)
    for y in range(H):
        t = y / H
        a, b, f = (top, mid, t / 0.5) if t < 0.5 else (mid, bot, (t - 0.5) / 0.5)
        gd.line([(0, y), (W, y)], fill=tuple(int(a[k] + (b[k] - a[k]) * f) for k in range(3)) + (255,))
    out.paste(grad, (0, 0), mask)
    inner = mask.filter(ImageFilter.MinFilter(3)) if scale > 1 else mask
    hl = Image.new("RGBA", (W, H), (255, 255, 255, 70)); edge = Image.new("L", (W, H), 0)
    edge.paste(mask, (0, 0)); edge = Image.composite(Image.new("L", (W, H), 0), edge, inner.transform((W, H), Image.AFFINE, (1, 0, 0, 0, 1, scale)))
    out.paste(hl, (0, 0), edge)
    buf = BytesIO(); out.save(buf, "PNG", optimize=True)
    return buf.getvalue()


def plan_loading():
    yield "hudv3.load_plate", "default", 760, 200, load_plate, (40, 36, 40, 36), (44, 30, 44, 36)
    yield "hudv3.load_bar", "track", 320, 22, (lambda sc: load_bar("track", sc)), (11, 10, 11, 10), (4, 4, 4, 4)
    yield "hudv3.load_bar", "fill", 320, 22, (lambda sc: load_bar("fill", sc)), (11, 10, 11, 10), (0, 0, 0, 0)
    yield "hudv3.load_bar", "glint", 48, 22, load_glint, None, None


# --- "Bir kamp düştü" relic choice, v2 (TODO 'Bir kamp düştü'; asrin 13 Dec: "güzel değil sıkıntılı") ---------------
# The bead / stud row is gone everywhere. Rarity reads from the card rim colour, the crest on the top rim and the
# light behind the socket; the crest's shape also grows with rank (plain gem, short wings, long wings, crown) so it
# reads without colour.
RELIC_RANK = {"common": 1, "rare": 2, "epic": 3, "legendary": 4}


def _light(id, col, a0=0.75):
    return (f'<radialGradient id="{id}" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="{col}" stop-opacity="{a0}"/>'
            f'<stop offset="1" stop-color="{col}" stop-opacity="0"/></radialGradient>')


def relic_card(rarity, scale, w=120, h=168):
    """Nine-slice card body (margins 22): carved rim in the rarity colour, corner keystones, a dark body that warms to
    the rarity colour at the top, an inner groove line. The game sizes it (212x330 pick, 150x236 replace)."""
    col = RARITY[rarity]
    rk = RELIC_RANK[rarity]
    defs = (_grad("b", KIT["night_500"], KIT["night_800"]) + _grad("t", col, KIT["night_700"]) +
            _grad("r", "#FFFFFF", col))
    c = 12
    body = (f'<path d="{_oct(0, 0, w, h, c)}" fill="{KIT["ink"]}"/>'
            f'<path d="{_oct(2, 2, w - 4, h - 4, c - 1)}" fill="{col}"/>'
            f'<path d="{_oct(2, 2, w - 4, h - 4, c - 1)}" fill="url(#r)" opacity="0.28"/>'
            f'<path d="{_oct(5, 5, w - 10, h - 10, c - 2.5)}" fill="{KIT["ink"]}"/>'
            f'<path d="{_oct(6, 6, w - 12, h - 12, c - 3)}" fill="url(#b)"/>'
            f'<path d="{_oct(6, 6, w - 12, h - 12, c - 3)}" fill="url(#t)" opacity="{0.10 + 0.06 * rk:.2f}"/>'
            f'<path d="{_oct(11, 11, w - 22, h - 22, c - 5)}" fill="none" stroke="{KIT["night_300"]}" stroke-opacity="0.55" '
            f'stroke-width="1"/>')
    for x, y in ((11, 11), (w - 11, 11), (11, h - 11), (w - 11, h - 11)):
        body += (f'<path d="M{x} {y - 4.2} L{x + 4.2} {y} L{x} {y + 4.2} L{x - 4.2} {y} Z" fill="{KIT["ink"]}"/>'
                 f'<path d="M{x} {y - 3} L{x + 3} {y} L{x} {y + 3} L{x - 3} {y} Z" fill="{col}"/>')
    return _doc(w, h, scale, body, defs)


def relic_card_selected(scale, w=120, h=168):
    """Selection light laid over a card (same nine-slice): a cyan outline with a soft outer glow, centre empty."""
    c = 12
    body = ""
    for i, a in enumerate((0.10, 0.18, 0.30)):
        o = 6 - 2 * i
        body += (f'<path d="{_oct(o, o, w - 2 * o, h - 2 * o, c + 1)}" fill="none" stroke="{KIT["cyan_hot"]}" '
                 f'stroke-opacity="{a}" stroke-width="{5 - i}"/>')
    body += (f'<path d="{_oct(8, 8, w - 16, h - 16, c)}" fill="none" stroke="#DFF7FF" stroke-width="2"/>')
    return _doc(w, h, scale, body)


def relic_crest(rarity, scale, w=96, h=40):
    """Sits on the card's top rim, centred. Gem in the rarity colour; rank adds wings (rare, epic) or a crown
    (legendary). No studs or dots."""
    col = RARITY[rarity]
    rk = RELIC_RANK[rarity]
    cx, cy = w / 2, h * 0.55
    gr = 11.0
    defs = _grad("g", "#FFFFFF", col) + _grad("w", KIT["night_450"], KIT["night_800"]) + _light("l", col)
    body = ""
    if rk >= 3:
        body += f'<ellipse cx="{cx}" cy="{cy}" rx="{w * 0.5}" ry="{h * 0.5}" fill="url(#l)"/>'
    if rk >= 2:                            # carved wings, longer for epic+
        span = 22 if rk == 2 else 34
        for s in (-1, 1):
            x0 = cx + s * (gr - 1)
            x1 = cx + s * (gr + span)
            body += (f'<path d="M{x0} {cy - 6.5} L{x1} {cy - 2.5} L{x1 + s * 4} {cy} L{x1} {cy + 2.5} L{x0} {cy + 6.5} Z" '
                     f'fill="{KIT["ink"]}"/>'
                     f'<path d="M{x0} {cy - 4.5} L{x1 - s * 1} {cy - 1.6} L{x1 + s * 2} {cy} L{x1 - s * 1} {cy + 1.6} L{x0} {cy + 4.5} Z" '
                     f'fill="url(#w)" stroke="{col}" stroke-width="1"/>')
    if rk == 4:                            # crown: three points over the gem
        pts = [(cx - 13, cy - 8), (cx - 13, cy - 19), (cx - 7, cy - 12), (cx, cy - 22), (cx + 7, cy - 12), (cx + 13, cy - 19),
               (cx + 13, cy - 8)]
        d = "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + " Z"
        body += (f'<path d="{d}" fill="{KIT["ink"]}" transform="translate(0 1.4)"/>'
                 f'<path d="{d}" fill="{col}"/><path d="{d}" fill="url(#g)" opacity="0.45"/>')
    g = gr
    body += (f'<path d="M{cx} {cy - g - 2} L{cx + g + 2} {cy} L{cx} {cy + g + 2} L{cx - g - 2} {cy} Z" fill="{KIT["ink"]}"/>'
             f'<path d="M{cx} {cy - g} L{cx + g} {cy} L{cx} {cy + g} L{cx - g} {cy} Z" fill="{col}"/>'
             f'<path d="M{cx} {cy - g} L{cx + g} {cy} L{cx} {cy} Z" fill="url(#g)" opacity="0.75"/>'
             f'<path d="M{cx} {cy - g} L{cx - g} {cy} L{cx} {cy} Z" fill="#FFFFFF" opacity="0.2"/>'
             f'<path d="M{cx} {cy + g} L{cx + g} {cy} L{cx} {cy} Z" fill="#000000" opacity="0.3"/>'
             f'<path d="M{cx - g * 0.42} {cy} L{cx} {cy - g * 0.42} L{cx + g * 0.42} {cy} L{cx} {cy + g * 0.42} Z" fill="none" '
             f'stroke="#FFFFFF" stroke-opacity="0.4" stroke-width="0.9"/>')
    return _doc(w, h, scale, body, defs)


def relic_socket_big(rarity, scale, s=128):
    """The relic's seat on the card: pointy-top hexagon (relics are hexes, towers octagons) with a carved rim in the
    rarity colour and a light inside that grows with rank. The icon is drawn by the game on top."""
    col = RARITY[rarity]
    rk = RELIC_RANK[rarity]
    cx = cy = s / 2

    def hexp(r):
        return "M" + " L".join(f"{cx + r * _math.cos(_math.radians(-90 + 60 * i)):.2f} {cy + r * _math.sin(_math.radians(-90 + 60 * i)):.2f}"
                               for i in range(6)) + " Z"
    defs = (_grad("rim", "#FFFFFF", col) + _grad("w", KIT["night_700"], KIT["night_800"]) +
            _light("l", col, [0, 0.30, 0.45, 0.60, 0.75][rk]))
    r = s * 0.47
    body = (f'<path d="{hexp(r + 1)}" fill="{KIT["ink"]}"/>'
            f'<path d="{hexp(r - 1)}" fill="{col}"/><path d="{hexp(r - 1)}" fill="url(#rim)" opacity="0.35"/>'
            f'<path d="{hexp(r - 7)}" fill="{KIT["ink"]}"/>'
            f'<path d="{hexp(r - 8.5)}" fill="url(#w)"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{r * 0.78:.2f}" fill="url(#l)"/>'
            f'<path d="{hexp(r - 13)}" fill="none" stroke="{col}" stroke-opacity="0.35" stroke-width="1"/>')
    for i in range(6):                     # small rivets at the rim corners, same on every rarity (no rank count)
        a = _math.radians(-90 + 60 * i)
        x, y = cx + (r - 4) * _math.cos(a), cy + (r - 4) * _math.sin(a)
        body += f'<circle cx="{x:.2f}" cy="{y:.2f}" r="2.1" fill="{KIT["ink"]}"/><circle cx="{x:.2f}" cy="{y:.2f}" r="1.3" fill="{KIT["stone_200"]}"/>'
    return _doc(s, s, scale, body, defs)


def title_plate(kind, scale, w=360, h=64):
    """Nine-slice title plate for reward screens (margins 72 / 16): a gold plate with fixed end caps that never squash,
    the title is drawn by the game (Nunito 900, ink). kind victory = gold, danger = red."""
    top, bot, edge = ((KIT["gold_50"], KIT["gold_300"], KIT["gold_600"]) if kind == "victory"
                      else ("#F28A7A", KIT["red_700"], KIT["red_900"]))
    defs = _grad("p", top, bot) + _grad("e", KIT["night_450"], KIT["night_800"])
    cy = h / 2
    body = ""
    for s in (-1, 1):                      # carved end caps: a long point with a gem
        x0 = 0 if s == -1 else w
        xi = 56 if s == -1 else w - 56
        body += (f'<path d="M{x0} {cy} L{x0 - s * 18} {cy - 14} L{xi} {cy - 22} L{xi} {cy + 22} L{x0 - s * 18} {cy + 14} Z" '
                 f'fill="{KIT["ink"]}"/>'
                 f'<path d="M{x0 - s * 3} {cy} L{x0 - s * 19} {cy - 11} L{xi} {cy - 18} L{xi} {cy + 18} L{x0 - s * 19} {cy + 11} Z" '
                 f'fill="url(#e)" stroke="{edge}" stroke-width="1.2"/>')
        gx = 30 if s == -1 else w - 30
        body += (f'<path d="M{gx} {cy - 7} L{gx + 7} {cy} L{gx} {cy + 7} L{gx - 7} {cy} Z" fill="{KIT["ink"]}"/>'
                 f'<path d="M{gx} {cy - 5} L{gx + 5} {cy} L{gx} {cy + 5} L{gx - 5} {cy} Z" fill="{top}"/>')
    body += (f'<path d="{_oct(44, 4, w - 88, h - 8, 12)}" fill="{KIT["ink"]}"/>'
             f'<path d="{_oct(46, 6, w - 92, h - 12, 11)}" fill="url(#p)"/>'
             f'<path d="{_oct(51, 11, w - 102, h - 22, 8)}" fill="none" stroke="{edge}" stroke-opacity="0.8" stroke-width="1.4"/>'
             f'<path d="M58 9 H{w - 58}" stroke="#FFFFFF" stroke-opacity="0.45" stroke-width="1.2"/>')
    return _doc(w, h, scale, body, defs)


def plan_relic():
    for r in RARITY:
        yield "hudv3.relic_card", r, 120, 168, (lambda sc, r=r: relic_card(r, sc)), (22, 22, 22, 22), (16, 16, 16, 16)
        yield "hudv3.relic_crest", r, 96, 40, (lambda sc, r=r: relic_crest(r, sc)), None, None
        yield "hudv3.relic_socket", r, 128, 128, (lambda sc, r=r: relic_socket_big(r, sc)), None, None
    yield "hudv3.relic_card", "selected", 120, 168, relic_card_selected, (22, 22, 22, 22), (16, 16, 16, 16)
    for k in ("victory", "danger"):
        yield "hudv3.title_plate", k, 360, 64, (lambda sc, k=k: title_plate(k, sc)), (72, 16, 72, 16), (76, 10, 76, 10)


def relic_halo(rarity, scale, s=220):
    """Engraved backdrop behind the relic socket (polish pass, asrin 13 Dec "bir tık daha iyi"): three faint hex
    rings and six short spokes cut into the card, in the rarity colour, fading outward. Purely decorative."""
    col = RARITY[rarity]
    rk = RELIC_RANK[rarity]
    cx = cy = s / 2

    def hexp(r, rot=-90):
        return "M" + " L".join(f"{cx + r * _math.cos(_math.radians(rot + 60 * i)):.2f} {cy + r * _math.sin(_math.radians(rot + 60 * i)):.2f}"
                               for i in range(6)) + " Z"
    defs = _light("f", col, 0.18 + 0.06 * rk)
    body = f'<circle cx="{cx}" cy="{cy}" r="{s * 0.5}" fill="url(#f)"/>'
    for r, a in ((s * 0.33, 0.55), (s * 0.40, 0.34), (s * 0.47, 0.18)):
        body += (f'<path d="{hexp(r)}" fill="none" stroke="{KIT["ink"]}" stroke-opacity="{a * 0.9:.2f}" stroke-width="2.2"/>'
                 f'<path d="{hexp(r)}" fill="none" stroke="{col}" stroke-opacity="{a * (0.35 + 0.1 * rk):.2f}" stroke-width="1"/>')
    for i in range(6):                     # spokes between the rings, on the flat sides
        a = _math.radians(-60 + 60 * i)
        x0, y0 = cx + s * 0.335 * _math.cos(a), cy + s * 0.335 * _math.sin(a)
        x1, y1 = cx + s * 0.46 * _math.cos(a), cy + s * 0.46 * _math.sin(a)
        body += f'<path d="M{x0:.2f} {y0:.2f} L{x1:.2f} {y1:.2f}" stroke="{col}" stroke-opacity="{0.12 + 0.05 * rk:.2f}" stroke-width="1.2"/>'
    return _doc(s, s, scale, body, defs)


def relic_rule(rarity, scale, w=160, h=12):
    """Thin carved rule under the relic name: tapered line in the rarity colour with a small gem in the middle."""
    col = RARITY[rarity]
    cy = h / 2
    defs = (f'<linearGradient id="t" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{col}" stop-opacity="0"/>'
            f'<stop offset="0.5" stop-color="{col}" stop-opacity="0.9"/><stop offset="1" stop-color="{col}" stop-opacity="0"/></linearGradient>')
    body = (f'<path d="M4 {cy} L{w / 2 - 8} {cy - 1.2} L{w / 2 - 8} {cy + 1.2} Z M{w - 4} {cy} L{w / 2 + 8} {cy - 1.2} '
            f'L{w / 2 + 8} {cy + 1.2} Z" fill="url(#t)"/>'
            f'<path d="M{w / 2} {cy - 5} L{w / 2 + 5} {cy} L{w / 2} {cy + 5} L{w / 2 - 5} {cy} Z" fill="{KIT["ink"]}"/>'
            f'<path d="M{w / 2} {cy - 3.4} L{w / 2 + 3.4} {cy} L{w / 2} {cy + 3.4} L{w / 2 - 3.4} {cy} Z" fill="{col}"/>')
    return _doc(w, h, scale, body, defs)


def plan_relic_polish():
    for r in RARITY:
        yield "hudv3.relic_halo", r, 220, 220, (lambda sc, r=r: relic_halo(r, sc)), None, None
        yield "hudv3.relic_rule", r, 160, 12, (lambda sc, r=r: relic_rule(r, sc)), None, None
