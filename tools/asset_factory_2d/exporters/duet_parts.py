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


def faith_node(shape, state, scale):
    """Faith-tree node plate (TODO 'İnanç ağacı'): octagonal stone like the game's _draw_stone, drawn at the SIDE size
    plus a 6 px margin so the outer glow and keystone spikes fit. Glyph goes on top (icon.* default_10/16/22).
    locked = dark, available = lit stone + sap ring, owned = warm stone + gold rim, maxed = owned + full gold band."""
    s = FAITH_SHAPES[shape]
    m = {"keystone": 13, "trunk": 10}.get(shape, 6)
    W = s + 2 * m
    x = y = m
    c = s * 0.29
    stone = {"locked": ("#2A2D3E", "#1A1C28"), "available": ("#5A5E74", "#363A4E"),
             "owned": ("#6E5E46", "#3E3424"), "maxed": ("#7E6A48", "#463824")}[state]
    rim = {"locked": "#3C3F52", "available": "#9FB0C8", "owned": KIT["gold_300"], "maxed": KIT["gold_50"]}[state]
    thick = 3.2 if shape in ("notable", "keystone", "trunk") else 2.0
    defs = _grad("f", *stone) + (
        '<radialGradient id="glow" cx="0.5" cy="0.5" r="0.5"><stop offset="0.55" stop-color="{0}" stop-opacity="0.55"/>'
        '<stop offset="1" stop-color="{0}" stop-opacity="0"/></radialGradient>').format(
        KIT["cyan"] if state == "available" else KIT["gold_50"])
    body = ""
    if state != "locked":
        body += f'<circle cx="{W / 2}" cy="{W / 2}" r="{W / 2:.2f}" fill="url(#glow)" opacity="{0.6 if state == "available" else 0.75}"/>'
    if shape == "keystone":               # four spikes past the flat sides
        for a in (0, 90, 180, 270):
            body += (f'<path d="M{W / 2 - 8:.2f} {m + 6} L{W / 2:.2f} 1 L{W / 2 + 8:.2f} {m + 6} Z" '
                     f'fill="{rim}" stroke="{KIT["ink"]}" stroke-width="1" transform="rotate({a} {W / 2} {W / 2})"/>')
    body += (f'<path d="{_oct(x - 2, y - 2, s + 4, s + 4, (s + 4) * 0.29)}" fill="{KIT["ink"]}"/>'
             f'<path d="{_oct(x, y, s, s, c)}" fill="url(#f)"/>'
             f'<path d="{_oct(x + s * 0.12, y + s * 0.12, s * 0.76, s * 0.76, s * 0.76 * 0.29)}" fill="#FFFFFF" fill-opacity="0.04"/>'
             f'<path d="M{x + c:.2f} {y + 2.2:.2f} H{x + s - c:.2f}" stroke="#FFFFFF" stroke-opacity="{0.08 if state == "locked" else 0.3}" stroke-width="1"/>'
             f'<path d="{_oct(x, y, s, s, c)}" fill="none" stroke="{rim}" stroke-width="{thick}"/>')
    if shape in ("notable", "trunk"):     # four corner studs on the diagonals
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            px = x + c * 0.5 + dx * (s - c)
            py = y + c * 0.5 + dy * (s - c)
            body += f'<circle cx="{px:.2f}" cy="{py:.2f}" r="{2.6 if shape == "notable" else 3.4}" fill="{rim}" stroke="{KIT["ink"]}" stroke-width="0.8"/>'
    if shape == "trunk":
        body += f'<path d="{_oct(x + 7, y + 7, s - 14, s - 14, (s - 14) * 0.29)}" fill="none" stroke="{rim}" stroke-opacity="0.6" stroke-width="1.4"/>'
    if shape == "mechanic":               # sap gem on the top face
        gx, gy = W / 2, y + 5.5
        body += f'<path d="M{gx} {gy - 3.4} L{gx + 3.4} {gy} L{gx} {gy + 3.4} L{gx - 3.4} {gy} Z" fill="{KIT["cyan"] if state != "locked" else "#3C4A52"}"/>'
    if state == "maxed":                  # full gold band inside the rim
        body += f'<path d="{_oct(x + 4, y + 4, s - 8, s - 8, (s - 8) * 0.29)}" fill="none" stroke="{KIT["gold_300"]}" stroke-width="1.6"/>'
    return _doc(W, W, scale, body, defs), W


def faith_edge(state, scale):
    """Branch texture for Line2D (texture_mode TILE): 32x12 strip that repeats along x, bark with a sap/gold core."""
    w, h = 32, 12
    core = {"locked": "#2E3142", "available": KIT["cyan"], "owned": KIT["gold_50"]}[state]
    bark = {"locked": ("#24263A", "#151622"), "available": ("#4A4E66", "#262A3C"), "owned": ("#6A5636", "#3A2C18")}[state]
    defs = _grad("b", *bark)
    body = (f'<rect x="0" y="1" width="{w}" height="{h - 2}" fill="{KIT["ink"]}"/>'
            f'<rect x="0" y="2" width="{w}" height="{h - 4}" fill="url(#b)"/>'
            f'<path d="M0 5 Q8 4 16 5 T32 5" stroke="#000000" stroke-opacity="0.25" stroke-width="0.8" fill="none"/>'
            f'<rect x="0" y="{h / 2 - 0.9:.2f}" width="{w}" height="1.8" fill="{core}" fill-opacity="{0.35 if state == "locked" else 0.9}"/>'
            f'<rect x="0" y="2.6" width="{w}" height="0.8" fill="#FFFFFF" fill-opacity="0.12"/>')
    return _doc(w, h, scale, body, defs)


def faith_rank(state, scale):
    """Rank mark (replaces the arc of beads): a small carved diamond, empty / filled / max."""
    s = 10
    fill = {"empty": KIT["night_700"], "filled": KIT["gold_300"], "max": KIT["gold_50"]}[state]
    rim = KIT["stone_500"] if state == "empty" else KIT["gold_600"]
    body = (f'<path d="M5 0.4 L9.6 5 L5 9.6 L0.4 5 Z" fill="{KIT["ink"]}"/>'
            f'<path d="M5 1.6 L8.4 5 L5 8.4 L1.6 5 Z" fill="{fill}" stroke="{rim}" stroke-width="0.8"/>'
            + ('<path d="M5 1.6 L8.4 5 L5 5 Z" fill="#FFFFFF" fill-opacity="0.35"/>' if state != "empty" else ""))
    return _doc(s, s, scale, body)


def faith_bg(scale):
    """Faith-tree backdrop 1280x720 (stretched with aspect kept): deep night, a faint carved rune circle behind the
    trunk and a vignette. Low contrast so nodes and branches stay the brightest thing."""
    w, h = 1280, 720
    defs = ('<radialGradient id="v" cx="0.5" cy="0.42" r="0.75"><stop offset="0" stop-color="#262A3E"/>'
            '<stop offset="0.6" stop-color="#171925"/><stop offset="1" stop-color="#0B0C13"/></radialGradient>'
            '<radialGradient id="l" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#7FE3F0" stop-opacity="0.07"/>'
            '<stop offset="1" stop-color="#7FE3F0" stop-opacity="0"/></radialGradient>')
    cx, cy = w / 2, h * 0.47
    rings = ""
    for r, op, sw in ((300, 0.07, 1.4), (262, 0.05, 1), (180, 0.045, 1), (420, 0.035, 1)):
        rings += f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#C4CCDC" stroke-opacity="{op}" stroke-width="{sw}"/>'
    ticks = ""
    for i in range(24):
        a = 2 * _math.pi * i / 24
        r0, r1 = (266, 296) if i % 3 == 0 else (272, 290)
        ticks += (f'<path d="M{cx + r0 * _math.cos(a):.1f} {cy + r0 * _math.sin(a):.1f} L{cx + r1 * _math.cos(a):.1f} '
                  f'{cy + r1 * _math.sin(a):.1f}" stroke="#C4CCDC" stroke-opacity="0.06" stroke-width="1.4"/>')
    body = (f'<rect width="{w}" height="{h}" fill="url(#v)"/><circle cx="{cx}" cy="{cy}" r="460" fill="url(#l)"/>'
            f'{rings}{ticks}'
            f'<path d="M{cx} {cy - 300} L{cx + 300} {cy} L{cx} {cy + 300} L{cx - 300} {cy} Z" fill="none" stroke="#C4CCDC" '
            f'stroke-opacity="0.035" stroke-width="1"/>')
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
