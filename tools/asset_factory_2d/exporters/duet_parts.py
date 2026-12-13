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
