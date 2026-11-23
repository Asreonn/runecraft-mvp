#!/usr/bin/env python3
"""RuneCraft "Rün Dili" UI kit v1 (user 2026-11-19: "redesign every UI component from scratch, keep the tower icons
and take them as the principle; take the game's 3D models as reference — big, low-detail, readable, magical blocks").
Source geometry for the Penpot page "13 Rün Dili · Kit". The approved anchor (sigils_v1: tower tokens, mana, mana
stone) is imported and reused, never modified.

Language (one rule set for every component):
- SHAPE   every body is a chamfered octagon (45° corner cuts, like the token tablet); chamfer 4/6/8/10/14/16 by size.
- BLOCK   every raised body is a voxel block: dark outline, a lit top half one tone lighter, a short lit edge chip, a
          darker SIDE band under the face (the block's depth, 3–8 px). Pressed = the block sinks (depth collapses).
- WELL    content sits in recessed dark stone (the token's face): dark lip, a shadow band under the top rim.
- INK     glyphs/labels are carved: bone ink #ECE6D6 on dark, carved dark #2E2A33 on light stone/gold.
- TEXTURE square "voxel" speckles (2 tones), one hairline crack, small RANDOM moss tufts (side/size vary; never a
          big uniform clump) — only on rims, never over content.
- LIGHT   ROUND 7 (user decision 2026-11-20, binding): RARITY = COLOUR — the rarity ladder (common grey, uncommon
          green, rare blue, epic purple, legendary gold) drives the item's light/halo + the card's keystone accent;
          GRADE = the bone BEAD row under the item (1–5), never a colour. Runes have no rarity (game data) → a
          constant neutral light. Selection = bone inlay, focus/ready = rune-light groove.
- No gradients stacks (one radial for light only), no thin filigree, no dashed borders, no studs, no crowns.

    python3 production/ui_design/rune_lang/kit_v1.py OUT_DIR            # sheets: <family>.svg/.png + manifest.json
Text is kept out of the art: every component carries `texts` (rendered into previews; created as real Penpot text
by the importer so labels stay editable). Fonts: Cinzel 800 (titles, buttons), Open Sans 700 (data/body).
"""
import json
import math
import re
import os
import random
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sigils_v1 as SG  # noqa: E402  (anchor — read only)
import sigils_v3 as SG3  # noqa: E402  (round 7: plain token without gem/pips/moss + KRP icon)

# ---------------------------------------------------------------- tokens
INK = SG.INK                     # bone ink (anchor)
GROOVE = "#1E1C22"               # carved shadow (anchor)
CARVED = "#2E2A33"               # carved ink on light stone / gold
RUNE = "#5CEBFF"                 # rune light (ROUND_6: more saturated): keyboard focus / "ready" (never selection)
SELECT = "#F4EEDD"               # selection inlay: bone line between two carved grooves (review 1: not cyan)
FIELD = "#23263A"                # panel field (ROUND_6: indigo-obsidian, visual critic)
FIELD_LIT = "#2B2F46"
FIELD_ALT = "#1F2233"            # zebra
WELL = "#181A28"                 # deepest recess
TEXT_DIM = "#C4BEB0"
TEXT_MUTED = "#A29C91"           # ≥ 4.5:1 on FIELD and FIELD_ALT (review 1)
GOOD = "#8ED45E"
BAD = "#F06A5A"
MOSS = ("#4F7A3A", "#7FB24E", "#B7DB7A")            # anchor moss tones
# ROUND 7 (user 2026-11-20): rarity = colour, grade = beads. The old anchor grade ladder becomes the RARITY light ladder
# (refined: common a cooler, lighter grey so it reads as "light" not "disabled"); no colour is ever tied to grade.
RARITY_ORDER = list(SG.RARITY)
RARITY_COL = {"common": "#B4BAC6", "uncommon": "#5FD35A", "rare": "#3FA2FF", "epic": "#B266FF", "legendary": "#FFB02E"}
RARITY_TXT = {"common": "#C9CED8", "uncommon": "#7EE07A", "rare": "#6DB8FF", "epic": "#C690FF", "legendary": "#FFBE52"}  # ≥ 4.5:1 on FIELD
RARITY_TR = {"common": "Sıradan", "uncommon": "Sıra Dışı", "rare": "Nadir", "epic": "Destansı", "legendary": "Efsanevi"}
NEUTRAL_LIGHT = "#F4EEDD"        # runes (no rarity in the game data): one constant bone light, no rays
RESULT_LIGHT = "#FFF3D6"         # craft result / reveal flash: neutral warm white (never a grade colour)
TOWER_RARITY = dict(SG.RARITY_OF)   # = data/tower_bodies_v2.json rarity
FAMILY = {"fire": "#FF9A3C", "ice": "#A6E2F7", "electric": "#B79BFF", "poison": "#A6E35C", "water": "#5AA8F0",
          "stone": "#C9B796", "light": "#F6E08A", "blood": "#E4505E", "meteor": "#FF74DA", "volcano": "#FF6A1A",
          "golem": "#6FF0D0", "hive": "#F7C452", "mana": "#D6FFF4"}      # = ui/style.gd FAMILY_TINT

TONES = {
    # raised block tones: outline, side (block depth), face, lit (top half), hi (lit edge chip), speck, ink, crack
    "light":    dict(outline="#2A2D3D", side="#7A8298", face="#AEB8CC", lit="#C6CEDF", hi="#F2F5FB",
                     speck=("#9CA6BB", "#D2D9E6"), ink=CARVED, crack="#848DA3"),
    "gold":     dict(outline="#4A2E0C", side="#B9700E", face="#FFB81C", lit="#FFC94A", hi="#FFEBA8",
                     speck=("#D4952A", "#FFD982"), ink="#3A240A", crack="#B97A20"),
    "danger":   dict(outline="#3A1210", side="#6E1F19", face="#AA3328", lit="#B83C30", hi="#FF9F8C",
                     speck=("#A2322A", "#D65A48"), ink="#FFF1E6", crack="#8A2A22"),
    "dark":     dict(outline=GROOVE, side="#2A2830", face="#4A4655", lit="#55515F", hi="#8C8798",
                     speck=("#3A3744", "#5E5A6B"), ink=INK, crack="#2A2830"),
    "disabled": dict(outline="#3A3640", side="#67626D", face="#8C8792", lit="#96919C", hi="#ADA8B2",
                     speck=("#827D88", "#A09BA5"), ink="#55515D", crack="#75707B"),
}


def _mix(a, b, t):
    a = [int(a[i:i + 2], 16) for i in (1, 3, 5)]
    b = [int(b[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(x + (y - x) * t):02X}" for x, y in zip(a, b))


def hover(tone):
    """Hover = the block catches more light: face/lit one step toward white, edge chip brighter."""
    t = dict(TONES[tone]) if isinstance(tone, str) else dict(tone)
    t["face"], t["lit"] = _mix(t["face"], "#FFFFFF", 0.2), _mix(t["lit"], "#FFFFFF", 0.24)
    t["hi"] = "#FFFFFF"
    return t


def pressed_tone(tone):
    t = dict(TONES[tone]) if isinstance(tone, str) else dict(tone)
    t["face"], t["lit"] = _mix(t["face"], "#000000", 0.10), _mix(t["face"], "#000000", 0.04)
    return t


def T(tone):
    return TONES[tone] if isinstance(tone, str) else tone


# ---------------------------------------------------------------- primitives
_uid = [0]


def uid(p="g"):
    _uid[0] += 1
    return f"{p}{_uid[0]}"


def f(v):
    return f"{v:.1f}".rstrip("0").rstrip(".")


def oct_(x, y, w, h, c):
    c = max(0, min(c, w / 2, h / 2))
    return (f"M{f(x + c)} {f(y)} H{f(x + w - c)} L{f(x + w)} {f(y + c)} V{f(y + h - c)} L{f(x + w - c)} {f(y + h)} "
            f"H{f(x + c)} L{f(x)} {f(y + h - c)} V{f(y + c)} Z")


def top_part(x, y, w, h, c, hh):
    """The upper `hh` px of a chamfered octagon (the lit half of a block face)."""
    c = max(0, min(c, w / 2, h / 2))
    hh = max(hh, c)
    return f"M{f(x + c)} {f(y)} H{f(x + w - c)} L{f(x + w)} {f(y + c)} V{f(y + hh)} H{f(x)} V{f(y + c)} Z"


def P(d, fill, extra=""):
    return f'<path d="{d}" fill="{fill}"{extra}/>'


def L(d, col, w=1.5, extra=""):
    return f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w}" stroke-linecap="square" stroke-linejoin="miter"{extra}/>'


def speckles(rnd, x, y, w, h, n, cols, avoid=None, size=(1.6, 3.0)):
    """Square voxel speckles, grouped into one path per tone (cheap in Penpot)."""
    paths = {c: [] for c in cols}
    tries = 0
    while n > 0 and tries < n * 20:
        tries += 1
        px, py = rnd.uniform(x, x + w), rnd.uniform(y, y + h)
        if avoid and any(ax <= px <= ax + aw and ay <= py <= ay + ah for ax, ay, aw, ah in avoid):
            continue
        s = rnd.uniform(*size)
        paths[rnd.choice(cols)].append(f"M{f(px)} {f(py)} h{f(s)} v{f(s)} h{f(-s)} Z")
        n -= 1
    return "".join(P("".join(v), c) for c, v in paths.items() if v)


def crack(x, y, sgn=1, col="#2A2830", k=1.0, w=1.3):
    return (f'<path d="M{f(x)} {f(y)} l{f(-5 * sgn * k)} {f(4 * k)} l{f(2 * sgn * k)} {f(4 * k)} l{f(-4 * sgn * k)} {f(5 * k)}" '
            f'fill="none" stroke="{col}" stroke-width="{w}" stroke-linecap="round"/>')


# moss: the anchor tuft + small variants. All tufts are drawn base-at-origin and grow up/right.
MOSS_V = {
    "tuft":  ['M0 0 Q2 -8 8 -12 Q12 -16 19 -21 Q15 -15 13 -11 Q7 -6 5 1 Z',
              'M2 -3 Q5 -9 10 -13 Q14 -16 17 -19 Q13 -13 9 -9 Q5 -5 4 -1 Z'],          # = sigils_v1 tuft
    "pad":   ['M0 0 Q3 -5 9 -6 Q14 -6 18 -2 Q17 1 12 1 Q5 2 0 0 Z',
              'M3 -1 Q5 -4 9 -4.5 Q13 -4.5 15 -2 Q11 -2.2 7 -1 Z'],
    "blade": ['M0 0 Q1 -6 4 -11 Q5 -6 3 0 Z', 'M3 0 Q6 -5 11 -8 Q8 -3 6 1 Z'],
    "drip":  ['M0 0 H12 Q11 3 9 4 Q8.5 8 6.5 7 Q5 5 3.5 4 Q1 3 0 0 Z',
              'M2 0.5 H10 Q9 2.5 7.5 3 Q7 5.5 6 5 Q5 3.5 4 3 Q2.5 2 2 0.5 Z'],
    "sprig": ['M0 0 Q4 -3 6 -8 Q7 -3 4 1 Z', 'M2 0 Q7 -2 10 -5 Q8 -1 4 1.5 Z'],
    "cushion": ['M0 0 Q1 -4 5 -5 Q7 -8 11 -7 Q15 -7 16 -3 Q17 0 14 1 Q7 2 0 0 Z',
                'M3 -1.5 Q5 -4 8 -4.5 Q10 -6.5 12.5 -5.5 Q14 -4 13.5 -2 Q8 -1 3 -1.5 Z'],
}
MOSS_BUDS = {"tuft": [(7, -10), (12, -14), (4, -5)], "pad": [(8, -4), (13, -3)], "blade": [(4, -10)],
             "drip": [(6.5, 6)], "sprig": [(6, -7), (9, -4)], "cushion": [(6, -5), (11, -6), (14, -2)]}


def moss(kind, x, y, k=1.0, flip=False, rot=0, buds=1, rnd=None):
    d0, d1 = MOSS_V[kind]
    bud_pts = MOSS_BUDS[kind][:max(0, buds)]
    if rnd:
        rnd.shuffle(bud_pts)
    b = "".join(f'<rect x="{f(bx - 1.2)}" y="{f(by - 1.2)}" width="2.4" height="2.4" fill="{MOSS[2]}"/>' for bx, by in bud_pts)
    sx = -k if flip else k
    return (f'<g transform="translate({f(x)} {f(y)}) rotate({rot}) scale({f(sx)} {f(k)})">'
            f'{P(d0, MOSS[0])}{P(d1, MOSS[1])}{b}</g>')


UI_MOSS = False      # ROUND_6 (visual critic + user): no moss on UI bodies; the decor sheet keeps the tuft set


def rim_moss(rnd, x, y, w, h, c, k=0.8, allow_low=True):
    if not UI_MOSS:
        return ""
    """One small random tuft on an upper chamfer or the top edge (side, size, kind vary), sometimes a second tiny
    one low on a side. Never a big uniform clump (rejected)."""
    out = []
    spot = rnd.choice(["tl", "tr", "top"] if w > 120 else ["tl", "tr"])
    kind = rnd.choice(["tuft", "tuft", "pad", "blade", "sprig", "cushion"])
    kk = k * rnd.uniform(0.75, 1.1)
    if spot == "tl":
        out.append(moss(kind, x + 1, y + c + 2, kk, False, -8 if kind == "tuft" else -40, rnd.randint(1, 2), rnd))
    elif spot == "tr":
        out.append(moss(kind, x + w - 1, y + c + 2, kk, True, 8 if kind == "tuft" else 40, rnd.randint(1, 2), rnd))
    else:
        px = x + rnd.uniform(0.25, 0.7) * w
        out.append(moss(rnd.choice(["pad", "cushion"]), px, y + 5, kk, rnd.random() < 0.5, 0, rnd.randint(1, 2), rnd))
    if allow_low and rnd.random() < (0.65 if w > 240 else 0.4):
        side = rnd.choice([0, 1])
        yy = y + h * rnd.uniform(0.55, 0.85)
        out.append(moss("drip" if rnd.random() < 0.5 else "blade", x + 1 if side == 0 else x + w - 1, yy, k * 0.6,
                        side == 1, -90 if side == 0 else 90, 0))
    return "".join(out)


def block(x, y, w, h, c, tone="light", depth=5, pressed=False, seed="b", speck=True, chip=True, cracked=True,
          mossy=False, avoid=None, lit=0.45, moss_k=0.8, outline_w=2, speck_k=1.0):
    """A raised voxel block (face h, plus `depth` of side band below). Returns svg."""
    t = T(tone)
    rnd = random.Random(seed)
    if pressed:
        y += depth - 2
        depth = 2
    H = h + depth
    o = outline_w
    out = [P(oct_(x, y, w, H, c), t["outline"]),
           P(oct_(x + o, y + o, w - 2 * o, H - 2 * o, c - o * 0.6), t["side"]),
           P(oct_(x + o, y + o, w - 2 * o, h - o, c - o * 0.6), t["face"]),
           P(top_part(x + o, y + o, w - 2 * o, h - o, c - o * 0.6, (h - o) * lit), t["lit"])]
    if c >= 7:       # faceted chamfers: the two upper cuts catch the light, the two lower ones fall in shade
        fct = min(5.0, c / 2.6)
        xa, ya, wa, ha, ca = x + o, y + o, w - 2 * o, h - o, c - o * 0.6
        q = lambda *ps: "M" + " L".join(f"{f(px)} {f(py)}" for px, py in ps) + " Z"
        out.append(P(q((xa, ya + ca), (xa + ca, ya), (xa + ca + fct * 0.4, ya + fct), (xa + fct, ya + ca + fct * 0.4)), t["hi"], ' fill-opacity="0.75"'))
        out.append(P(q((xa + wa - ca, ya), (xa + wa, ya + ca), (xa + wa - fct, ya + ca + fct * 0.4), (xa + wa - ca - fct * 0.4, ya + fct)), t["hi"], ' fill-opacity="0.45"'))
        out.append(P(q((xa + wa, ya + ha - ca), (xa + wa - ca, ya + ha), (xa + wa - ca - fct * 0.4, ya + ha - fct), (xa + wa - fct, ya + ha - ca - fct * 0.4)), t["side"], ' fill-opacity="0.8"'))
        out.append(P(q((xa + ca, ya + ha), (xa, ya + ha - ca), (xa + fct, ya + ha - ca - fct * 0.4), (xa + ca + fct * 0.4, ya + ha - fct)), t["side"], ' fill-opacity="0.55"'))
    if speck:
        n = int(w * h / 260 * speck_k)
        out.append(speckles(rnd, x + c * 0.6, y + 4, w - c * 1.2, h - 8, n, t["speck"], avoid))
    if chip:
        a = x + c + 2
        out.append(L(f"M{f(a)} {f(y + o + 1.2)} H{f(a + max(8, (w - 2 * c) * rnd.uniform(0.3, 0.55)))}", t["hi"], 1.6))
    if cracked and w >= 100:          # crack budget (review 1): only big bodies (panels, cards) carry a crack
        if rnd.random() < 0.5:
            out.append(crack(x + w - c * 0.4 - 2, y + h - c - 6, 1, t["crack"], min(1, h / 50)))
        else:
            out.append(crack(x + c * 0.4 + 2, y + h - c - 6, -1, t["crack"], min(1, h / 50)))
    if mossy:
        out.append(rim_moss(rnd, x, y, w, h, c, moss_k))
    return "".join(out)


def well(x, y, w, h, c, fill=FIELD, lit_fill=None, lip=GROOVE, shadow=WELL, depth=4):
    """Recessed dark stone: a dark lip, a shadow band under the top rim, the field, a faint lit bottom lip."""
    out = [P(oct_(x, y, w, h, c), lip),
           P(oct_(x + 2, y + 2, w - 4, h - 4, c - 1.2), shadow),
           P(oct_(x + 2, y + 2 + depth, w - 4, h - 4 - depth, c - 1.2), fill)]
    if lit_fill:
        out.append(P(top_part(x + 2, y + 2 + depth, w - 4, h - 4 - depth, c - 1.2, (h - 4 - depth) * 0.42), lit_fill))
    out.append(L(f"M{f(x + c + 1)} {f(y + h - 3)} H{f(x + w - c - 1)}", "#FFFFFF", 1, ' stroke-opacity="0.10"'))
    return "".join(out)


def groove_ring(x, y, w, h, c, col=RUNE, width=2, glow=True):
    """Selection / focus / ready: a rune-light groove following the chamfer (+ a soft wide glow, one tone)."""
    out = []
    if glow:
        out.append(f'<path d="{oct_(x - 2, y - 2, w + 4, h + 4, c + 1)}" fill="none" stroke="{col}" stroke-width="5" stroke-opacity="0.22"/>')
    out.append(f'<path d="{oct_(x, y, w, h, c)}" fill="none" stroke="{col}" stroke-width="{width}"/>')
    return "".join(out)


def select_ring(x, y, w, h, c):
    """Selection = a bone inlay line between two carved grooves, following the chamfer (thin; no yellow frame,
    no cyan — cyan is focus, colours are grade)."""
    d = oct_(x, y, w, h, c)
    return (f'<path d="{d}" fill="none" stroke="{GROOVE}" stroke-width="5"/>'
            f'<path d="{d}" fill="none" stroke="{SELECT}" stroke-width="3"/>')


def focus_ring(x, y, w, h, c):
    """Keyboard / pad focus: rune-light groove OUTSIDE the body (4 px gap)."""
    return groove_ring(x - 4, y - 4, w + 8, h + 8, c + 2)


def shadow_drop(x, y, w, h, c, off=6, op=0.28):
    """Hard block shadow under a floating panel (no blur)."""
    return P(oct_(x + off * 0.5, y + off, w, h, c), "#14121A", f' fill-opacity="{op}"')


# ---------------------------------------------------------------- glyphs (rune stroke language, 24 grid)
UI_GLYPHS = {
    "close":    ["M6 6 L18 18", "M18 6 L6 18"],
    "pause":    ["M9 5 V19", "M15 5 V19"],
    "play":     ["F:M8 5 L18 12 L8 19 Z"],
    "speed1":   ["M9 6 L15 12 L9 18"],
    "speed2":   ["M6 6 L12 12 L6 18", "M12 6 L18 12 L12 18"],
    "speed3":   ["M4 6 L9 12 L4 18", "M10 6 L15 12 L10 18", "M16 6 L21 12 L16 18"],
    "wave":     ["M3 8 L7.5 5 L12 8 L16.5 5 L21 8", "M3 13.5 L7.5 10.5 L12 13.5 L16.5 10.5 L21 13.5",
                 "M3 19 L7.5 16 L12 19 L16.5 16 L21 19"],
    "castle":   ["F:M4 21 V8 H7.5 V11 H10 V8 H14 V11 H16.5 V8 H20 V21 H14.5 V16 H9.5 V21 Z"],
    "enemy":    ["F:M6 4 H18 L20 8 V14 L17 16 V20 H7 V16 L4 14 V8 Z", "D:M8 9 H11 V12 H8 Z", "D:M13 9 H16 V12 H13 Z",
                 "D:M11 16 H13 V20 H11 Z"],
    "lock":     ["F:M6 11 H18 V21 H6 Z", "M8.5 11 V7.5 L12 4.5 L15.5 7.5 V11", "D:M11 14 H13 V18 H11 Z"],
    "plus":     ["M12 5 V19", "M5 12 H19"],
    "minus":    ["M5 12 H19"],
    "check":    ["M5 12 L10 17 L19 7"],
    "arrow_r":  ["M4 12 H19", "M13 6 L19 12 L13 18"],
    "arrow_l":  ["M20 12 H5", "M11 6 L5 12 L11 18"],
    "menu":     ["M5 7 H19", "M5 12 H19", "M5 17 H19"],
    "hourglass": ["M7 3 H17 L12 12 L17 21 H7 L12 12 Z"],
    "heart":    ["F:M12 20 L4 12 V7 L7 4 H10 L12 6 L14 4 H17 L20 7 V12 Z"],
    "star":     ["F:M12 3 L14.5 9.5 H21 L15.8 13.5 L17.8 20 L12 16 L6.2 20 L8.2 13.5 L3 9.5 H9.5 Z"],
    "relic":    ["F:M12 3 L20 12 L12 21 L4 12 Z", "D:M12 8 L16 12 L12 16 L8 12 Z", "F:M11 11 H13 V13 H11 Z"],
    "craft":    ["F:M4 4 H15 L18 7 V11 H4 Z", "M10 11 V21"],
    "merchant": ["M12 3 V20", "M4 7 H20", "M8 20 H16", "F:M1.5 15 L4.5 8 L7.5 15 Z", "F:M16.5 15 L19.5 8 L22.5 15 Z"],  # balance scale
    "settings": ["M12 3 V21", "M5 7 L19 17", "M19 7 L5 17", "F:M10 10 H14 V14 H10 Z"],
    "sword":    ["M5 19 L17 7", "M14 4 L20 10", "M4 16 L8 20"],
    "dice":     ["F:M5 5 H19 V19 H5 Z", "D:M8 8 H11 V11 H8 Z", "D:M13 13 H16 V16 H13 Z"],
    "light_ctl": ["M12 3 V21", "M6 9 L12 3 L18 9"],          # light control (slow): one chevron on the stave
    "heavy_ctl": ["M12 3 V21", "M6 9 L12 3 L18 9", "M6 15 L12 9 L18 15"],   # heavy control (stun): two chevrons
    "info":     ["M12 10 V19", "F:M10.5 4 H13.5 V7 H10.5 Z"],
}


def uiglyph(name, x, y, size, col=INK, groove=GROOVE, w=SG.W, shadow=True):
    """Glyph at (x, y) top-left, `size` px; carved: a groove shadow +1 px down-right, then ink."""
    k = size / 24

    def draw(c, dx):
        out = []
        for d in UI_GLYPHS[name] if name in UI_GLYPHS else SG.SIGILS[name]:
            if d.startswith("F:"):
                out.append(P(d[2:], c))
            elif d.startswith("D:"):
                out.append(P(d[2:], groove if c != groove else c))
            else:
                out.append(L(d, c, w))
        return f'<g transform="translate({f(x + dx)} {f(y + dx)}) scale({k:.3f})">' + "".join(out) + "</g>"

    if name in SG.SIGILS and name not in UI_GLYPHS:
        g = SG.glyph(name, col)
        sh = SG.glyph(name, groove)
        return ((f'<g transform="translate({f(x + 1)} {f(y + 1)}) scale({k:.3f})">{sh}</g>' if shadow else "")
                + f'<g transform="translate({f(x)} {f(y)}) scale({k:.3f})">{g}</g>')
    return (draw(groove, 1.0) if shadow else "") + draw(col, 0)


def anchor_svg(src, x, y, size, native=24):
    """Embed an anchor svg (token / mana / stone) at (x, y) scaled to `size`."""
    inner = src[src.index(">") + 1:src.rindex("</svg>")]
    return f'<g transform="translate({f(x)} {f(y)}) scale({size / native:.4f})">{inner}</g>'


def mana_icon(x, y, s):
    return anchor_svg(SG.mana(), x, y, s)


def stone_icon(x, y, s):
    return anchor_svg(SG.stone(), x, y, s)


def token_icon(tid, x, y, s, rarity=None, mode=None):
    """Tower token (round 7: sigils_v3.token_plain — no in-tablet gem/pips, no moss; rarity/grade live around it)."""
    return anchor_svg(SG3.token_plain(tid), x, y, s, 96)


def rarity_token(tid, cx, cy, size, rar=None):
    """Tower token at (cx, cy) with its RARITY light + a rarity-coloured tablet plate just behind it (a coloured rim
    around the stone, the anchor 'graded' recipe) — readable even when the token fills its socket."""
    rar = rar or SG.RARITY_OF.get(tid)
    k = size / 96
    e = 1.13
    oc = (f"M{f(cx - 22 * k * e)} {f(cy - 48 * k * e)} H{f(cx + 22 * k * e)} L{f(cx + 48 * k * e)} {f(cy - 22 * k * e)} "
          f"V{f(cy + 22 * k * e)} L{f(cx + 22 * k * e)} {f(cy + 48 * k * e)} H{f(cx - 22 * k * e)} L{f(cx - 48 * k * e)} {f(cy + 22 * k * e)} "
          f"V{f(cy - 22 * k * e)} Z")
    return item_light(cx, cy, size * 0.82, rar, under=oc) + token_icon(tid, cx - size / 2, cy - size / 2, size)


def krp_icon(x, y, s):
    """Holy Rune Piece (Kutsal Rün Parçası) — the account currency (sigils_v3.krp)."""
    return anchor_svg(SG3.krp(), x, y, s)


def glow(cx, cy, r, col, strength=0.85, n_rays=0, under=None):
    """The anchor light recipe (sigils_v1.graded): radial halo + optional rays + an optional lit plate behind."""
    gid, rid = uid("gl"), uid("gr")
    out = [f'<defs><radialGradient id="{gid}" cx="{f(cx)}" cy="{f(cy)}" r="{f(r)}" gradientUnits="userSpaceOnUse">'
           f'<stop offset="0.35" stop-color="{col}" stop-opacity="{strength}"/>'
           f'<stop offset="0.7" stop-color="{col}" stop-opacity="{strength * 0.4:.2f}"/>'
           f'<stop offset="1" stop-color="{col}" stop-opacity="0"/></radialGradient>'
           f'<radialGradient id="{rid}" cx="{f(cx)}" cy="{f(cy)}" r="{f(r)}" gradientUnits="userSpaceOnUse">'
           f'<stop offset="0.4" stop-color="{col}" stop-opacity="0.9"/><stop offset="1" stop-color="{col}" stop-opacity="0"/>'
           f'</radialGradient></defs>',
           f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r)}" fill="url(#{gid})"/>']
    for i in range(n_rays):
        a0 = math.radians(i * 360 / n_rays + (22.5 if n_rays == 4 else 0) - 90)
        w = math.radians(7 if i % 2 == 0 else 5)
        Lr = r * (0.97 if i % 2 == 0 else 0.8)
        p1 = (cx + Lr * math.cos(a0 - w), cy + Lr * math.sin(a0 - w))
        p2 = (cx + Lr * math.cos(a0 + w), cy + Lr * math.sin(a0 + w))
        out.append(P(f"M{f(cx)} {f(cy)} L{f(p1[0])} {f(p1[1])} L{f(p2[0])} {f(p2[1])} Z", f"url(#{rid})"))
    if under:
        out.append(P(under, col, ' fill-opacity="0.85"'))
    return "".join(out)


def item_light(cx, cy, r, rar, under=None):
    """ROUND 7: the light behind an item = its RARITY (colour; rays grow with the rarity tier: common/uncommon none,
    rare 4, epic/legendary 8). rar None / "rune" = no rarity (runes): one constant soft bone light, no rays — so a
    rune's light never changes with its grade. Grade is drawn separately by grade_beads()."""
    if rar in RARITY_COL:
        t = RARITY_ORDER.index(rar)
        return glow(cx, cy, r, RARITY_COL[rar], [0.7, 0.8, 0.88, 0.95, 1.0][t], [0, 0, 4, 8, 8][t], under)
    return glow(cx, cy, r * 0.92, NEUTRAL_LIGHT, 0.30, 0)


def grade_beads(cx, y, g, k=1.0):
    """ROUND 7: GRADE = a row of 1–5 bone beads (carved diamonds) set in a dark groove plate, centred at (cx, y) — under
    the item, on the socket's bottom collar. Never coloured. k: 1.0 at a 48 cell, 1.25 at 64, 1.6 at 96."""
    if not g:
        return ""
    d = 7.4 * k
    h = 3.5 * k
    x0 = cx - (g - 1) * d / 2
    out = P(oct_(x0 - h - 3 * k, y - h - 2.4 * k, (g - 1) * d + 2 * h + 6 * k, 2 * h + 4.8 * k, 3 * k), GROOVE)
    for i in range(g):
        gx = x0 + i * d
        out += P(f"M{f(gx)} {f(y - h)} L{f(gx + h)} {f(y)} L{f(gx)} {f(y + h)} L{f(gx - h)} {f(y)} Z", SELECT)
        out += P(f"M{f(gx)} {f(y - h)} L{f(gx + h)} {f(y)} H{f(gx - h)} Z", "#FFFFFF", ' fill-opacity="0.55"')
    return out


def rarity_keystone(cx, y, rar, k=1.0):
    """ROUND 7: the card/frame accent of a rarity — one cut gem in the rarity colour set into the top rim (absent for
    items without rarity, i.e. runes)."""
    if rar not in RARITY_COL:
        return ""
    c = RARITY_COL[rar]
    r = 6.5 * k
    return (P(f"M{f(cx)} {f(y - r - 2.5)} L{f(cx + r + 2.5)} {f(y)} L{f(cx)} {f(y + r + 2.5)} L{f(cx - r - 2.5)} {f(y)} Z", GROOVE) +
            P(f"M{f(cx)} {f(y - r)} L{f(cx + r)} {f(y)} L{f(cx)} {f(y + r)} L{f(cx - r)} {f(y)} Z", c) +
            P(f"M{f(cx)} {f(y - r)} L{f(cx + r)} {f(y)} H{f(cx - r)} Z", "#FFFFFF", ' fill-opacity="0.45"') +
            P(f"M{f(cx)} {f(y + r)} L{f(cx + r)} {f(y)} H{f(cx - r)} Z", "#000000", ' fill-opacity="0.18"'))


def rune_cube(cx, cy, s, fam="fire", grade=1, glyph=True):
    """Placeholder for the rendered voxel rune icon: same cube + family colour + a chunky top mark; the grade adds
    blocky steps (G2+ a top block, G4+ corner blocks) — runes are cubes (user)."""
    col = FAMILY[fam]
    top, left, right = _mix(col, "#FFFFFF", 0.25), col, _mix(col, "#000000", 0.35)
    out = []

    def cube(cx, cy, s, a=1.0):
        hw, q = s / 2, s / 4
        T_, R_, C_, L_ = (cx, cy - hw), (cx + hw, cy - q), (cx, cy), (cx - hw, cy - q)
        Rb, B_, Lb = (cx + hw, cy + q), (cx, cy + hw), (cx - hw, cy + q)
        pt = lambda *ps: "M" + " L".join(f"{f(px)} {f(py)}" for px, py in ps) + " Z"
        return (P(pt(T_, R_, Rb, B_, Lb, L_), "#1E1C22") +
                P(pt(L_, C_, B_, Lb), left) + P(pt(C_, R_, Rb, B_), right) + P(pt(T_, R_, C_, L_), top))

    out.append(f'<path d="M{f(cx - s * 0.5)} {f(cy + s * 0.32)} L{f(cx)} {f(cy + s * 0.57)} L{f(cx + s * 0.5)} {f(cy + s * 0.32)} '
               f'L{f(cx)} {f(cy + s * 0.07)} Z" fill="#000000" fill-opacity="0.25"/>')
    out.append(cube(cx, cy, s))
    if glyph:     # a chunky voxel mark on the top face (2x2 block cross)
        q = s / 10
        cxt, cyt = cx, cy - s / 4
        out.append(P(f"M{f(cxt - q)} {f(cyt - q / 2)} L{f(cxt)} {f(cyt - q)} L{f(cxt + q)} {f(cyt - q / 2)} L{f(cxt)} {f(cyt)} Z",
                     _mix(col, "#FFFFFF", 0.7)))
    if grade >= 2:
        out.append(cube(cx, cy - s * 0.5, s * 0.36))
    if grade >= 4:
        out.append(cube(cx - s * 0.36, cy - s * 0.2, s * 0.24))
        out.append(cube(cx + s * 0.36, cy - s * 0.2, s * 0.24))
    if grade >= 5:
        out.append(cube(cx, cy - s * 0.82, s * 0.2))
    return "".join(out)


# ---------------------------------------------------------------- component model
class Comp:
    def __init__(self, family, name, state, w, h, body, texts=None, note="", meta=None):
        self.family, self.name, self.state, self.w, self.h = family, name, state, w, h
        self.body, self.texts, self.note, self.meta = body, texts or [], note, meta or {}

    @property
    def id(self):
        return f"rune / {self.family} / {self.name}" + (f" / {self.state}" if self.state else "")

    def svg(self, with_text=True):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" viewBox="0 0 {self.w} {self.h}">'
                + ("" if with_text else f'<rect x="0" y="0" width="{self.w}" height="{self.h}" fill="#000000" fill-opacity="0"/>')
                + self.body + ("".join(text_svg(t) for t in self.texts) if with_text else "") + "</svg>")


def tr_upper(s):
    return s.replace("i", "İ").replace("ı", "I").upper()


TYPE_SCALE = (13, 15, 17, 22, 28)     # ROUND_6: the ONE type scale — caption / body / heading / title / numeral


def type_step(size):
    """Snap any requested size onto the type scale (13 caption, 15 body, 17 heading, 22 title, 28 numeral)."""
    return 13 if size < 14 else 15 if size < 16.5 else 17 if size < 20 else 22 if size < 27 else 28


def tx(x, y, s, size=16, col=INK, font="body", weight=None, anchor="start", w=None):
    """A text item: (x, y) = baseline anchor point. Cinzel (head) text is set in Turkish capitals (Cinzel's
    small-caps lowercase has no dotted İ)."""
    fx = None
    size = type_step(size)
    if font == "head":
        s = tr_upper(s)
        # carved capitals (review 1): dark ink on light stone/gold gets a 1 px light lip below, bone ink on dark stone a
        # 1 px dark groove below — the anchor's "carved glyph + dark inset" applied to type
        fx = "lip" if col in (CARVED, "#3A240A", "#2E2A33") else "groove"
    return dict(x=x, y=y, s=s, size=size, col=col, font=font, weight=weight or (800 if font == "head" else 700),
                anchor=anchor, w=w, fx=fx)


def text_svg(t):
    fam = "Cinzel" if t["font"] == "head" else "Open Sans"
    s = t["s"].replace("&", "&amp;").replace("<", "&lt;")
    pre = ""
    if t.get("fx") in ("lip", "groove"):
        c2, op = ("#FFFFFF", 0.45) if t["fx"] == "lip" else ("#000000", 0.6)
        pre = (f'<text x="{f(t["x"])}" y="{f(t["y"] + 1)}" font-family="{fam}" font-weight="{t["weight"]}" font-size="{t["size"]}" '
               f'fill="{c2}" fill-opacity="{op}" text-anchor="{t["anchor"]}">{s}</text>')
    return pre + (f'<text x="{f(t["x"])}" y="{f(t["y"])}" font-family="{fam}" font-weight="{t["weight"]}" font-size="{t["size"]}" '
            f'fill="{t["col"]}" text-anchor="{t["anchor"]}">{s}</text>')


COMPS = []


def add(*a, **k):
    c = Comp(*a, **k)
    COMPS.append(c)
    return c


# ================================================================ 1. panels
PAD = 8          # canvas margin around every component (room for the selection glow / block shadow)


def panel_frame(x, y, w, h, c=18, rim=12, depth=8, tone="light", seed="panel", mossy=True, field=FIELD,
                field_lit=None, shadow=True, moss_k=2.0, gems=True, gems_lit=False, frieze=None, frieze_lit=0):
    """Floating light-stone HUD panel: block shadow, a light stone block rim, a recessed dark field; big panels carry
    a carved rune inscription along the top rim (ROUND_6 runic language; `frieze` None = auto by size)."""
    out = [shadow_drop(x, y, w, h + depth, c) if shadow else "",
           block(x, y, w, h, c, tone, depth, seed=seed, mossy=mossy, moss_k=moss_k, speck_k=0.45,
                 avoid=[(x + rim, y + rim, w - 2 * rim, h - 2 * rim)]),
           well(x + rim, y + rim, w - 2 * rim, h - 2 * rim, max(4, c - rim * 0.45), field, field_lit)]
    if frieze is None:
        frieze = rim >= 10 and w >= 300 and h >= 140
    if frieze:
        out.append(rune_frieze(x, y, w, h, c, rim, tone, seed + "fr", frieze_lit))
    if gems and w >= 200 and h >= 120:
        out.append(keystones(x, y, w, h, c, lit=gems_lit))
    return "".join(out)


def keystones(x, y, w, h, c, lit=False):
    """Four carved rune keystones set into a panel's chamfers (the altar's power lights, kit-wide): a dark diamond
    with a rune-light core (lit = active panel: full rune light + soft halo)."""
    out = []
    k = c * 0.36
    for gx, gy in ((x + k, y + k), (x + w - k, y + k), (x + w - k, y + h - k), (x + k, y + h - k)):
        if lit:
            out.append(f'<circle cx="{f(gx)}" cy="{f(gy)}" r="9" fill="{RUNE}" fill-opacity="0.25"/>')
        out.append(P(f"M{f(gx)} {f(gy - 7)} L{f(gx + 7)} {f(gy)} L{f(gx)} {f(gy + 7)} L{f(gx - 7)} {f(gy)} Z", GROOVE))
        out.append(P(f"M{f(gx)} {f(gy - 4.5)} L{f(gx + 4.5)} {f(gy)} L{f(gx)} {f(gy + 4.5)} L{f(gx - 4.5)} {f(gy)} Z",
                     RUNE if lit else "#3E6A72"))
    return "".join(out)


def carved_rune(k, x, y, size, col=GROOVE, lip="#FFFFFF", lip_op=0.5, w=2.6, glow=None):
    """A rune stave CUT into stone: a light lip 1 px below, the dark cut on top (optionally a rune-light fill)."""
    sc = size / 24
    g = lambda c: SG.glyph(k, c, w)
    out = f'<g transform="translate({f(x)} {f(y + 1)}) scale({sc:.3f})" opacity="{lip_op}">{g(lip)}</g>'
    out += f'<g transform="translate({f(x)} {f(y)}) scale({sc:.3f})">{g(col)}</g>'
    if glow:
        out += f'<g transform="translate({f(x)} {f(y)}) scale({sc:.3f})">{SG.glyph(k, glow, w * 0.45)}</g>'
    return out


FRIEZE = ["hunter", "prism", "bell", "piercer", "marker", "resonance", "harvest", "trapper", "sentinel", "rhythm",
          "current", "disruptor", "executioner", "ricochet"]


def rune_frieze(x, y, w, h, c, rim, tone="light", seed="fr", lit_mid=0, step=34, size=None):
    """ROUND_6 runic language: an inscription carved along a panel's top rim — a row of staves cut into the stone,
    the centre `lit_mid` staves filled with rune light (the active panel). Corners stay clean."""
    t = T(tone)
    size = size or max(7, rim - 3)
    rnd = random.Random(seed)
    x0, x1 = x + c + 10, x + w - c - 10
    n = max(0, int((x1 - x0) // step))
    if n == 0:
        return ""
    gap = (x1 - x0 - n * size) / max(1, n - 1) if n > 1 else 0
    start = rnd.randrange(len(FRIEZE))
    out = []
    mid = (n - 1) / 2
    for i in range(n):
        k = FRIEZE[(start + i * 5) % len(FRIEZE)]
        gx = x0 + i * (size + gap)
        lit = lit_mid and abs(i - mid) < lit_mid / 2
        out.append(carved_rune(k, gx, y + (rim - size) / 2 + 0.5, size, t["side"] if not lit else GROOVE, w=3.0,
                               glow=RUNE if lit else None))
    return "".join(out)


def lintel(x, y, w, h=40, tone="light", seed="lintel", title="", size=20):
    """Header band: a keystone lintel block that sits on the top rim of a centre panel; carved title."""
    t = T(tone)
    body = block(x, y, w, h, 10, tone, 5, seed=seed, mossy=True, moss_k=0.7,
                 avoid=[(x + 24, y + 6, w - 48, h - 12)])
    # ROUND_6: carved runes at both ends (the kit's stave alphabet) with a rune-light gem between rune and title
    gs = min(20, h - 18)
    for i, ex in enumerate((x + 14, x + w - 14 - gs)):
        body += carved_rune(("sentinel", "current")[i], ex, y + (h - gs) / 2 - 1, gs, t["side"])
        gx = ex + (gs + 9 if i == 0 else -9)
        body += P(f"M{f(gx)} {f(y + h / 2 - 5)} L{f(gx + 5)} {f(y + h / 2)} L{f(gx)} {f(y + h / 2 + 5)} L{f(gx - 5)} {f(y + h / 2)} Z", GROOVE)
        body += P(f"M{f(gx)} {f(y + h / 2 - 3)} L{f(gx + 3)} {f(y + h / 2)} L{f(gx)} {f(y + h / 2 + 3)} L{f(gx - 3)} {f(y + h / 2)} Z", RUNE)
    texts = [tx(x + w / 2, y + h / 2 + size * 0.36, title, size, t["ink"], "head", anchor="middle")] if title else []
    return body, texts


def title_line(x, y, w, col_line="#4A4655", mark=RUNE):
    """Section title rule: a carved groove (dark + lit lip) that starts with a stave-and-diamond mark."""
    # ROUND_6: the mark is a small dark rune socket with a stave in rune light (same as the HUD section heads)
    return (well(x - 8, y - 10, 20, 20, 5, WELL, None, depth=2) +
            carved_rune("prism" if mark == RUNE else "sentinel", x - 5, y - 7.5, 14, mark, lip=GROOVE, lip_op=0.9, w=3.0) +
            (L(f"M{f(x + 16)} {f(y - 0.5)} H{f(x + w)}", GROOVE, 2) + L(f"M{f(x + 16)} {f(y + 1.5)} H{f(x + w)}", col_line, 1) if w > 16 else ""))


def build_panels():
    fam = "panel"
    # HUD panel, three sizes (one 9-slice: margins = chamfer 14 + rim 10)
    for nm, w, h, sd in (("hud", 360, 260, "hudM"), ("hud-small", 240, 120, "hudS"), ("hud-tall", 300, 420, "hudT")):
        add(fam, nm, "", w + 2 * PAD, h + 6 + 2 * PAD + 6, panel_frame(PAD, PAD, w, h, seed=sd),
            meta=dict(art=(w, h + 8), slice=(18 + 12, 18 + 12, 18 + 12, 18 + 12 + 8)))
    # top plaque (wave / resources): thinner rim, one row of content
    add(fam, "plaque", "", 440 + 2 * PAD, 60 + 2 * PAD + 10,
        panel_frame(PAD, PAD, 440, 60, c=10, rim=7, depth=5, seed="plaque"), meta=dict(art=(440, 65), slice=(17, 17, 17, 22)))
    # centre panel with lintel header band
    w, h = 560, 360
    body = panel_frame(PAD, PAD + 22, w, h, c=16, rim=12, depth=8, seed="center")
    b2, t2 = lintel(PAD + w / 2 - 150, PAD, 300, 44, seed="center-l", title="Başlık")
    add(fam, "center", "", w + 2 * PAD, h + 22 + 8 + 2 * PAD + 6, body + b2, t2,
        meta=dict(art=(w, h + 30), slice=(32, 54, 32, 40),
                  rule="H = 24 (lintel overlap) + 12 rim + content + 12 rim + 8 depth; content = Σ rows (40 each) + "
                       "fixed blocks; min 1 row; NO scrolling (ROUND_6 rule): the panel grows to fit every row, all content ≥ 12 px inside the rim"))
    # card body (one body for every card; review 1 unified the two card shells) + states
    cw, ch = 200, 280
    for st in ("normal", "hover", "pressed", "selected", "focus", "disabled"):
        add(fam, "card", st, cw + 2 * PAD, ch + 5 + 2 * PAD + 6, card_shell(st, "card"),
            meta=dict(art=(cw, ch + 5), slice=(21, 21, 21, 26)))
    # tooltip: dark tablet with a light rim and a block pointer
    tw, th = 280, 96
    body = (shadow_drop(PAD, PAD, tw, th + 3, 8, 5) +
            P(f"M{PAD + 28} {PAD + th + 1} L{PAD + 40} {PAD + th + 14} L{PAD + 52} {PAD + th + 1} Z", TONES["light"]["side"]) +
            block(PAD, PAD, tw, th, 8, dict(TONES["dark"], outline="#C3BCC8", side="#857E8E", face=FIELD, lit=FIELD_LIT,
                                              hi="#6E6A78"), 3, seed="tip", cracked=False) +
            P(f"M{PAD + 31} {PAD + th + 1} L{PAD + 40} {PAD + th + 10} L{PAD + 49} {PAD + th + 1} Z", FIELD))
    texts = [tx(PAD + 16, PAD + 30, "Delici", 17, RARITY_TXT["uncommon"], "head"),
             tx(PAD + 16, PAD + 56, "Zırhı yok sayar", 15, TEXT_DIM),
             tx(PAD + 16, PAD + 80, "Hasar 48 → 62", 15, GOOD)]
    body += grade_beads(PAD + tw - 40, PAD + 24, 3, 1.0)       # round 7: grade = beads beside the (rarity-coloured) name
    add(fam, "tooltip", "down", tw + 2 * PAD, th + 16 + 2 * PAD, body, texts)
    body_up = (shadow_drop(PAD, PAD + 14, tw, th + 3, 8, 5) +
               P(f"M{PAD + 28} {PAD + 15} L{PAD + 40} {PAD + 2} L{PAD + 52} {PAD + 15} Z", "#C3BCC8") +
               block(PAD, PAD + 14, tw, th, 8, dict(TONES["dark"], outline="#C3BCC8", side="#857E8E", face=FIELD,
                                                       lit=FIELD_LIT, hi="#6E6A78"), 3, seed="tip", cracked=False) +
               P(f"M{PAD + 31} {PAD + 17} L{PAD + 40} {PAD + 7} L{PAD + 49} {PAD + 17} Z", FIELD_LIT))
    body_up += grade_beads(PAD + tw - 40, PAD + 38, 3, 1.0)
    add(fam, "tooltip", "up", tw + 2 * PAD, th + 16 + 2 * PAD, body_up, [dict(t, y=t["y"] + 14) for t in texts])
    body_r = (shadow_drop(PAD, PAD, tw, th + 3, 8, 5) +
              P(f"M{PAD + tw - 1} {PAD + 36} L{PAD + tw + 14} {PAD + 48} L{PAD + tw - 1} {PAD + 60} Z", "#C3BCC8") +
              block(PAD, PAD, tw, th, 8, dict(TONES["dark"], outline="#C3BCC8", side="#857E8E", face=FIELD, lit=FIELD_LIT,
                                                hi="#6E6A78"), 3, seed="tip", cracked=False) +
              P(f"M{PAD + tw - 3} {PAD + 39} L{PAD + tw + 9} {PAD + 48} L{PAD + tw - 3} {PAD + 57} Z", FIELD))
    body_r += grade_beads(PAD + tw - 40, PAD + 24, 3, 1.0)
    add(fam, "tooltip", "right", tw + 16 + 2 * PAD, th + 3 + 2 * PAD, body_r, texts)
    # header band (lintel) + title line
    b, t = lintel(PAD, PAD, 384, 44, seed="band", title="Ekstra Detaylar")
    add(fam, "header-band", "", 384 + 2 * PAD, 49 + 2 * PAD + 4, b, t)
    add(fam, "title-line", "", 420 + 2 * PAD, 44 + 2 * PAD, title_line(PAD + 8, PAD + 22, 400))
    add(fam, "section-head-wide", "", 660 + 2 * PAD, 44 + 2 * PAD,
        title_line(PAD + 8, PAD + 22, 0) + L(f"M{PAD + 236} {PAD + 21.5} H{PAD + 660}", GROOVE, 2) +
        L(f"M{PAD + 236} {PAD + 23.5} H{PAD + 660}", "#4A4655", 1),
        [tx(PAD + 30, PAD + 29, "Yetenek dökümü", 18, INK, "head")])
    add(fam, "section-head-count", "", 360 + 2 * PAD, 44 + 2 * PAD,
        title_line(PAD + 8, PAD + 22, 0) + L(f"M{PAD + 186} {PAD + 21.5} H{PAD + 290}", GROOVE, 2) +
        L(f"M{PAD + 186} {PAD + 23.5} H{PAD + 290}", "#4A4655", 1),
        [tx(PAD + 30, PAD + 29, "Envanter", 18, INK, "head"), tx(PAD + 360, PAD + 29, "18 / 24", 15, TEXT_DIM, anchor="end")])
    add(fam, "section-head", "", 340 + 2 * PAD, 44 + 2 * PAD,
        title_line(PAD + 8, PAD + 22, 0) + L(f"M{PAD + 236} {PAD + 21.5} H{PAD + 340}", GROOVE, 2) +
        L(f"M{PAD + 236} {PAD + 23.5} H{PAD + 340}", "#4A4655", 1),
        [tx(PAD + 30, PAD + 29, "Yetenek dökümü", 18, INK, "head")])


# ================================================================ 2. buttons
STATES = ("normal", "hover", "pressed", "disabled", "focus")


def btn_body(x, y, w, h, tone, st, seed, c=8, depth=5, mossy=False):
    tt = {"normal": T(tone), "hover": hover(tone), "pressed": pressed_tone(tone), "disabled": TONES["disabled"],
          "focus": T(tone), "on": TONES["gold"], "off": T(tone)}[st]
    out = block(x, y, w, h, c, tt, depth, pressed=st == "pressed", seed=seed, mossy=False, speck_k=0.6,
                avoid=[(x + 14, y + 6, w - 28, h - 12)])
    if mossy and UI_MOSS and st != "disabled":     # one quiet pad on an upper corner (side/kind from the seed, same in all states)
        r = random.Random(seed + "m")
        dy = depth - 2 if st == "pressed" else 0
        right = r.random() < 0.5
        out += moss(r.choice(["pad", "cushion"]), x + (w - 22 if right else 6), y + 3 + dy, 0.75 * r.uniform(0.85, 1.1),
                    right and r.random() < 0.6, 0, r.randint(1, 2))
    if st == "focus":
        out += focus_ring(x, y, w, h + depth, c)
    return out, tt


def text_btn(fam, name, tone, label, w=168, h=40, mossy=False):
    for st in STATES:
        body, tt = btn_body(PAD, PAD, w, h, tone, st, f"btn-{name}", mossy=mossy)
        dy = 3 if st == "pressed" else 0
        add(fam, name, st, w + 2 * PAD, h + 5 + 2 * PAD, body,
            [tx(PAD + w / 2, PAD + h / 2 + 5.5 + dy, label, 15, tt["ink"], "head", anchor="middle")])


def icon_btn(fam, name, glyph, states=("normal", "hover", "pressed", "disabled", "focus", "on"), size=44, tone="light", c=8,
             gsize=24):
    for st in states:
        if st == "on":
            body, tt = btn_body(PAD, PAD, size, size, "gold", "normal", f"ib-{name}", c=c)
        else:
            body, tt = btn_body(PAD, PAD, size, size, tone, st, f"ib-{name}", c=c)
        dy = 3 if st == "pressed" else 0
        ink = tt["ink"]
        gro = "#FFFFFF" if ink in (CARVED, "#3A240A", "#55515D") else GROOVE
        body += uiglyph(glyph, PAD + (size - gsize) / 2, PAD + (size - gsize) / 2 + dy - 1, gsize, ink, gro,
                        shadow=ink == INK)
        add(fam, name, st, size + 2 * PAD, size + 5 + 2 * PAD, body)


def build_buttons():
    fam = "button"
    text_btn(fam, "primary", "gold", "Dalgayı başlat")
    text_btn(fam, "secondary", "light", "Vazgeç")
    text_btn(fam, "danger", "danger", "Sat", mossy=False)
    icon_btn(fam, "icon", "menu")
    icon_btn(fam, "icon-prev", "arrow_l", states=("normal", "hover", "pressed", "disabled", "focus"))
    icon_btn(fam, "icon-next", "arrow_r", states=("normal", "hover", "pressed", "disabled", "focus"))
    text_btn(fam, "primary-wide", "gold", "3. derinliğe in", w=232)
    text_btn(fam, "secondary-wide", "light", "Hiçbir şey tutma", w=232)
    # close X (round 6c, argon 6b #9: the 36 px dark tablet floated inside the field): a 40 × 40 light-stone block of
    # the frame's own stone (button height scale 40 + 5) seated ON the top rim like the lintel; carved X; red on hover
    for st in ("normal", "hover", "pressed", "focus"):
        tone = {"normal": "light", "hover": "danger", "pressed": "danger", "focus": "light"}[st]
        body, tt = btn_body(PAD, PAD, 40, 40, tone, {"pressed": "pressed", "focus": "focus"}.get(st, "normal"),
                            "close", c=8, depth=5)
        dy = 3 if st == "pressed" else 0
        ink = tt["ink"]
        if ink == CARVED:      # cut into light stone: a 1 px light lip under the dark cut (as the carved capitals)
            body += (f'<g opacity="0.5">{uiglyph("close", PAD + 9, PAD + 9 + dy, 22, "#FFFFFF", "#FFFFFF", w=3.2, shadow=False)}</g>'
                     + uiglyph("close", PAD + 9, PAD + 8 + dy, 22, ink, ink, w=3.2, shadow=False))
        else:
            body += uiglyph("close", PAD + 9, PAD + 8 + dy, 22, ink, GROOVE, w=3.2)
        add(fam, "close", st, 40 + 2 * PAD, 45 + 2 * PAD, body)
    # segmented control (review 1: ONE well, segments only swap their inner plate): 2-up, states = which is on,
    # plus hover on the off segment and keyboard focus
    W2, h = 300, 40
    labels = ("Bu dalga", "Koşu boyunca")
    for st in ("left", "right", "left-hover-right", "left-focus"):
        body = well(PAD, PAD, W2, h + 4, 8, WELL, None, depth=2)
        texts = []
        on = 0 if st.startswith("left") else 1
        for i in range(2):
            sx = PAD + 4 + i * (W2 - 8) / 2
            sw = (W2 - 8) / 2 - (2 if i == 0 else 0)
            if i == on:
                body += block(sx, PAD + 4, sw, h - 8, 6, "light", 3, seed="seg", cracked=False, speck_k=0.4)
                col = CARVED
            elif st == "left-hover-right":
                body += P(oct_(sx, PAD + 6, sw, h - 8, 6), "#3A3742")
                col = INK
            else:
                col = TEXT_DIM
            texts.append(tx(sx + sw / 2, PAD + h / 2 + 6.5, labels[i], 15, col, "head", anchor="middle"))
        if st == "left-focus":
            body += focus_ring(PAD, PAD, W2, h + 4, 8)
        add(fam, "segment", st, W2 + 2 * PAD, h + 4 + 2 * PAD, body, texts)
    # top tab (HUD panel switch, ROUND_6: same 44 + 6 block as every top element, 206 wide, baseline at 28 px from the top)
    for (tname, tglyph, tlabel, tkey) in (("tab-craft", "craft", "Zanaat", "C"), ("tab-merchant", "merchant", "Tüccar", "M")):
        for st in ("off", "hover", "on", "focus"):
            body, texts = top_tab(PAD, 206, tglyph, tlabel, tkey, st == "on", y=PAD, tone=hover("dark") if st == "hover" else None)
            if st == "focus":
                body += focus_ring(PAD, PAD, 206, 44 + 6, 8)
            add(fam, tname, st, 206 + 2 * PAD, 50 + 2 * PAD, body, texts)
    # game speed / pause
    for g in ("pause", "play", "speed1", "speed2", "speed3"):
        icon_btn(fam, "speed-" + g, g, states=("normal", "hover", "pressed", "focus", "on"), size=40, tone="dark", c=7, gsize=22)


# ================================================================ 3. slots
def socket(x, y, s, c=None, collar=6, tone="light", seed="sock", fill=WELL, depth=4, mossy=False):
    """A recessed socket: a raised stone collar (small block) around a deep well. The shared slot body."""
    c = c if c is not None else max(6, s * 0.2)
    out = block(x, y, s, s, c, tone, depth, seed=seed, speck_k=0.5, mossy=mossy, moss_k=0.6,
                avoid=[(x + collar, y + collar, s - 2 * collar, s - 2 * collar)])
    out += well(x + collar, y + collar, s - 2 * collar, s - 2 * collar, max(3, c - collar * 0.5), fill, None, depth=3)
    return out


GRADE_PILLS = False  # ROUND_6/7: no "G#" pill on sockets; grade = the bead row under the item; text in tooltips


def grade_badge(x, y, g, size=15):
    if not GRADE_PILLS:
        return "", []
    col = INK          # ROUND 7: never a grade colour (unused: GRADE_PILLS is off)
    body = P(oct_(x, y, 34, 22, 5), "#000000") + P(oct_(x + 1.5, y + 1.5, 31, 19, 4), GROOVE) + \
        f'<path d="{oct_(x + 1.5, y + 1.5, 31, 19, 4)}" fill="none" stroke="{col}" stroke-width="1.5"/>'
    return body, [dict(tx(x + 17, y + 16.5, f"G{g}", size, col, "head", anchor="middle"), fx=None)]


def count_badge(x, y, n, col=INK):
    s = str(n) if not isinstance(n, int) or n < 100 else "99+"
    w = 12 + 8 * len(s)
    return (P(oct_(x, y, w, 20, 5), GROOVE) + P(oct_(x + 1.5, y + 1.5, w - 3, 17, 4), "#4A4655"),
            [tx(x + w / 2, y + 15, s, 14, col, anchor="middle")])


def empty_cube_mark(cx, cy, s, col="#3F3C47"):
    hw, q = s / 2, s / 4
    d = (f"M{f(cx)} {f(cy - hw)} L{f(cx + hw)} {f(cy - q)} V{f(cy + q)} L{f(cx)} {f(cy + hw)} L{f(cx - hw)} {f(cy + q)} "
         f"V{f(cy - q)} Z M{f(cx - hw)} {f(cy - q)} L{f(cx)} {f(cy)} L{f(cx + hw)} {f(cy - q)} M{f(cx)} {f(cy)} V{f(cy + hw)}")
    return f'<path d="{d}" fill="none" stroke="{col}" stroke-width="2" stroke-linejoin="miter"/>'


def rune_slot(st, g=0, fam="fire", s=76, seed="rslot"):
    x = y = PAD
    tone = {"hover": hover("light"), "disabled": "disabled", "pressed": pressed_tone("light")}.get(st, "light")
    body = socket(x, y, s, collar=7, tone=tone, seed=seed)
    cx, cy = x + s / 2, y + s / 2 + 1
    texts = []
    if g:
        body += item_light(cx, cy, s / 2 - 8, None)
        body += rune_cube(cx, cy + 2, s * 0.42, fam, g)
        if st == "selected":       # ring under the badge (badge stays readable)
            body += select_ring(x + 3, y + 3, s - 6, s - 6, max(6, s * 0.2) - 1.5)
        body += grade_beads(cx, y + s - 1, g, s / 60)
    elif st != "disabled":
        body += empty_cube_mark(cx, cy, s * 0.34)
    if st == "disabled":
        body += P(oct_(x + 7, y + 7, s - 14, s - 14, 9), "#25232A", ' fill-opacity="0.55"')
    if st == "selected" and not g:
        body += select_ring(x + 3, y + 3, s - 6, s - 6, max(6, s * 0.2) - 1.5)
    if st == "focus":
        body += focus_ring(x, y, s, s + 4, max(6, s * 0.2))
    return body, texts


def tower_slot(st, g=0, tid="hunter", rarity=None, mode=None, s=108, seed="tslot"):
    """Tower body in its socket: light = the body's RARITY (data rarity unless given), beads = its GRADE."""
    rarity = rarity or TOWER_RARITY.get(tid)
    x = y = PAD
    tone = {"hover": hover("light"), "disabled": "disabled", "pressed": pressed_tone("light")}.get(st, "light")
    body = socket(x, y, s, collar=8, tone=tone, seed=seed)
    cx, cy = x + s / 2, y + s / 2
    texts = []
    ts = s * 0.6
    if g:
        k = ts / 96
        oc = SG and f"M{f(cx - 22 * k * 1.1)} {f(cy - 48 * k * 1.06)} H{f(cx + 22 * k * 1.1)} L{f(cx + 48 * k * 1.06)} {f(cy - 22 * k * 1.1)} " \
            f"V{f(cy + 22 * k * 1.1)} L{f(cx + 22 * k * 1.1)} {f(cy + 48 * k * 1.06)} H{f(cx - 22 * k * 1.1)} L{f(cx - 48 * k * 1.06)} {f(cy + 22 * k * 1.1)} " \
            f"V{f(cy - 22 * k * 1.1)} Z"
        body += item_light(cx, cy, s / 2 - 6, rarity, under=oc)
    if tid:
        body += token_icon(tid, cx - ts / 2, cy - ts / 2, ts)
    else:      # empty: the carved outline of a token tablet (neutral, no tower glyph — review 1)
        k = 0.42 * s / 96
        body += f'<path d="{oct_(cx - 46 * k, cy - 46 * k, 92 * k, 92 * k, 24 * k)}" fill="none" stroke="#3F3C47" stroke-width="2.5"/>'
    if st == "disabled":
        body += P(oct_(x + 8, y + 8, s - 16, s - 16, 14), "#25232A", ' fill-opacity="0.55"')
    if st == "selected":
        body += select_ring(x + 3, y + 3, s - 6, s - 6, s * 0.2 - 1.5)
    if g:
        body += grade_beads(cx, y + s - 1, g, s / 66)
    if st == "focus":
        body += focus_ring(x, y, s, s + 4, s * 0.2)
    return body, texts


def build_slots():
    fam = "slot"
    for st, g, rf in (("empty", 0, "fire"), ("g1", 1, "stone"), ("g2", 2, "poison"), ("g3", 3, "water"), ("g4", 4, "electric"),
                      ("g5", 5, "fire"), ("hover", 3, "water"), ("pressed", 3, "water"), ("selected", 3, "water"),
                      ("focus", 3, "water"), ("disabled", 0, "fire")):
        b, t = rune_slot(st, g, rf)
        add(fam, "rune", st, 76 + 2 * PAD, 80 + 2 * PAD, b, t)
    # ROUND 7: g1..g5 = the SAME body (Avcı, uncommon → green light) with 1..5 beads; r-* = one body per rarity colour
    for st, g, tid in (("empty", 0, None), ("g1", 1, "hunter"), ("g2", 2, "hunter"), ("g3", 3, "hunter"), ("g4", 4, "hunter"),
                       ("g5", 5, "hunter"), ("r-common", 2, "sentinel"), ("r-uncommon", 2, "trapper"), ("r-rare", 2, "prism"),
                       ("r-epic", 2, "bell"), ("r-legendary", 2, "executioner"), ("hover", 2, "prism"),
                       ("selected", 2, "prism"), ("focus", 2, "prism"), ("disabled", 0, "prism")):
        b, t = tower_slot(st if not st.startswith("r-") else "normal", g, tid)
        add(fam, "tower", st, 108 + 2 * PAD, 112 + 2 * PAD, b, t)
    # craft sockets: empty / filled / ready / invalid
    for st in ("empty", "hover", "filled", "ready", "invalid", "focus"):
        s = 88
        body = socket(PAD, PAD, s, collar=8, tone=hover("light") if st == "hover" else "light", seed="craft")
        cx, cy = PAD + s / 2, PAD + s / 2
        if st in ("empty", "hover", "focus"):
            body += uiglyph("plus", cx - 12, cy - 12, 24, "#6A6672" if st == "hover" else "#4A4752", GROOVE, shadow=False)
            if st == "focus":
                body += focus_ring(PAD, PAD, s, s + 4, s * 0.2)
        else:
            body += item_light(cx, cy, s / 2 - 9, None) if st != "invalid" else ""
            body += rune_cube(cx, cy + 2, s * 0.42, "electric", 3) + grade_beads(cx, PAD + s - 1, 3, 1.3)
        if st == "ready":
            body += groove_ring(PAD + 2.5, PAD + 2.5, s - 5, s - 5, s * 0.2 - 1)
        if st == "invalid":
            body += groove_ring(PAD + 2.5, PAD + 2.5, s - 5, s - 5, s * 0.2 - 1, col=BAD)
        add(fam, "craft", st, s + 2 * PAD, s + 4 + 2 * PAD, body)
    # inventory cell
    for st in ("empty", "filled", "hover", "selected", "focus", "disabled"):
        s = 60
        tone = {"hover": hover("light"), "disabled": "disabled"}.get(st, "light")
        body = socket(PAD, PAD, s, c=10, collar=5, tone=tone, seed="inv", depth=3)
        cx, cy = PAD + s / 2, PAD + s / 2
        texts = []
        if st == "selected":
            body += select_ring(PAD + 2.5, PAD + 2.5, s - 5, s - 5, 8.5)
        if st in ("filled", "hover", "selected", "focus"):
            body += item_light(cx, cy, 24, None) + rune_cube(cx, cy + 1, 26, "poison", 2) + grade_beads(cx, PAD + s - 1, 2, 1.1)
            b, texts = count_badge(PAD + s - 24, PAD + s - 14, 3)
            body += b
        if st == "disabled":
            body += rune_cube(cx, cy + 3, 26, "poison", 2) + P(oct_(PAD + 5, PAD + 5, s - 10, s - 10, 7), "#25232A", ' fill-opacity="0.6"')
        if st == "focus":
            body += focus_ring(PAD, PAD, s, s + 3, 10)
        add(fam, "inventory", st, s + 2 * PAD, s + 3 + 2 * PAD + 6, body, texts)
    # locked slot: dim collar, carved lock, two stone bars across
    s = 76
    body = socket(PAD, PAD, s, collar=7, tone="disabled", seed="lock")
    body += uiglyph("lock", PAD + s / 2 - 13, PAD + s / 2 - 14, 26, "#8C8792", GROOVE)
    add(fam, "locked", "", s + 2 * PAD, s + 4 + 2 * PAD, body)
    # craft table assembly: two donor sockets → host → result, joined by carved grooves
    W, H = 470, 200
    body = panel_frame(PAD, PAD, W, H, c=16, rim=10, depth=6, seed="table", mossy=True)
    gy = PAD + H / 2
    # one continuous groove (review 1): donor right edges (x 90) → join → host left edge (x 160); host right (268) →
    # result left (340), the arrow head sits on the groove just before the result socket
    for d in (f"M{PAD + 90} {gy - 34} H{PAD + 126} L{PAD + 140} {gy} H{PAD + 160} M{PAD + 90} {gy + 34} H{PAD + 126} L{PAD + 140} {gy}",
              f"M{PAD + 268} {gy} H{PAD + 330}"):
        body += L(d, GROOVE, 5) + L(d, RUNE, 2)
    for i, yy in enumerate((gy - 64, gy + 4)):
        body += socket(PAD + 30, yy, 60, c=12, collar=6, seed=f"d{i}")
        body += item_light(PAD + 60, yy + 30, 22, None) + rune_cube(PAD + 60, yy + 31, 24, ["ice", "electric"][i], 2) + grade_beads(PAD + 60, yy + 59, 2, 1.0)
    body += socket(PAD + 160, gy - 54, 108, collar=8, seed="host")
    body += item_light(PAD + 214, gy, 44, None) + rune_cube(PAD + 214, gy + 3, 46, "fire", 3) + grade_beads(PAD + 214, gy + 53, 3, 1.6)
    body += groove_ring(PAD + 162.5, gy - 51.5, 103, 103, 20)
    body += P(f"M{PAD + 318} {gy - 9} L{PAD + 332} {gy} L{PAD + 318} {gy + 9} Z", RUNE, f' stroke="{GROOVE}" stroke-width="1.5"')
    body += socket(PAD + 340, gy - 54, 108, collar=8, tone="gold", seed="result")
    body += item_light(PAD + 394, gy, 44, None) + rune_cube(PAD + 394, gy + 3, 46, "fire", 4) + grade_beads(PAD + 394, gy + 53, 4, 1.6)
    add(fam, "craft-table", "", W + 2 * PAD, H + 6 + 2 * PAD + 6, body)


# ================================================================ 4. cards
def bead_plate(x, y, g):
    """ROUND 7 (replaces the rarity socket): the grade bead row as a stand-alone 72×18 plate (g 1..5)."""
    return grade_beads(x + 36, y + 9, g, 1.25)


POOR = dict(outline="#2A1418", side="#3A2026", face="#4E2C33", lit="#5A343C", hi="#8A5560", speck=("#45262C", "#603A42"),
            ink="#FF8A7A", crack="#3A2026")      # price you cannot pay: dark blood stone, bright red number


def price_plaque(x, y, w, label, ok=True, icon="mana"):
    """Price / action plaque: icon pinned left (24 px), label centred in the space right of it (review 1: no overlap
    at 4+ digits). icon=None → label centred (Cinzel, e.g. 'GİR')."""
    tone = "gold" if ok else POOR
    out = block(x, y, w, 30, 6, tone, 4, seed="price", speck_k=0.4, cracked=False)
    ink = T(tone)["ink"]
    if icon is None:
        return out, [tx(x + w / 2, y + 21, str(label), 16, ink, "head", anchor="middle")]
    out += (mana_icon if icon == "mana" else stone_icon)(x + 8, y + 3, 24)
    return out, [tx(x + 36 + (w - 44) / 2, y + 21, str(label), 17, ink, anchor="middle")]


def card_shell(st, seed, cw=200, ch=280):
    tone = {"hover": hover("light"), "pressed": pressed_tone("light"), "disabled": "disabled", "sold": "disabled"}.get(st, "light")
    body = panel_frame(PAD, PAD, cw, ch, c=14, rim=7, depth=5, tone=tone, seed=seed, mossy=st not in ("disabled", "sold"),
                       moss_k=1.0)
    if st == "selected":
        body += select_ring(PAD + 3.5, PAD + 3.5, cw - 7, ch - 7, 12)
    if st == "focus":
        body += focus_ring(PAD, PAD, cw, ch + 5, 14)
    return body


CARD_STATES = ("normal", "hover", "pressed", "selected", "focus")


def _place(b, t, dx, dy):
    return f'<g transform="translate({dx} {dy})">{b}</g>', [dict(q, x=q["x"] + dx, y=q["y"] + dy) for q in t]


def buy_card(st, icon_body, icon_texts, name, rarity, mode, price, ok=True, icon="mana", seed="buy"):
    """ROUND 7: rarity = the icon's light colour + the keystone gem in the card's top rim; grade = the beads that the
    slot already carries under the item. `mode` is unused (kept for call compatibility)."""
    cw, ch = 200, 280
    body = card_shell(st, seed)
    b, t = _place(icon_body, icon_texts, cw / 2 - 56, 14)
    body += b + rarity_keystone(PAD + cw / 2, PAD + 4, rarity)
    texts = list(t)
    texts.append(tx(PAD + cw / 2, PAD + 182, name, 19, INK, "head", anchor="middle"))
    pb, pt = price_plaque(PAD + 36, PAD + ch - 52, cw - 72, price, ok=ok, icon=icon)
    body += pb
    texts += pt
    return body, texts


def build_cards():
    fam = "card"
    cw, ch = 200, 280
    size = (cw + 2 * PAD, ch + 5 + 2 * PAD + 6)
    tb, tt = tower_slot("normal", 3, "piercer", None, s=112, seed="cs")
    # purchase card: name + rarity channel + price only (review 1: no flavour line on cards; text lives in the tooltip)
    for st in CARD_STATES + ("unaffordable", "sold"):
        body, texts = buy_card(st if st not in ("unaffordable",) else "normal", tb, tt, "Delici", "uncommon", "B", 120,
                               ok=st != "unaffordable")
        if st == "sold":
            body += P(oct_(PAD + 7, PAD + 7, cw - 14, ch - 14, 10), "#1E1C22", ' fill-opacity="0.55"')
            body += block(PAD + 24, PAD + 56, cw - 48, 40, 8, "dark", 4, seed="sold", cracked=False)
            texts.append(tx(PAD + cw / 2, PAD + 83, "Satıldı", 18, INK, "head", anchor="middle"))
        add(fam, "purchase", st, *size, body, texts)
    # ROUND 7: the two channels on one card — grade (beads) × rarity (colour), independent of each other
    for g, tid, rar in ((1, "executioner", "legendary"), (3, "marker", "common"), (5, "prism", "rare")):
        b, t = tower_slot("normal", g, tid, rar, s=112, seed="cm")
        body, texts = buy_card("normal", b, t, {"marker": "İşaretçi", "prism": "Prizma", "executioner": "Cellat"}[tid],
                               rar, None, 60 * g + 40 * RARITY_ORDER.index(rar))
        add(fam, "purchase-matrix", f"G{g}-{rar}", *size, body, texts)
    # the five rarities on the same grade (G2): only the light colour + the keystone change
    for rar, tid, nm in (("common", "sentinel", "Nöbetçi"), ("uncommon", "trapper", "Tuzakçı"), ("rare", "prism", "Prizma"),
                         ("epic", "bell", "Çan"), ("legendary", "executioner", "Cellat")):
        b, t = tower_slot("normal", 2, tid, rar, s=112, seed="rs")
        body, texts = buy_card("normal", b, t, nm, rar, None, 60 + 40 * RARITY_ORDER.index(rar))
        add(fam, "purchase-rarity", rar, *size, body, texts)
    for g in range(1, 6):
        add(fam, "grade-beads", f"g{g}", 72 + 2 * PAD, 26 + 2 * PAD, bead_plate(PAD, PAD + 4, g))
    # pack card: pouch in a socket, the rune count as a badge on the socket (no "3 rün" line)
    for st in CARD_STATES + ("disabled",):
        sb = socket(PAD, PAD, 112, collar=8, seed="pk", tone="light" if st != "disabled" else "disabled") + \
            (item_light(PAD + 56, PAD + 56, 48, "epic") if st != "disabled" else "") + pouch(PAD + 22, PAD + 14, 68, "epic")
        cb, ct = count_badge(PAD + 74, PAD + 88, "×3")
        body, texts = buy_card(st if st != "disabled" else "disabled", sb + cb, ct, "Fırtına Kesesi", "epic", "B", 4,
                               ok=st != "disabled", icon="stone", seed="pack")
        add(fam, "pack", st, *size, body, texts)
    # artifact card: relic in a gold collar socket; the effect = one value (gold) + its stat name
    for st in CARD_STATES + ("disabled",):
        body = card_shell(st, "art")
        body += socket(PAD + cw / 2 - 56, PAD + 14, 112, collar=8, tone="light" if st != "disabled" else "disabled", seed="ar")
        if st != "disabled":       # artifacts: rarity light (rare) + keystone; no grade (artifacts have none)
            body += item_light(PAD + cw / 2, PAD + 70, 48, "rare") + rarity_keystone(PAD + cw / 2, PAD + 4, "rare")
        body += uiglyph("relic", PAD + cw / 2 - 28, PAD + 42, 56, "#F2C14E" if st != "disabled" else "#6A6570", GROOVE)
        texts = [tx(PAD + cw / 2, PAD + 166, "Kor Mührü", 19, INK, "head", anchor="middle"),
                 tx(PAD + cw / 2, PAD + 200, "+15%", 22, "#F2C14E" if st != "disabled" else TEXT_MUTED, weight=800, anchor="middle"),
                 tx(PAD + cw / 2, PAD + 220, "Ateş hasarı", 14, TEXT_DIM, anchor="middle")]
        pb, pt = price_plaque(PAD + 36, PAD + ch - 52, cw - 72, 2, ok=st != "disabled", icon="stone")
        body += pb
        texts += pt
        add(fam, "artifact", st, *size, body, texts)
    # merchant card: blocky stall portrait + three stock sockets + "GİR"
    for st in CARD_STATES:
        body = card_shell(st, "mer")
        body += socket(PAD + cw / 2 - 64, PAD + 14, 128, c=20, collar=8, seed="mp")
        body += stall(PAD + cw / 2 - 44, PAD + 32, 88)
        texts = [tx(PAD + cw / 2, PAD + 168, "Rün Tüccarı", 18, INK, "head", anchor="middle")]
        for i in range(3):
            body += socket(PAD + 28 + i * 50, PAD + 178, 44, c=8, collar=4, seed=f"ms{i}", depth=3)
            body += rune_cube(PAD + 50 + i * 50, PAD + 202, 18, ["fire", "water", "stone"][i], 1)
        pb, pt = price_plaque(PAD + 36, PAD + ch - 52, cw - 72, "Gir", icon=None)
        body += pb
        texts += pt
        add(fam, "merchant", st, *size, body, texts)


# ================================================================ 5. packs, dice, ritual
LEATHER = dict(outline="#2A1A10", side="#5E3A24", face="#8A5A3A", lit="#A8704A", hi="#D49A6A")


def pouch(x, y, s, rarity="rare", mode="B", opened=False):
    """Pack = a blocky leather pouch: wide chamfered body, a tied neck, two top flaps, a rarity seal on the front."""
    k = s / 68
    q = lambda *ps: "M" + " L".join(f"{f(x + px * k)} {f(y + py * k)}" for px, py in ps) + " Z"
    t = LEATHER
    out = [P(q((6, 30), (62, 30), (68, 44), (68, 74), (60, 82), (8, 82), (0, 74), (0, 44)), t["outline"]),
           P(q((8, 32), (60, 32), (65, 44), (65, 73), (59, 79), (9, 79), (3, 73), (3, 44)), t["side"]),
           P(q((8, 32), (60, 32), (65, 44), (65, 70), (59, 75), (9, 75), (3, 70), (3, 44)), t["face"]),
           P(q((8, 32), (60, 32), (65, 44), (65, 50), (3, 50), (3, 44)), t["lit"]),
           # neck + tie
           P(q((20, 18), (48, 18), (52, 31), (16, 31)), t["outline"]),
           P(q((22, 20), (46, 20), (49, 29), (19, 29)), t["face"]),
           P(q((14, 24), (54, 24), (54, 30), (14, 30)), "#C9A46A"), P(q((14, 24), (54, 24), (54, 26), (14, 26)), "#E8CF94"),
           ]
    if not opened:        # gathered mouth above the tie: one puffy rolled band (no peaks — a crown read was rejected)
        out += [P(q((14, 22), (11, 15), (15, 8), (53, 8), (57, 15), (54, 22)), t["outline"]),
                P(q((16, 21), (14, 15), (17, 10.5), (51, 10.5), (54, 15), (52, 21)), t["face"]),
                P(q((16, 15), (17, 10.5), (51, 10.5), (54, 15)), t["lit"]),
                L(f"M{f(x + 34 * k)} {f(y + 12 * k)} V{f(y + 20 * k)}", t["outline"], 1.4, ' stroke-opacity="0.6"')]
    else:
        out += [P(q((16, 18), (52, 18), (44, 2), (24, 2)), "#FFF2C0", ' fill-opacity="0.7"'),
                P(q((22, 18), (46, 18), (40, -8), (28, -8)), "#FFFFFF", ' fill-opacity="0.55"')]
    out.append(L(f"M{f(x + 10 * k)} {f(y + 60 * k)} H{f(x + 58 * k)}", t["outline"], 1.2, ' stroke-opacity="0.5"'))
    # seal = the pack's RARITY colour (round 7: rarity = colour)
    cx, cy = x + 34 * k, y + 56 * k
    rim, dark = RARITY_COL.get(rarity, "#8E8A96"), _mix(RARITY_COL.get(rarity, "#8E8A96"), "#000000", 0.45)
    r = 11 * k
    out.append(P(oct_(cx - r - 1.5, cy - r - 1.5, 2 * r + 3, 2 * r + 3, r * 0.6), GROOVE))
    out.append(P(oct_(cx - r, cy - r, 2 * r, 2 * r, r * 0.55), dark))
    out.append(P(top_part(cx - r, cy - r, 2 * r, 2 * r, r * 0.55, r), rim))
    # neutral seal mark (review 1: not a tower glyph): a carved diamond on a short stave
    out.append(L(f"M{f(cx)} {f(cy - 6 * k)} V{f(cy + 6 * k)}", GROOVE, 2.2 * k))
    out.append(P(f"M{f(cx)} {f(cy - 4 * k)} L{f(cx + 4 * k)} {f(cy)} L{f(cx)} {f(cy + 4 * k)} L{f(cx - 4 * k)} {f(cy)} Z", "none",
                 f' stroke="{GROOVE}" stroke-width="{1.8 * k:.2f}"'))
    return "".join(out)


def stall(x, y, s):
    """Merchant portrait: a blocky striped stall (camp tent palette)."""
    k = s / 88
    q = lambda *ps: "M" + " L".join(f"{f(x + px * k)} {f(y + py * k)}" for px, py in ps) + " Z"
    out = [P(q((4, 30), (84, 30), (88, 44), (0, 44)), "#2A1A10")]
    for i in range(6):
        col = "#C8463C" if i % 2 == 0 else "#ECE6D6"
        out.append(P(q((4 + i * 13.3, 30), (17.3 + i * 13.3, 30), (14.7 + i * 14.7 + 2, 42), (1 + i * 14.7, 42)), col))
    out += [P(q((10, 44), (16, 44), (16, 82), (10, 82)), "#5E3A24"), P(q((72, 44), (78, 44), (78, 82), (72, 82)), "#5E3A24"),
            P(q((6, 62), (82, 62), (82, 84), (6, 84)), "#2A1A10"), P(q((8, 64), (80, 64), (80, 82), (8, 82)), "#8A5A3A"),
            P(q((8, 64), (80, 64), (80, 70), (8, 70)), "#A8704A"),
            P(q((18, 2), (70, 2), (84, 30), (4, 30)), "#2A1A10"), P(q((20, 5), (68, 5), (80, 28), (8, 28)), "#C8463C"),
            P(q((32, 5), (44, 5), (44, 28), (26, 28)), "#ECE6D6"), P(q((56, 5), (68, 5), (80, 28), (62, 28)), "#ECE6D6"),
            P(q((30, 54), (40, 54), (40, 64), (30, 64)), "#5BB4F5"), P(q((48, 52), (58, 52), (58, 64), (48, 64)), "#B266FF")]
    return "".join(out)


DIE = dict(top="#F4EEDD", left="#D8CFB6", right="#A99F86", pip=GROOVE, outline="#2A2620")


def die_iso(cx, cy, s, faces=(1, 2, 3), rot=0):
    hw, qq = s / 2, s / 4
    T_, R_, C_, L_ = (cx, cy - hw), (cx + hw, cy - qq), (cx, cy), (cx - hw, cy - qq)
    Rb, B_, Lb = (cx + hw, cy + qq), (cx, cy + hw), (cx - hw, cy + qq)
    pt = lambda *ps: "M" + " L".join(f"{f(px)} {f(py)}" for px, py in ps) + " Z"
    out = [P(pt(T_, R_, Rb, B_, Lb, L_), DIE["outline"], ' stroke="#2A2620" stroke-width="3" stroke-linejoin="round"'),
           P(pt(L_, C_, B_, Lb), DIE["left"]), P(pt(C_, R_, Rb, B_), DIE["right"]), P(pt(T_, R_, C_, L_), DIE["top"])]
    # pips: square carved blocks projected on each face
    layouts = {1: [(0.5, 0.5)], 2: [(0.25, 0.25), (0.75, 0.75)], 3: [(0.25, 0.25), (0.5, 0.5), (0.75, 0.75)],
               4: [(0.25, 0.25), (0.75, 0.25), (0.25, 0.75), (0.75, 0.75)],
               5: [(0.25, 0.25), (0.75, 0.25), (0.5, 0.5), (0.25, 0.75), (0.75, 0.75)],
               6: [(0.25, 0.22), (0.75, 0.22), (0.25, 0.5), (0.75, 0.5), (0.25, 0.78), (0.75, 0.78)]}

    def face(o, u, v, n):
        res = []
        for a, b in layouts[n]:
            ps = []
            for da, db in ((-0.09, -0.09), (0.09, -0.09), (0.09, 0.09), (-0.09, 0.09)):
                aa, bb = a + da, b + db
                ps.append((o[0] + u[0] * aa + v[0] * bb, o[1] + u[1] * aa + v[1] * bb))
            res.append(P(pt(*ps), DIE["pip"]))
        return "".join(res)
    out.append(face(L_, (T_[0] - L_[0], T_[1] - L_[1]), (C_[0] - L_[0], C_[1] - L_[1]), faces[0]))
    out.append(face(L_, (C_[0] - L_[0], C_[1] - L_[1]), (Lb[0] - L_[0], Lb[1] - L_[1]), faces[1]))
    out.append(face(C_, (R_[0] - C_[0], R_[1] - C_[1]), (B_[0] - C_[0], B_[1] - C_[1]), faces[2]))
    g = "".join(out)
    return f'<g transform="rotate({rot} {f(cx)} {f(cy)})">{g}</g>' if rot else g


def build_packs():
    fam = "pack"
    for rar in RARITY_ORDER:
        add(fam, "pouch", rar, 96 + 2 * PAD, 100 + 2 * PAD, pouch(PAD + 14, PAD + 12, 68, rar, "B"))
    add(fam, "pouch", "opened", 96 + 2 * PAD, 100 + 2 * PAD, pouch(PAD + 14, PAD + 16, 68, "epic", "B", opened=True))
    # dice
    s = 96
    add(fam, "die", "idle", s + 2 * PAD, s + 2 * PAD, P(f"M{PAD + 6} {PAD + 74} L{PAD + 48} {PAD + 94} L{PAD + 90} {PAD + 74} L{PAD + 48} {PAD + 54} Z", "#000", ' fill-opacity="0.22"') + die_iso(PAD + 48, PAD + 50, 76, (1, 2, 3)))
    streak = "".join(L(f"M{PAD + 4 + i * 2} {PAD + 30 + i * 16} h{-16 + i * 4}", "#F4EEDD", 4, ' stroke-opacity="0.5"') for i in range(3))
    add(fam, "die", "rolling", s + 2 * PAD, s + 2 * PAD, streak + die_iso(PAD + 52, PAD + 46, 70, (4, 5, 6), rot=18))
    land = glow(PAD + 48, PAD + 50, 48, RESULT_LIGHT, 0.7, 8) + P(f"M{PAD + 6} {PAD + 74} L{PAD + 48} {PAD + 94} L{PAD + 90} {PAD + 74} L{PAD + 48} {PAD + 54} Z", "#000", ' fill-opacity="0.22"')
    add(fam, "die", "landed", s + 2 * PAD, s + 2 * PAD, land + die_iso(PAD + 48, PAD + 50, 76, (6, 2, 3)))
    for n in range(1, 7):
        body = block(PAD, PAD, 52, 52, 10, dict(outline=DIE["outline"], side=DIE["right"], face=DIE["left"], lit=DIE["top"],
                                                  hi="#FFFFFF", speck=("#C8BEA4", "#E8E1CC"), ink=GROOVE, crack="#A99F86"),
                     4, seed=f"df{n}", speck=False, cracked=False)
        lay = {1: [(0.5, 0.5)], 2: [(0.28, 0.28), (0.72, 0.72)], 3: [(0.26, 0.26), (0.5, 0.5), (0.74, 0.74)],
               4: [(0.28, 0.28), (0.72, 0.28), (0.28, 0.72), (0.72, 0.72)],
               5: [(0.26, 0.26), (0.74, 0.26), (0.5, 0.5), (0.26, 0.74), (0.74, 0.74)],
               6: [(0.28, 0.24), (0.72, 0.24), (0.28, 0.5), (0.72, 0.5), (0.28, 0.76), (0.72, 0.76)]}[n]
        for a, b in lay:
            body += P(oct_(PAD + 52 * a - 4.5, PAD + 52 * b - 4.5, 9, 9, 2), GROOVE)
        add(fam, "die-face", str(n), 52 + 2 * PAD, 56 + 2 * PAD, body)
    # ritual plinth (iso stepped octagon with a rune groove ring lit in the pack's RARITY colour — round 7)
    for g, rar in enumerate(RARITY_ORDER, 1):
        col = RARITY_COL[rar]
        W, H = 260, 130
        cx, cy = PAD + W / 2, PAD + 54

        def iso_oct(cx, cy, rx, ry):
            pts = [(cx + rx * math.cos(math.radians(a)), cy + ry * math.sin(math.radians(a))) for a in range(22, 382, 45)]
            return "M" + " L".join(f"{f(px)} {f(py)}" for px, py in pts) + " Z"
        body = P(iso_oct(cx, cy + 34, 128, 56), "#14121A", ' fill-opacity="0.28"')
        body += P(iso_oct(cx, cy + 22, 124, 52), "#34303B") + P(iso_oct(cx, cy + 18, 122, 50), "#857E8E") + P(iso_oct(cx, cy + 6, 122, 50), "#C3BCC8")
        body += P(iso_oct(cx, cy + 6, 96, 38), "#34303B") + P(iso_oct(cx, cy, 94, 37), "#6B6574") + P(iso_oct(cx, cy - 6, 94, 37), "#4A4655")
        body += f'<path d="{iso_oct(cx, cy - 6, 70, 27)}" fill="none" stroke="{GROOVE}" stroke-width="5"/>'
        body += f'<path d="{iso_oct(cx, cy - 6, 70, 27)}" fill="none" stroke="{col}" stroke-width="2.5"/>'
        for a in range(0, 360, 45):
            px, py = cx + 70 * math.cos(math.radians(a + 22)), cy - 6 + 27 * math.sin(math.radians(a + 22))
            body += P(oct_(px - 3, py - 3, 6, 6, 1.5), col)
        if UI_MOSS:
            body += moss("pad", cx - 120, cy + 12, 1.1, False, 0, 2)
        add(fam, "ritual-plinth", rar, W + 2 * PAD, H + 2 * PAD, body)
    W_, H_, rb, rt = ritual_scene()
    add(fam, "ritual-scene", "epic", W_ + 2 * PAD, H_ + 2 * PAD, f'<g transform="translate({PAD} {PAD})">{rb}</g>',
        [dict(t, x=t["x"] + PAD, y=t["y"] + PAD) for t in rt])
    # light pillar per RARITY (round 7): stacked translucent blocks (voxel beam), brighter core
    for g, rar in enumerate(RARITY_ORDER, 1):
        col = RARITY_COL[rar]
        W, H = 72, 220
        body = ""
        for i in range(7):
            yy = PAD + H - (i + 1) * 30
            ww = 52 - i * 3
            body += P(oct_(PAD + (W - ww) / 2, yy, ww, 28, 4), col, f' fill-opacity="{0.55 - i * 0.065:.2f}"')
        body += P(f"M{PAD + W / 2 - 7} {PAD + 10} H{PAD + W / 2 + 7} V{PAD + H} H{PAD + W / 2 - 7} Z", "#FFFFFF", ' fill-opacity="0.55"')
        add(fam, "light-pillar", rar, W + 2 * PAD, H + 2 * PAD, body)
    # reveal burst (rarity light + rays) + shards
    for g, rar in enumerate(RARITY_ORDER, 1):
        W = 200
        body = item_light(PAD + W / 2, PAD + W / 2, W / 2, rar)
        rnd = random.Random(g)
        for i in range(7):
            a = rnd.uniform(0, 6.28)
            r = rnd.uniform(50, 90)
            ss = rnd.uniform(6, 12)
            body += rune_cube(PAD + W / 2 + r * math.cos(a), PAD + W / 2 + r * math.sin(a), ss, "light", 1, glyph=False).replace(FAMILY["light"], RARITY_COL[rar])
        add(fam, "reveal-burst", rar, W + 2 * PAD, W + 2 * PAD, body)


def ritual_scene():
    """Pack-opening ritual, assembled from the kit: stepped plinth with the pack's rarity groove, the opened pouch on it,
    the light pillar, the reveal burst behind the revealed card, and the two decisions (keep / continue)."""
    W, H = 760, 566
    body = ""
    cx = W / 2
    body += item_light(cx, 190, 170, "epic")
    # pillar
    for i in range(7):
        yy = 330 - (i + 1) * 40
        ww = 70 - i * 4
        body += P(oct_(cx - ww / 2, yy, ww, 38, 5), RARITY_COL["epic"], f' fill-opacity="{0.45 - i * 0.05:.2f}"')
    # plinth (bottom)
    def iso_oct(cx, cy, rx, ry):
        pts = [(cx + rx * math.cos(math.radians(a)), cy + ry * math.sin(math.radians(a))) for a in range(22, 382, 45)]
        return "M" + " L".join(f"{f(px)} {f(py)}" for px, py in pts) + " Z"
    py = 400
    body += P(iso_oct(cx, py + 34, 190, 70), "#14121A", ' fill-opacity="0.28"')
    body += P(iso_oct(cx, py + 22, 184, 66), "#34303B") + P(iso_oct(cx, py + 16, 182, 64), "#857E8E") + P(iso_oct(cx, py + 4, 182, 64), "#C3BCC8")
    body += P(iso_oct(cx, py + 4, 140, 48), "#34303B") + P(iso_oct(cx, py - 2, 138, 47), "#6B6574") + P(iso_oct(cx, py - 8, 138, 47), "#4A4655")
    body += f'<path d="{iso_oct(cx, py - 8, 104, 34)}" fill="none" stroke="{GROOVE}" stroke-width="6"/>'
    body += f'<path d="{iso_oct(cx, py - 8, 104, 34)}" fill="none" stroke="{RARITY_COL["epic"]}" stroke-width="3"/>'
    if UI_MOSS:
        body += moss("tuft", cx - 176, py + 12, 1.6, False, -8, 2) + moss("pad", cx + 150, py + 30, 1.2, True, 0, 1)
    body += pouch(cx - 50, py - 100, 100, "epic", "B", opened=True)
    # revealed card floats above
    cb = card_shell("normal", "reveal")
    rb, rt = rune_slot("normal", 4, "electric", s=112, seed="rv")
    texts = []
    card_x, card_y = cx - 108, 6
    body += f'<g transform="translate({card_x} {card_y}) scale(0.82)">{cb}<g transform="translate({100 - 56} 14)">{rb}</g>' \
            f'</g>'
    texts += [dict(q, x=card_x + (q["x"] + 44) * 0.82, y=card_y + (q["y"] + 14) * 0.82, size=round(q["size"] * 0.82)) for q in rt]
    texts.append(tx(card_x + (PAD + 100) * 0.82, card_y + (PAD + 166) * 0.82, "Elektrik", 16, INK, "head", anchor="middle"))
    # decisions
    for i, (tone, lab) in enumerate((("gold", "Al"), ("light", "Devam"))):
        bx = cx - 176 + i * 184
        body += block(bx, 512, 168, 40, 8, tone, 5, seed="rit" + lab, cracked=False, speck_k=0.5)
        texts.append(tx(bx + 84, 538, lab, 16, T(tone)["ink"], "head", anchor="middle"))
    return W, H, body, texts


# ================================================================ 10. radial rune tree (graft ring)
def tree_node(cx, cy, r, st, g=0, fam="fire"):
    """A small round-ish (octagon) socket on the ring: empty / filled (grade light) / linkable / locked / selected."""
    s = 2 * r
    x, y = cx - r, cy - r
    tone = {"locked": "disabled", "hover": hover("light")}.get(st, "light")
    out = socket(x, y, s, c=s * 0.3, collar=5, tone=tone, seed="node", depth=3)
    if g:
        out += item_light(cx, cy, r - 4, None) + rune_cube(cx, cy, s * 0.42, fam, g) + grade_beads(cx, cy + r - 2, g, s / 64)
    elif st == "locked":
        out += uiglyph("lock", cx - 9, cy - 10, 18, "#8C8792", GROOVE)
    elif st == "linkable":
        out += uiglyph("plus", cx - 9, cy - 9, 18, RUNE, GROOVE)
    if st == "selected":
        out += select_ring(x + 2.5, y + 2.5, s - 5, s - 5, s * 0.3 - 2)
    if st == "linkable":
        out += groove_ring(x + 2.5, y + 2.5, s - 5, s - 5, s * 0.3 - 2, width=1.5)
    if st == "focus":
        out += focus_ring(x, y, s, s + 3, s * 0.3)
    return out


def link(x1, y1, x2, y2, st):
    """Connection groove between ring nodes: lit (rune light inlay), empty (carved groove only), locked (dim, cut)."""
    d = f"M{f(x1)} {f(y1)} L{f(x2)} {f(y2)}"
    out = L(d, GROOVE, 6)
    if st == "lit":
        out += L(d, RUNE, 2.5)
    elif st == "empty":
        out += L(d, "#4A4655", 2)
    else:
        mx, my = (x1 + x2) / 2, (y1 + y2) / 2
        out += L(d, "#3A3640", 2) + P(oct_(mx - 5, my - 5, 10, 10, 3), "#8C8792")
    return out


def build_tree():
    fam = "tree"
    for st, g in (("empty", 0), ("filled-g2", 2), ("filled-g4", 4), ("hover", 0), ("linkable", 0), ("selected", 3),
                  ("focus", 3), ("locked", 0)):
        add(fam, "node", st, 52 + 2 * PAD, 55 + 2 * PAD, tree_node(PAD + 26, PAD + 26, 26, st, g, "electric" if g != 4 else "meteor"))
    for st in ("lit", "empty", "locked"):
        add(fam, "link", st, 120 + 2 * PAD, 16 + 2 * PAD, link(PAD + 4, PAD + 8, PAD + 116, PAD + 8, st))
    # hub (the host rune in the centre) + ring groove
    body = P(f'M{PAD} {PAD} h0', "none")
    hub = socket(PAD, PAD, 108, collar=8, seed="hub") + item_light(PAD + 54, PAD + 54, 46, None) + rune_cube(PAD + 54, PAD + 57, 46, "fire", 3) + grade_beads(PAD + 54, PAD + 107, 3, 1.6)
    add(fam, "hub", "g3", 108 + 2 * PAD, 112 + 2 * PAD, hub)
    # assembly: hub + inner ring (4 nodes) + outer ring (8 nodes), lit / empty / locked branches
    W = 520
    c = PAD + W / 2
    body = ""
    rings = [(118, 4, 45), (210, 8, 22.5)]
    body += f'<circle cx="{c}" cy="{c}" r="{rings[0][0]}" fill="none" stroke="{GROOVE}" stroke-width="7"/>' \
            f'<circle cx="{c}" cy="{c}" r="{rings[0][0]}" fill="none" stroke="#4A4655" stroke-width="2"/>'
    body += f'<circle cx="{c}" cy="{c}" r="{rings[1][0]}" fill="none" stroke="{GROOVE}" stroke-width="7"/>' \
            f'<circle cx="{c}" cy="{c}" r="{rings[1][0]}" fill="none" stroke="#3E3B46" stroke-width="2"/>'
    pts = {}
    for ri, (r, n, off) in enumerate(rings):
        for i in range(n):
            a = math.radians(off + i * 360 / n - 90)
            pts[(ri, i)] = (c + r * math.cos(a), c + r * math.sin(a))
    states_inner = ["lit", "lit", "empty", "locked"]
    for i in range(4):
        x, y = pts[(0, i)]
        body += link(c, c, x, y, states_inner[i])
        for j in (2 * i, 2 * i + 1):
            ox, oy = pts[(1, j)]
            st = states_inner[i] if states_inner[i] != "lit" else ("lit" if j % 2 == 0 else "empty")
            body += link(x, y, ox, oy, st)
    body += socket(c - 54, c - 54, 108, collar=8, seed="hub") + item_light(c, c, 46, None) + rune_cube(c, c + 3, 46, "fire", 3) + grade_beads(c, c + 53, 3, 1.6)
    fams = ["electric", "ice", None, None]
    for i in range(4):
        x, y = pts[(0, i)]
        st = ["selected", "filled", "linkable", "locked"][i]
        body += tree_node(x, y, 28, "selected" if i == 0 else ("locked" if i == 3 else ("linkable" if i == 2 else "empty")),
                          [3, 2, 0, 0][i], fams[i] or "fire")
    for j in range(8):
        x, y = pts[(1, j)]
        par = states_inner[j // 2]
        if par == "locked":
            st, g = "locked", 0
        elif par == "lit" and j % 2 == 0:
            st, g = "empty", [1, 0, 2, 0][j // 2] or 1
        elif par == "lit":
            st, g = "linkable", 0
        else:
            st, g = "empty", 0
        body += tree_node(x, y, 22, st, g, "poison")
    add(fam, "graft-ring", "", W + 2 * PAD, W + 2 * PAD, body)


# ================================================================ 11. craft ritual (user 2026-11-20: "crafting must be more
# beautiful — not a table, a magic ritual"): a carved octagonal stone altar, concentric rune rings, sockets on the inner
# orbit, glowing channels from each socket to the core, the core = the altar slot (host, then the grade-lit result).
ALTAR_W = 336                       # stone slab (regular octagon)
GLYPH_RING = ["◆"] + [k for k in SG.SIGILS][:7] + ["◆"] + [k for k in SG.SIGILS][7:]   # 14 distinct staves + 2 cardinal diamonds


def _circle(cx, cy, r, fill="none", stroke=None, w=0, op=None):
    a = f' stroke="{stroke}" stroke-width="{w}"' if stroke else ""
    o = f' stroke-opacity="{op}"' if op is not None and stroke else (f' fill-opacity="{op}"' if op is not None else "")
    return f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r)}" fill="{fill}"{a}{o}/>'


def glyph_ring(cx, cy, r, col, size=17, glow=None, op=1.0, phase=0.0, w=4.3):
    out = []
    if glow:
        out.append(_circle(cx, cy, r, "none", glow, size + 8, 0.18 * op))
    n = len(GLYPH_RING)
    for i, k in enumerate(GLYPH_RING):
        a = i * 360 / n + phase
        px, py = cx + r * math.cos(math.radians(a - 90)), cy + r * math.sin(math.radians(a - 90))
        g = (f'<path d="M12 4 L19 12 L12 20 L5 12 Z" fill="{col}"/>' if k == "◆" else SG.glyph(k, col, w))
        out.append(f'<g transform="translate({f(px)} {f(py)}) rotate({f(a)}) translate({-size / 2} {-size / 2}) scale({size / 24:.3f})"'
                   f'{"" if op >= 1 else f" opacity=\"{op}\""}>{g}</g>')
    return "".join(out)


ALTAR_SOCKETS = [  # (angle deg, kind, family, grade)
    (-90, "filled", "fire", 3), (-18, "filled", "water", 2), (54, "empty", None, 0), (126, "empty", None, 0),
    (198, "locked", None, 4)]


def altar(state="idle", grade=4, host_fam="fire", spin=0.0, socket_ghost=False, sockets=None):
    """The ritual altar, top-down. state: idle | ready | invalid | charging | result. Returns (w, h, body, texts)."""
    W = ALTAR_W
    x0 = y0 = PAD
    cx, cy = x0 + W / 2, y0 + W / 2
    c8 = W / (2 + math.sqrt(2))
    out, texts = [], []
    out.append(shadow_drop(x0, y0, W, W + 8, c8, 8))
    out.append(block(x0, y0, W, W, c8, "light", 8, seed="altar", speck_k=0.35, mossy=False))
    # four keystone gems on the chamfers: the slab's own "power" lights (idle dark, ready rune light, charging white,
    # invalid red, result grade)
    gem_col = {"idle": "#3A3742", "ready": RUNE, "invalid": BAD, "charging": "#FFFFFF", "result": "#FFFFFF", "focus": "#3A3742"}[state]
    halo_col = RESULT_LIGHT if state == "result" else gem_col
    for gx, gy in ((x0 + c8 * 0.5, y0 + c8 * 0.5), (x0 + W - c8 * 0.5, y0 + c8 * 0.5), (x0 + W - c8 * 0.5, y0 + W - c8 * 0.5),
                   (x0 + c8 * 0.5, y0 + W - c8 * 0.5)):
        if state not in ("idle", "focus"):
            out.append(_circle(gx, gy, 14, halo_col, None, 0, 0.35 if state == "result" else 0.25))
        out.append(P(f"M{f(gx)} {f(gy - 10)} L{f(gx + 10)} {f(gy)} L{f(gx)} {f(gy + 10)} L{f(gx - 10)} {f(gy)} Z", GROOVE))
        out.append(P(f"M{f(gx)} {f(gy - 7)} L{f(gx + 7)} {f(gy)} L{f(gx)} {f(gy + 7)} L{f(gx - 7)} {f(gy)} Z", gem_col))
        out.append(P(f"M{f(gx)} {f(gy - 7)} L{f(gx + 7)} {f(gy)} H{f(gx - 7)} Z", "#FFFFFF", ' fill-opacity="0.35"'))
    if UI_MOSS:
        out.append(moss("cushion", x0 + c8 + 14, y0 + 7, 1.7, False, 0, 2) + moss("drip", x0 + W - 3, y0 + W * 0.62, 1.0, True, 90, 0))
    # dark disc + outer lip
    out.append(_circle(cx, cy, 146, GROOVE) + _circle(cx, cy, 143, FIELD))
    # glyph band (outer concentric ring of runes)
    out.append(_circle(cx, cy, 136, WELL) + _circle(cx, cy, 114, FIELD))
    out.append(_circle(cx, cy, 136, "none", GROOVE, 2) + _circle(cx, cy, 114, "none", GROOVE, 2))
    if state == "focus":
        out.append(focus_ring(x0, y0, W, W + 8, c8))
    gcol = {"idle": "#5A5666", "focus": "#5A5666", "ready": RUNE, "invalid": "#7A4A52", "charging": "#FFFFFF", "result": RESULT_LIGHT}[state]
    gglow = {"ready": RUNE, "charging": RUNE, "result": RESULT_LIGHT}.get(state)
    if state == "result":     # result flash under everything on the disc — neutral (round 7: never a grade colour)
        out.append(glow(cx, cy, 142, RESULT_LIGHT, 0.75, 8))
    out.append(glyph_ring(cx, cy, 125, gcol, 17, gglow, 1.0, spin))
    # socket orbit ring (inner concentric ring)
    orbit_col = {"idle": "#3E3B46", "focus": "#3E3B46", "ready": RUNE, "invalid": BAD, "charging": "#FFFFFF", "result": RESULT_LIGHT}[state]
    out.append(_circle(cx, cy, 90, "none", GROOVE, 7) + _circle(cx, cy, 90, "none", orbit_col, 2.5, 0.55 if state != "idle" else 1))
    # innermost ring around the core: 8 carved block ticks
    out.append(_circle(cx, cy, 62, "none", GROOVE, 4))
    for i in range(8):
        a = math.radians(i * 45 + 22.5)
        px, py = cx + 62 * math.cos(a), cy + 62 * math.sin(a)
        out.append(P(oct_(px - 4, py - 4, 8, 8, 2), orbit_col if state not in ("idle", "focus") else "#4A4655"))
    # channels socket → core (carved; lit in the donor's family colour when ready / charging)
    for a, kind, fam, g in (sockets or ALTAR_SOCKETS):
        ax, ay = math.cos(math.radians(a)), math.sin(math.radians(a))
        x1, y1, x2, y2 = cx + ax * 70, cy + ay * 70, cx + ax * 50, cy + ay * 50
        d = f"M{f(x1)} {f(y1)} L{f(x2)} {f(y2)}"
        out.append(L(d, GROOVE, 9))
        if kind == "filled":
            ccol = {"idle": _mix(FAMILY[fam], FIELD, 0.6), "focus": _mix(FAMILY[fam], FIELD, 0.6), "ready": FAMILY[fam], "invalid": BAD, "charging": "#FFFFFF",
                    "result": RESULT_LIGHT}[state]
            if state in ("ready", "charging", "result"):
                out.append(L(d, FAMILY[fam] if state != "result" else RESULT_LIGHT, 9, ' stroke-opacity="0.35"'))
            out.append(L(d, ccol, 3))
        else:
            out.append(L(d, "#3A3742", 2))
    # sockets on the orbit
    for a, kind, fam, g in (sockets or ALTAR_SOCKETS):
        sx, sy = cx + math.cos(math.radians(a)) * 90, cy + math.sin(math.radians(a)) * 90
        s = 44
        tone = "disabled" if kind == "locked" else "light"
        out.append(socket(sx - s / 2, sy - s / 2, s, c=12, collar=5, tone=tone, seed=f"as{a}", depth=3))
        if kind == "filled" and not socket_ghost:
            out.append(item_light(sx, sy, 18, None) + rune_cube(sx, sy, 20, fam, 1) + grade_beads(sx, sy + s / 2 - 1, g, 0.85))
        elif kind == "filled":
            out.append(f'<g opacity="0.35">{rune_cube(sx, sy + 2, 20, fam, 1)}</g>' +
                       P(oct_(sx - 18, sy - 18, 36, 36, 9), "#25232A", ' fill-opacity="0.6"'))
        elif kind == "empty":
            out.append(uiglyph("plus", sx - 8, sy - 8, 16, "#55515F", GROOVE, shadow=False))
        else:
            out.append(uiglyph("lock", sx - 8, sy - 10, 16, "#8C8792", GROOVE))
            b, t = grade_badge(sx - 17, sy + 14, g)
            out.append(b)
            texts += t
    # core = the altar slot (gold collar)
    cs = 96
    out.append(socket(cx - cs / 2, cy - cs / 2, cs, c=24, collar=8, tone="gold", seed="core", depth=4))
    if state == "result":
        out.append(glow(cx, cy, 44, RESULT_LIGHT, 0.85, 0))
        out.append(rune_cube(cx, cy + 3, 46, host_fam, grade) + grade_beads(cx, cy + cs / 2 - 1, grade, 1.5))
        rnd = random.Random(7)
        for i in range(6):
            a = rnd.uniform(0, 6.28)
            r = rnd.uniform(60, 120)
            out.append(rune_cube(cx + r * math.cos(a), cy + r * math.sin(a), rnd.uniform(7, 11), "light", 1, glyph=False)
                       .replace(FAMILY["light"], RESULT_LIGHT))
        b, t = grade_badge(cx - 17, cy + cs / 2 - 10, grade)
        out.append(b)
        texts += t
    else:
        if state in ("ready", "charging"):
            out.append(item_light(cx, cy, 40, None) if state == "ready" else _circle(cx, cy, 36, "none", "#FFFFFF", 8, 0.5))
        out.append(rune_cube(cx, cy + 5, 44, host_fam, 3))
        if state == "ready":
            out.append(groove_ring(cx - cs / 2 + 3, cy - cs / 2 + 3, cs - 6, cs - 6, 22))
        if state == "invalid":
            out.append(groove_ring(cx - cs / 2 + 3, cy - cs / 2 + 3, cs - 6, cs - 6, 22, col=BAD))
    if state == "charging":       # motes spiralling in (blocky family-colour squares) + the ring glow
        for i in range(14):
            t_ = i / 14
            a = math.radians(i * 47 + 20)
            r = 140 - t_ * 90
            s = 7 - 4 * t_
            px, py = cx + r * math.cos(a), cy + r * math.sin(a)
            mc = ["#FFFFFF", FAMILY["fire"], "#FFFFFF", FAMILY["water"]][i % 4]
            out.append(P(oct_(px - s / 2, py - s / 2, s, s, s * 0.25), mc, f' fill-opacity="{0.9 - t_ * 0.3:.2f}"'))
    return W + 2 * PAD, W + 8 + 2 * PAD + 6, "".join(out), texts


def satellite(fam="fire", g=3):
    """A donor's own small rune circle (sits outside the altar next to its socket; its grafts branch further)."""
    R = 56
    cx = cy = PAD + R + 4
    out = _circle(cx, cy, R + 2, GROOVE) + _circle(cx, cy, R, FIELD) + _circle(cx, cy, R - 12, WELL) + _circle(cx, cy, R - 24, FIELD)
    out += _circle(cx, cy, R - 12, "none", GROOVE, 2)
    n = 8
    for i in range(n):
        a = i * 360 / n
        px, py = cx + (R - 6) * math.cos(math.radians(a - 90)), cy + (R - 6) * math.sin(math.radians(a - 90))
        out += f'<g transform="translate({f(px)} {f(py)}) rotate({a}) translate(-5 -5) scale(0.42)">{SG.glyph(list(SG.SIGILS)[i], FAMILY[fam], 3.6)}</g>'
    out += socket(cx - 22, cy - 22, 44, c=11, collar=5, seed="sat", depth=3) + item_light(cx, cy, 18, None) + rune_cube(cx, cy, 20, fam, 1) + grade_beads(cx, cy + 21, g, 0.85)
    return 2 * R + 8 + 2 * PAD, 2 * R + 8 + 2 * PAD, out


def build_ritual():
    fam = "ritual"
    for st in ("idle", "focus", "ready", "invalid", "charging", "result"):
        w, h, b, t = altar(st, spin=11.25 if st == "charging" else 0.0)
        add(fam, "altar", st, w, h, b, t, meta=dict(art=(ALTAR_W, ALTAR_W + 8)))
    for g in (1, 2, 3, 5):
        w, h, b, t = altar("result", g)
        add(fam, "altar-result", f"g{g}", w, h, b, t)
    for fam_name, g in (("fire", 3), ("water", 2), ("electric", 4)):
        w, h, b = satellite(fam_name, g)
        add(fam, "satellite", fam_name, w, h, b)
    w, h, b = satellite("fire", 3)
    add(fam, "satellite", "fire-selected", w, h, b + select_ring(PAD + 4 + 56 - 22 + 2, PAD + 4 + 56 - 22 + 2, 40, 40, 9))


# ================================================================ 12. ritual VFX textures (additive, white = tintable)
def _rg(cx, cy, r, stops):
    gid = uid("vx")
    st = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
    return (f'<defs><radialGradient id="{gid}" cx="{f(cx)}" cy="{f(cy)}" r="{f(r)}" gradientUnits="userSpaceOnUse">{st}</radialGradient></defs>',
            f"url(#{gid})")


def _lg(x1, y1, x2, y2, stops):
    gid = uid("vl")
    st = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
    return (f'<defs><linearGradient id="{gid}" x1="{f(x1)}" y1="{f(y1)}" x2="{f(x2)}" y2="{f(y2)}" gradientUnits="userSpaceOnUse">{st}</linearGradient></defs>',
            f"url(#{gid})")


W_ = "#FFFFFF"


def build_vfx():
    fam = "vfx"
    S = 256
    c = PAD + S / 2
    # ring glow: a soft annulus (additive halo behind the glyph band)
    d, u = _rg(c, c, 128, [(0.62, W_, 0), (0.8, W_, 0.85), (0.88, W_, 0.55), (1, W_, 0)])
    add(fam, "ring-glow", "", S + 2 * PAD, S + 2 * PAD, d + _circle(c, c, 128, u))
    # rune ring: the 16 staves lit (glyph light-up ring), crisp + soft halo
    d, u = _rg(c, c, 128, [(0.7, W_, 0), (0.86, W_, 0.35), (1, W_, 0)])
    add(fam, "rune-ring", "", S + 2 * PAD, S + 2 * PAD, d + _circle(c, c, 128, u) + glyph_ring(c, c, 110, W_, 18))
    # glyph light-up sprites (one per stave family of the band): bright stave + soft square glow
    for k in ("hunter", "prism", "piercer", "resonance", "sentinel", "current"):
        s = 64
        d, u = _rg(PAD + 32, PAD + 32, 32, [(0, W_, 0.55), (0.6, W_, 0.2), (1, W_, 0)])
        body = d + P(oct_(PAD, PAD, s, s, 16), u) + f'<g transform="translate({PAD + 14} {PAD + 14}) scale({36 / 24:.3f})">{SG.glyph(k, W_, 2.6)}</g>'
        add(fam, "glyph", k, s + 2 * PAD, s + 2 * PAD, body)
    # channel streak / trail: tapered, hot core, soft edge (horizontal; rotate in engine)
    d1, u1 = _lg(PAD, 0, PAD + 256, 0, [(0, W_, 0), (0.75, W_, 0.9), (1, W_, 1)])
    body = d1 + P(f"M{PAD} {PAD + 16} L{PAD + 236} {PAD + 4} L{PAD + 256} {PAD + 16} L{PAD + 236} {PAD + 28} Z", u1, ' fill-opacity="0.45"')
    body += P(f"M{PAD + 40} {PAD + 16} L{PAD + 240} {PAD + 11} L{PAD + 254} {PAD + 16} L{PAD + 240} {PAD + 21} Z", u1)
    add(fam, "streak", "", 256 + 2 * PAD, 32 + 2 * PAD, body)
    # trail (blocky voxel steps fading out)
    body = ""
    for i in range(8):
        s = 6 + i * 2.2
        body += P(oct_(PAD + i * 26, PAD + 16 - s / 2, s, s, s * 0.25), W_, f' fill-opacity="{0.15 + i * 0.11:.2f}"')
    add(fam, "trail-blocks", "", 210 + 2 * PAD, 32 + 2 * PAD, body)
    # mote (voxel spark): a lit square + soft glow
    d, u = _rg(PAD + 16, PAD + 16, 16, [(0, W_, 0.8), (0.5, W_, 0.25), (1, W_, 0)])
    add(fam, "mote", "", 32 + 2 * PAD, 32 + 2 * PAD, d + _circle(PAD + 16, PAD + 16, 16, u) + P(oct_(PAD + 12, PAD + 12, 8, 8, 2), W_))
    # spark: 4-point blocky star
    body = P(f"M{PAD + 16} {PAD} L{PAD + 19} {PAD + 13} L{PAD + 32} {PAD + 16} L{PAD + 19} {PAD + 19} L{PAD + 16} {PAD + 32} "
             f"L{PAD + 13} {PAD + 19} L{PAD} {PAD + 16} L{PAD + 13} {PAD + 13} Z", W_)
    add(fam, "spark", "", 32 + 2 * PAD, 32 + 2 * PAD, body)
    # shock ring: an octagonal hard ring + soft inner (expands at the burst)
    d, u = _rg(c, c, 128, [(0.78, W_, 0), (0.92, W_, 0.4), (1, W_, 0)])
    body = d + _circle(c, c, 128, u) + f'<path d="{oct_(PAD + 8, PAD + 8, S - 16, S - 16, (S - 16) / (2 + math.sqrt(2)))}" fill="none" stroke="{W_}" stroke-width="7"/>'
    add(fam, "shock-ring", "", S + 2 * PAD, S + 2 * PAD, body)
    # shards: three cube chips in white/grey faces (tint by grade)
    for i, s in enumerate((18, 24, 30)):
        hw, q = s / 2, s / 4
        cx_, cy_ = PAD + 18, PAD + 18
        pt = lambda *ps: "M" + " L".join(f"{f(px)} {f(py)}" for px, py in ps) + " Z"
        T_, R_, C_, L_ = (cx_, cy_ - hw), (cx_ + hw, cy_ - q), (cx_, cy_), (cx_ - hw, cy_ - q)
        Rb, B_, Lb = (cx_ + hw, cy_ + q), (cx_, cy_ + hw), (cx_ - hw, cy_ + q)
        body = (P(pt(L_, C_, B_, Lb), W_, ' fill-opacity="0.72"') + P(pt(C_, R_, Rb, B_), W_, ' fill-opacity="0.45"') +
                P(pt(T_, R_, C_, L_), W_))
        add(fam, "shard", str(i + 1), 36 + 2 * PAD, 36 + 2 * PAD, f'<g transform="rotate({i * 23} {cx_} {cy_})">{body}</g>')
    # core flash: hot centre + 8 rays (burst)
    d, u = _rg(c, c, 128, [(0, W_, 1), (0.25, W_, 0.8), (0.55, W_, 0.2), (1, W_, 0)])
    body = d + _circle(c, c, 128, u)
    d2, u2 = _rg(c, c, 128, [(0.1, W_, 0.9), (1, W_, 0)])
    body += d2
    for i in range(8):
        a = math.radians(i * 45 - 90)
        w = math.radians(5)
        p1 = (c + 126 * math.cos(a - w), c + 126 * math.sin(a - w))
        p2 = (c + 126 * math.cos(a + w), c + 126 * math.sin(a + w))
        body += P(f"M{f(c)} {f(c)} L{f(p1[0])} {f(p1[1])} L{f(p2[0])} {f(p2[1])} Z", u2)
    add(fam, "core-flash", "", S + 2 * PAD, S + 2 * PAD, body)
    # reveal rays (white, tinted at runtime: RESULT_LIGHT for runes, the RARITY colour for bodies / artifacts / packs;
    # round 7: the ray count follows the rarity tier — rare 4, epic/legendary 8 — never the grade)
    for n in (4, 8):
        body = glow(c, c, 128, W_, 0.9, n)
        add(fam, "reveal-rays", f"{n}", S + 2 * PAD, S + 2 * PAD, body)
    # implode: inward converging ring (bright inner edge)
    d, u = _rg(c, c, 128, [(0, W_, 0), (0.15, W_, 0.9), (0.4, W_, 0.25), (1, W_, 0)])
    add(fam, "implode", "", S + 2 * PAD, S + 2 * PAD, d + _circle(c, c, 128, u))


# ================================================================ 13. ritual storyboard (8 frames)
STORY = [("1 · Hazır", "0.00 s", "ready", "Oluklar donör renginde yanık, taşlar rün ışığı"),
         ("2 · Yükleme", "0.00–0.95 s", "charging", "Disk döner, rün halkası beyazlaşır, zerreler içe"),
         ("3 · Çekim", "0.30–1.15 s", "pull", "Donörler kalkar, kavisli olukla çekirdeğe düşer"),
         ("4 · Çöküş", "1.10–1.30 s", "implode", "Işık çekirdeğe büzülür, ev sahibi ezilir"),
         ("5 · Patlama", "1.30 s", "burst", "Flaş + sekizgen şok halkası + kırıklar, disk vurur"),
         ("6 · Açılış", "1.30–2.00 s", "reveal", "Sonuç beyaz ışıkta belirir, derece boncukları yanar"),
         ("7 · Teslim", "2.00–2.42 s", "deliver", "Sonuç blok izle envanter yuvasına uçar"),
         ("8 · Yerleşme", "2.42–2.70 s *", "settle", "Yuva zıplar, ışığı tutar; disk söner (* öneri)")]


def story_frame(kind):
    """One storyboard frame (360×440): the altar at 0.86 scale + the VFX layer of that beat + an inventory slot +
    a caption (beat, time window, what moves)."""
    k = 0.86
    FW, FH = 360, 440
    out = [P(f"M0 0 h{FW} v{FH} h{-FW} Z", "#24222A")]
    st = {"ready": "ready", "charging": "charging", "pull": "charging", "implode": "charging", "burst": "result",
          "reveal": "result", "deliver": "idle", "settle": "idle"}[kind]
    w, h, b, t = altar(st, 4, socket_ghost=kind in ("pull", "implode"), spin={"charging": 11.25, "pull": 22.5, "implode": 33.75}.get(kind, 0.0))
    if kind in ("deliver", "settle"):
        w, h, b, t = altar("idle", 4)
        b = b.replace(rune_cube(PAD + ALTAR_W / 2, PAD + ALTAR_W / 2 + 5, 44, "fire", 3), "")
    ox, oy = 8, 18
    scale = k * (1.05 if kind == "burst" else 1.0)
    if kind == "burst":
        ox -= 8
        oy -= 8
    out.append(f'<g transform="translate({ox} {oy}) scale({scale:.3f})">{b}</g>')
    texts = [dict(q, x=ox + q["x"] * scale, y=oy + q["y"] * scale, size=max(12, round(q["size"] * scale))) for q in t]
    cx, cy = ox + (PAD + ALTAR_W / 2) * scale, oy + (PAD + ALTAR_W / 2) * scale
    if kind == "pull":       # donors lift and travel along curved channels with streaks
        for a, fam, prog in ((-90, "fire", 0.55), (-18, "water", 0.35)):
            r = 96 * k * (1 - prog)
            px, py = cx + r * math.cos(math.radians(a + 25 * prog)), cy + r * math.sin(math.radians(a + 25 * prog))
            out.append(L(f"M{f(cx + 96 * k * math.cos(math.radians(a)))} {f(cy + 96 * k * math.sin(math.radians(a)))} "
                         f"Q{f(cx + 80 * k * math.cos(math.radians(a + 30)))} {f(cy + 80 * k * math.sin(math.radians(a + 30)))} {f(px)} {f(py)}",
                         FAMILY[fam], 6, ' stroke-opacity="0.5"'))
            out.append(item_light(px, py - 10, 20, None) + rune_cube(px, py - 8, 22, fam, 1))
    if kind == "implode":
        out.append(_circle(cx, cy, 70, "#000000", None, 0, 0.35))
        out.append(_circle(cx, cy, 30, RUNE, None, 0, 0.5) + _circle(cx, cy, 14, "#FFFFFF", None, 0, 0.9))
        out.append(_circle(cx, cy, 58, "none", "#FFFFFF", 3, 0.7))
    if kind == "burst":
        d, u = _rg(cx, cy, 120, [(0, "#FFFFFF", 1), (0.3, "#FFFFFF", 0.75), (1, RESULT_LIGHT, 0)])
        out.append(d + _circle(cx, cy, 120, u))
        c8 = 240 / (2 + math.sqrt(2))
        out.append(f'<path d="{oct_(cx - 120, cy - 120, 240, 240, c8)}" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-opacity="0.8"/>')
        rnd = random.Random(5)
        for i in range(8):          # vfx/shard ×8 + vfx/spark ×4 (white, tinted to the grade)
            a = i * 45 + rnd.uniform(-12, 12)
            r = rnd.uniform(70, 130)
            sx_, sy_ = cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))
            out.append(rune_cube(sx_, sy_, rnd.uniform(9, 15), "light", 1, glyph=False).replace(FAMILY["light"], RESULT_LIGHT))
        for i in range(4):
            a = math.radians(i * 90 + 45)
            sx_, sy_ = cx + 150 * math.cos(a), cy + 150 * math.sin(a)
            out.append(P(f"M{f(sx_)} {f(sy_ - 9)} L{f(sx_ + 2)} {f(sy_ - 2)} L{f(sx_ + 9)} {f(sy_)} L{f(sx_ + 2)} {f(sy_ + 2)} L{f(sx_)} {f(sy_ + 9)} "
                         f"L{f(sx_ - 2)} {f(sy_ + 2)} L{f(sx_ - 9)} {f(sy_)} L{f(sx_ - 2)} {f(sy_ - 2)} Z", "#FFFFFF"))
    if kind in ("deliver", "settle"):
        sx, sy = FW - 46, 330
        b2 = socket(sx - 30, sy - 30, 60, c=10, collar=5, seed="inv", depth=3)
        out.append(b2)
        if kind == "deliver":
            px, py = cx + (sx - cx) * 0.6, cy + (sy - cy) * 0.6
            for i in range(6):
                q = i / 6
                ss = 4 + q * 6
                tx_, ty_ = cx + (px - cx) * (0.3 + q * 0.7), cy + (py - cy) * (0.3 + q * 0.7)
                out.append(P(oct_(tx_ - ss / 2, ty_ - ss / 2, ss, ss, ss / 4), RESULT_LIGHT, f' fill-opacity="{0.2 + q * 0.6:.2f}"'))
            out.append(glow(px, py, 30, RESULT_LIGHT, 0.7, 0) + rune_cube(px, py + 3, 32, "fire", 4))
        else:
            out.append(item_light(sx, sy, 34, None) + rune_cube(sx, sy + 1, 26, "fire", 4) + grade_beads(sx, sy + 29, 4, 1.0) +
                       groove_ring(sx - 27, sy - 27, 54, 54, 9, col=RESULT_LIGHT))
    return FW, FH, "".join(out), texts


def build_story():
    fam = "story"
    for title, tm, kind, beat in STORY:
        w, h, b, t = story_frame(kind)
        b += P(f"M0 {h - 78} h{w} v78 h{-w} Z", "#1E1C22")
        t = t + [tx(14, h - 50, title, 18, INK, "head"), tx(w - 14, h - 50, tm, 14, "#F2C14E", anchor="end"),
                 tx(14, h - 22, beat, 13, TEXT_DIM)]
        add(fam, "frame", kind, w, h, b, t)


# ================================================================ 6. resources
def bar(x, y, w, h, frac, col, segs=10, track=WELL):
    """Blocky bar: a dark well, a 2-tone fill (lit top half), carved segment notches (voxel steps)."""
    lit = _mix(col, "#FFFFFF", 0.3)
    dark = _mix(col, "#000000", 0.25)
    out = P(oct_(x, y, w, h, min(4, h / 3)), GROOVE) + P(oct_(x + 2, y + 2, w - 4, h - 4, min(3, h / 3)), track)
    fw = max(0, (w - 6) * frac)
    if fw > 0:
        out += P(f"M{f(x + 3)} {f(y + 3)} h{f(fw)} v{f(h - 6)} h{f(-fw)} Z", dark)
        out += P(f"M{f(x + 3)} {f(y + 3)} h{f(fw)} v{f((h - 6) * 0.55)} h{f(-fw)} Z", col)
        out += P(f"M{f(x + 3)} {f(y + 3)} h{f(fw)} v1.5 h{f(-fw)} Z", lit)
    for i in range(1, segs):
        sx = x + 3 + (w - 6) * i / segs
        out += L(f"M{f(sx)} {f(y + 3)} V{f(y + h - 3)}", GROOVE, 1.5, ' stroke-opacity="0.55"')
    return out


RES_ICON = {"wave": ("wave", "#F2C14E"), "castle": ("castle", INK), "enemy": ("enemy", "#F06A5A"), "heart": ("heart", "#E4505E"),
            "hourglass": ("hourglass", INK), "star": ("star", "#F2C14E"), "relic": ("relic", "#F2C14E")}


def build_resources():
    fam = "resource"
    add(fam, "icon", "mana", 40 + 2 * PAD, 40 + 2 * PAD, mana_icon(PAD, PAD, 40))
    add(fam, "icon", "mana-stone", 40 + 2 * PAD, 40 + 2 * PAD, stone_icon(PAD, PAD, 40))
    # ROUND 7: Holy Rune Piece (KRP) — account currency; three sizes (24 chip / 40 icon / 64 wallet)
    add(fam, "icon", "krp", 40 + 2 * PAD, 40 + 2 * PAD, krp_icon(PAD, PAD, 40))
    add(fam, "icon", "krp-64", 64 + 2 * PAD, 64 + 2 * PAD, glow(PAD + 32, PAD + 34, 34, "#FFD86B", 0.45, 0) + krp_icon(PAD, PAD, 64))
    add(fam, "icon", "krp-24", 24 + 2 * PAD, 24 + 2 * PAD, krp_icon(PAD, PAD, 24))
    for k, (g, col) in RES_ICON.items():
        add(fam, "icon", k, 40 + 2 * PAD, 40 + 2 * PAD, uiglyph(g, PAD + 4, PAD + 4, 32, col, GROOVE, w=2.6))
    # resource plaque (top-left): one dark well row per resource
    for nm, icon, val, delta in (("mana", "mana", "1 240", "+2.0/s"), ("mana-stone", "stone", "35", ""),
                                 ("wave", "wave", "3 / 20", ""), ("enemy", "enemy", "12", ""), ("krp", "krp", "3", "")):
        W, H = 200, 44
        body = well(PAD, PAD, W, H, 8, FIELD, None, depth=3)
        if icon == "mana":
            body += mana_icon(PAD + 8, PAD + 8, 28)
        elif icon == "stone":
            body += stone_icon(PAD + 8, PAD + 8, 28)
        elif icon == "krp":
            body += krp_icon(PAD + 8, PAD + 8, 28)
        else:
            g, col = RES_ICON[icon]
            body += uiglyph(g, PAD + 9, PAD + 9, 26, col, GROOVE, w=2.6)
        texts = [tx(PAD + 46, PAD + 30, val, 21, INK)]
        if delta:
            texts.append(tx(PAD + W - 12, PAD + 29, delta, 14, GOOD, anchor="end"))
        add(fam, "plaque", nm, W + 2 * PAD, H + 2 * PAD, body, texts)
    # castle plaque with HP bar
    W, H = 240, 56
    body = well(PAD, PAD, W, H, 8, FIELD, None, depth=3) + uiglyph("castle", PAD + 10, PAD + 14, 28, INK, GROOVE, w=2.6)
    body += bar(PAD + 48, PAD + 32, W - 60, 14, 0.75, "#E4505E")
    add(fam, "plaque", "castle", W + 2 * PAD, H + 2 * PAD, body, [tx(PAD + 48, PAD + 26, "15 / 20", 16, INK)])
    # bars
    for nm, col, fr in (("hp", "#E4505E", 0.7), ("hp-low", "#E4505E", 0.18), ("mana", "#5BB4F5", 0.55),
                        ("wave", "#F2C14E", 0.4), ("stone", "#B266FF", 0.85), ("xp", GOOD, 0.3)):
        add(fam, "bar", nm, 240 + 2 * PAD, 18 + 2 * PAD, bar(PAD, PAD, 240, 18, fr, col))
    add(fam, "bar", "overhead-hp", 80 + 2 * PAD, 10 + 2 * PAD, bar(PAD, PAD, 80, 10, 0.6, "#E4505E", segs=4))
    # wave pips (wave progress as blocks)
    body = ""
    for i in range(10):
        st = "gold" if i < 3 else ("light" if i == 3 else "dark")
        body += block(PAD + i * 26, PAD, 22, 16, 4, st, 3, seed=f"wp{i}", speck=False, cracked=False, chip=i <= 3)
    add(fam, "wave-pips", "", 260 + 2 * PAD, 19 + 2 * PAD, body)


# ================================================================ 7. data
def ctl_badge(x, y, kind, label):
    col = {"light": ("#1F5560", "#2C7482", "#9FEFFF"), "heavy": ("#5A1A22", "#7A2632", "#FFB0B8")}[kind]
    w = 96
    out = P(oct_(x, y, w, 26, 4), GROOVE) + P(oct_(x + 2, y + 2, w - 4, 22, 3), col[0]) + P(top_part(x + 2, y + 2, w - 4, 22, 3, 10), col[1])
    out += uiglyph("light_ctl" if kind == "light" else "heavy_ctl", x + 6, y + 4, 18, col[2], GROOVE, w=2.6)
    return out, [tx(x + 28, y + 18, label, 13, col[2])]


def build_data():
    fam = "data"
    W = 660
    # header band
    body = block(PAD, PAD, W, 34, 6, "dark", 3, seed="th", speck_k=0.3, cracked=False)
    cols = [("Yetenek", 16, "start"), ("Hasar", 200, "start"), ("Element", 384, "start"), ("Hafif", 500, "middle"),
            ("Ağır", 604, "middle")]
    add(fam, "table-head", "", W + 2 * PAD, 37 + 2 * PAD, body,
        [tx(PAD + x, PAD + 23, s, 14, TEXT_DIM, "head", anchor=an) for s, x, an in cols])
    # rows: zebra a / b / hover / selected
    for st in ("a", "b", "hover", "selected", "focus", "disabled"):
        fill = {"a": FIELD, "b": FIELD_ALT, "hover": "#3D3A46", "selected": "#3D3A46", "focus": FIELD, "disabled": FIELD_ALT}[st]
        body = P(f"M{PAD} {PAD} h{W} v40 h{-W} Z", fill)
        if st == "focus":
            body += f'<path d="M{PAD - 2} {PAD - 2} h{W + 4} v44 h{-W - 4} Z" fill="none" stroke="{RUNE}" stroke-width="2"/>'
        if st == "selected":      # selection inlay (bone), not the focus cyan
            body += P(f"M{PAD} {PAD} h5 v40 h-5 Z", SELECT) + L(f"M{PAD} {PAD + 0.75} h{W} M{PAD} {PAD + 39.25} h{W}", SELECT, 1.5, ' stroke-opacity="0.5"')
        if st == "hover":
            body += P(f"M{PAD} {PAD} h4 v40 h-4 Z", "#8C8798")
        body += rune_cube(PAD + 24, PAD + 21, 20, "fire", 1)      # stand-in for the ability icon (Penpot 02 Icons, icon_ab_*)
        body += bar(PAD + 200, PAD + 11, 130, 18, 0.46, FAMILY["fire"] if st != "disabled" else "#6A6570", segs=5)
        b1, t1 = ctl_badge(PAD + 452, PAD + 7, "light", "12× · 18 sn") if st in ("b", "selected") else ("", [])
        body += b1
        dim = st == "disabled"
        texts = [tx(PAD + 44, PAD + 26, "Ateş · Kıvılcım", 15, TEXT_MUTED if dim else INK),
                 tx(PAD + 372, PAD + 26, "312", 14, TEXT_MUTED if dim else INK, anchor="end"),
                 tx(PAD + 384, PAD + 26, "Ateş", 14, TEXT_MUTED if dim else FAMILY["fire"])] + t1
        if st not in ("b", "selected"):
            texts.append(tx(PAD + 500, PAD + 26, "—", 14, TEXT_MUTED, anchor="middle"))
        texts.append(tx(PAD + 604, PAD + 26, "—", 14, TEXT_MUTED, anchor="middle"))
        add(fam, "row", st, W + 2 * PAD, 40 + 2 * PAD, body, texts)
    # element bars
    for fam_name in FAMILY:
        add(fam, "bar-element", fam_name, 220 + 2 * PAD, 18 + 2 * PAD, bar(PAD, PAD, 220, 18, 0.62, FAMILY[fam_name], segs=5))
    # control badges
    b, t = ctl_badge(PAD, PAD, "light", "12× · 18 sn")
    add(fam, "control", "light", 96 + 2 * PAD, 26 + 2 * PAD, b, t)
    b, t = ctl_badge(PAD, PAD, "heavy", "3× · 1,2 sn")
    add(fam, "control", "heavy", 96 + 2 * PAD, 26 + 2 * PAD, b, t)
    # number box
    for nm, bw, bh, fs in (("number-box", 148, 88, 32), ("number-box-s", 112, 80, 28)):
        for st, col in (("accent", "#F2C14E"), ("neutral", INK), ("muted", TEXT_MUTED), ("good", GOOD), ("bad", BAD)):
            body = well(PAD, PAD, bw, bh, 10, FIELD, FIELD_LIT, depth=4)
            add(fam, nm, st, bw + 2 * PAD, bh + 2 * PAD, body,
                [tx(PAD + bw / 2, PAD + bh * 0.56, "35", fs, col, weight=800, anchor="middle"),
                 tx(PAD + bw / 2, PAD + bh - 12, "Verilen hasar", 14, TEXT_DIM, anchor="middle")])
    # reward box
    for st in ("locked", "ready", "claimed"):
        s = 104
        tone = {"locked": "disabled", "ready": "gold", "claimed": "light"}[st]
        body = socket(PAD, PAD, s, collar=8, tone=tone, seed="rw")
        if st == "ready":
            body += glow(PAD + s / 2, PAD + s / 2, 42, RESULT_LIGHT, 0.7, 8)
        body += stone_icon(PAD + s / 2 - 22, PAD + s / 2 - 24, 44)
        if st == "locked":
            body += P(oct_(PAD + 8, PAD + 8, s - 16, s - 16, 14), "#25232A", ' fill-opacity="0.65"') + uiglyph("lock", PAD + s / 2 - 12, PAD + s / 2 - 12, 24, "#8C8792", GROOVE)
        if st == "claimed":
            body += P(oct_(PAD + 8, PAD + 8, s - 16, s - 16, 14), "#25232A", ' fill-opacity="0.55"') + uiglyph("check", PAD + s / 2 - 16, PAD + s / 2 - 16, 32, GOOD, GROOVE, w=3)
        if st == "ready":
            body += groove_ring(PAD + 2.5, PAD + 2.5, s - 5, s - 5, 20)
        add(fam, "reward", st, s + 2 * PAD, s + 6 + 2 * PAD, body, [])


# ================================================================ 8. decor
def build_decor():
    fam = "decor"
    strip = lambda: block(PAD, PAD + 22, 64, 22, 5, "light", 4, seed="ms", speck_k=0.4, cracked=False, chip=False)
    for kind in MOSS_V:
        for i, k in enumerate((1.0, 1.5)):
            body = strip() + moss(kind, PAD + 14 if kind != "drip" else PAD + 26, PAD + 26 if kind != "drip" else PAD + 44, k, False, 0, 1 + i)
            add(fam, "moss", f"{kind}-{'s' if i == 0 else 'm'}", 64 + 2 * PAD, 52 + 2 * PAD, body)
    # stone texture tiles (speckle + crack)
    for tone in ("light", "dark"):
        t = TONES[tone]
        rnd = random.Random(tone)
        body = P(f"M{PAD} {PAD} h96 v96 h-96 Z", t["face"]) + speckles(rnd, PAD, PAD, 94, 94, 22, t["speck"])
        add(fam, "texture", f"{tone}-speckle", 96 + 2 * PAD, 96 + 2 * PAD, body)
    for i in range(4):
        rnd = random.Random(i)
        body = P(f"M{PAD} {PAD} h64 v64 h-64 Z", TONES["light"]["face"])
        body += crack(PAD + 40 + rnd.uniform(-8, 8), PAD + 18, rnd.choice([-1, 1]), TONES["light"]["crack"], rnd.uniform(1.2, 2.0), 1.6)
        add(fam, "crack", str(i + 1), 64 + 2 * PAD, 64 + 2 * PAD, body)
    # rune motifs
    add(fam, "motif", "title-rule", 300 + 2 * PAD, 16 + 2 * PAD, title_line(PAD + 8, PAD + 8, 290))
    body = block(PAD, PAD, 64, 64, 14, "light", 5, seed="ks", speck_k=0.4)
    body += uiglyph("prism", PAD + 18, PAD + 16, 28, CARVED, "#F4F1F5")
    add(fam, "motif", "carved-keystone", 64 + 2 * PAD, 69 + 2 * PAD, body)
    body = P(oct_(PAD + 10, PAD, 20, 28, 6), GROOVE) + P(oct_(PAD + 12, PAD + 2, 16, 24, 5), "#3FD7E8") + \
        P(f"M{PAD + 20} {PAD + 2} L{PAD + 28} {PAD + 9} V{PAD + 14} H{PAD + 12} V{PAD + 9} Z", "#B8F6FF")
    add(fam, "motif", "rune-gem", 40 + 2 * PAD, 28 + 2 * PAD, body)
    body = ""
    for i, sg in enumerate(("hunter", "prism", "rhythm", "sentinel", "current")):
        body += uiglyph(sg, PAD + i * 30, PAD, 22, "#4A4655", "#1E1C22")
    add(fam, "motif", "stave-row", 150 + 2 * PAD, 24 + 2 * PAD, body)


# ================================================================ 9. extras (missing pieces)
def build_extras():
    fam = "extra"
    for st in ("off", "on", "focus", "disabled"):
        body = well(PAD, PAD, 60, 30, 8, WELL, None, depth=2)
        if st == "focus":
            body += focus_ring(PAD, PAD, 60, 30, 8)
        if st == "on":
            body += P(oct_(PAD + 4, PAD + 6, 52, 20, 5), "#2C7482")
        kx = PAD + (30 if st == "on" else 4)
        body += block(kx, PAD + 2, 26, 22, 6, {"on": "light", "off": "light", "focus": "light", "disabled": "disabled"}[st], 3, seed="tg",
                      speck=False, cracked=False)
        add(fam, "toggle", st, 60 + 2 * PAD, 30 + 2 * PAD, body)
    for st in ("off", "on", "disabled"):
        body = socket(PAD, PAD, 30, c=7, collar=4, tone="light" if st != "disabled" else "disabled", seed="cb", depth=3)
        if st == "on":
            body += uiglyph("check", PAD + 4, PAD + 3, 22, "#F2C14E", GROOVE, w=3.2)
        add(fam, "checkbox", st, 30 + 2 * PAD, 33 + 2 * PAD, body)
    body = well(PAD, PAD + 6, 240, 16, 5, WELL, None, depth=2) + P(f"M{PAD + 3} {PAD + 10} h140 v8 h-140 Z", "#2C7482") + \
        P(f"M{PAD + 3} {PAD + 10} h140 v3 h-140 Z", RUNE)
    body += block(PAD + 132, PAD, 22, 24, 5, "light", 3, seed="sl", speck=False, cracked=False)
    add(fam, "slider", "", 240 + 2 * PAD, 27 + 2 * PAD, body)
    # ROUND_6: no scrollbar component — no panel scrolls; every panel is sized to its content
    for key in ("Q", "E", "1", "Boşluk"):
        w = 30 if len(key) == 1 else 76
        for st in ("normal", "pressed"):
            body = block(PAD, PAD, w, 28, 5, "light", 4, pressed=st == "pressed", seed="kc", speck=False, cracked=False)
            add(fam, "keycap", f"{key}-{st}", w + 2 * PAD, 32 + 2 * PAD, body,
                [tx(PAD + w / 2, PAD + 20 + (2 if st == "pressed" else 0), key, 14, CARVED, anchor="middle")])
    for st, col, g, title in (("info", "#F2C14E", "wave", "Dalga 4 geliyor"), ("danger", BAD, "castle", "Kale saldırı altında"),
                              ("success", GOOD, "star", "Ödül hazır")):
        W, H = 420, 56
        body = shadow_drop(PAD, PAD, W, H + 4, 10, 5) + block(PAD, PAD, W, H, 10, dict(TONES["dark"], face=FIELD, lit=FIELD_LIT, hi="#6E6A78"), 4, seed="toast", cracked=False)
        body += P(oct_(PAD + 2, PAD + 2, 52, H - 2, 8), col, ' fill-opacity="0.18"') + L(f"M{PAD + 56} {PAD + 10} V{PAD + H - 8}", col, 2)
        body += uiglyph(g, PAD + 14, PAD + 14, 28, col, GROOVE, w=2.6)
        add(fam, "toast", st, W + 2 * PAD, H + 4 + 2 * PAD + 5, body, [tx(PAD + 72, PAD + 36, title, 19, INK, "head")])
    # cooldown ring: socket + glyph + dark wedge (remaining) + seconds
    for st, frac in (("ready", 0), ("cooling", 0.62)):
        s = 56
        body = socket(PAD, PAD, s, c=12, collar=5, seed="cd", depth=3)
        cx, cy = PAD + s / 2, PAD + s / 2
        body += uiglyph("bell", cx - 14, cy - 14, 28, FAMILY["electric"], GROOVE)
        texts = []
        if frac:
            a = -90 + 360 * frac
            r = 23
            x1, y1 = cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))
            body += P(oct_(PAD + 5, PAD + 5, s - 10, s - 10, 9), "#14121A", ' fill-opacity="0.45"')
            body += P(f"M{f(cx)} {f(cy)} L{f(cx)} {f(cy - r)} A{r} {r} 0 {1 if frac > 0.5 else 0} 1 {f(x1)} {f(y1)} Z", "#14121A", ' fill-opacity="0.55"')
            texts = [tx(cx, cy + 8, "4", 22, INK, weight=800, anchor="middle")]
        else:
            body += groove_ring(PAD + 2, PAD + 2, s - 4, s - 4, 11)
        add(fam, "cooldown", st, s + 2 * PAD, s + 3 + 2 * PAD, body, texts)
    b, t = count_badge(PAD, PAD, 12)
    add(fam, "badge", "count", 40 + 2 * PAD, 20 + 2 * PAD, b, t)
    # "new": a small lit rune gem (a faceted crystal like the anchor, rune light) — not a coloured dot
    body = (f'<circle cx="{PAD + 10}" cy="{PAD + 11}" r="10" fill="{RUNE}" fill-opacity="0.25"/>' +
            P(f"M{PAD + 10} {PAD} L{PAD + 18} {PAD + 7} L{PAD + 10} {PAD + 22} L{PAD + 2} {PAD + 7} Z", GROOVE) +
            P(f"M{PAD + 10} {PAD + 2} L{PAD + 16} {PAD + 7} L{PAD + 10} {PAD + 19} L{PAD + 4} {PAD + 7} Z", "#3FD7E8") +
            P(f"M{PAD + 10} {PAD + 2} L{PAD + 16} {PAD + 7} H{PAD + 4} Z", "#B8F6FF"))
    add(fam, "badge", "new", 20 + 2 * PAD, 22 + 2 * PAD, body)
    # drag preview (ui/drag_preview.gd): the floating rune, its shadow and the result chip
    for st, lab in (("socket", "Yerleştir"), ("combine", "Birleştir → G3")):
        body = P(f"M{PAD + 14} {PAD + 70} L{PAD + 38} {PAD + 82} L{PAD + 62} {PAD + 70} L{PAD + 38} {PAD + 58} Z", "#000000", ' fill-opacity="0.25"')
        body += f'<g transform="rotate(-8 {PAD + 38} {PAD + 36})">' + item_light(PAD + 38, PAD + 36, 30, None) + rune_cube(PAD + 38, PAD + 38, 34, "fire", 2) + grade_beads(PAD + 38, PAD + 64, 2, 1.0) + "</g>"
        cw_ = 22 + 9 * len(lab)
        body += block(PAD + 70, PAD + 50, cw_, 28, 6, "dark", 3, seed="dp", cracked=False, speck_k=0.3)
        add(fam, "drag-preview", st, 70 + cw_ + 2 * PAD, 90 + 2 * PAD, body, [tx(PAD + 82, PAD + 69, lab, 14, INK)])
    body = well(PAD, PAD, 132, 28, 6, FIELD, None, depth=2)
    add(fam, "fps", "", 132 + 2 * PAD, 28 + 2 * PAD, body, [tx(PAD + 10, PAD + 19, "144 FPS · 6,9 ms", 13, GOOD)])
    # timer chip
    body = well(PAD, PAD, 96, 32, 7, FIELD, None, depth=2) + uiglyph("hourglass", PAD + 8, PAD + 6, 20, INK, GROOVE)
    add(fam, "timer", "", 96 + 2 * PAD, 32 + 2 * PAD, body, [tx(PAD + 36, PAD + 22, "0:20", 15, INK)])
    # dropdown (settings)
    for st in ("closed", "open"):
        W = 220
        body = block(PAD, PAD, W, 40, 7, "light", 4, seed="dd", speck_k=0.5, cracked=False)
        rot = 90 if st == "closed" else -90
        body += f'<g transform="rotate({rot} {PAD + W - 21} {PAD + 19})">{uiglyph("speed1", PAD + W - 32, PAD + 8, 22, CARVED, "#F4F1F5", shadow=False)}</g>'
        texts = [tx(PAD + 14, PAD + 26, "1920 × 1080", 15, CARVED)]
        hh = 44
        if st == "open":
            body += well(PAD, PAD + 48, W, 100, 7, FIELD, None, depth=2) + P(f"M{PAD + 4} {PAD + 84} h{W - 8} v28 h{-W + 8} Z", "#3D3A46") + P(f"M{PAD + 4} {PAD + 84} h4 v28 h-4 Z", RUNE)
            texts += [tx(PAD + 14, PAD + 74, "1280 × 720", 15, TEXT_DIM), tx(PAD + 14, PAD + 103, "1920 × 1080", 15, INK),
                      tx(PAD + 14, PAD + 134, "2560 × 1440", 15, TEXT_DIM)]
            hh = 148
        add(fam, "dropdown", st, W + 2 * PAD, hh + 2 * PAD, body, texts)
    # curse / price plate (round 6c, argon 6b #9: the danger toast showed a red CASTLE icon on a web-bookmark tab and the
    # line sat left with dead space on the right): a dark blood-stone block, the curse stave (inverted algiz, the
    # "yr" death rune) cut into a small crimson socket, icon + title centred as ONE group.
    W, H, title = 420, 44, "Bedel: rastgele bir lanet"
    tw = cinzel_w(tr_upper(title), 17)
    gx = PAD + (W - (32 + 12 + tw)) / 2
    curse_tone = dict(TONES["dark"], face="#3A2128", lit="#43262E", hi="#7A4A52", speck=("#331C22", "#4E2E36"))
    body = block(PAD, PAD, W, H, 10, curse_tone, 4, seed="curse", cracked=False, speck_k=0.4,
                 avoid=[(gx - 4, PAD + 4, 32 + 12 + tw + 8, H - 8)])
    body += well(gx, PAD + 6, 32, 32, 7, "#4E1C1C", None, lip="#1E0E10", shadow="#3A1214", depth=2)
    curse = "".join(L(d, "{c}", 3.0) for d in ("M12 3 V21", "M12 10 L5.5 17", "M12 10 L18.5 17"))   # ᛦ
    body += (f'<g transform="translate({f(gx + 6)} {f(PAD + 11)}) scale(0.833)">{curse.replace("{c}", GROOVE)}</g>' +
             f'<g transform="translate({f(gx + 5)} {f(PAD + 10)}) scale(0.833)">{curse.replace("{c}", "#FF7A68")}</g>')
    add(fam, "curse", "", W + 2 * PAD, H + 4 + 2 * PAD, body,
        [tx(gx + 44, PAD + 28, title, 17, INK, "head")])



# ================================================================ screens (built from the kit's components)
def close_on_rim(S, X, Y, W, lintel=True):
    """Round 6c: the close button is frame hardware — the 40 px light-stone block sits ON the top rim (like the lintel),
    36 px in from the right edge, clear of the chamfer and of the 384 px lintel."""
    x = X + W - 36 - 40
    assert not lintel or x >= X + W / 2 + 192 + 8, ("close button hits the lintel", W)
    S.inst("rune / button / close / normal", x - PAD, Y - 14 - PAD)


class Screen:
    def __init__(self, name, w, h, anchor=""):
        self.name, self.w, self.h, self.els, self.anchor = name, w, h, [], anchor

    def art(self, body):
        self.els.append(dict(k="art", svg=body))

    def inst(self, cid, x, y, over=None):
        assert cid in BYID, cid
        self.els.append(dict(k="inst", id=cid, x=x, y=y, over={str(k): v for k, v in (over or {}).items()}))

    def text(self, t):
        self.els.append(dict(k="text", t=t))

    def svg(self, bg="#5F7A55"):
        parts = [f'<rect width="{self.w}" height="{self.h}" fill="{bg}"/>' if bg else ""]
        for e in self.els:
            if e["k"] == "art":
                parts.append(e["svg"])
            elif e["k"] == "inst":
                c = BYID[e["id"]]
                ts = [dict(t, s=e["over"].get(str(i), t["s"])) for i, t in enumerate(c.texts)]
                ts = [dict(t, s=tr_upper(t["s"]) if t["font"] == "head" else t["s"]) for t in ts]
                parts.append(f'<g transform="translate({e["x"]} {e["y"]})">{c.body}{"".join(text_svg(t) for t in ts)}</g>')
            else:
                parts.append(text_svg(e["t"]))
        return f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" viewBox="0 0 {self.w} {self.h}">' + "".join(parts) + "</svg>"


BYID = {}
SCREENS = []


def screen_right_panel():
    """Right HUD panel: tower inspector (tower in its slot, stats, rune sockets, mode switch, damage, actions)."""
    S = Screen("rune / screen / sağ HUD paneli · kule", 448, 720)
    X, Y, W, H = 24, 24, 400, 664
    S.art(panel_frame(X, Y, W, H, seed="right-hud"))
    S.inst("rune / slot / tower / g3", X + 20 - PAD, Y + 22 - PAD)
    S.text(tx(X + 144, Y + 62, "Avcı", 26, INK, "head"))
    S.text(tx(X + 144, Y + 92, RARITY_TR["uncommon"], 15, RARITY_TXT["uncommon"], "head"))
    close_on_rim(S, X, Y, W, lintel=False)
    for i, (v, lab, st) in enumerate((("48", "Hasar", "accent"), ("1,2", "Saldırı/sn", "neutral"), ("4", "Menzil", "neutral"))):
        S.inst(f"rune / data / number-box-s / {st}", X + 20 + i * 124 - PAD, Y + 148 - PAD, {0: v, 1: lab})
    S.inst("rune / panel / section-head", X + 12 - PAD, Y + 238 - PAD, {0: "Rünler"})
    for i, cid in enumerate(("rune / slot / rune / g3", "rune / slot / rune / g2", "rune / slot / rune / empty", "rune / slot / locked")):
        S.inst(cid, X + 20 + i * 90 - PAD, Y + 286 - PAD)
    S.inst("rune / panel / section-head", X + 12 - PAD, Y + 382 - PAD, {0: "Hasar"})
    S.inst("rune / button / segment / left", X + 20 - PAD, Y + 428 - PAD)
    for i, (fam, frac, val, nm) in enumerate((("fire", 0.62, "1 240", "Ateş"), ("electric", 0.31, "610", "Elektrik"), ("ice", 0.08, "150", "Buz"))):
        yy = Y + 490 + i * 34
        S.text(tx(X + 20, yy + 14, nm, 14, FAMILY[fam]))
        S.art(bar(X + 96, yy, 200, 18, frac, FAMILY[fam], segs=5))
        S.text(tx(X + W - 20, yy + 14, val, 14, INK, anchor="end"))
    S.inst("rune / button / secondary / normal", X + 20 - PAD, Y + H - 66 - PAD, {0: "Detaylar"})
    S.inst("rune / button / danger / normal", X + W - 20 - 168 - PAD, Y + H - 66 - PAD, {0: "Sat · 60"})
    SCREENS.append(S)


def screen_center_panel():
    """Centre panel: Ekstra Detaylar (tower damage breakdown) rebuilt with the kit."""
    n_rows = 4
    H = 354 + 40 * n_rows + 20 + 12          # content-height rule: fixed blocks + 40 per row + bottom pad + rim
    S = Screen("rune / screen / orta panel · ekstra detaylar", 760, 44 + H + 30)
    X, Y, W = 20, 44, 720
    S.art(panel_frame(X, Y, W, H, c=20, rim=12, depth=8, seed="center-xd"))
    S.inst("rune / panel / header-band", X + W / 2 - 192 - PAD, Y - 24 - PAD)
    close_on_rim(S, X, Y, W)
    S.inst("rune / slot / tower / g3", X + 24 - PAD, Y + 32 - PAD)
    S.text(tx(X + 152, Y + 68, "Avcı", 22, INK, "head"))
    S.text(tx(X + 152, Y + 96, RARITY_TR["uncommon"], 15, RARITY_TXT["uncommon"], "head"))
    S.inst("rune / button / segment / left", X + W - 330 - PAD, Y + 62 - PAD)
    for i, (v, lab, st) in enumerate((("678", "Verilen hasar", "accent"), ("512", "Gerçek can hasarı", "neutral"),
                                      ("7", "Öldürme", "neutral"), ("166", "Fazla hasar", "muted"))):
        S.inst(f"rune / data / number-box / {st}", X + 30 + i * 170 - PAD, Y + 160 - PAD, {0: v, 1: lab})
    S.inst("rune / panel / section-head-wide", X + 22 - PAD, Y + 266 - PAD)
    S.inst("rune / data / table-head", X + 30 - PAD, Y + 314 - PAD)
    rows = [("a", "Ateş · Kıvılcım", "312", "Ateş", "fire", 0.46, None),
            ("b", "Ateş · Yanma", "210", "Ateş", "fire", 0.31, None),
            ("a", "Elektrik · Sekme", "122", "Elektrik", "electric", 0.18, ("heavy", "3× · 1,2 sn")),
            ("b", "Buz · Donma halkası", "34", "Buz", "ice", 0.05, ("light", "12× · 18 sn"))]
    for i, (z, nm, val, el, fam, fr, ctl) in enumerate(rows):
        yy = Y + 354 + i * 40
        X0 = X + 30
        S.art(P(f"M{X0} {yy} h660 v40 h-660 Z", FIELD if z == "a" else FIELD_ALT))
        S.art(rune_cube(X0 + 24, yy + 21, 20, fam, 1))
        S.text(tx(X0 + 44, yy + 26, nm, 15, INK))
        S.art(bar(X0 + 200, yy + 11, 130, 18, fr, FAMILY[fam], segs=5))
        S.text(tx(X0 + 372, yy + 26, val, 14, INK, anchor="end"))
        S.text(tx(X0 + 384, yy + 26, el, 14, FAMILY[fam]))
        for kind, cx0 in (("light", 452), ("heavy", 556)):
            if ctl and ctl[0] == kind:
                b, t = ctl_badge(X0 + cx0, yy + 7, *ctl)
                S.art(b)
                for q in t:
                    S.text(q)
            else:
                S.text(tx(X0 + cx0 + 48, yy + 26, "—", 14, TEXT_MUTED, anchor="middle"))
    SCREENS.append(S)


def screen_craft_panel():
    """Right HUD panel, craft page: the ritual altar (ready), Üret / İptal, the inventory below."""
    S = Screen("rune / screen / sağ HUD paneli · zanaat ritüeli", 448, 790)
    X, Y, W, H = 24, 24, 400, 738
    S.art(panel_frame(X, Y, W, H, seed="craft-hud"))
    S.inst("rune / ritual / altar / ready", X + 12 + (376 - ALTAR_W) / 2 - PAD, Y + 14 - PAD)
    S.inst("rune / button / primary / normal", X + 20 - PAD, Y + 380 - PAD, {0: "Üret · 120"})
    S.inst("rune / button / secondary / normal", X + W - 20 - 168 - PAD, Y + 380 - PAD, {0: "İptal"})
    S.inst("rune / panel / section-head", X + 12 - PAD, Y + 444 - PAD, {0: "Envanter"})
    fams = ["fire", "water", "electric", "poison", "ice", "stone", "fire", "meteor", None, None, None, None, None, None, None]
    for i, fm in enumerate(fams):
        r, c_ = divmod(i, 5)
        cid = "rune / slot / inventory / filled" if fm else "rune / slot / inventory / empty"
        S.inst(cid, X + 20 + c_ * 72 - PAD, Y + 494 + r * 76 - PAD)
    SCREENS.append(S)


def screen_craft_wide():
    """Wide craft view (centre): the altar with each filled socket's own satellite circle outside it, joined by a
    groove in the donor's colour; Üret / İptal under it."""
    S = Screen("rune / screen / zanaat · geniş (uydulu)", 860, 600)
    X, Y, W, H = 20, 44, 820, 526
    S.art(panel_frame(X, Y, W, H, c=20, rim=12, depth=8, seed="craft-wide"))
    S.inst("rune / panel / header-band", X + W / 2 - 192 - PAD, Y - 24 - PAD, {0: "Rün Sunağı"})
    ax, ay = X + 200, Y + 46
    S.inst("rune / ritual / altar / ready", ax - PAD, ay - PAD)
    cx, cy = ax + ALTAR_W / 2, ay + ALTAR_W / 2
    for a, fam_, sx, sy in ((-90, "fire", ax + ALTAR_W + 60, ay + 4), (-18, "water", ax + ALTAR_W + 60, ay + 184)):
        px, py = cx + 90 * math.cos(math.radians(a)) + 22, cy + 90 * math.sin(math.radians(a))
        tx_, ty_ = sx + 4, sy + 64
        d = f"M{f(px)} {f(py)} H{f(tx_ - 40)} L{f(tx_)} {f(ty_)}"
        S.art(L(d, GROOVE, 7) + L(d, FAMILY[fam_], 2.5))
        S.inst(f"rune / ritual / satellite / {fam_}", sx - PAD, sy - PAD)
    S.inst("rune / button / primary / normal", X + W / 2 - 176 - PAD, Y + H - 66 - PAD, {0: "Üret · 120"})
    S.inst("rune / button / secondary / normal", X + W / 2 + 8 - PAD, Y + H - 66 - PAD, {0: "İptal"})
    SCREENS.append(S)


def screen_storyboard():
    """The ritual storyboard: 8 frames, 4 × 2."""
    S = Screen("rune / screen / ritüel storyboard", 4 * 380 + 40, 2 * 460 + 90)
    S.text(tx(24, 44, "Zanaat ritüeli · storyboard (2.7 sn, gerçek zaman)", 24, INK, "head"))
    for i, (title, tm, kind, beat) in enumerate(STORY):
        r, c_ = divmod(i, 4)
        S.inst(f"rune / story / frame / {kind}", 20 + c_ * 380, 70 + r * 460)
    SCREENS.append(S)


def screen_top_bar():
    """Top plaques: resources (left), wave + speed (centre), panel tabs (right) — a 1920 strip."""
    S = Screen("rune / screen / üst plaketler", 1920, 110)
    S.art(panel_frame(24, 16, 236, 72, c=12, rim=7, depth=5, seed="res-plq", moss_k=0.9))
    S.art(mana_icon(42, 30, 22) + stone_icon(42, 58, 22))
    S.text(tx(72, 47, "1 240", 18, INK)); S.text(tx(244, 47, "+2.0/s", 13, GOOD, anchor="end"))
    S.text(tx(72, 75, "35", 18, INK))
    S.art(panel_frame(720, 16, 480, 60, c=12, rim=7, depth=5, seed="wave-plq", moss_k=0.9))
    S.art(uiglyph("wave", 738, 34, 24, "#F2C14E", GROOVE, w=2.6))
    S.text(tx(772, 54, "Harita 1 · Dalga 3", 18, INK, "head"))
    S.art(uiglyph("enemy", 966, 35, 20, "#F06A5A", GROOVE, w=2.6)); S.text(tx(992, 53, "12", 16, INK))
    for i, g in enumerate(("pause", "speed1", "speed2", "speed3")):
        S.inst(f"rune / button / speed-{g} / {'on' if g == 'speed1' else 'normal'}", 1028 + i * 42 - PAD, 26 - PAD)
    S.inst("rune / button / tab-craft / on", 1480 - PAD, 20 - PAD)
    S.inst("rune / button / tab-merchant / off", 1668 - PAD, 20 - PAD)
    S.inst("rune / button / icon / normal", 1856 - PAD, 20 - PAD)
    S.inst("rune / button / primary / normal", 876 - PAD, 92 - PAD)
    S.inst("rune / extra / fps", 24 - PAD, 104 - PAD)
    SCREENS.append(S)
    S.h = 160


# ================================================================ 14. game screens (user 2026-11-20: "design everything")
# Extra pieces the screens need, as components too.
ABIL_GLYPH = ["hunter", "ricochet", "current", "resonance", "piercer"]     # stand-ins for icon_ab_* (Penpot 02 Icons)
RUNE_TR = {"fire": "Ateş", "ice": "Buz", "electric": "Elektrik", "poison": "Zehir", "water": "Su", "stone": "Taş",
           "light": "Işık", "blood": "Kan", "meteor": "Meteor", "volcano": "Volkan", "golem": "Golem", "hive": "Kovan", "mana": "Mana"}
ABIL_TR = {"fire": ["Kıvılcım", "Yanma", "Ateş İzi", "Köz Sıçraması", "Hararet Dalgası"],
           "electric": ["Ark Vuruşu", "Sekme", "İletken İz", "Aşırı Yük", "Çatal Ark"],
           "ice": ["Buz İğnesi", "Üşütme", "Donma Eşiği", "Buz Parçaları", "Kırağı Halkası"]}


def ability_socket(cx, cy, fam, i, st="open", s=34, unlock=0):
    """A small ability socket on a rune's glyph ring: open (family glyph), locked (seal + unlock grade)."""
    out = socket(cx - s / 2, cy - s / 2, s, c=9, collar=4, tone="light" if st != "locked" else "disabled", seed=f"ab{i}", depth=2)
    texts = []
    if st == "locked":
        out += uiglyph("lock", cx - 7, cy - 8, 14, "#8C8792", GROOVE)
    else:
        out += uiglyph(ABIL_GLYPH[i % 5], cx - 9, cy - 9, 18, FAMILY[fam], GROOVE, w=2.8)
    if st == "selected":
        out += select_ring(cx - s / 2 + 2, cy - s / 2 + 2, s - 4, s - 4, 7)
    return out, texts


def mini_tree(cx, cy, host_fam, host_g, abilities, R=76, host_s=72, d_off=46):
    """Rune ownership at a glance: host rune in the middle, its abilities on a carved ring, each graft (donor rune)
    hanging OUTSIDE its own ability through a groove. abilities = [(state, donor_fam|None, donor_g)]."""
    out = [_circle(cx, cy, R + 4, GROOVE, None, 0, 0.9), _circle(cx, cy, R, "none", "#4A4655", 2)]
    n = len(abilities)
    texts = []
    pos = []
    for i, (st, dfam, dg) in enumerate(abilities):
        a = math.radians(-90 + i * 360 / n)
        ax, ay = cx + R * math.cos(a), cy + R * math.sin(a)
        pos.append((ax, ay, a))
        if dfam:          # graft groove + donor outside
            dx, dy = cx + (R + d_off) * math.cos(a), cy + (R + d_off) * math.sin(a)
            out.append(L(f"M{f(ax)} {f(ay)} L{f(dx)} {f(dy)}", GROOVE, 7) + L(f"M{f(ax)} {f(ay)} L{f(dx)} {f(dy)}", FAMILY[dfam], 2.5))
    out.append(socket(cx - host_s / 2, cy - host_s / 2, host_s, c=host_s * 0.22, collar=6, seed="mt-host"))
    out.append(item_light(cx, cy, host_s / 2 - 6, None) + rune_cube(cx, cy + 1, host_s * 0.44, host_fam, host_g) +
               grade_beads(cx, cy + host_s / 2 - 1, host_g, host_s / 64))
    b, t = grade_badge(cx - host_s / 2 + 2, cy + host_s / 2 - 22, host_g)
    out.append(b)
    texts += t
    for i, ((st, dfam, dg), (ax, ay, a)) in enumerate(zip(abilities, pos)):
        b, t = ability_socket(ax, ay, host_fam, i, st)
        out.append(b)
        if dfam:
            dx, dy = cx + (R + d_off) * math.cos(a), cy + (R + d_off) * math.sin(a)
            out.append(socket(dx - 20, dy - 20, 40, c=10, collar=4, seed=f"mtd{i}", depth=2) + item_light(dx, dy, 15, None) +
                       rune_cube(dx, dy + 3, 16, dfam, dg))
    return "".join(out), texts


def offer_card(st, icon_body, name, rarity, price, ok=True, icon="mana", mode="B", seed="offer", texts_in=None):
    """Compact merchant offer (176×248) for the side panel: socket 96, name, rarity channel, price."""
    cw, ch = 176, 248
    body = panel_frame(PAD, PAD, cw, ch, c=12, rim=6, depth=5, tone={"hover": hover("light"), "disabled": "disabled",
                       "sold": "disabled"}.get(st, "light"), seed=seed, moss_k=0.8, mossy=st not in ("disabled", "sold"))
    body += icon_body
    texts = list(texts_in or [])
    texts.append(tx(PAD + cw / 2, PAD + 140, name, 16, INK, "head", anchor="middle"))
    body += rarity_keystone(PAD + cw / 2, PAD + 3, rarity)
    pb, pt = price_plaque(PAD + 26, PAD + ch - 50, cw - 52, price, ok=ok, icon=icon)
    body += pb
    texts += pt
    if st == "selected":
        body += select_ring(PAD + 3, PAD + 3, cw - 6, ch - 6, 10)
    if st == "sold":
        body += P(oct_(PAD + 6, PAD + 6, cw - 12, ch - 12, 9), "#1E1C22", ' fill-opacity="0.55"')
        body += block(PAD + 20, PAD + 44, cw - 40, 36, 8, "dark", 4, seed="sold", cracked=False)
        texts.append(tx(PAD + cw / 2, PAD + 68, "Satıldı", 16, INK, "head", anchor="middle"))
    return cw + 2 * PAD, ch + 5 + 2 * PAD + 6, body, texts


def _icon_socket_rune(fam, g, s=96, cw=176):
    x = PAD + cw / 2 - s / 2
    y = PAD + 14
    b = socket(x, y, s, collar=8, seed="ocs")
    b += item_light(x + s / 2, y + s / 2, s / 2 - 8, None) + rune_cube(x + s / 2, y + s / 2 + 2, s * 0.42, fam, g)
    return b + grade_beads(x + s / 2, y + s - 1, g, s / 60), []


def _icon_socket_token(tid, g, rarity, s=96, cw=176):
    x = PAD + cw / 2 - s / 2
    b, t = tower_slot("normal", g, tid, rarity, s=s, seed="ots")
    return f'<g transform="translate({x - PAD} {14})">{b}</g>', [dict(q, x=q["x"] + x - PAD, y=q["y"] + 14) for q in t]


def build_screen_parts():
    fam = "card"
    for st in ("normal", "hover", "selected", "unaffordable", "sold"):
        ib, it = _icon_socket_rune("ice", 2)
        w, h, b, t = offer_card(st if st != "unaffordable" else "normal", ib, "Buz", None, 140, ok=st != "unaffordable", texts_in=it)
        add(fam, "offer-rune", st, w, h, b, t)
    for st in ("normal", "hover", "selected"):
        ib, it = _icon_socket_token("trapper", 1, "uncommon")
        w, h, b, t = offer_card(st, ib, "Tuzakçı", "uncommon", 90, texts_in=it)
        add(fam, "offer-tower", st, w, h, b, t)
    for st in ("normal", "hover"):
        ib = socket(PAD + 40, PAD + 14, 96, collar=8, seed="opk") + item_light(PAD + 88, PAD + 62, 40, "rare") + pouch(PAD + 56, PAD + 26, 64, "rare")
        cb, ct = count_badge(PAD + 106, PAD + 86, "2→1")
        w, h, b, t = offer_card(st, ib + cb, "Rün Paketi", "rare", 3, icon="stone", texts_in=ct)
        add(fam, "offer-pack", st, w, h, b, t)
    for st in ("normal", "hover"):
        ib = socket(PAD + 40, PAD + 14, 96, collar=8, seed="orl") + item_light(PAD + 88, PAD + 62, 40, "epic") + uiglyph("relic", PAD + 64, PAD + 38, 48, "#F2C14E", GROOVE)
        w, h, b, t = offer_card(st, ib, "Sefer Kesesi", "epic", 2, icon="stone")
        add(fam, "offer-relic", st, w, h, b, t)
    for st in ("normal", "hover"):
        ib = socket(PAD + 40, PAD + 14, 96, collar=8, seed="odi") + item_light(PAD + 88, PAD + 62, 40, "common") + die_iso(PAD + 88, PAD + 62, 52, (1, 2, 3))
        w, h, b, t = offer_card(st, ib, "Rün zarı", "common", 40, mode="B")
        add(fam, "offer-die", st, w, h, b, t)
    # pack opening picks: one per revealed rune; "Tut" plaque, selected = bone inlay + gold "Tutuldu"
    for fm, g, rar in (("ice", 2, "rare"), ("electric", 3, "epic"), ("stone", 1, "common"), ("fire", 2, "uncommon"), ("water", 1, "common")):
        for sel in (False, True):
            ib, it = _icon_socket_rune(fm, g)
            w, h, b, t = offer_card("selected" if sel else "normal", ib, RUNE_TR[fm], None, "Tutuldu" if sel else "Tut",
                                    ok=True, icon=None, texts_in=it)
            if not sel:
                b = b.replace(T("gold")["face"], TONES["light"]["face"]).replace(T("gold")["lit"], TONES["light"]["lit"]) \
                     .replace(T("gold")["side"], TONES["light"]["side"]).replace(T("gold")["outline"], TONES["light"]["outline"])
                t = [dict(q, col=CARVED) if q["s"] in ("TUT",) else q for q in t]
            add(fam, "pack-pick", fm + ("-selected" if sel else ""), w, h, b, t)
    # armory cell (tower body in its socket)
    for st, tid in (("filled", "sentinel"), ("filled-2", "harvest"), ("empty", None), ("locked", None)):
        s = 76
        if st == "locked":
            body = socket(PAD, PAD, s, collar=6, tone="disabled", seed="arm") + uiglyph("lock", PAD + s / 2 - 11, PAD + s / 2 - 12, 22, "#8C8792", GROOVE)
        else:
            body = socket(PAD, PAD, s, collar=6, seed="arm")
            if tid:
                body += token_icon(tid, PAD + s / 2 - 25, PAD + s / 2 - 25, 50)
        add("slot", "armory", st, s + 2 * PAD, s + 4 + 2 * PAD, body)
    # enemy portrait
    for kind, col in (("shielded", "#5AA8F0"), ("brute", "#F06A5A"), ("boss", "#B266FF")):
        s = 84
        body = socket(PAD, PAD, s, collar=7, tone="danger" if kind == "boss" else "light", seed="ep")
        body += glow(PAD + s / 2, PAD + s / 2, s / 2 - 8, col, 1.0 if kind == "boss" else 0.55, 8 if kind == "boss" else 0)
        body += uiglyph("enemy", PAD + s / 2 - 20, PAD + s / 2 - 20, 40, col, GROOVE, w=2.8)
        add("slot", "enemy-portrait", kind, s + 2 * PAD, s + 4 + 2 * PAD, body)
    # wave banner (lintel-sized, centre top) + wave cleared banner
    for st, title, col in (("incoming", "Dalga 4", "#F2C14E"), ("cleared", "Dalga temizlendi", GOOD), ("castle-fell", "Kale düştü", BAD)):
        W, H = 460, 70
        body = shadow_drop(PAD, PAD, W, H + 6, 18, 6) + block(PAD, PAD, W, H, 18, "light", 6, seed="banner", speck_k=0.4)
        body += well(PAD + 10, PAD + 10, W - 20, H - 20, 10, FIELD, None, depth=2)
        body += uiglyph({"incoming": "wave", "cleared": "star", "castle-fell": "castle"}[st], PAD + 24, PAD + 21, 28, col, GROOVE, w=2.6)
        body += uiglyph({"incoming": "wave", "cleared": "star", "castle-fell": "castle"}[st], PAD + W - 52, PAD + 21, 28, col, GROOVE, w=2.6)
        texts = [tx(PAD + W / 2, PAD + 45, title, 26, col if st != "incoming" else INK, "head", anchor="middle")]
        add("extra", "banner", st, W + 2 * PAD, H + 6 + 2 * PAD + 6, body, texts)


def _row_bar(S, x, y, w, frac, col, val, label, lab_col=INK, segs=5):
    S.text(tx(x, y + 14, label, 14, lab_col))
    S.art(bar(x + 92, y, w, 18, frac, col, segs=segs))
    S.text(tx(x + 92 + w + 64, y + 14, val, 14, INK, anchor="end"))


def screen_tower_panel_v2():
    """Right HUD panel, tower — REVISED (user 2026-11-20: no generic 4-slot row; ownership must read): the tower's one
    socket holds the host rune; the host's abilities sit on its ring; grafted runes hang outside their own ability."""
    S = Screen("rune / screen / sağ HUD paneli · kule", 448, 720)
    X, Y, W, H = 24, 24, 400, 664
    S.art(panel_frame(X, Y, W, H, seed="right-hud"))
    S.inst("rune / slot / tower / g3", X + 20 - PAD, Y + 22 - PAD)
    S.text(tx(X + 144, Y + 62, "Avcı", 26, INK, "head"))
    S.text(tx(X + 144, Y + 92, RARITY_TR["uncommon"], 15, RARITY_TXT["uncommon"], "head"))
    close_on_rim(S, X, Y, W, lintel=False)
    # tower socket → host rune: one gold groove from the tower's socket straight into the host rune's socket
    cx, cy = X + 236, Y + 252
    # enters between two abilities (162°: the gap between the 126° and 198° sockets), so it never crosses one
    ga = math.radians(162)
    ex, ey = cx + 90 * math.cos(ga), cy + 90 * math.sin(ga)
    hx, hy = cx + 30 * math.cos(ga), cy + 30 * math.sin(ga)
    d = f"M{X + 74} {Y + 132} V{f(ey)} H{f(ex)} L{f(hx)} {f(hy)}"
    S.art(L(d, GROOVE, 8) + L(d, "#F2C14E", 2.5))
    b, t = mini_tree(cx, cy, "electric", 4, [("open", "fire", 3), ("open", None, 0), ("open", "ice", 2), ("open", None, 0), ("locked", None, 0)],
                     R=62, host_s=68, d_off=40)
    S.art(b)
    for q in t:
        S.text(q)
    for i, (v, lab, st) in enumerate((("48", "Hasar", "accent"), ("1,2", "Saldırı/sn", "neutral"), ("4", "Menzil", "neutral"))):
        S.inst(f"rune / data / number-box-s / {st}", X + 20 + i * 124 - PAD, Y + 392 - PAD, {0: v, 1: lab})
    S.inst("rune / button / segment / left", X + 50 - PAD, Y + 488 - PAD)
    _row_bar(S, X + 20, Y + 546, 200, 0.62, FAMILY["electric"], "1 240", "Elektrik", FAMILY["electric"])
    S.inst("rune / button / secondary / normal", X + 20 - PAD, Y + H - 62 - PAD, {0: "Detaylar"})
    S.inst("rune / button / danger / normal", X + W - 20 - 168 - PAD, Y + H - 62 - PAD, {0: "Sat · 60"})
    SCREENS.append(S)


def screen_rune_inspector():
    """Rune inspector (centre, ROUND_6): the same nested rune circles as the craft table (host → grafts → their grafts)
    on the left, the picked node's plaque on the right; the panel hugs both."""
    S = Screen("rune / screen / rün denetçisi", 760, 500)
    X, Y, W, H = 20, 44, 720, 440
    S.art(panel_frame(X, Y, W, H, c=20, rim=12, depth=8, seed="insp"))
    S.inst("rune / panel / header-band", X + W / 2 - 192 - PAD, Y - 24 - PAD, {0: "Elektrik G5"})
    close_on_rim(S, X, Y, W)
    cx, cy = X + 30 + 184, Y + 40 + 190
    b, t = nested_tree(cx, cy, ("electric", 5), [(-90, "Ark Vuruşu", ("fire", 5, [("volcano", 3), None])),
                                                (0, "Sekme", ("ice", 5, [("water", 2), None])),
                                                (90, "İletken İz", "ready"), (180, None, "locked")], sel=1)
    S.art(b)
    for q in t:
        S.text(q)
    PX, PY, PW = X + 412, Y + 40, 284
    S.art(well(PX, PY, PW, 350, 12, FIELD_LIT, None, depth=3))
    S.art(socket(PX + 16, PY + 18, 64, c=14, collar=5, seed="pl") + uiglyph(ABIL_GLYPH[1], PX + 33, PY + 35, 30, FAMILY["electric"], GROOVE, w=2.8))
    S.text(tx(PX + 96, PY + 58, "Sekme", 22, INK, "head"))
    lines = [("Sekme", "4 hedef"), ("Hasar düşüşü", "%15 / sekme"), ("Menzil", "2,5 karo")]
    for i, (k_, v) in enumerate(lines):
        yy = PY + 124 + i * 36
        S.art(P(f"M{PX + 12} {yy - 22} h{PW - 24} v32 h{-PW + 24} Z", FIELD if i % 2 == 0 else FIELD_ALT))
        S.text(tx(PX + 24, yy, k_, 15, TEXT_DIM))
        S.text(tx(PX + PW - 24, yy, v, 15, INK, anchor="end"))
    for j, (fm, g, lab) in enumerate((("ice", 5, "Buz"), ("water", 2, "Su"))):
        sx_ = PX + 16 + j * 134
        S.art(socket(sx_, PY + 228, 48, c=11, collar=4, seed=f"pg{j}") + item_light(sx_ + 24, PY + 252, 19, None) + rune_cube(sx_ + 24, PY + 253, 21, fm, g) + grade_beads(sx_ + 24, PY + 275, g, 1.0))
        S.text(tx(sx_ + 58, PY + 258, lab, 17, INK, "head"))
    S.art(uiglyph("arrow_r", PX + 124, PY + 243, 18, "#7A8298", GROOVE, shadow=False))
    S.inst("rune / button / secondary / normal", PX + PW / 2 - 84 - PAD, PY + 296 - PAD, {0: "Aşıyı çıkar"})
    SCREENS.append(S)


def screen_inventory_armory():
    """Right HUD panel: the bag (24 rune slots) + the armory (tower bodies), with a rune tooltip on hover."""
    S = Screen("rune / screen / sağ HUD paneli · envanter + cephanelik", 760, 680)
    X, Y, W, H = 336, 24, 400, 626
    S.art(panel_frame(X, Y, W, H, seed="inv-hud"))
    S.inst("rune / panel / section-head-count", X + 12 - PAD, Y + 16 - PAD, {0: "Envanter", 1: "18 / 24"})
    fams = ["fire", "water", "electric", "poison", "ice", "stone", "fire", "meteor", "blood", "light", "golem", "hive",
            "mana", "volcano", "fire", "ice", "electric", "water"] + [None] * 6
    grades = [3, 2, 4, 1, 2, 1, 5, 3, 2, 1, 2, 3, 1, 4, 2, 2, 1, 3]
    for i, fm in enumerate(fams):
        r, c_ = divmod(i, 6)
        x, y = X + 16 + c_ * 62, Y + 70 + r * 66
        if fm:
            g = grades[i]
            S.art(socket(x, y, 56, c=10, collar=5, seed=f"iv{i}", depth=3) + item_light(x + 28, y + 28, 22, None) + rune_cube(x + 28, y + 30, 22, fm, g) + grade_beads(x + 28, y + 55, g, 1.0))
            if i == 6:
                S.art(select_ring(x + 2.5, y + 2.5, 51, 51, 8.5))
        else:
            S.art(socket(x, y, 56, c=10, collar=5, seed=f"iv{i}", depth=3))
    S.inst("rune / panel / section-head-count", X + 12 - PAD, Y + 352 - PAD, {0: "Cephanelik", 1: "5 / 8"})
    arm = ["sentinel", "harvest", "prism", "bell", "rhythm", None, None, None]
    for i, tid in enumerate(arm):
        r, c_ = divmod(i, 4)
        x, y = X + 22 + c_ * 90, Y + 404 + r * 92
        S.art(socket(x, y, 80, collar=6, seed=f"ar{i}") + (token_icon(tid, x + 13, y + 13, 54) if tid else ""))
    # tooltip over the selected bag slot (never covers its slot)
    S.inst("rune / extra / drag-preview / combine", X + 150 - PAD, Y + 236 - PAD)
    # tooltip OUTSIDE the panel, to its left, pointer at the hovered slot's row (covers no slot)
    S.inst("rune / panel / tooltip / right", X - 314 - PAD, Y + 136 + 28 - 48 - PAD, {0: "Ateş G5", 1: "Kıvılcım · Yanma · Ateş İzi", 2: "Rün gücü ×2,4"})
    SCREENS.append(S)


def screen_merchant(kind):
    """Merchant panels (side panel shell): header (merchant, level, leave timer), prev / next, offers, join."""
    title = {"rune": "Rün Taciri", "tower": "Kule Mimarı", "relic": "Eser Sahafı", "gambler": "Kumarbaz", "castle": "Kale Tüccarı"}[kind]
    S = Screen(f"rune / screen / tüccar · {title.lower()}", 520, 1080)
    X, Y, W, H = 24, 68, 472, 980
    S.art(panel_frame(X, Y, W, H, seed="mer-" + kind))
    S.inst("rune / button / icon-prev / normal", X + 14 - PAD, Y + 16 - PAD)
    S.inst("rune / button / icon-next / normal", X + W - 58 - PAD, Y + 16 - PAD)
    S.art(stall(X + W / 2 - 30, Y + 18, 60))
    S.text(tx(X + W / 2, Y + 104, title, 22, INK, "head", anchor="middle"))
    # level + departure as two small chips (no subtitle line): level = filled blocks, departure = hourglass + waves
    cxm = X + W / 2
    if kind != "castle":
        for i in range(3):
            S.art(block(cxm - 92 + i * 16, Y + 116, 12, 12, 3, "gold" if i < 2 else "dark", 2, seed=f"lv{i}", speck=False, cracked=False, chip=False))
        S.art(well(cxm + 4, Y + 112, 92, 26, 6, FIELD_LIT, None, depth=2) + uiglyph("hourglass", cxm + 10, Y + 116, 18, INK, GROOVE))
        S.text(tx(cxm + 34, Y + 131, "3 dalga", 14, INK))
    oy = Y + 150
    cards = {"rune": ["rune / card / offer-rune / normal", "rune / card / offer-rune / hover", "rune / card / offer-rune / unaffordable", "rune / card / offer-rune / sold"],
             "tower": ["rune / card / offer-tower / normal", "rune / card / offer-tower / hover", "rune / card / offer-pack / normal", "rune / card / offer-tower / selected"],
             "relic": ["rune / card / offer-relic / normal", "rune / card / offer-relic / hover"],
             "gambler": ["rune / card / offer-die / normal", "rune / card / offer-die / hover"],
             "castle": ["rune / card / offer-tower / normal", "rune / card / offer-tower / hover",
                        "rune / card / offer-tower / selected", "rune / card / offer-tower / normal"]}[kind]
    over = {"relic": [{}, {0: "Esnaf Mührü"}], "gambler": [{}, {0: "Kule zarı"}]}.get(kind, [{}] * 4)
    for i, cid in enumerate(cards):
        r, c_ = divmod(i, 2)
        S.inst(cid, X + 40 + c_ * 196 - PAD, oy + r * 276 - PAD, over[i] if i < len(over) else {})
    if kind == "gambler":
        S.inst("rune / pack / die / idle", X + W / 2 - 56, oy + 278)
    if kind == "relic":
        S.text(tx(X + W / 2, oy + 290, "Tek alışveriş", 15, "#F2C14E", "head", anchor="middle"))
    by = Y + H - 62
    if kind in ("rune", "tower", "gambler"):
        price_button(S, X + W / 2 - 116, by, "Katıl", 12)
    elif kind == "relic":
        S.inst("rune / button / secondary / normal", X + W / 2 - 84 - PAD, by - PAD, {0: "Ayrıl"})
    SCREENS.append(S)


def screen_pack_stage():
    """Pack opening (centre, hugs content): five revealed runes, keep up to two, keep / keep nothing."""
    n = 5
    W = 40 + n * 188 - 12
    S = Screen("rune / screen / paket açılışı", W + 40, 470)
    X, Y, H = 20, 44, 400
    S.art(panel_frame(X, Y, W, H, c=20, rim=12, depth=8, seed="pack"))
    S.inst("rune / panel / header-band", X + W / 2 - 192 - PAD, Y - 24 - PAD, {0: "Fırtına Paketi"})
    S.text(tx(X + W / 2, Y + 52, "5 içinden 2 seç", 16, TEXT_DIM, anchor="middle"))
    st = ["ice", "electric-selected", "stone", "fire-selected", "water"]
    for i in range(n):
        S.inst(f"rune / card / pack-pick / {st[i]}", X + 20 + i * 188 - PAD, Y + 59 - PAD)
    S.inst("rune / button / primary / normal", X + W / 2 - 184 - PAD, Y + H - 66 - PAD, {0: "2 tut"})
    S.inst("rune / button / secondary-wide / normal", X + W / 2 + 8 - PAD, Y + H - 66 - PAD)
    SCREENS.append(S)


def screen_structure():
    """Structure decision (Kadim Sunak) + receipt (Gizemli Mağara) — centre panels that hug content."""
    S = Screen("rune / screen / yapı kararı + makbuz", 1120, 570)
    X, Y, W, H = 20, 44, 520, 490
    S.art(panel_frame(X, Y, W, H, c=20, rim=12, depth=8, seed="altar-dec"))
    S.inst("rune / panel / header-band", X + W / 2 - 192 - PAD, Y - 24 - PAD, {0: "Kadim Sunak"})
    hx = X + W / 2
    S.art(_circle(hx, Y + 112, 74, GROOVE) + _circle(hx, Y + 112, 70, WELL) + glyph_ring(hx, Y + 112, 70, RUNE, size=11, op=0.8, w=3.2) +
          socket(hx - 48, Y + 64, 96, c=20, collar=7, seed="bless", depth=4) + item_light(hx, Y + 112, 40, None) + rune_cube(hx, Y + 114, 42, "fire", 3) + grade_beads(hx, Y + 159, 3, 1.5))
    S.text(tx(X + W / 2, Y + 214, "Bir rünü ×1,5 kutsa", 18, INK, "head", anchor="middle"))
    for i, (fm, g) in enumerate((("fire", 3), ("ice", 2), ("electric", 4))):
        x = X + W / 2 - 132 + i * 92
        S.art(socket(x, Y + 236, 80, collar=7, seed=f"sd{i}") + item_light(x + 40, Y + 276, 32, None) + rune_cube(x + 40, Y + 278, 34, fm, g) + grade_beads(x + 40, Y + 315, g, 1.3))
        if i == 0:
            S.art(select_ring(x + 3, Y + 239, 74, 74, 14))
    S.inst("rune / extra / curse", X + W / 2 - 210 - PAD, Y + 336 - PAD)
    S.inst("rune / button / primary / normal", X + 70 - PAD, Y + H - 58 - PAD, {0: "Onayla"})
    S.inst("rune / button / secondary / normal", X + W - 238 - PAD, Y + H - 58 - PAD, {0: "Vazgeç"})
    # receipt
    X2, W2, H2 = X + W + 40, 520, 360
    S.art(panel_frame(X2, Y, W2, H2, c=20, rim=12, depth=8, seed="cave-rec"))
    S.inst("rune / panel / header-band", X2 + W2 / 2 - 192 - PAD, Y - 24 - PAD, {0: "Gizemli Mağara II"})
    for i, (stt, cap, col) in enumerate((("claimed", "+40 mana", "#5BB4F5"), ("ready", "+2 mana taşı", "#C9A6FF"), ("locked", "Kapalı oda", TEXT_MUTED))):
        x = X2 + 46 + i * 150
        S.art(socket(x, Y + 84, 104, c=22, collar=8, tone="disabled" if stt == "locked" else "light", seed=f"room{i}", depth=4))
        cx_, cy_ = x + 52, Y + 136
        if stt == "claimed":
            S.art(mana_icon(cx_ - 22, cy_ - 24, 44) + P(oct_(x + 8, Y + 92, 88, 88, 18), WELL, ' fill-opacity="0.55"') +
                  block(x + 70, Y + 150, 26, 26, 6, "light", 2, seed="seal", speck=False, cracked=False, chip=False) +
                  uiglyph("check", x + 74, Y + 153, 18, CARVED, "#FFFFFF", shadow=False))
        elif stt == "ready":
            S.art(glow(cx_, cy_, 38, "#C9A6FF", 0.7, 0) + stone_icon(cx_ - 22, cy_ - 24, 44) + groove_ring(x + 6, Y + 90, 92, 92, 18))
        else:
            S.art(uiglyph("lock", cx_ - 14, cy_ - 16, 28, "#55515D", "#ADA8B2", shadow=False))
        S.text(tx(x + 52, Y + 222, cap, 15, col, anchor="middle"))
    S.inst("rune / button / primary-wide / normal", X2 + 20 - PAD, Y + H2 - 62 - PAD)
    S.inst("rune / button / secondary-wide / normal", X2 + W2 - 252 - PAD, Y + H2 - 62 - PAD, {0: "Ganimetle ayrıl"})
    SCREENS.append(S)


def screen_inspectors():
    """Bottom-left inspectors: enemy (portrait, health + shield, stats, statuses) and camp (state, waves, troops)."""
    S = Screen("rune / screen / sol alt · düşman + kamp denetçisi", 860, 320)
    X, Y, W, H = 20, 20, 380, 270
    S.art(panel_frame(X, Y, W, H, c=16, rim=10, depth=6, seed="enemy-insp"))
    S.inst("rune / slot / enemy-portrait / shielded", X + 18 - PAD, Y + 18 - PAD)
    S.text(tx(X + 118, Y + 48, "Kalkanlı", 22, INK, "head"))
    S.art(bar(X + 118, Y + 60, 240, 16, 0.72, "#E4505E") + bar(X + 118, Y + 82, 240, 12, 0.4, "#5AA8F0", segs=8))
    for i, (k_, v) in enumerate((("Zırh", "%20"), ("Hız", "1,4 karo/sn"), ("Kontrol direnci", "%10"))):
        yy = Y + 136 + i * 28
        S.text(tx(X + 22, yy, k_, 14, TEXT_DIM))
        S.text(tx(X + 200, yy, v, 15, INK, anchor="end"))
    for i, (g, colr, n) in enumerate((("hourglass", FAMILY["ice"], "×3"), ("speed1", FAMILY["fire"], "×1"))):
        x = X + 222 + i * 70
        S.art(socket(x, Y + 116, 52, c=11, collar=4, seed=f"st{i}", depth=2) + uiglyph(g, x + 14, Y + 130, 24, colr, GROOVE))
        b, t = count_badge(x + 30, Y + 154, n)
        S.art(b)
        for q in t:
            S.text(q)
    S.text(tx(X + 22, Y + 236, "Aktif durumlar", 14, TEXT_DIM))
    S.text(tx(X + W - 22, Y + 236, "soğuk · yanma", 14, INK, anchor="end"))
    # camp
    X2 = X + W + 40
    S.art(panel_frame(X2, Y, W, H, c=16, rim=10, depth=6, seed="camp-insp"))
    S.inst("rune / slot / enemy-portrait / boss", X2 + 18 - PAD, Y + 18 - PAD)
    S.text(tx(X2 + 118, Y + 48, "Düşman kampı 2", 20, INK, "head"))
    S.art(well(X2 + 116, Y + 58, 30, 24, 6, FIELD_LIT, None, depth=2) + uiglyph("arrow_r", X2 + 121, Y + 61, 18, "#F2C14E", GROOVE))  # state chip: sending
    S.inst("rune / resource / wave-pips", X2 + 118 - PAD, Y + 88 - PAD)
    for i, (k_, n, colr) in enumerate((("Asker", 6, INK), ("Koşucu", 4, INK), ("Kalkanlı", 2, "#5AA8F0"), ("Baş düşman", 1, "#B266FF"))):
        yy = Y + 146 + i * 28
        S.art(uiglyph("enemy", X2 + 22, yy - 15, 18, colr, GROOVE, w=2.8))
        S.text(tx(X2 + 50, yy, k_, 15, INK))
        S.text(tx(X2 + 200, yy, f"×{n}", 15, INK, anchor="end"))
    S.text(tx(X2 + W - 22, Y + 236, "Kalan dalga: 3", 14, TEXT_DIM, anchor="end"))
    SCREENS.append(S)


def screen_damage(report_only=False):
    """Live damage panel (bottom left) + the all-towers report (centre); report_only = just the centre report."""
    S = Screen("rune / screen / hasar paneli + tüm kuleler", 860 if report_only else 1260, 560)
    X, Y, W, H = 20, 196, 360, 330
    rows = [("hunter", "Avcı", 0.82, "2 410"), ("prism", "Prizma", 0.55, "1 620"), ("bell", "Çan", 0.31, "910"), ("trapper", "Tuzakçı", 0.12, "350")]
    if report_only:
        X, W = -20, 0
    else:
        S.art(panel_frame(X, Y, W, H, c=16, rim=10, depth=6, seed="dmg"))
        S.text(tx(X + 22, Y + 44, "Hasar · Bu Dalga", 20, INK, "head"))
        for i, (tid, nm, fr, v) in enumerate(rows):
            yy = Y + 66 + i * 46
            S.art(token_icon(tid, X + 18, yy, 36))
            S.text(tx(X + 64, yy + 15, nm, 15, INK))
            S.art(bar(X + 64, yy + 22, 200, 12, fr, "#F2C14E", segs=5))
            S.text(tx(X + W - 22, yy + 33, v, 15, INK, anchor="end"))
        S.inst("rune / button / secondary / normal", X + W / 2 - 84 - PAD, Y + H - 64 - PAD, {0: "Tüm kuleler"})
    # report
    X2, W2 = X + W + 40, 820
    rows2 = rows + [("rhythm", "Ritim", 0.08, "210"), ("current", "Akıntı", 0.05, "120")]
    H2 = 200 + 44 * len(rows2)
    Y2 = 44
    S.art(panel_frame(X2, Y2, W2, H2, c=20, rim=12, depth=8, seed="report"))
    S.inst("rune / panel / header-band", X2 + W2 / 2 - 192 - PAD, Y2 - 24 - PAD, {0: "Kulelerin Hasarı"})
    close_on_rim(S, X2, Y2, W2)
    S.art(well(X2 + 30, Y2 + 52, 600, 44, 8, WELL, None, depth=2))
    for i, (lab, on) in enumerate((("Bu dalga", True), ("Koşu boyunca", False), ("Önceki haritalar", False))):
        sx = X2 + 34 + i * 198
        if on:
            S.art(block(sx, Y2 + 56, 194, 32, 6, "light", 3, seed="rseg", cracked=False, speck_k=0.4))
        S.text(tx(sx + 97, Y2 + 78, lab, 15, CARVED if on else TEXT_DIM, "head", anchor="middle"))
    S.art(block(X2 + 30, Y2 + 116, W2 - 60, 34, 6, "dark", 3, seed="rh", speck_k=0.3, cracked=False))
    for lab, x_, an in (("Kule", 16, "start"), ("Pay", 560, "end"), ("Öldürme", 680, "end"), ("Hasar", W2 - 80, "end")):
        S.text(tx(X2 + 30 + x_, Y2 + 139, lab, 14, TEXT_DIM, "head", anchor=an))
    for i, (tid, nm, fr, v) in enumerate(rows2):
        yy = Y2 + 160 + i * 44
        S.art(P(f"M{X2 + 30} {yy} h{W2 - 60} v44 h{-W2 + 60} Z", FIELD if i % 2 == 0 else FIELD_ALT))
        S.art(rarity_token(tid, X2 + 59, yy + 22, 32))
        S.text(tx(X2 + 86, yy + 28, nm, 15, INK, "head"))
        S.art(bar(X2 + 290, yy + 13, 220, 18, fr, "#F2C14E", segs=5))
        S.text(tx(X2 + 30 + 560, yy + 28, f"%{round(fr * 40)}", 14, TEXT_DIM, anchor="end"))
        S.text(tx(X2 + 30 + 680, yy + 28, str(12 - i * 2), 15, INK, anchor="end"))
        S.text(tx(X2 + W2 - 50, yy + 28, v, 15, INK, anchor="end"))
    SCREENS.append(S)


def screen_menu_settings():
    """Pause menu (with autosaves) + settings — centre panels that hug content, no screen dim."""
    S = Screen("rune / screen / menü + ayarlar", 1140, 720)
    X, Y, W, H = 20, 44, 420, 572
    S.art(panel_frame(X, Y, W, H, c=20, rim=12, depth=8, seed="menu"))
    S.inst("rune / panel / header-band", X + W / 2 - 192 - PAD, Y - 24 - PAD, {0: "Duraklatıldı"})
    for i, lab in enumerate(("Devam et", "Oyunu kaydet", "Oyunu yükle", "Ayarlar")):
        S.inst("rune / button / primary / normal" if i == 0 else "rune / button / secondary / normal", X + W / 2 - 84 - PAD, Y + 50 + i * 58 - PAD, {0: lab})
    S.inst("rune / panel / section-head", X + 12 - PAD, Y + 290 - PAD, {0: "Otomatik kayıtlar"})
    for i, (m, w) in enumerate(((2, 7), (2, 6), (2, 5))):
        yy = Y + 344 + i * 52
        S.art(well(X + 24, yy, W - 48, 44, 8, FIELD_LIT if i == 0 else FIELD, None, depth=2))
        S.art(uiglyph("hourglass", X + 36, yy + 11, 20, TEXT_DIM, GROOVE))
        S.text(tx(X + 66, yy + 28, f"Harita {m} · Dalga {w}", 15, INK))
        S.art(block(X + W - 104, yy + 7, 68, 28, 6, "light", 3, seed="ld", cracked=False, speck_k=0.4))
        S.text(tx(X + W - 70, yy + 25, "Yükle", 13, CARVED, "head", anchor="middle"))
    S.inst("rune / button / danger / normal", X + W / 2 - 84 - PAD, Y + H - 64 - PAD, {0: "Çıkış"})
    # settings
    X2, W2 = X + W + 40, 620
    rows = [("Dil", "dd", "Türkçe"), ("Tam ekran", "on", ""), ("Grafik kalitesi", "dd", "Yüksek"), ("FPS sınırı", "dd", "144"),
            ("Kamera hızı", "slider", ""), ("Kenardan kaydırma", "on", ""), ("Kamera efektleri", "on", ""),
            ("Hasar sayıları", "off", ""), ("FPS'i göster", "off", ""), ("Otomatik kayıt", "dd", "3 kayıt"), ("Geliştirici Modu", "off", "")]
    H2 = 90 + len(rows) * 46 + 80
    S.art(panel_frame(X2, Y, W2, H2, c=20, rim=12, depth=8, seed="settings"))
    S.inst("rune / panel / header-band", X2 + W2 / 2 - 192 - PAD, Y - 24 - PAD, {0: "Ayarlar"})
    close_on_rim(S, X2, Y, W2)
    for i, (lab, kind, val) in enumerate(rows):
        yy = Y + 60 + i * 46
        S.art(P(f"M{X2 + 24} {yy} h{W2 - 48} v42 h{-W2 + 48} Z", FIELD if i % 2 == 0 else FIELD_ALT))
        S.text(tx(X2 + 40, yy + 27, lab, 16, INK))
        rx = X2 + W2 - 40
        if kind == "dd":
            S.art(block(rx - 200, yy + 5, 200, 32, 6, "light", 3, seed="dds", cracked=False, speck_k=0.4))
            S.art(f'<g transform="rotate(90 {rx - 20} {yy + 20})">{uiglyph("speed1", rx - 30, yy + 10, 20, CARVED, "#F4F1F5", shadow=False)}</g>')
            S.text(tx(rx - 188, yy + 27, val, 15, CARVED))
        elif kind == "slider":
            S.art(well(rx - 200, yy + 13, 200, 16, 5, WELL, None, depth=2) + P(f"M{rx - 197} {yy + 17} h120 v8 h-120 Z", "#2C7482") +
                  P(f"M{rx - 197} {yy + 17} h120 v3 h-120 Z", RUNE) + block(rx - 86, yy + 8, 20, 24, 5, "light", 3, seed="sl", speck=False, cracked=False))
        else:
            on = kind == "on"
            S.art(well(rx - 60, yy + 6, 60, 30, 8, WELL, None, depth=2) + (P(oct_(rx - 56, yy + 12, 52, 20, 5), "#2C7482") if on else "") +
                  block(rx - (30 if on else 56), yy + 8, 26, 22, 6, "light", 3, seed="tg", speck=False, cracked=False))
    S.inst("rune / button / primary / normal", X2 + W2 / 2 - 84 - PAD, Y + H2 - 66 - PAD, {0: "Kaydet"})
    SCREENS.append(S)


def screen_banners():
    """Wave banner, wave cleared (+reward toast), castle fell — the moments, top centre."""
    S = Screen("rune / screen / dalga anları + dünya üstü", 560, 600)
    S.inst("rune / resource / bar / overhead-hp", 70 - PAD, 480 - PAD)
    S.text(tx(110, 474, "20 / 20", 13, INK, anchor="middle"))
    S.inst("rune / resource / plaque / castle", 200 - PAD, 470 - PAD)
    for i, st in enumerate(("incoming", "cleared", "castle-fell")):
        S.inst(f"rune / extra / banner / {st}", 50 - PAD, 20 + i * 110 - PAD)
    S.inst("rune / extra / toast / success", 70 - PAD, 360 - PAD, {0: "+40 mana"})
    SCREENS.append(S)


# ================================================================ 15. HUD layout v3 (ROUND_6, user 2026-11-20 review: "very
# amateurish, looks like AI slop"). Every HUD board is 1920×1080 with each part at its real game position and ONE size
# scale (SC): one shared top edge + one text baseline for the top bar, a full-height right panel, runes + towers +
# artifacts together in the inventory, a nested craft tree (host → grafts → the grafts' own grafts), and the carved
# rune vocabulary (rim inscriptions, rune-socket section heads, rune-ended lintels) on every panel.
SC = dict(top=16, edge=24, bar_h=44, bar_d=6, bar_gap=10, rp_x=1424, rp_w=472, rim=12, pad=11, cell=48, cgap=6,
          sock_s=48, sock_m=64, sock_l=96, btn_h=40, btn_d=5, btn_w=168, btn_wide=232, icon_btn=44, bl_w=440, bl_h=336,
          sec_h=22, sec_gap=16, card_w=100, card_h=150, t_cap=13, t_body=15, t_head=17, t_title=22, t_num=28,
          centre_x=712, centre_lintel_y=120)
TOP = SC["top"]
BAR_BOT = TOP + SC["bar_h"]                        # 60  — bottom of every top face (depth below to 66)
BASE = TOP + SC["bar_h"] / 2 + 6                   # 44  — the ONE text baseline of the top bar
PANEL_TOP = BAR_BOT + SC["bar_d"] + SC["bar_gap"]  # 76
RP_X, RP_W = SC["rp_x"], SC["rp_w"]
RP_H = 1080 - SC["edge"] - PANEL_TOP - 8           # face 972 + 8 depth → bottom edge 1056 (= 1080 − 24)
RP_IX = RP_X + SC["rim"] + SC["pad"]               # 1447
RP_IW = RP_W - 2 * (SC["rim"] + SC["pad"])         # 426 = 8 × 48 + 7 × 6
RP_IY = PANEL_TOP + SC["rim"] + 12                 # 100 — first content line
RP_BOT = PANEL_TOP + RP_H - SC["rim"] - 12         # 1024 — content ends above this
BL_X, BL_Y = SC["edge"], 1080 - SC["edge"] - 8 - SC["bl_h"]
STEP = SC["cell"] + SC["cgap"]                     # 54
CARD_STEP = (RP_IW - 4 * SC["card_w"]) / 3 + SC["card_w"]


def embed(S, other, dx, dy):
    """Place another Screen's elements into S, shifted by (dx, dy)."""
    for e in other.els:
        if e["k"] == "art":
            S.els.append(dict(k="art", svg=f'<g transform="translate({f(dx)} {f(dy)})">{e["svg"]}</g>'))
        elif e["k"] == "inst":
            S.els.append(dict(e, x=e["x"] + dx, y=e["y"] + dy))
        else:
            S.els.append(dict(k="text", t=dict(e["t"], x=e["t"]["x"] + dx, y=e["t"]["y"] + dy)))


def put(S, bt, dx=0, dy=0):
    """Add (body, texts) to a screen."""
    b, t = bt
    S.art(b if not (dx or dy) else f'<g transform="translate({f(dx)} {f(dy)})">{b}</g>')
    for q in t:
        S.text(dict(q, x=q["x"] + dx, y=q["y"] + dy))


def cinzel_w(s, size):
    """Rough advance of Cinzel 800 capitals (for laying carved rules after a title)."""
    return len(s) * size * 0.69


def section_head(x, y, w, title, count=None, sigil="prism"):
    """Carved section head (ROUND_6): a dark rune socket holding the section's stave in rune light, the Cinzel 17 title,
    a carved rule (groove + lit lip) ending in a small rune gem, the count (13) on the right. 22 px tall."""
    body = well(x, y, 22, 22, 6, WELL, None, depth=2) + carved_rune(sigil, x + 3.5, y + 3, 15, RUNE, lip=GROOVE, lip_op=0.9, w=3.0)
    texts = [tx(x + 30, y + 17, title, SC["t_head"], INK, "head")]
    r0 = x + 30 + cinzel_w(tr_upper(title), SC["t_head"]) + 10
    r1 = x + w - (len(count) * 8 + 14 if count else 0)
    if r1 - r0 > 20:
        body += L(f"M{f(r0)} {f(y + 11)} H{f(r1 - 10)}", GROOVE, 2) + L(f"M{f(r0)} {f(y + 13)} H{f(r1 - 10)}", "#4A4655", 1)
        body += P(f"M{f(r1 - 4)} {f(y + 7)} L{f(r1)} {f(y + 11.5)} L{f(r1 - 4)} {f(y + 16)} L{f(r1 - 8)} {f(y + 11.5)} Z", "#4A4655")
    if count:
        texts.append(tx(x + w, y + 17, count, SC["t_cap"], TEXT_DIM, anchor="end"))
    return body, texts


def section(S, x, y, w, title, count=None, sigil="prism"):
    put(S, section_head(x, y, w, title, count, sigil))


def cell(x, y, kind, fam=None, g=1, tid=None, sel=False, art=None, rar=None):
    """The one inventory cell (48), ROUND 7: rune = neutral light + cube + GRADE beads; tower body = RARITY light (the
    body's data rarity) + token + grade beads; artifact = rarity light + relic (artifacts have no grade); empty = a faint
    carved diamond; locked = sealed grey stone."""
    s = SC["cell"]
    tone = "disabled" if kind == "locked" else "light"
    out = socket(x, y, s, c=11, collar=4, tone=tone, seed=f"c{kind}{x % 97}{y % 89}", depth=3)
    cx, cy = x + s / 2, y + s / 2
    if kind == "rune":
        out += item_light(cx, cy, 19, None) + rune_cube(cx, cy + 1, 20, fam, g) + grade_beads(cx, y + s - 1, g, 0.95)
    elif kind == "tower":
        out += rarity_token(tid, cx, cy - 2, 27, rar) + grade_beads(cx, y + s - 1, g, 0.95)
    elif kind == "artifact":
        out += item_light(cx, cy, 21, rar) + uiglyph(art or "relic", cx - 11, cy - 11, 22, "#F2C14E", GROOVE)
    elif kind == "locked":
        out += uiglyph("lock", cx - 8, cy - 9, 16, "#6E6974", "#ADA8B2", shadow=False)
    else:
        out += P(f"M{f(cx)} {f(cy - 3)} L{f(cx + 3)} {f(cy)} L{f(cx)} {f(cy + 3)} L{f(cx - 3)} {f(cy)} Z", "#3A3742")
    if sel:
        out += select_ring(x + 2, y + 2, s - 4, s - 4, 9)
    return out


def rp_frame(S, lit=2):
    """The full-height right panel at its real game position: light-stone rim inscribed with carved staves (the
    centre `lit` staves glow with rune light = this is the active panel), lit keystones, dark field."""
    S.art(panel_frame(RP_X, PANEL_TOP, RP_W, RP_H, c=20, rim=SC["rim"], depth=8, seed="rp", moss_k=1.5,
                      gems_lit=True, frieze=True, frieze_lit=lit))


# ---------------------------------------------------------------- top bar (one top edge, one baseline)
def top_plaque(x, w, seed):
    """Top plaque body: light-stone rim (6) around a dark well; face 44 + depth 6 like every top element."""
    return panel_frame(x, TOP, w, SC["bar_h"], c=10, rim=6, depth=SC["bar_d"], seed=seed, moss_k=0.8, gems=False, frieze=False)


def top_tab(x, w, glyph, label, key, on, y=None, tone=None):
    TOP = SC["top"] if y is None else y
    BASE = TOP + SC["bar_h"] / 2 + 6
    tone = tone or ("light" if on else "dark")
    body = block(x, TOP, w, SC["bar_h"], 8, tone, SC["bar_d"], seed="tab" + label, avoid=[(x + 8, TOP + 6, w - 16, 32)], speck_k=0.5)
    ink = T(tone)["ink"]
    body += uiglyph(glyph, x + 14, TOP + 11, 22, ink, "#FFFFFF" if on else GROOVE, shadow=not on)
    body += block(x + w - 36, TOP + 12, 22, 20, 4, "dark" if on else "light", 2, seed="key", speck=False, cracked=False, chip=False)
    if on:      # the open page: a glowing rune sill along the whole bottom inner bevel
        sy = TOP + SC['bar_h'] - 5
        body += L(f"M{x + 10} {sy} H{x + w - 10}", GROOVE, 7) + L(f"M{x + 11} {sy} H{x + w - 11}", RUNE, 3.5) + \
            L(f"M{x + 11} {sy} H{x + w - 11}", RUNE, 9, ' stroke-opacity="0.18"')
    texts = [tx(x + 46, BASE, label, SC["t_head"], ink, "head"),
             tx(x + w - 25, BASE - 1, key, SC["t_cap"], INK if on else CARVED, anchor="middle")]
    return body, texts


def speed_key(x, y, glyph, on=False):
    return block(x, y, 34, 26, 6, "gold" if on else "dark", 2, seed="sk" + glyph, speck=False, cracked=False) + \
        uiglyph(glyph, x + 8, y + 4, 18, CARVED if on else INK, "#FFFFFF" if on else GROOVE, shadow=not on)


def topbar(S, tab="craft", wave_text="Harita 1 · Dalga 3", start=True):
    """All top elements share the top edge y 16, the face bottom y 60, the depth to y 66 and the text baseline y 44."""
    # resources (top left): one row — mana + income | carved stave | mana stone
    S.art(top_plaque(SC["edge"], 256, "res-plq"))
    S.art(mana_icon(40, TOP + 11, 22) + stone_icon(198, TOP + 11, 22))
    S.text(tx(68, BASE, "1 240", SC["t_head"], INK))
    S.text(tx(120, BASE, "+2,0/sn", SC["t_cap"], GOOD))
    S.art(P(f"M180 {TOP + 8} h3 v28 h-3 Z", GROOVE) + P(f"M183 {TOP + 8} h1.5 v28 h-1.5 Z", "#4A4655"))
    S.text(tx(226, BASE, "35", SC["t_head"], INK))
    # wave plaque (screen centre): wave + enemies + speed keys set into the same well
    wx, ww = 960 - 260, 520
    S.art(top_plaque(wx, ww, "wave-plq"))
    S.art(uiglyph("wave", wx + 16, TOP + 11, 22, "#F2C14E", GROOVE, w=2.6))
    S.text(tx(wx + 48, BASE, wave_text, SC["t_head"], INK, "head"))
    S.art(uiglyph("enemy", wx + 278, TOP + 13, 18, "#F06A5A", GROOVE, w=2.6))
    S.text(tx(wx + 302, BASE, "12", SC["t_head"], INK))
    for i, g in enumerate(("pause", "speed1", "speed2", "speed3")):
        S.art(speed_key(wx + ww - 10 - 148 + i * 38, TOP + 8, g, on=g == "speed1"))
    if start:
        S.inst("rune / button / primary / normal", 960 - 84 - PAD, PANEL_TOP - PAD, {0: "Dalgayı başlat"})
    # tabs + menu above the right panel: 206 + 8 + 206 + 8 + 44 = 472 = the panel width
    put(S, top_tab(RP_X, 206, "craft", "Zanaat", "C", tab == "craft"))
    put(S, top_tab(RP_X + 214, 206, "merchant", "Tüccar", "M", tab == "merchant"))
    mx = RP_X + RP_W - 44
    S.art(block(mx, TOP, 44, SC["bar_h"], 8, "light", SC["bar_d"], seed="menu", speck_k=0.5, cracked=False) +
          uiglyph("menu", mx + 11, TOP + 11, 22, CARVED, "#FFFFFF", shadow=False))


# ---------------------------------------------------------------- craft: nested rune circles
NEST = [(-90, "Kıvılcım", ("water", 2, [("ice", 1), ("poison", 2)])),
        (0, "Yanma", ("electric", 3, [("stone", 1), None])),
        (90, "Ateş İzi", "ready"),
        (180, None, "locked")]


def label_plate(cx, y, s):
    """Small carved plate behind a 13 px label so it reads over any ring."""
    w = len(s) * 7.6 + 16
    return (well(cx - w / 2, y, w, 19, 5, FIELD_LIT, None, depth=1),
            [tx(cx, y + 14.5, s, SC["t_cap"], TEXT_DIM, anchor="middle")])


def nested_tree(cx, cy, host=("fire", 4), slots=NEST, R=120, empty=False, labels=True, sel=None):
    """Craft centre (ROUND_6 point 5): the host rune in the middle of a carved ritual ring; each ability socket sits ON
    the ring as its own rune circle; a socketed graft shows its rune inside that circle and ITS grafts as small circles
    branching outward (one more level) — a shallow nested tree, the in-game table's best idea in the kit's stone."""
    out, texts = [], []
    hf, hg = host
    # ritual ring: a carved band (dark well) with runes cut in rune light, an inner groove circle with 8 rune dots
    out += [_circle(cx, cy, R + 10, GROOVE), _circle(cx, cy, R + 8, WELL), _circle(cx, cy, R - 8, GROOVE), _circle(cx, cy, R - 10, FIELD)]
    out.append(glyph_ring(cx, cy, R, RUNE, size=12, op=0.8 if not empty else 0.45, w=3.2))
    out.append(_circle(cx, cy, 56, "none", GROOVE, 5) + _circle(cx, cy, 56, "none", "#4A4655", 2.5))
    for i in range(8):
        a = math.radians(i * 45 + 22.5)
        px, py = cx + 56 * math.cos(a), cy + 56 * math.sin(a)
        out.append(P(f"M{f(px)} {f(py - 3.5)} L{f(px + 3.5)} {f(py)} L{f(px)} {f(py + 3.5)} L{f(px - 3.5)} {f(py)} Z", RUNE if not empty else "#3E6A72"))
    # grooves host → slot (under everything)
    for a, name, st in slots:
        ar = math.radians(a)
        col = FAMILY[st[0]] if isinstance(st, tuple) else (RUNE if st == "ready" else "#4A4655")
        x1, y1 = cx + 44 * math.cos(ar), cy + 44 * math.sin(ar)
        x2, y2 = cx + (R - 36) * math.cos(ar), cy + (R - 36) * math.sin(ar)
        if not empty:
            out.append(L(f"M{f(x1)} {f(y1)} L{f(x2)} {f(y2)}", GROOVE, 7) + L(f"M{f(x1)} {f(y1)} L{f(x2)} {f(y2)}", col, 2.4))
    # host socket (96 L slot scaled to 84 to clear the labels)
    hs = 84
    out.append(socket(cx - hs / 2, cy - hs / 2, hs, c=18, collar=7, seed="host", depth=4))
    if empty:
        out.append(groove_ring(cx - hs / 2 + 7, cy - hs / 2 + 7, hs - 14, hs - 14, 13))
        out.append(uiglyph("plus", cx - 11, cy - 11, 22, RUNE, GROOVE))
        return "".join(out), texts
    out.append(item_light(cx, cy, 36, None) + rune_cube(cx, cy + 1, 38, hf, hg) + grade_beads(cx, cy + hs / 2 - 1, hg, 1.3))
    b, t = grade_badge(cx - hs / 2 + 2, cy + hs / 2 - 22, hg)
    out.append(b)
    texts += t
    for a, name, st in slots:
        ar = math.radians(a)
        sx, sy = cx + R * math.cos(ar), cy + R * math.sin(ar)
        if isinstance(st, tuple):
            fam, g, kids = st
            # the graft's own orbit: a carved arc (outer half) on which its grafts sit — nested rune circles
            a0, a1 = ar - math.radians(70 if kids else 0), ar + math.radians(70 if kids else 0)
            arc = (f"M{f(sx + 60 * math.cos(a0))} {f(sy + 60 * math.sin(a0))} "
                   f"A60 60 0 0 1 {f(sx + 60 * math.cos(a1))} {f(sy + 60 * math.sin(a1))}")
            out.append(L(arc, GROOVE, 9) + L(arc, WELL, 5) + L(arc, FAMILY[fam], 2, ' stroke-opacity="0.55"'))
            for j, kid in enumerate(kids):
                a2 = ar + math.radians(-42 if j == 0 else 42)
                gx, gy = sx + 60 * math.cos(a2), sy + 60 * math.sin(a2)
                kc = FAMILY[kid[0]] if kid else "#4A4655"
                ex, ey = sx + 38 * math.cos(a2), sy + 38 * math.sin(a2)
                out.append(L(f"M{f(ex)} {f(ey)} L{f(gx)} {f(gy)}", GROOVE, 5) + L(f"M{f(ex)} {f(ey)} L{f(gx)} {f(gy)}", kc, 1.8))
                out.append(P(oct_(gx - 20, gy - 20, 40, 40, 11), GROOVE) + P(oct_(gx - 18, gy - 18, 36, 36, 10), FIELD_LIT) +
                           f'<path d="{oct_(gx - 16.5, gy - 16.5, 33, 33, 9)}" fill="none" stroke="#7A8298" stroke-width="2.5"/>')
                if kid:
                    out.append(socket(gx - 13, gy - 13, 26, c=7, collar=3, seed="n2", depth=1) + rune_cube(gx, gy + 1, 13, kid[0], kid[1]))
                else:
                    out.append(uiglyph("plus", gx - 7, gy - 7, 14, "#6E6A78", GROOVE, shadow=False))
            out.append(P(oct_(sx - 38, sy - 38, 76, 76, 22), GROOVE) + P(oct_(sx - 36, sy - 36, 72, 72, 21), FIELD_LIT))
            for i in range(6):
                aa = math.radians(i * 60 + 30)
                px, py = sx + 31 * math.cos(aa), sy + 31 * math.sin(aa)
                out.append(P(f"M{f(px)} {f(py - 2.8)} L{f(px + 2.8)} {f(py)} L{f(px)} {f(py + 2.8)} L{f(px - 2.8)} {f(py)} Z", FAMILY[fam]))
            out.append(socket(sx - 23, sy - 23, 46, c=11, collar=4, seed="sat", depth=2) + item_light(sx, sy, 18, None) + rune_cube(sx, sy, 21, fam, g) + grade_beads(sx, sy + 22, g, 0.8))
        elif st == "ready":
            out.append(P(oct_(sx - 38, sy - 38, 76, 76, 22), GROOVE) + P(oct_(sx - 36, sy - 36, 72, 72, 21), FIELD_LIT))
            out.append(socket(sx - 23, sy - 23, 46, c=11, collar=4, seed="rdy", depth=2) + groove_ring(sx - 19, sy - 19, 38, 38, 9))
            out.append(uiglyph("plus", sx - 9, sy - 9, 18, RUNE, GROOVE))
        else:   # locked: unlocks at G5
            out.append(P(oct_(sx - 30, sy - 30, 60, 60, 17), GROOVE) + P(oct_(sx - 28, sy - 28, 56, 56, 16), FIELD_ALT))
            out.append(socket(sx - 21, sy - 21, 42, c=10, collar=4, tone="disabled", seed="lck", depth=2) +
                       uiglyph("lock", sx - 9, sy - 10, 18, "#55515D", "#ADA8B2", shadow=False))
            if labels:     # unlock condition (not an item grade): small carved figure, bone ink (round 7: no grade colour)
                texts.append(tx(sx - 36, sy + 5, "G5", SC["t_cap"], TEXT_DIM, "head", anchor="end"))
        if sel is not None and slots.index((a, name, st)) == sel:
            out.append(select_ring(sx - 34, sy - 34, 68, 68, 19))
        if name and labels:
            ly = sy + 44 if a == 0 else (sy - 44 - 19 if a == 90 else sy + 42)
            b, t = label_plate(sx - (10 if a == 0 else 0), ly, name)
            out.append(b)
            texts += t
    return "".join(out), texts


RUNE_INV = (["fire", "water", "electric", "poison", "ice", "stone", "fire", "meteor", "blood", "light", "golem", "hive",
             "mana", "volcano", "fire", "ice", "electric", "water"],
            [3, 2, 4, 1, 2, 1, 5, 3, 2, 1, 2, 3, 1, 4, 2, 2, 1, 3])


BAG_H = {"rune": 30 + 3 * STEP - 6, "tower": 30 + 2 * STEP - 6, "artifact": 30 + 2 * STEP - 6}


def bag_section(S, y, kind, sel=None, title=None):
    """One inventory section of the bag (the same cells everywhere): runes 24 (3 × 8), tower bodies 16 (2 × 8),
    artifacts 16 (2 × 8). Returns the y under its last row."""
    if kind == "rune":
        fams, grades = RUNE_INV
        section(S, RP_IX, y, RP_IW, title or "Rünler", "18 / 24", "prism")
        for i in range(24):
            r, c_ = divmod(i, 8)
            x, yy = RP_IX + c_ * STEP, y + 30 + r * STEP
            S.art(cell(x, yy, "rune", fams[i], grades[i], sel=i == sel) if i < 18 else cell(x, yy, "empty"))
    elif kind == "tower":
        section(S, RP_IX, y, RP_IW, title or "Kuleler", "5 / 16", "sentinel")
        towers = ["sentinel", "harvest", "prism", "bell", "rhythm"]
        for i in range(16):
            r, c_ = divmod(i, 8)
            x, yy = RP_IX + c_ * STEP, y + 30 + r * STEP
            S.art(cell(x, yy, "tower", tid=towers[i], g=[3, 2, 4, 1, 2][i % 5]) if i < 5 else (cell(x, yy, "empty") if i < 10 else cell(x, yy, "locked")))
    else:
        section(S, RP_IX, y, RP_IW, title or "Eserler", "2 / 16", "harvest")
        arts = ["relic", "star"]
        for i in range(16):
            r, c_ = divmod(i, 8)
            x, yy = RP_IX + c_ * STEP, y + 30 + r * STEP
            S.art(cell(x, yy, "artifact", art=arts[i], g=[2, 4][i % 2], rar=["rare", "legendary"][i % 2]) if i < 2 else (cell(x, yy, "empty") if i < 8 else cell(x, yy, "locked")))
    return y + BAG_H[kind]


def inventory(S, y, sel=6):
    """Runes (24) + tower bodies (16) + artifacts (16) together, the game's order (ui/hud_pages + hud_armory)."""
    y = bag_section(S, y, "rune", sel) + SC["sec_gap"]
    y = bag_section(S, y, "tower") + SC["sec_gap"]
    return bag_section(S, y, "artifact")


def price_button(S, x, y, label, n, icon=None, tone="gold"):
    """232 × 40 gold action block with its price in an inset well (icon + number) — Üret, Katıl."""
    icon = icon or stone_icon
    S.art(block(x, y, 232, SC["btn_h"], 8, tone, SC["btn_d"], seed="btn-price-" + label, speck_k=0.6, avoid=[(x + 14, y + 6, 204, 28)]) +
          well(x + 140, y + 7, 80, 26, 6, "#5A3A10" if tone == "gold" else "#67626D", None, depth=2) + icon(x + 146, y + 10, 18))
    S.text(tx(x + 72, y + 25.5, label, SC["t_body"], T(tone)["ink"], "head", anchor="middle"))
    S.text(tx(x + 212, y + 25.5, str(n), SC["t_body"], "#FFE9A8" if tone == "gold" else "#3A3640", anchor="end"))


def rp_craft(S, empty=False):
    rp_frame(S)
    cx, cy = RP_X + RP_W / 2, RP_IY + 198
    put(S, nested_tree(cx, cy, empty=empty))
    by = cy + 170
    tone = "disabled" if empty else "gold"
    S.art(block(RP_IX, by, 232, SC["btn_h"], 8, tone, SC["btn_d"], seed="btn-primary-wide", speck_k=0.6, avoid=[(RP_IX + 14, by + 6, 204, 28)]) +
          well(RP_IX + 128, by + 7, 92, 26, 6, "#5A3A10" if not empty else "#67626D", None, depth=2) + mana_icon(RP_IX + 134, by + 10, 18))
    S.text(tx(RP_IX + 66, by + 25.5, "Üret", SC["t_body"], T(tone)["ink"], "head", anchor="middle"))
    S.text(tx(RP_IX + 212, by + 25.5, "730", SC["t_body"], "#FFE9A8" if not empty else "#3A3640", anchor="end"))
    S.inst("rune / button / secondary / normal", RP_IX + RP_IW - 168 - PAD, by - PAD, {0: "İptal"})
    end = inventory(S, by + 45 + SC["sec_gap"], sel=None if empty else 6)
    assert end <= RP_BOT, (end, RP_BOT)


# ---------------------------------------------------------------- merchants (right panel)
def card_s(x, y, icon_svg, name, price, ok=True, rarity="rare", mode="B", cur="mana", st="normal"):
    """Small merchant offer (100×150) for the right panel grid (ROUND 7): socket 64 with the item's light (rarity colour,
    neutral for runes) and its grade beads on the socket collar, a rarity keystone in the top rim, name 13, price."""
    w, h = SC["card_w"], SC["card_h"]
    out = panel_frame(x, y, w, h, c=10, rim=5, depth=4, seed="cs", mossy=False, gems=False, frieze=False,
                      tone={"hover": hover("light"), "sold": "disabled"}.get(st, "light"))
    out += icon_svg
    assert cinzel_w(tr_upper(name), SC["t_cap"]) <= w - 16, ("offer name touches the card rim", name)
    texts = [tx(x + w / 2, y + 95, name, SC["t_cap"], INK, "head", anchor="middle")]
    out += rarity_keystone(x + w / 2, y + 3, rarity, 0.8)
    if st == "sold":      # the price plaque itself becomes the SATILDI plate; the icon dims
        out += P(oct_(x + 18, y + 10, 64, 64, 14), WELL, ' fill-opacity="0.6"')
        out += block(x + 10, y + 123, 80, 22, 5, "dark", 3, seed="sold", cracked=False, speck=False)
        texts.append(tx(x + w / 2, y + 139, "Satıldı", SC["t_cap"], TEXT_DIM, "head", anchor="middle"))
    else:
        tone = "gold" if ok else POOR
        out += block(x + 10, y + 123, 80, 22, 5, tone, 3, seed="pp", speck=False, cracked=False)
        out += (mana_icon if cur == "mana" else stone_icon)(x + 15, y + 125, 18)
        texts.append(tx(x + 58, y + 139, str(price), SC["t_body"], T(tone)["ink"], anchor="middle"))
    if st == "selected":
        out += select_ring(x + 3, y + 3, w - 6, h - 6, 8)
    return out, texts


def _sock64(x, y, inner, tone="light"):
    return socket(x + 18, y + 10, 64, c=14, collar=5, tone=tone, seed="s64", depth=3) + inner


MERCHANTS = {
    "rune": ("Rün Taciri", "Katıl"), "tower": ("Kule Mimarı", "Katıl"), "relic": ("Eser Sahafı", "Ayrıl"),
    "gambler": ("Kumarbaz", "Katıl"), "castle": ("Kale Tüccarı", "Ayrıl")}


def offer_grid(S, y, offers):
    """offers: [(inner_svg_fn(x, yy), name, price, ok, rarity, cur, st)] in rows of 4; returns the next y."""
    for i, (fn, nm, pr, ok, rar, cur, st) in enumerate(offers):
        r, c_ = divmod(i, 4)
        x, yy = RP_IX + c_ * CARD_STEP, y + r * (SC["card_h"] + 12)
        put(S, card_s(x, yy, _sock64(x, yy, item_light(x + 50, yy + 42, 27, rar) + fn(x, yy)), nm, pr, ok, rar, cur=cur, st=st))
    rows = (len(offers) + 3) // 4
    return y + rows * (SC["card_h"] + 12) - 12


def _rune_in(fm, g):
    return lambda x, yy: rune_cube(x + 50, yy + 43, 28, fm, g) + grade_beads(x + 50, yy + 73, g, 1.3)


def _token_in(tid, g):
    return lambda x, yy: rarity_token(tid, x + 50, yy + 41, 40) + grade_beads(x + 50, yy + 73, g, 1.3)


def _pouch_in(rar, sz=40):
    return lambda x, yy: pouch(x + 50 - sz / 2, yy + 42 - sz * 0.62, sz, rar)


def _glyph_in(g, col="#F2C14E"):
    return lambda x, yy: uiglyph(g, x + 34, yy + 26, 32, col, GROOVE)


def _die_in(faces=(1, 2, 3)):
    return lambda x, yy: die_iso(x + 50, yy + 44, 40, faces)


def rp_merchant(S, kind="rune"):
    rp_frame(S)
    title, action = MERCHANTS[kind]
    y = RP_IY
    S.inst("rune / button / icon-prev / normal", RP_IX - PAD, y - PAD)
    S.inst("rune / button / icon-next / normal", RP_IX + RP_IW - 44 - PAD, y - PAD)
    cx = RP_X + RP_W / 2
    S.art(well(RP_IX + 52, y, RP_IW - 104, 44, 10, FIELD_LIT, None, depth=2))
    S.text(tx(cx, y + 30, title, SC["t_title"], INK, "head", anchor="middle"))
    if kind != "castle":
        for i in range(3):
            S.art(block(RP_IX + 64 + i * 14, y + 16, 10, 10, 2, "gold" if i < 2 else "dark", 2, seed=f"lv{i}", speck=False, cracked=False, chip=False))
        tx0 = RP_IX + RP_IW - 44 - 12 - 48
        S.art(uiglyph("hourglass", tx0 + 4, y + 13, 18, INK, GROOVE))
        S.text(tx(tx0 + 36, y + 30, "3", SC["t_body"], INK, anchor="middle"))
    y += 64
    if kind == "rune":
        section(S, RP_IX, y, RP_IW, "Rünler", sigil="prism")
        y = offer_grid(S, y + 32, [
            (_rune_in("ice", 2), "Buz", 140, True, None, "mana", "normal"),
            (_rune_in("electric", 3), "Elektrik", 220, True, None, "mana", "hover"),
            (_rune_in("stone", 1), "Taş", 60, True, None, "mana", "normal"),
            (_rune_in("fire", 4), "Ateş", 1400, False, None, "mana", "normal"),
            (_rune_in("water", 2), "Su", 100, True, None, "mana", "sold"),
            (_rune_in("poison", 1), "Zehir", 60, True, None, "mana", "normal"),
            (_rune_in("blood", 3), "Kan", 160, True, None, "mana", "selected"),
            (_rune_in("light", 2), "Işık", 100, True, None, "mana", "normal")]) + SC["sec_gap"]
        section(S, RP_IX, y, RP_IW, "Kuleler", sigil="sentinel")
        y = offer_grid(S, y + 32, [(_token_in("trapper", 2), "Tuzakçı", 90, True, "uncommon", "mana", "normal"),
                                   (_token_in("bell", 4), "Çan", 260, True, "epic", "mana", "normal"),
                                   (_token_in("marker", 3), "İşaretçi", 60, True, "common", "mana", "normal")]) + SC["sec_gap"]
        section(S, RP_IX, y, RP_IW, "Paketler", sigil="harvest")
        y = offer_grid(S, y + 32, [(_pouch_in("uncommon", 36), "Küçük", 2, True, "uncommon", "stone", "normal"),
                                   (_pouch_in("rare", 40), "Büyük", 4, True, "rare", "stone", "normal"),
                                   (_pouch_in("epic", 44), "Mega", 40, False, "epic", "stone", "normal")])
    elif kind == "tower":
        section(S, RP_IX, y, RP_IW, "Kuleler", sigil="sentinel")
        y = offer_grid(S, y + 32, [
            (_token_in("trapper", 2), "Tuzakçı", 90, True, "uncommon", "mana", "normal"),
            (_token_in("bell", 4), "Çan", 260, True, "epic", "mana", "hover"),
            (_token_in("marker", 3), "İşaretçi", 60, True, "common", "mana", "normal"),
            (_token_in("executioner", 5), "Cellat", 1480, False, "legendary", "mana", "normal"),
            (_token_in("piercer", 2), "Delici", 150, True, "uncommon", "mana", "sold"),
            (_token_in("rhythm", 1), "Ritim", 110, True, "common", "mana", "normal"),
            (_token_in("prism", 3), "Prizma", 170, True, "rare", "mana", "normal"),
            (_token_in("current", 1), "Akıntı", 95, True, "common", "mana", "normal")]) + SC["sec_gap"]
        section(S, RP_IX, y, RP_IW, "Paketler", sigil="harvest")
        y = offer_grid(S, y + 32, [(_pouch_in("rare", 40), "Kule", 5, True, "rare", "stone", "normal"),
                                   (_pouch_in("epic", 44), "Usta", 9, True, "epic", "stone", "normal"),
                                   (_pouch_in("legendary", 46), "Efsane", 44, False, "legendary", "stone", "normal")])
    elif kind == "relic":
        section(S, RP_IX, y, RP_IW, "Eserler", sigil="harvest")
        y = offer_grid(S, y + 32, [
            (_glyph_in("relic"), "Mühür", 6, True, "rare", "stone", "normal"),
            (_glyph_in("star"), "Yıldız", 9, True, "epic", "stone", "hover"),
            (_glyph_in("heart", "#E4505E"), "Kadeh", 4, True, "uncommon", "stone", "normal"),
            (_glyph_in("hourglass", INK), "Kum Saati", 42, False, "legendary", "stone", "normal"),
            (_glyph_in("sword", INK), "Kılıç", 5, True, "uncommon", "stone", "sold"),
            (_glyph_in("castle", INK), "Sur Mührü", 7, True, "rare", "stone", "normal"),
            (_glyph_in("dice", INK), "Şans Taşı", 5, True, "uncommon", "stone", "normal"),
            (_glyph_in("settings", "#F2C14E"), "Çekiç", 10, True, "epic", "stone", "normal")])
    elif kind == "gambler":
        section(S, RP_IX, y, RP_IW, "Zarlar", sigil="ricochet")
        y = offer_grid(S, y + 32, [(_die_in((1, 2, 3)), "Rün zarı", 3, True, "uncommon", "stone", "normal"),
                                   (_die_in((4, 5, 6)), "Kule zarı", 5, True, "rare", "stone", "hover"),
                                   (_die_in((6, 6, 6)), "Altın zar", 38, False, "legendary", "stone", "normal"),
                                   (_die_in((2, 3, 1)), "Eser zarı", 6, True, "epic", "stone", "normal")]) + SC["sec_gap"]
        section(S, RP_IX, y, RP_IW, "Atış", sigil="current")
        # the roll stage: a carved well with the ritual ring cut into it, the landed die in the middle
        sy = y + 32
        S.art(well(RP_IX, sy, RP_IW, 212, 14, WELL, None, depth=4) + _circle(RP_X + RP_W / 2, sy + 108, 92, "none", GROOVE, 12) +
              glyph_ring(RP_X + RP_W / 2, sy + 108, 92, RUNE, size=11, op=0.7, w=3.2))
        S.inst("rune / pack / die / landed", RP_X + RP_W / 2 - 56 - PAD, sy + 108 - 56 - PAD)
        y = sy + 212
    else:
        section(S, RP_IX, y, RP_IW, "Kale", sigil="sentinel")
        y = offer_grid(S, y + 32, [(_glyph_in("castle", INK), "Sur", 4, True, "uncommon", "stone", "normal"),
                                   (_glyph_in("heart", "#E4505E"), "Onarım", 2, True, "common", "stone", "hover"),
                                   (_glyph_in("star"), "Yuva", 36, False, "epic", "stone", "normal"),
                                   (_glyph_in("hourglass", INK), "Erteleme", 3, True, "rare", "stone", "normal")]) + SC["sec_gap"]
        section(S, RP_IX, y, RP_IW, "Kale durumu", sigil="sentinel")
        y += 34
        S.art(well(RP_IX, y, RP_IW, 92, 10, FIELD_LIT, None, depth=2) + uiglyph("castle", RP_IX + 14, y + 14, 28, INK, GROOVE) +
              bar(RP_IX + 56, y + 20, RP_IW - 140, 16, 0.75, "#E4505E"))
        S.text(tx(RP_IX + RP_IW - 14, y + 34, "15 / 20", SC["t_body"], INK, anchor="end"))
        for i in range(5):
            S.art(block(RP_IX + 56 + i * 30, y + 54, 24, 20, 4, "light", 2, seed=f"wall{i}", speck=False, cracked=False, chip=False) if i < 3
                  else well(RP_IX + 56 + i * 30, y + 54, 24, 22, 4, WELL, None, depth=2))
        S.text(tx(RP_IX + RP_IW - 14, y + 70, "Sur 3 / 5", SC["t_body"], TEXT_DIM, anchor="end"))
        y += 92
    # round 6c (sparse pages left the full-height panel half empty): the bag dock. Above the action button sit the
    # player's own bag sections — first the category this merchant sells (a purchase lands there; a full bag blocks
    # it), then the next ones — as many WHOLE sections as fit; the offers stay at the top. No scrolling, no partial rows.
    dock_bot = RP_BOT - 45 - SC["sec_gap"]
    order = {"rune": ["rune"], "tower": ["tower", "rune", "artifact"], "relic": ["artifact", "rune", "tower"],
             "gambler": ["rune", "tower", "artifact"], "castle": ["tower", "rune"]}[kind]
    names = {"rune": "Rünlerin", "tower": "Kulelerin", "artifact": "Eserlerin"}
    dock, h = [], 0
    for k in order:
        add_h = BAG_H[k] + (SC["sec_gap"] if dock else 0)
        if y + SC["sec_gap"] + h + add_h > dock_bot:
            break
        dock.append(k)
        h += add_h
    yy = dock_bot - h
    for k in dock:
        yy = bag_section(S, yy, k, title=names[k]) + SC["sec_gap"]
    if action == "Katıl":
        price_button(S, RP_X + RP_W / 2 - 116, RP_BOT - 45, "Katıl", 12)
    else:
        S.inst("rune / button / secondary / normal", RP_X + RP_W / 2 - 84 - PAD, RP_BOT - 45 - PAD, {0: action})
    assert y <= RP_BOT - 60, (kind, y)
    return dock


# ---------------------------------------------------------------- bottom-left panels (440 × 320, bottom edge 1056)
def bl_frame(S, seed):
    S.art(panel_frame(BL_X, BL_Y, SC["bl_w"], SC["bl_h"], c=18, rim=SC["rim"], depth=8, seed=seed, moss_k=1.4, frieze=True))


def bl_tower(S):
    """Selected tower: tower slot (96), name 22, rarity, stats (15); the ownership mini tree on the right (tower → gold
    groove → host rune → abilities → grafted runes); Detaylar / Sat."""
    x, y, w, h = BL_X, BL_Y, SC["bl_w"], SC["bl_h"]
    bl_frame(S, "bl-tower")
    put(S, tower_slot("normal", 3, "hunter", "uncommon", s=96, seed="blt"), x + 24 - PAD, y + 24 - PAD)
    S.text(tx(x + 24, y + 152, "Avcı", SC["t_title"], INK, "head"))
    S.text(tx(x + 24, y + 176, RARITY_TR["uncommon"], 15, RARITY_TXT["uncommon"], "head"))
    for i, (k_, v, col) in enumerate((("Hasar", "48", "#F2C14E"), ("Saldırı/sn", "1,2", INK), ("Menzil", "4", INK))):
        yy = y + 210 + i * 22
        S.text(tx(x + 24, yy, k_, SC["t_body"], TEXT_DIM))
        S.text(tx(x + 196, yy, v, SC["t_body"], col, anchor="end"))
    cx, cy = x + 318, y + 128
    k = 0.62
    d = f"M{x + 120} {y + 72} H{x + 236} L{f(cx - 27)} {f(cy - 27)}"
    S.art(L(d, GROOVE, 7) + L(d, "#F2C14E", 2.2))
    b, _ = nested_tree(cx, cy, ("fire", 3), [(-90, None, ("water", 2, [])), (0, None, ("electric", 3, [])),
                                            (90, None, "ready"), (180, None, "locked")], labels=False)
    S.art(f'<g transform="translate({f(cx)} {f(cy)}) scale({k}) translate({f(-cx)} {f(-cy)})">{b}</g>')
    S.inst("rune / button / secondary / normal", x + w - 24 - 168 - 176 - PAD, y + h - 24 - 45 - PAD, {0: "Detaylar"})
    S.inst("rune / button / danger / normal", x + w - 24 - 168 - PAD, y + h - 24 - 45 - PAD, {0: "Sat · 60"})


def bl_damage(S):
    x, y, w, h = BL_X, BL_Y, SC["bl_w"], SC["bl_h"]
    bl_frame(S, "bl-dmg")
    put(S, section_head(x + 24, y + 26, w - 48, "Hasar · bu dalga", None, "hunter"))
    rows = [("hunter", "Avcı", 0.82, "2 410"), ("prism", "Prizma", 0.55, "1 620"), ("bell", "Çan", 0.31, "910"), ("trapper", "Tuzakçı", 0.12, "350")]
    for i, (tid, nm, fr, v) in enumerate(rows):
        yy = y + 60 + i * 50
        S.art(cell(x + 24, yy, "tower", tid=tid, g=[3, 2, 4, 1][i]))
        S.text(tx(x + 84, yy + 19, nm, SC["t_body"], INK))
        S.art(bar(x + 84, yy + 28, 250, 14, fr, "#F2C14E", segs=5))
        S.text(tx(x + w - 24, yy + 41, v, SC["t_body"], INK, anchor="end"))
    S.inst("rune / button / secondary / normal", x + w / 2 - 84 - PAD, y + h - 24 - 45 - PAD, {0: "Tüm kuleler"})


def bl_enemy(S):
    x, y, w, h = BL_X, BL_Y, SC["bl_w"], SC["bl_h"]
    bl_frame(S, "bl-enemy")
    S.inst("rune / slot / enemy-portrait / shielded", x + 24 - PAD, y + 26 - PAD)
    S.text(tx(x + 128, y + 54, "Kalkanlı", SC["t_title"], INK, "head"))
    S.art(bar(x + 128, y + 66, 288, 16, 0.72, "#E4505E") + bar(x + 128, y + 90, 288, 12, 0.4, "#5AA8F0", segs=8))
    for i, (k_, v) in enumerate((("Zırh", "%20"), ("Hız", "1,4 karo/sn"), ("Kontrol direnci", "%10"))):
        yy = y + 150 + i * 24
        S.text(tx(x + 24, yy, k_, SC["t_body"], TEXT_DIM))
        S.text(tx(x + 236, yy, v, SC["t_body"], INK, anchor="end"))
    put(S, section_head(x + 24, y + 222, w - 48, "Durumlar", None, "current"))
    for i, (g, colr, n) in enumerate((("hourglass", FAMILY["ice"], "×3"), ("speed1", FAMILY["fire"], "×1"), ("heavy_ctl", FAMILY["electric"], "×2"))):
        xx = x + 24 + i * 62
        S.art(socket(xx, y + 254, SC["cell"], c=11, collar=4, seed=f"st{i}", depth=3) + uiglyph(g, xx + 12, y + 266, 24, colr, GROOVE))
        put(S, count_badge(xx + 28, y + 286, n))


def bl_camp(S):
    x, y, w, h = BL_X, BL_Y, SC["bl_w"], SC["bl_h"]
    bl_frame(S, "bl-camp")
    S.inst("rune / slot / enemy-portrait / boss", x + 24 - PAD, y + 26 - PAD)
    S.text(tx(x + 128, y + 54, "Düşman kampı 2", SC["t_title"], INK, "head"))
    S.art(well(x + 128, y + 68, 30, 24, 6, FIELD_LIT, None, depth=2) + uiglyph("arrow_r", x + 133, y + 71, 18, "#F2C14E", GROOVE))
    S.inst("rune / resource / wave-pips", x + 166 - PAD, y + 70 - PAD)
    put(S, section_head(x + 24, y + 136, w - 48, "Sonraki dalga", "3 dalga", "marker"))
    for i, (k_, n, colr) in enumerate((("Asker", 6, INK), ("Koşucu", 4, INK), ("Kalkanlı", 2, "#5AA8F0"), ("Baş düşman", 1, "#B266FF"))):
        r, c_ = divmod(i, 2)
        xx, yy = x + 24 + c_ * 200, y + 190 + r * 34
        S.art(uiglyph("enemy", xx, yy - 16, 20, colr, GROOVE, w=2.8))
        S.text(tx(xx + 30, yy, k_, SC["t_body"], INK))
        S.text(tx(xx + 180, yy, f"×{n}", SC["t_body"], INK, anchor="end"))


# ---------------------------------------------------------------- full HUD boards
def hud_screen(name, tab="craft", right="craft", bl="tower", center=None, extra=None):
    S = Screen(f"rune / hud / {name}", 1920, 1080, anchor="full HUD 1920×1080 (real positions)")
    topbar(S, tab, start=center is None or center[0] not in (screen_menu_settings,))
    if right == "craft":
        rp_craft(S)
    elif right == "craft-empty":
        rp_craft(S, empty=True)
    elif right and right.startswith("merchant"):
        rp_merchant(S, right.split(":")[1] if ":" in right else "rune")
    {"tower": bl_tower, "damage": bl_damage, "enemy": bl_enemy, "camp": bl_camp}.get(bl, lambda S: None)(S)
    if center:
        fn, top = center
        fn()
        src = SCREENS.pop()
        # centre panels hug their content and centre on the free play area (x 24 … 1400), never under the right HUD
        dx = SC["centre_x"] - src.w / 2
        assert dx + src.w - 20 <= RP_X - 24, (name, dx + src.w)
        embed(S, src, dx, top - 20)
    if extra:
        extra(S)
    SCREENS.append(S)


def _drag_extra(S):
    """Hover tooltip left of the panel pointing at the selected rune; a drag preview over the open ability socket."""
    S.inst("rune / panel / tooltip / right", RP_X - 18 - 296 - PAD + 8, 640 - PAD)
    S.inst("rune / extra / drag-preview / combine", RP_X + RP_W / 2 - 86 - PAD, RP_IY + 198 + 120 - 100 - PAD)


def _wave_extra(S):
    S.inst("rune / extra / banner / incoming", 712 - 230 - PAD, 150 - PAD)
    S.inst("rune / resource / bar / overhead-hp", 712 - 120 - PAD, 392 - PAD)
    S.text(tx(712, 386, "20 / 20", SC["t_cap"], INK, anchor="middle"))
    S.inst("rune / extra / toast / success", 712 - 210 - PAD, 640 - PAD, {0: "+40 mana"})
    S.inst("rune / extra / toast / danger", 712 - 210 - PAD, 716 - PAD)


def screen_scale_board():
    """ROUND_6 point 3 + 4: the ONE size scale, drawn at 1× with the real top bar and its alignment guides."""
    S = Screen("rune / hud / ölçek tablosu", 1920, 1080, anchor="review board")
    S.art(P("M0 0 H1920 V1080 H0 Z", "#3A3F35"))
    topbar(S, "craft", start=True)
    for i, (yy, col, lab) in enumerate(((TOP, "#FF5DA2", "üst kenar y 16"), (BASE, RUNE, "taban çizgisi y 44"), (BAR_BOT, "#FFB02E", "yüz alt y 60"),
                         (BAR_BOT + SC["bar_d"], "#8ED45E", "derinlik y 66"), (PANEL_TOP, "#B79BFF", "panel üstü y 76"))):
        S.art(L(f"M0 {yy} H1920", col, 1, ' stroke-dasharray="6 4" stroke-opacity="0.9"'))
        S.art(L(f"M{306 + i * 78} {yy} V{100 + i * 0}", col, 1, ' stroke-opacity="0.6"'))
        S.text(tx(306 + i * 78, 116 + (i % 2) * 16, lab, SC["t_cap"], col, anchor="middle"))
    x0, y0 = 60, 170
    put(S, section_head(x0, y0, 820, "Yazı ölçeği", None, "prism"))
    for i, (sz, font, lab) in enumerate(((28, "body", "28 · sayı (istatistik kutusu)"), (22, "head", "22 · panel başlığı"),
                                         (17, "head", "17 · bölüm / üst çubuk"), (15, "body", "15 · gövde, değer, buton"),
                                         (13, "body", "13 · küçük not, sayaç, tuş"))):
        yy = y0 + 70 + i * 46
        S.text(tx(x0, yy, "Rün Dili 1 240" if font == "body" else "Rün Dili", sz, INK, font))
        S.text(tx(x0 + 300, yy, lab, 15, TEXT_DIM))
    y1 = y0 + 330
    put(S, section_head(x0, y1, 820, "Yuva ölçeği", None, "sentinel"))
    for i, s in enumerate((48, 64, 96)):
        xx = x0 + [0, 90, 200][i]
        S.art(socket(xx, y1 + 40, s, c=s * 0.22, collar=4 if s < 60 else 6, seed=f"sc{s}", depth=3) +
              item_light(xx + s / 2, y1 + 40 + s / 2, s * 0.4, None) + rune_cube(xx + s / 2, y1 + 41 + s / 2, s * 0.42, "fire", 3) +
              grade_beads(xx + s / 2, y1 + 40 + s - 1, 3, s / 60))
        S.text(tx(xx + s / 2, y1 + 160, f"{s}", 15, INK, anchor="middle"))
    S.text(tx(x0 + 340, y1 + 66, "48 envanter hücresi · 64 teklif / yetenek", 15, TEXT_DIM))
    S.text(tx(x0 + 340, y1 + 92, "96 kahraman yuvası (kule, ana rün 84)", 15, TEXT_DIM))
    S.text(tx(x0 + 340, y1 + 118, "hücre aralığı 6 · 8 sütun = 426 = panel içi", 15, TEXT_DIM))
    y2 = y1 + 200
    put(S, section_head(x0, y2, 820, "Buton ve boşluk", None, "current"))
    S.inst("rune / button / primary / normal", x0 - PAD, y2 + 40 - PAD, {0: "168 × 40"})
    S.inst("rune / button / primary-wide / normal", x0 + 184 - PAD, y2 + 40 - PAD, {0: "232 × 40"})
    S.inst("rune / button / icon / normal", x0 + 432 - PAD, y2 + 40 - PAD)
    for i, s_ in enumerate(("kenar 24 · üst 16 · üst çubuk 44 + 6 · panel üstü 76",
                            "pervaz 12 · iç boşluk 12 (sağ panel 11) · bölüm arası 16 · buton 40 + 5",
                            "sağ panel 472 × 972 (1424…1896, 76…1056) · sol alt 440 × 336",
                            "orta paneller içeriğe sarılır, x 24…1400 içinde ortalanır")):
        S.text(tx(x0, y2 + 130 + i * 26, s_, 15, TEXT_DIM))
    # ROUND 7 legend (user decision 2026-11-20): rarity = COLOUR (the light behind the item + the card keystone),
    # grade = the BEAD row under the item. The two channels never share a cue.
    lx, ly = 940, 170
    put(S, section_head(lx, ly, 440, "Nadirlik = renk", None, "bell"))
    for i, (rar, tid) in enumerate((("common", "sentinel"), ("uncommon", "trapper"), ("rare", "prism"), ("epic", "bell"), ("legendary", "executioner"))):
        xx = lx + i * 88
        S.art(socket(xx, ly + 40, 64, c=14, collar=5, seed=f"lgr{i}", depth=3) + item_light(xx + 32, ly + 71, 28, rar) +
              token_icon(tid, xx + 13, ly + 51, 38) + grade_beads(xx + 32, ly + 103, 2, 1.1) + rarity_keystone(xx + 32, ly + 36, rar, 0.8))
        S.text(tx(xx + 32, ly + 134, RARITY_TR[rar], 13, RARITY_TXT[rar], "head", anchor="middle"))
    S.text(tx(lx, ly + 164, "aynı derece (G2) · ışık + kilit taşı nadirliktir", 13, TEXT_DIM))
    ly2 = ly + 200
    put(S, section_head(lx, ly2, 440, "Derece = boncuk", None, "prism"))
    for i in range(5):
        xx = lx + i * 88
        S.art(socket(xx, ly2 + 40, 64, c=14, collar=5, seed=f"lgg{i}", depth=3) + item_light(xx + 32, ly2 + 71, 28, None) +
              rune_cube(xx + 32, ly2 + 71, 27, "fire", i + 1) + grade_beads(xx + 32, ly2 + 103, i + 1, 1.1))
        S.text(tx(xx + 32, ly2 + 134, f"G{i + 1}", 13, INK, anchor="middle"))
    S.text(tx(lx, ly2 + 164, "rünün nadirliği yok · sabit beyaz ışık", 13, TEXT_DIM))
    ly3 = ly2 + 200
    put(S, section_head(lx, ly3, 440, "Boncuk ölçüsü", None, "current"))
    for i, (sz, kk) in enumerate(((48, 0.85), (64, 1.1), (96, 1.6))):
        xx = lx + [0, 80, 172][i]
        S.art(socket(xx, ly3 + 40, sz, c=sz * 0.22, collar=4 if sz < 60 else 6, seed=f"lgs{sz}", depth=3) +
              item_light(xx + sz / 2, ly3 + 40 + sz / 2, sz * 0.42, "rare") + token_icon("prism", xx + sz * 0.2, ly3 + 40 + sz * 0.17, sz * 0.6) +
              grade_beads(xx + sz / 2, ly3 + 40 + sz - 1, 5, kk))
        S.text(tx(xx + sz / 2, ly3 + 160, f"{sz}", 13, INK, anchor="middle"))
    rp_craft(S)
    SCREENS.append(S)


# ================================================================ sheets + manifest
BG = "#5F7A55"          # same moss-green review ground as the anchor preview
SHEET_BG = {"vfx": "#1E1C22", "story": "#3A4A36"}       # additive white VFX need a dark ground


def sheet(family, comps, max_w=1500, title=None):
    """Lay a family out as rows (one row per component name, states left→right, state label below)."""
    rows, cur = [], []
    last = None
    for c in comps:
        if last is not None and c.name != last:
            rows.append(cur)
            cur = []
        cur.append(c)
        last = c.name
    if cur:
        rows.append(cur)
    placed, y, W = [], 64, 0
    for row in rows:
        x, rh = 24, 0
        for c in row:
            if x + c.w > max_w and x > 24:
                y += rh + 44
                x, rh = 24, 0
            placed.append((c, x, y))
            x += max(c.w, 7 * len(c.state or c.name) + 6) + 22
            rh = max(rh, c.h)
            W = max(W, x)
        y += rh + 48
    H = y + 10
    W = max(W + 10, 600)
    parts = [f'<rect width="{W}" height="{H}" fill="{SHEET_BG.get(family, BG)}"/>',
             text_svg(tx(24, 40, title or f"Rün Dili · {family}", 24, INK, "head"))]
    for c, x, y in placed:
        parts.append(f'<g transform="translate({x} {y})">{c.body}{"".join(text_svg(t) for t in c.texts)}</g>')
        lab = c.state or c.name
        first = c.state and (c, x, y) == next(p for p in placed if p[0].name == c.name)
        parts.append(text_svg(tx(x + 4, y + c.h + 15, lab, 12, "#E8F0DF", weight=600)))
        if first:      # the component name sits above the row's first item
            parts.append(text_svg(tx(x + 4, y - 6, c.name, 12, "#FFE9A8", weight=700)))
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">' + "".join(parts) + "</svg>"
    return svg, placed, (W, H)


SHEETS = []
BUILDERS = []        # (family, fn) — filled below each build_* definition at the end of the file


def render(svg_path, png_path, scale=1.0):
    env = dict(os.environ)
    fc = Path(__file__).resolve().parents[3] / "work" / "vn3_ui_redesign" / "fonts.conf"
    if fc.exists():
        env["FONTCONFIG_FILE"] = str(fc)
    cmd = ["rsvg-convert", str(svg_path), "-o", str(png_path)]
    if scale != 1.0:
        cmd[1:1] = ["-z", str(scale)]
    subprocess.run(cmd, check=True, env=env)


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "work/vn3_ui_redesign/kit")
    only = set(sys.argv[2].split(",")) if len(sys.argv) > 2 else None
    out.mkdir(parents=True, exist_ok=True)
    manifest = []
    for family, fn in BUILDERS:
        start = len(COMPS)
        fn()
        comps = COMPS[start:]
        for c in comps:
            manifest.append(dict(id=c.id, family=c.family, name=c.name, state=c.state, w=c.w, h=c.h, pad=PAD,
                                 art=c.meta.get("art"), slice=c.meta.get("slice"), rule=c.meta.get("rule"),
                                 svg=c.svg(with_text=False), texts=c.texts))
        svg, placed, size = sheet(family, comps)
        pos = {id(c): (x, y) for c, x, y in placed}
        for m, c in zip(manifest[-len(comps):], comps):
            m["x"], m["y"] = pos[id(c)]
            first = next(p for p in placed if p[0].name == c.name)[0] is c
            m["label"] = c.name + " · " + c.state if (c.state and first) else (c.state or c.name)
        SHEETS.append(dict(family=family, w=size[0], h=size[1]))
        if only and family not in only:
            continue
        (out / f"{family}.svg").write_text(svg)
        render(out / f"{family}.svg", out / f"{family}.png")
        print(out / f"{family}.png", len(comps))
    for c in COMPS:
        BYID[c.id] = c
    MENU = screen_menu_settings
    for fn in (lambda: hud_screen("zanaat", "craft", "craft", "tower"),
               lambda: hud_screen("zanaat · boş sunak", "craft", "craft-empty", "damage"),
               lambda: hud_screen("zanaat · ipucu + sürükle", "craft", "craft", "tower", extra=_drag_extra),
               lambda: hud_screen("tüccar · rün taciri", "merchant", "merchant:rune", "damage"),
               lambda: hud_screen("tüccar · kule mimarı", "merchant", "merchant:tower", "tower"),
               lambda: hud_screen("tüccar · eser sahafı", "merchant", "merchant:relic", "damage"),
               lambda: hud_screen("tüccar · kumarbaz", "merchant", "merchant:gambler", None),
               lambda: hud_screen("tüccar · kale tüccarı", "merchant", "merchant:castle", "camp"),
               lambda: hud_screen("ekstra detaylar", "craft", "craft", "tower", (screen_center_panel, SC["centre_lintel_y"])),
               lambda: hud_screen("rün denetçisi", "craft", "craft", None, (screen_rune_inspector, SC["centre_lintel_y"])),
               lambda: hud_screen("paket açılışı", "merchant", "merchant:rune", "damage", (screen_pack_stage, SC["centre_lintel_y"] + 20)),
               lambda: hud_screen("yapı kararı", "craft", "craft", None, (screen_structure, SC["centre_lintel_y"] + 20)),
               lambda: hud_screen("düşman seçili", "craft", "craft", "enemy"),
               lambda: hud_screen("kamp seçili", "merchant", "merchant:rune", "camp"),
               lambda: hud_screen("hasar raporu", "craft", "craft", "damage", (lambda: screen_damage(True), SC["centre_lintel_y"])),
               lambda: hud_screen("menü + ayarlar", "craft", "craft", None, (MENU, SC["centre_lintel_y"])),
               lambda: hud_screen("dalga anları", "craft", "craft", "damage", extra=_wave_extra),
               screen_scale_board, screen_storyboard, *META_SCREENS):
        fn()
    scr = []
    sel = sys.argv[3] if len(sys.argv) > 3 else None       # round 7: render only screens whose name contains this
    for S in SCREENS:
        slug = S.name.split("/")[-1].strip().replace(" · ", "_").replace(" ", "_")
        anchor = S.anchor or "review board"
        scr.append(dict(name=S.name, w=S.w, h=S.h, els=S.els, anchor=anchor))
        if sel and not any(k in S.name for k in sel.split(",")):
            continue
        (out / f"screen_{slug}.svg").write_text(S.svg())
        (out / f"screen_{slug}_nobg.svg").write_text(S.svg(bg=None))
        render(out / f"screen_{slug}_nobg.svg", out / f"screen_{slug}_nobg.png")
        render(out / f"screen_{slug}.svg", out / f"screen_{slug}.png")
        print(out / f"screen_{slug}.png")
    (out / "screens.json").write_text(json.dumps(scr))
    (out / "manifest.json").write_text(json.dumps(manifest))
    (out / "sheets.json").write_text(json.dumps(SHEETS))
    print("components", len(manifest))


BUILDERS += [("panel", build_panels), ("button", build_buttons), ("slot", build_slots), ("card", build_cards),
             ("pack", build_packs), ("tree", build_tree), ("resource", build_resources), ("data", build_data),
             ("decor", build_decor), ("extra", build_extras), ("ritual", build_ritual), ("vfx", build_vfx),
             ("story", build_story), ("screenparts", build_screen_parts)]

# ================================================================ 16. meta screens (round 7, plan F5 — the designed look of
# ui/meta_menu.gd + ui/run_end.gd): main menu, Account & Profile, Grace Tree (Lütuf Ağacı), run end (defeat / victory),
# all over the calm game backdrop, no dimming, no helper lines, content ≥ 12 px inside every rim, no scrollbars.
UI_GLYPHS.update({
    "tree":    ["M12 3 V21", "M12 8 L7 4", "M12 8 L17 4", "M12 13 L6 9", "M12 13 L18 9", "M8 21 H16"],
    "pen":     ["F:M5 19 L6.5 14 L15 5.5 L18.5 9 L10 17.5 Z", "D:M13.6 7 L16.9 10.3 L15.9 11.3 L12.6 8 Z"],
    "trash":   ["F:M6 8 H18 L17 21 H7 Z", "M4 6 H20", "M9.5 3.5 H14.5", "D:M8.8 11 H10.4 V18 H8.8 Z", "D:M13.6 11 H15.2 V18 H13.6 Z"],
    "profile": ["F:M8 3 H16 V10 L14 12.5 H10 L8 10 Z", "F:M4 21 V17 L8 14 H16 L20 17 V21 Z"],
    "door":    ["F:M6 3 H16 V21 H6 Z", "D:M12.5 11 H14 V13.5 H12.5 Z", "M16 21 H19"],
    "replay":  ["M18.5 12 A6.5 6.5 0 1 1 12 5.5", "F:M11 1.5 L16.5 5.5 L11 9.5 Z"],
    "bolt":    ["F:M13 2 L5 13 H11 L10 22 L19 10 H13 Z"],
})
META_STATS = {"families_used_in_combat": 3, "bodies_used_in_combat": 2, "cross_family_crafts": 0, "camp_bosses_defeated": 4,
              "maps_completed": 0, "new_families_used_in_combat": 0}
META_BAL = 3
STAT_TR = {"families_used_in_combat": "Savaşta kullanılan rün aileleri", "bodies_used_in_combat": "Savaşta kullanılan gövdeler",
           "cross_family_crafts": "Aileler arası zanaat", "camp_bosses_defeated": "Yenilen kamp bossu",
           "maps_completed": "Tamamlanan harita", "new_families_used_in_combat": "Savaşta yeni rün ailesi"}
STAT_GLYPH = {"families_used_in_combat": "prism", "bodies_used_in_combat": "sentinel", "cross_family_crafts": "current",
              "camp_bosses_defeated": "enemy", "maps_completed": "wave"}


def _root_dir():
    return Path(__file__).resolve().parents[3]


# round 8: data/meta/*.json name_tr/text_tr still carry English words (Grade, Rare, Epic, Chill/Freeze, craft…). The
# mock shows the Turkish wording the UI needs; the data fix itself belongs to the main session (TODO.md).
TR_GLOSS = [(r"(\w+) Grade (I{1,3}|IV|V)\b", r"\1 Derecesi \2"), (r"\bGrade (I{1,3}|IV|V)\b", r"Derece \1"),
            (r"\bgrade/yetenek\b", "derece/yetenek"), (r"\bfamily/grade\b", "aile/derece"), (r"\bn/grade\b", "n/derece"),
            (r"\b[Gg]rade\b", "derece"), (r"\bRare\b", "Nadir"), (r"\brare\b", "nadir"), (r"\bEpic\b", "Destansı"),
            (r"\bepic\b", "destansı"), (r"\bLegendary\b", "Efsanevi"), (r"\bBastion\b", "Burç"),
            (r"\bChill/Freeze\b", "Üşütme/Dondurma"), (r"\bChill\b", "Üşütme"), (r"\b[Ff]reeze\b", "dondurma"),
            (r"\bCrafting\b", "Zanaat"), (r"\bcrafting\b", "zanaat"), (r"\bCraft\b", "Zanaat"), (r"\bcraft\b", "zanaat"),
            (r"\bbiome\b", "biyom"), (r"\bDoT\b", "süreli hasar"), (r"\bbuild\b", "dizilim"), (r"\b[Ss]tacks?\b", "yük"),
            (r"\bevent'(\w*)", r"olay\1")]


def trd(t):
    for a, b in TR_GLOSS:
        t = re.sub(a, b, t)
    return t


def tr_nodes(nodes):
    for n in nodes:
        for k in ("name_tr", "text_tr"):
            if k in n:
                n[k] = trd(n[k])
    return nodes


def meta_button(x, y, w, label, glyph, st="normal"):
    """Main-menu button (round 7): a 48 + 5 stone block, the glyph cut into a small inset well on the left, the label
    17 px carved capitals. st: primary (gold) / normal / hover / on (the open page: bone inlay) / danger / disabled."""
    tone = {"primary": "gold", "danger": "danger", "disabled": "disabled", "hover": hover("light")}.get(st, "light")
    h = 48
    body = block(x, y, w, h, 9, tone, 5, seed="mb" + label, speck_k=0.5, cracked=False, avoid=[(x + 12, y + 6, w - 24, h - 12)])
    t = T(tone)
    ink = t["ink"]
    wellc = {"gold": "#7A4A10"}.get(tone if isinstance(tone, str) else "", None)
    body += well(x + 10, y + 8, 32, 32, 7, wellc or (GROOVE if st == "danger" else "#3A3F55"), None, depth=2)
    body += uiglyph(glyph, x + 15, y + 13, 22, "#FFE9A8" if st == "primary" else (INK if st != "disabled" else "#6E6974"), GROOVE, w=2.6)
    if st == "on":
        body += select_ring(x + 3, y + 3, w - 6, h - 6, 7)
    texts = [tx(x + 58, y + 30, label, SC["t_head"], ink, "head")]
    return body, texts


def emblem(cx, cy, s=112):
    """The RuneCraft mark: a chamfered holy tablet (the token's shape) with one tall stave burning gold, KRP stone tones."""
    k = s / 112
    out = glow(cx, cy, 70 * k, "#FFD86B", 0.45, 8)
    out += block(cx - 48 * k, cy - 52 * k, 96 * k, 96 * k, 26 * k, dict(outline="#2A2416", side="#9C8F6E", face="#E6DCC0", lit="#F6EFDC",
                 hi="#FFFFFF", speck=("#D2C6A6", "#FFF8E8"), ink=CARVED, crack="#B5A783"), 8 * k, seed="emblem", cracked=True)
    out += well(cx - 34 * k, cy - 38 * k, 68 * k, 68 * k, 18 * k, "#2E2A33", None, depth=3)
    g = lambda c, wd: SG.glyph("sentinel", c, wd)
    sc = 2.3 * k
    out += f'<g transform="translate({f(cx - 12 * sc)} {f(cy - 4 * k - 12 * sc)}) scale({sc:.3f})">{SG.glyph("hunter", "#FFD86B", 5.0)}</g>'.replace('stroke="#FFD86B"', 'stroke="#FFD86B" stroke-opacity="0.35"')
    out += f'<g transform="translate({f(cx - 12 * sc)} {f(cy - 4 * k - 12 * sc)}) scale({sc:.3f})">{SG.glyph("hunter", "#FFC94A", 2.2)}</g>'
    return out


def meta_topplaque(S, x, w, krp=META_BAL, profile="Fırtına"):
    """Top-left account plaque (same 44 + 6 top element as the HUD): KRP balance | carved divider | active profile."""
    S.art(top_plaque(x, w, "meta-plq") + krp_icon(x + 14, TOP + 9, 26))
    S.text(tx(x + 48, BASE, str(krp), SC["t_head"], INK))
    S.text(tx(x + 70, BASE, "KRP", SC["t_cap"], TEXT_DIM))
    S.art(P(f"M{x + 112} {TOP + 8} h3 v28 h-3 Z", GROOVE) + P(f"M{x + 115} {TOP + 8} h1.5 v28 h-1.5 Z", "#4A4655") +
          uiglyph("profile", x + 128, TOP + 11, 22, TEXT_DIM, GROOVE))
    S.text(tx(x + 158, BASE, profile, SC["t_head"], INK, "head"))


NAV_X, NAV_Y, NAV_W, NAV_H = 64, 196, 424, 708
NAV_ITEMS = [("Devam et", "play", "primary"), ("Yeni koşu", "plus", "normal"), ("Hesap ve Profil", "profile", "normal"),
             ("Lütuf Ağacı", "tree", "normal"), ("Çıkış", "door", "danger")]


def nav_column(S, active=None, hover_i=None):
    """The main-menu column: emblem + carved name on a lintel, five 48 px stone buttons. `active` = the open page."""
    x, y, w, h = NAV_X, NAV_Y, NAV_W, NAV_H
    S.art(panel_frame(x, y, w, h, c=20, rim=12, depth=8, seed="nav", frieze=True, frieze_lit=2))
    S.art(emblem(x + w / 2, y + 128, 128))
    b, t = lintel(x + w / 2 - 170, y + 222, 340, 44, seed="nav-l", title="RuneCraft", size=28)
    put(S, (b, t))
    for i, (lab, g, st) in enumerate(NAV_ITEMS):
        if active == lab:
            st = "on"
        elif hover_i == i:
            st = "hover"
        put(S, meta_button(x + 24, y + 300 + i * 70, w - 48, lab, g, st))


def screen_main_menu():
    S = Screen("rune / meta / ana menü", 1920, 1080, anchor="meta 1920×1080 (over the game backdrop)")
    meta_topplaque(S, SC["edge"], 360)
    nav_column(S, hover_i=2)
    SCREENS.append(S)


def _zebra(S, x, y, w, i, h=36):
    S.art(P(f"M{x} {y} h{w} v{h} h{-w} Z", FIELD_LIT if i % 2 == 0 else FIELD_ALT))


def ledger_rows():
    return [("Uzmanlık puanı", -1), ("Kamp bossu", +2), ("Kutsal Rün Taşı", +1), ("Kamp bossu", +1), ("Lütuf düğümü · Rün Çalışmaları", -1)]


SPEC_CAP = 31          # account specialization capacity (bought 1 KRP each, max 48); a profile spends ≤ this


def profile_card(x, y, w, h, name, pts, st="normal"):
    """Build profile slot (426 × 180): profile socket, the editable name field, points used, Seç / Seçili + rename + delete.
    st: normal / selected / renaming / empty."""
    S_ = Screen("tmp", 10, 10)
    if st == "empty":
        S_.art(well(x, y, w, h, 14, WELL, None, depth=4))
        S_.art(socket(x + w / 2 - 28, y + 40, 56, c=14, collar=5, seed="pnew", depth=3) + uiglyph("plus", x + w / 2 - 12, y + 56, 24, RUNE, GROOVE))
        S_.text(tx(x + w / 2, y + 130, "Yeni profil", SC["t_head"], INK, "head", anchor="middle"))
        return S_.els
    S_.art(block(x, y, w, h, 14, "dark", 5, seed="pc" + name, speck_k=0.35, cracked=False, avoid=[(x + 10, y + 8, w - 20, h - 16)]))
    S_.art(well(x + 8, y + 8, w - 16, h - 16, 10, FIELD, None, depth=3))
    S_.art(socket(x + 20, y + 20, 56, c=14, collar=5, seed="pp" + name, depth=3) +
           uiglyph("profile", x + 36, y + 36, 24, "#F2C14E" if st == "selected" else INK, GROOVE))
    fx, fw = x + 92, w - 112
    S_.art(well(fx, y + 26, fw, 40, 8, WELL, None, depth=2))
    S_.text(tx(fx + 14, y + 52, name, SC["t_head"], INK))
    if st == "renaming":       # the field is being edited: rune-light focus groove + caret after the text
        S_.art(focus_ring(fx, y + 26, fw, 40, 8) + P(f"M{f(fx + 16 + len(name) * 9.2)} {y + 34} h2 v24 h-2 Z", RUNE))
    S_.text(tx(x + 20, y + 104, "Uzmanlık", SC["t_body"], TEXT_DIM))
    S_.text(tx(x + w - 20, y + 104, f"{pts} / {SPEC_CAP}", SC["t_body"], INK, anchor="end"))
    S_.art(bar(x + 112, y + 92, w - 196, 14, pts / SPEC_CAP, "#F2C14E", segs=8))
    by = y + h - 64
    if st == "selected":
        S_.art(block(x + 20, by, 168, 40, 8, "gold", 5, seed="psel", cracked=False, speck_k=0.5) +
               uiglyph("check", x + 34, by + 9, 22, "#3A240A", "#FFE9A8", shadow=False))
        S_.text(tx(x + 116, by + 26, "Seçili", SC["t_body"], "#3A240A", "head", anchor="middle"))
        S_.art(select_ring(x + 3, y + 3, w - 6, h - 6, 12))
    else:
        S_.els.append(dict(k="inst", id="rune / button / secondary / normal", x=x + 20 - PAD, y=by - PAD, over={"0": "Seç"}))
    if st == "renaming":       # while the name is being typed the rename key becomes its confirm (gold + check)
        S_.art(btn_body(x + w - 124, by, 44, 40, "gold", "normal", "ren" + name)[0] + uiglyph("check", x + w - 113, by + 8, 22, "#3A240A", "#FFE9A8", shadow=False))
    else:
        S_.art(btn_body(x + w - 124, by, 44, 40, "light", "normal", "ren" + name)[0] + uiglyph("pen", x + w - 113, by + 8, 22, CARVED, "#FFFFFF", shadow=False))
    S_.art(btn_body(x + w - 64, by, 44, 40, "danger", "normal", "del" + name)[0] + uiglyph("trash", x + w - 53, by + 8, 22, "#FFF1E6", GROOVE))
    return S_.els


def screen_account():
    S = Screen("rune / meta / hesap ve profil", 1920, 1080, anchor="meta 1920×1080 (over the game backdrop)")
    meta_topplaque(S, SC["edge"], 360)
    nav_column(S, active="Hesap ve Profil")
    X, Y, W = 520, PANEL_TOP, 1376
    H = RP_H
    S.art(panel_frame(X, Y, W, H, c=20, rim=12, depth=8, seed="acc", frieze=True, frieze_lit=2))
    put(S, lintel(X + W / 2 - 192, Y - 24, 384, 44, seed="acc-l", title="Hesap ve Profil", size=22))
    IX, IW = X + 24, W - 48               # content 544 … 1872 (1328)
    CW = (IW - 32) / 2                     # two columns 648 + 32 + 648
    RX = IX + CW + 32
    y = Y + 40
    # wallet ------------------------------------------------------------
    section(S, IX, y, CW, "Kutsal Rün Parçası", None, "sentinel")
    S.art(socket(IX, y + 34, 96, c=20, collar=7, seed="wal", depth=4) + glow(IX + 48, y + 82, 40, "#FFD86B", 0.5, 0) + krp_icon(IX + 16, y + 50, 64))
    for i, (v, lab, st) in enumerate((("3", "Harcanabilir", "accent"), ("43", "Toplam", "neutral"), ("40", "Harcanan", "muted"))):
        S.inst(f"rune / data / number-box / {st}", IX + 116 + i * 164 - PAD, y + 38 - PAD, {0: v, 1: lab})
    # progress: specialization points + grace tree ---------------------
    section(S, RX, y, CW, "İlerleme", None, "current")
    ry = y + 34
    S.text(tx(RX, ry + 20, "Uzmanlık puanı", SC["t_body"], TEXT_DIM))
    S.text(tx(RX, ry + 54, f"{SPEC_CAP} / 48", SC["t_num"], INK, weight=800))
    px0 = RX + 150
    for i in range(48):
        r_, c_ = divmod(i, 24)
        bx, by_ = px0 + c_ * 11, ry + 10 + r_ * 18
        S.art(block(bx, by_, 9, 12, 2, "gold", 2, seed=f"sp{i}", speck=False, cracked=False, chip=False) if i < SPEC_CAP
              else well(bx, by_, 9, 14, 2, WELL, None, depth=1))
    bx = RX + CW - 232
    S.art(block(bx, ry + 6, 232, 40, 8, "gold", 5, seed="buyspec", speck_k=0.6, cracked=False, avoid=[(bx + 14, ry + 12, 204, 28)]) +
          well(bx + 152, ry + 13, 70, 26, 6, "#5A3A10", None, depth=2) + krp_icon(bx + 157, ry + 15, 20))
    S.text(tx(bx + 78, ry + 31, "+1 puan", SC["t_head"], "#3A240A", anchor="middle"))
    S.text(tx(bx + 212, ry + 31, "1", SC["t_body"], "#FFE9A8", anchor="end"))
    gy = ry + 82
    S.text(tx(RX, gy + 20, "Lütuf Ağacı", SC["t_body"], TEXT_DIM))
    S.text(tx(RX, gy + 54, "12 / 143", SC["t_num"], INK, weight=800))
    S.art(bar(px0, gy + 18, 262, 18, 12 / 143, "#F2C14E", segs=8))
    S.inst("rune / button / secondary-wide / normal", RX + CW - 232 - PAD, gy + 6 - PAD, {0: "Ağaca git"})
    # experience + ledger --------------------------------------------------
    y2 = y + 196
    section(S, IX, y2, CW, "Deneyim", None, "prism")
    for i, k in enumerate(["families_used_in_combat", "bodies_used_in_combat", "cross_family_crafts", "camp_bosses_defeated", "maps_completed"]):
        yy = y2 + 32 + i * 38
        _zebra(S, IX, yy, CW, i)
        S.art(uiglyph(STAT_GLYPH[k], IX + 10, yy + 7, 22, "#F2C14E", GROOVE, w=2.6))
        S.text(tx(IX + 44, yy + 24, STAT_TR[k], SC["t_body"], INK))
        S.text(tx(IX + CW - 14, yy + 25, str(META_STATS[k]), SC["t_head"], INK, anchor="end"))
    section(S, RX, y2, CW, "Son işlemler", None, "harvest")
    for i, (lab, n) in enumerate(ledger_rows()):
        yy = y2 + 32 + i * 38
        _zebra(S, RX, yy, CW, i)
        S.art(uiglyph("arrow_r" if n > 0 else "arrow_l", RX + 10, yy + 8, 20, GOOD if n > 0 else BAD, GROOVE))
        S.text(tx(RX + 42, yy + 24, lab, SC["t_body"], INK))
        S.art(krp_icon(RX + CW - 40, yy + 8, 20))
        S.text(tx(RX + CW - 48, yy + 25, ("+%d" if n > 0 else "−%d") % abs(n), SC["t_head"], GOOD if n > 0 else BAD, anchor="end"))
    # build profiles (up to 6) -------------------------------------------
    y3 = y2 + 232
    section(S, IX, y3, IW, "Profiller", "4 / 6", "marker")
    cw_, ch_ = (IW - 2 * 16) / 3, 192
    profs = [("Fırtına", 28, "selected"), ("Ateş Hattı", 30, "normal"), ("Taş Kalesi", 8, "normal"),
             ("Buz Yolu", 0, "renaming"), ("", 0, "empty"), ("", 0, "empty")]
    for i, (nm, pts, st) in enumerate(profs):
        r_, c_ = divmod(i, 3)
        S.els += profile_card(IX + c_ * (cw_ + 16), y3 + 34 + r_ * (ch_ + 14), cw_, ch_, nm, pts, st)
    assert y3 + 34 + 2 * ch_ + 14 <= RP_BOT + 4, ("profiles overflow", y3 + 34 + 2 * ch_ + 14)
    SCREENS.append(S)


# ---------------------------------------------------------------- grace tree
GRACE_SECTIONS = [("3.1", "Merkez", "resonance"), ("3.2", "Rünler", "prism"), ("3.3", "Zanaat", "current"),
                  ("3.4", "Kuleler", "sentinel"), ("3.5", "Tüccarlar", "marker"), ("3.6", "Yapılar", "bell"),
                  ("3.7", "Eserler", "harvest"), ("3.8", "Son Oyun", "executioner")]


def grace_data():
    root = _root_dir()
    g = json.loads((root / "data/meta/grace_tree_v1.json").read_text())
    tr_nodes(g["nodes"])
    reg = {n["node_id"]: n for n in json.loads((root / "data/meta/meta_registry_v1.json").read_text())["nodes"] if n["tree"] == "grace"}
    return g, reg


def grace_status(N, reg, owned, stats, bal):
    out = {}
    for i, n in N.items():
        st = reg[i]["implementation_status"]
        if i in owned:
            out[i] = "owned"
            continue
        if st == "planned":
            out[i] = "planned"
            continue
        live = lambda p: reg[p]["implementation_status"] != "planned"            # planned parents are bypassed
        pa = [p for p in n["parents_all"] if live(p)]
        pn = [p for p in n["parents_any"] if live(p)]
        ok = all(p in owned for p in pa) and (not pn or any(p in owned for p in pn))
        if not ok:
            out[i] = "closed"
        elif any(stats.get(r["stat"], 0) < r["min"] for r in n.get("requirements", [])):
            out[i] = "exp"
        elif n["cost"] > bal:
            out[i] = "krp"
        else:
            out[i] = "buyable"
    return out


def grace_layout(N, cx, cy, r0=92, RX=610, RY=392):
    """Radial layout: D00 in the centre; the 8 GDD sections are sectors (angle ∝ the room their widest ring needs);
    depth inside a section = ring. The ring step is per sector: a sector pointing sideways (where the wide panel has
    room) gets longer steps than one pointing up/down (the panel's elliptic reach RX × RY). Nodes on a ring are sorted
    by their parent's angle (fewer crossings); crowded rings stagger ±10 px. Returns pos, sector angles, sector steps."""
    import functools
    secs = {}
    for i, n in N.items():
        if i != "D00":
            secs.setdefault(n["section"][:3], []).append(i)

    @functools.lru_cache(None)
    def depth(i):
        ps = [p for p in N[i]["parents_all"] + N[i]["parents_any"] if N[p]["section"] == N[i]["section"] and p != "D00"]
        return 0 if not ps else 1 + max(depth(p) for p in ps)
    rings = {k_: {} for k_ in secs}
    for k_, ids in secs.items():
        for i in ids:
            rings[k_].setdefault(depth(i), []).append(i)
    dmax = {k_: max(r) for k_, r in rings.items()}
    cap = lambda a: 1 / math.sqrt((math.cos(a) / RX) ** 2 + (math.sin(a) / RY) ** 2)
    gap = math.radians(2.5)
    order = [k_ for k_, _, _ in GRACE_SECTIONS]
    step = {k_: 40.0 for k_ in order}
    for _ in range(4):
        need = {k_: max(len(v) * (30 if len(v) >= 4 else 42) / (r0 + step[k_] * d) for d, v in rings[k_].items()) for k_ in order}
        scale = (2 * math.pi - gap * len(order)) / sum(need.values())
        a = -math.pi / 2 - need[order[0]] * scale / 2
        sector = {}
        for k_ in order:
            span = need[k_] * scale
            sector[k_] = (a, a + span)
            reach = min(cap(a + span * t) for t in (0, 0.25, 0.5, 0.75, 1))
            step[k_] = max(34.0, min(72.0, (reach - r0) / max(1, dmax[k_])))
            a += span + gap
    pos = {"D00": (cx, cy, 0, -1)}
    for k_ in order:
        a0, a1 = sector[k_]
        span = a1 - a0
        for d in sorted(rings[k_]):
            v = rings[k_][d]

            def pang(i):
                ps = [pos[p][2] for p in N[i]["parents_all"] + N[i]["parents_any"] if p in pos and N[p]["section"][:3] == k_]
                return sum(ps) / len(ps) if ps else a0 + span / 2
            v.sort(key=pang)
            r = r0 + step[k_] * d
            crowded = len(v) * 40 / r > span
            for j, i in enumerate(v):
                ang = a0 + span * (j + 0.5) / len(v)
                rr = r + ((-13 if j % 2 == 0 else 13) if crowded and len(v) >= 3 else 0)
                pos[i] = (cx + rr * math.cos(ang), cy + rr * math.sin(ang), ang, d)
    # round 8 relaxation (Argon 7 #1): no two stones closer than their radii + 16 px, none inside the root's halo,
    # every stone inside the panel's ellipse; a weak spring keeps the sector/ring structure.
    rad = {i: 16 * (1.18 if N[i]["cost"] >= 2 else 1.0) for i in N}
    ids = [i for i in pos if i != "D00"]
    cur = {i: [pos[i][0], pos[i][1]] for i in ids}
    P0 = {i: (pos[i][0], pos[i][1]) for i in ids}
    for _ in range(160):
        F = {i: [0.0, 0.0] for i in ids}
        for a_ in range(len(ids)):
            ia = ids[a_]
            for b_ in range(a_ + 1, len(ids)):
                ib = ids[b_]
                dx, dy = cur[ia][0] - cur[ib][0], cur[ia][1] - cur[ib][1]
                dmin = rad[ia] + rad[ib] + 16
                d2 = dx * dx + dy * dy
                if d2 < dmin * dmin:
                    d = math.sqrt(d2) + 0.01
                    push = (dmin - d) * 0.5
                    F[ia][0] += dx / d * push
                    F[ia][1] += dy / d * push
                    F[ib][0] -= dx / d * push
                    F[ib][1] -= dy / d * push
            dx, dy = cur[ia][0] - cx, cur[ia][1] - cy
            d = math.hypot(dx, dy) + 0.01
            if d < 58 + rad[ia]:
                F[ia][0] += dx / d * (58 + rad[ia] - d)
                F[ia][1] += dy / d * (58 + rad[ia] - d)
        for i in ids:
            cur[i][0] += max(-5, min(5, F[i][0] + (P0[i][0] - cur[i][0]) * 0.03))
            cur[i][1] += max(-5, min(5, F[i][1] + (P0[i][1] - cur[i][1]) * 0.03))
            ex, ey = (cur[i][0] - cx) / RX, (cur[i][1] - cy) / RY
            e = math.hypot(ex, ey)
            if e > 1:
                cur[i][0], cur[i][1] = cx + (cur[i][0] - cx) / e, cy + (cur[i][1] - cy) / e
    for i in ids:
        pos[i] = (cur[i][0], cur[i][1], pos[i][2], pos[i][3])
    return pos, sector, step


def grace_node(cx, cy, st, sigil, r=16, sel=False):
    """A Grace node (32 px): owned = gold-lit stave + gold groove (the kit's ownership gold); buyable = rune-light groove
    (ready); krp / exp = waiting (stave dim); planned = grey sealed stone + lock; closed = dark unreached stone."""
    s = 2 * r
    x, y = cx - r, cy - r
    tone = {"planned": "disabled", "closed": "dark"}.get(st, "light")
    out = socket(x, y, s, c=s * 0.28, collar=4, tone=tone, seed="gn" + st, depth=2)
    if st == "owned":
        out += glow(cx, cy, r + 4, "#F2C14E", 0.45, 0) + carved_rune(sigil, cx - 9, cy - 9.5, 18, "#F2C14E", lip=GROOVE, lip_op=0.9, w=3.0)
        out += groove_ring(x + 3, y + 3, s - 6, s - 6, s * 0.24, col="#F2C14E", width=1.6, glow=False)
    elif st == "buyable":
        out += carved_rune(sigil, cx - 9, cy - 9.5, 18, INK, lip=GROOVE, lip_op=0.9, w=3.0) + groove_ring(x + 3, y + 3, s - 6, s - 6, s * 0.24, width=1.8)
    elif st in ("krp", "exp"):
        out += carved_rune(sigil, cx - 9, cy - 9.5, 18, TEXT_DIM, lip=GROOVE, lip_op=0.9, w=3.0)
        q = r * 0.78                                     # round 8: the waiting reason as a pip on the lower-right rim
        px, py = cx + r * 0.62 - q / 2, cy + r * 0.62 - q / 2
        out += P(oct_(px - 1.5, py - 1.5, q + 3, q + 3, (q + 3) * 0.3), GROOVE) + P(oct_(px, py, q, q, q * 0.3), "#262838")
        out += krp_icon(px + 0.5, py + 0.5, q - 1) if st == "krp" else uiglyph("hourglass", px + 1, py + 1, q - 2, INK, GROOVE, shadow=False)
    elif st == "planned":
        out += uiglyph("lock", cx - 7, cy - 8, 14, "#6E6974", "#ADA8B2", shadow=False)
    else:
        out += carved_rune(sigil, cx - 8, cy - 8.5, 16, "#4A4655", lip="#000000", lip_op=0.0, w=2.6)
    if sel:
        out += select_ring(x - 1, y - 1, s + 2, s + 2, s * 0.3)
    return out


def cost_badge(cx, y, cost, ok=True):
    """KRP cost chip under a frontier node: 14 px KRP shard + the number (gold plate, or blood plate if unaffordable)."""
    w = 34 + 8 * len(str(cost))
    tone = "gold" if ok else POOR
    out = block(cx - w / 2, y, w, 18, 4, tone, 2, seed="cb", speck=False, cracked=False, chip=False) + krp_icon(cx - w / 2 + 5, y + 1, 16)
    return out, [tx(cx + 9, y + 14, str(cost), SC["t_cap"], T(tone)["ink"], anchor="middle")]


def exp_badge(cx, y, have, need):
    w = 46
    out = well(cx - w / 2, y, w, 18, 4, FIELD_LIT, None, depth=1) + uiglyph("hourglass", cx - w / 2 + 3, y + 2, 13, TEXT_DIM, GROOVE)
    return out, [tx(cx + 8, y + 14, f"{have}/{need}", SC["t_cap"], INK, anchor="middle")]


def wrap(s, n):
    words, lines, cur = s.split(), [], ""
    for w_ in words:
        if len(cur) + len(w_) + 1 > n and cur:
            lines.append(cur)
            cur = w_
        else:
            cur = (cur + " " + w_).strip()
    return lines + ([cur] if cur else [])


def screen_grace(sel_id="DT10"):
    g, reg = grace_data()
    N = {n["id"]: n for n in g["nodes"]}
    owned = {i for i in N if reg[i]["implementation_status"] == "start_open"} | {"D00", "D01", "D02", "DR01", "DT01", "DT02", "DM01"}
    st = grace_status(N, reg, owned, META_STATS, META_BAL)
    S = Screen("rune / meta / lütuf ağacı", 1920, 1080, anchor="meta 1920×1080 (over the game backdrop)")
    # top: back + account plaque
    S.inst("rune / button / icon-prev / normal", SC["edge"] - PAD, TOP - PAD)
    meta_topplaque(S, SC["edge"] + 56, 360)
    X, Y, W, H = SC["edge"], PANEL_TOP, RP_X - 24 - SC["edge"], RP_H
    S.art(panel_frame(X, Y, W, H, c=20, rim=12, depth=8, seed="grace", frieze=True, frieze_lit=2, field=WELL))
    put(S, lintel(X + W / 2 - 192, Y - 24, 384, 44, seed="grace-l", title="Lütuf Ağacı", size=22))
    cx, cy = X + W / 2, Y + H / 2 + 6
    pos, sector, gstep = grace_layout(N, cx, cy)
    sig = {k: s_ for k, _, s_ in GRACE_SECTIONS}
    # carved ring arcs per sector (each sector has its own ring step) + sector spokes = the disc of the tree
    rings = _circle(cx, cy, 92, "none", "#1A1C2A", 3) + _circle(cx, cy, 93.5, "none", "#2B2F46", 1)
    for key, (a0, a1) in sector.items():
        dm = max(pos[i][3] for i in N if N[i]["section"][:3] == key)
        for d in range(1, dm + 1):
            r = 92 + gstep[key] * d
            arc = (f"M{f(cx + r * math.cos(a0))} {f(cy + r * math.sin(a0))} A{f(r)} {f(r)} 0 0 1 "
                   f"{f(cx + r * math.cos(a1))} {f(cy + r * math.sin(a1))}")
            rings += L(arc, "#1A1C2A", 3) + L(arc, "#2B2F46", 1, ' stroke-opacity="0.8"')
        a = a0 - math.radians(1.25)
        re_ = 92 + gstep[key] * dm + 24
        rings += L(f"M{f(cx + 64 * math.cos(a))} {f(cy + 64 * math.sin(a))} L{f(cx + re_ * math.cos(a))} {f(cy + re_ * math.sin(a))}", "#1A1C2A", 3)
    S.art(f'<g clip-path="none">{rings}</g>')
    # links (curved toward the centre); owned→owned gold, owned→frontier rune light, else carved groove
    links = ""
    for i, n in N.items():
        for p in n["parents_all"] + n["parents_any"]:
            (x1, y1, _, _), (x2, y2, _, _) = pos[p], pos[i]
            mx, my = (x1 + x2) / 2, (y1 + y2) / 2
            qx, qy = cx + (mx - cx) * 0.86, cy + (my - cy) * 0.86
            d = f"M{f(x1)} {f(y1)} Q{f(qx)} {f(qy)} {f(x2)} {f(y2)}"
            if st[p] == "owned" and st[i] == "owned":
                links += L(d, GROOVE, 6) + L(d, "#F2C14E", 2.2)
            elif st[p] == "owned" and st[i] in ("buyable", "krp", "exp"):
                links += L(d, GROOVE, 5) + L(d, RUNE, 1.8, ' stroke-opacity="0.85"')
            else:
                links += L(d, GROOVE, 4) + L(d, "#3A3F55" if st[i] != "planned" else "#2E3142", 1.4)
        for p in n.get("links_visual", []):          # bond links: a chain of carved beads
            (x1, y1, _, _), (x2, y2, _, _) = pos[p], pos[i]
            L_ = math.hypot(x2 - x1, y2 - y1)
            for t_ in range(1, int(L_ / 12)):
                q = t_ * 12 / L_
                bx_, by_ = x1 + (x2 - x1) * q, y1 + (y2 - y1) * q
                links += P(oct_(bx_ - 2.5, by_ - 2.5, 5, 5, 1.5), "#8C8792")
    S.art(links)
    # nodes
    nodes = ""
    for i, (x_, y_, a_, d_) in pos.items():
        if i == "D00":
            continue
        nodes += grace_node(x_, y_, st[i], sig[N[i]["section"][:3]], sel=i == sel_id)
    # root: the holy stone hub
    nodes += socket(cx - 40, cy - 40, 80, c=18, collar=7, tone="gold", seed="groot", depth=4) + glow(cx, cy, 36, "#FFD86B", 0.55, 8) + krp_icon(cx - 24, cy - 26, 48)
    S.art(nodes)
    # badges on the frontier (cost; experience waits show progress)
    for i, s_ in st.items():
        if s_ not in ("buyable", "krp", "exp"):
            continue
        x_, y_, _, _ = pos[i]
        if s_ == "exp":
            r = N[i]["requirements"]
            have = sum(min(META_STATS.get(q["stat"], 0), q["min"]) for q in r)
            put(S, exp_badge(x_, y_ + 18, have, sum(q["min"] for q in r)))
        else:
            put(S, cost_badge(x_, y_ + 18, N[i]["cost"], s_ == "buyable"))
    # sector names (small carved plates just outside each sector's outer ring, kept inside the frame)
    for key, nm, s_ in GRACE_SECTIONS:
        a0, a1 = sector[key]
        am = (a0 + a1) / 2
        dmax = max(pos[i][3] for i in N if N[i]["section"][:3] == key)
        r = 92 + gstep[key] * dmax + 44
        lx, ly = cx + r * math.cos(am), cy + r * math.sin(am)
        w_ = cinzel_w(tr_upper(nm), SC["t_cap"]) + 44
        lx = min(max(lx, X + 24 + w_ / 2), X + W - 24 - w_ / 2)
        ly = min(max(ly, Y + 36), Y + H - 36)
        S.art(block(lx - w_ / 2, ly - 12, w_, 24, 6, "dark", 3, seed="sec" + key, speck=False, cracked=False) +
              carved_rune(s_, lx - w_ / 2 + 7, ly - 8, 15, RUNE, lip=GROOVE, lip_op=0.9, w=3.0))
        S.text(tx(lx + 11, ly + 5, nm, SC["t_cap"], INK, "head", anchor="middle"))
    # legend (bottom-left): the five node states
    lg = [("owned", "Sahip"), ("buyable", "Alınabilir"), ("krp", "KRP bekliyor"), ("exp", "Deneyim"), ("planned", "Yakında")]
    lx0, ly0 = X + 28, Y + H - 52
    S.art(well(lx0 - 8, ly0 - 22, 4 + sum(48 + len(t_) * 8.2 for _, t_ in lg), 44, 10, FIELD, None, depth=2))
    xx = lx0
    for s_, lab in lg:
        S.art(grace_node(xx + 12, ly0, s_, "prism", r=12))
        S.text(tx(xx + 30, ly0 + 5, lab, SC["t_cap"], INK))
        xx += 48 + len(lab) * 8.2
    # ---------------- detail card (right panel)
    rp_frame(S)
    n = N[sel_id]
    s_ = st[sel_id]
    y = RP_IY
    S.art(socket(RP_IX, y, 96, c=20, collar=7, seed="gsel", depth=4) +
          f'<g transform="translate({RP_IX + 48} {y + 48}) scale(2.4) translate({-(RP_IX + 48)} {-(y + 48)})">{grace_node(RP_IX + 48, y + 48, s_, sig[n["section"][:3]], r=16)}</g>')
    S.text(tx(RP_IX + 116, y + 34, n["name_tr"], SC["t_title"], INK, "head"))
    S.text(tx(RP_IX + 116, y + 60, dict((k, v) for k, v, _ in GRACE_SECTIONS)[n["section"][:3]], SC["t_body"], TEXT_DIM))
    chip = {"owned": ("check", "Sahip", "#F2C14E"), "buyable": ("plus", "Alınabilir", RUNE), "krp": ("lock", "KRP bekliyor", BAD),
            "exp": ("hourglass", "Deneyim bekliyor", INK), "planned": ("lock", "Yakında", TEXT_MUTED), "closed": ("lock", "Kapalı yol", TEXT_MUTED)}[s_]
    cwid = 40 + cinzel_w(tr_upper(chip[1]), SC["t_cap"])
    S.art(well(RP_IX + 116, y + 70, cwid, 26, 6, FIELD_LIT, None, depth=2) + uiglyph(chip[0], RP_IX + 122, y + 74, 18, chip[2], GROOVE))
    S.text(tx(RP_IX + 146, y + 88, chip[1], SC["t_cap"], INK, "head"))
    y += 120
    section(S, RP_IX, y, RP_IW, "Açar", None, "prism")
    text = re.sub(r"\*\*v1\.1:\*\*.*$", "", n["text_tr"]).strip()
    for j, line in enumerate(wrap(text, 46)[:3]):
        S.text(tx(RP_IX, y + 54 + j * 24, line, SC["t_body"], INK))
    y += 54 + 3 * 24
    section(S, RP_IX, y, RP_IW, "Bedel", None, "sentinel")
    S.art(glow(RP_IX + 24, y + 58, 26, "#FFD86B", 0.4, 0) + krp_icon(RP_IX + 4, y + 38, 40))
    S.text(tx(RP_IX + 56, y + 70, str(n["cost"]), SC["t_num"], INK, weight=800))
    S.text(tx(RP_IX + RP_IW, y + 66, f"Harcanabilir {META_BAL}", SC["t_body"], TEXT_DIM, anchor="end"))
    y += 96
    section(S, RP_IX, y, RP_IW, "Önkoşullar", None, "marker")
    yy = y + 32
    for j, p in enumerate(n["parents_all"] + n["parents_any"]):
        _zebra(S, RP_IX, yy, RP_IW, j, 40)
        S.art(grace_node(RP_IX + 22, yy + 20, st[p], sig[N[p]["section"][:3]], r=14))
        S.text(tx(RP_IX + 48, yy + 26, N[p]["name_tr"], SC["t_body"], INK))
        ok = st[p] == "owned"
        S.art(uiglyph("check" if ok else "lock", RP_IX + RP_IW - 30, yy + 9, 20, GOOD if ok else TEXT_MUTED, GROOVE))
        yy += 42
    y = yy + 14
    reqs = n.get("requirements", [])
    if reqs:
        section(S, RP_IX, y, RP_IW, "Deneyim şartı", None, "current")
        yy = y + 32
        for j, q in enumerate(reqs):
            have = META_STATS.get(q["stat"], 0)
            ok = have >= q["min"]
            S.text(tx(RP_IX, yy + 18, STAT_TR[q["stat"]], SC["t_body"], INK))
            S.art(bar(RP_IX, yy + 28, RP_IW - 92, 16, min(1, have / q["min"]), GOOD if ok else "#F2C14E", segs=q["min"] if q["min"] <= 10 else 10))
            S.text(tx(RP_IX + RP_IW - 30, yy + 42, f"{min(have, q['min'])} / {q['min']}", SC["t_body"], GOOD if ok else INK, anchor="end"))
            S.art(uiglyph("check" if ok else "hourglass", RP_IX + RP_IW - 22, yy + 28, 18, GOOD if ok else TEXT_DIM, GROOVE))
            yy += 60
        y = yy
    # unlock button: the KRP cost inset like the craft button's mana inset; disabled while a condition is unmet
    by = RP_BOT - 45
    tone = "gold" if s_ == "buyable" else "disabled"
    bx = RP_X + RP_W / 2 - 116
    S.art(block(bx, by, 232, 40, 8, tone, 5, seed="gunlock", speck_k=0.6, cracked=False, avoid=[(bx + 14, by + 6, 204, 28)]) +
          well(bx + 152, by + 7, 70, 26, 6, "#5A3A10" if tone == "gold" else "#67626D", None, depth=2) + krp_icon(bx + 157, by + 9, 20))
    S.text(tx(bx + 78, by + 25.5, "Aç", SC["t_body"], T(tone)["ink"], "head", anchor="middle"))
    S.text(tx(bx + 212, by + 25.5, str(n["cost"]), SC["t_body"], "#FFE9A8" if tone == "gold" else "#3A3640", anchor="end"))
    assert y <= by - 12, ("grace detail overflow", y, by)
    SCREENS.append(S)


# ---------------------------------------------------------------- run end
def title_banner(x, y, w, kind):
    """Run-end title: a big stone block seated on the panel's top rim — blood stone + castle staves (defeat) or
    gold + star staves (victory); 28 px carved capitals."""
    tone = "danger" if kind == "defeat" else "gold"
    h = 60
    body = shadow_drop(x, y, w, h + 6, 16, 6) + block(x, y, w, h, 16, tone, 6, seed="tb" + kind, speck_k=0.4, avoid=[(x + 60, y + 8, w - 120, h - 16)])
    gl = "castle" if kind == "defeat" else "star"
    ink = T(tone)["ink"]
    for gx in (x + 22, x + w - 22 - 30):
        body += well(gx - 4, y + 11, 38, 38, 9, GROOVE if kind == "defeat" else "#7A4A10", None, depth=2) + uiglyph(gl, gx + 1, y + 15, 28, "#FFB0A0" if kind == "defeat" else "#FFE9A8", GROOVE)
    return body, [tx(x + w / 2, y + 40, "Kale düştü" if kind == "defeat" else "Harita tamamlandı", SC["t_num"], ink, "head", anchor="middle")]


def screen_run_end(kind="defeat"):
    S = Screen(f"rune / meta / koşu sonu · {'yenilgi' if kind == 'defeat' else 'zafer'}", 1920, 1080,
               anchor="meta 1920×1080 (over the last game frame, no dim)")
    W = 760
    rows_exp = [("families_used_in_combat", 3, 4, True), ("camp_bosses_defeated", 4, 6, False), ("cross_family_crafts", 0, 1, True)]
    if kind == "victory":
        rows_exp.append(("maps_completed", 0, 1, True))
    H = 40 + 64 + 172 + 144 + 32 + 40 * len(rows_exp) + 24 + 45 + 24 + 24
    X, Y = 960 - W / 2, (1080 - H) / 2 + 10
    S.art(panel_frame(X, Y, W, H, c=20, rim=12, depth=8, seed="runend" + kind, frieze=True, frieze_lit=2))
    put(S, title_banner(X + W / 2 - 260, Y - 34, 520, kind))
    IX, IW = X + 24, W - 48
    y = Y + 40
    # map + wave reached
    S.art(well(X + W / 2 - 170, y, 340, 44, 10, FIELD_LIT, None, depth=2) + uiglyph("wave", X + W / 2 - 154, y + 11, 22, "#F2C14E", GROOVE, w=2.6))
    S.text(tx(X + W / 2 + 14, y + 29, "Harita 2 · Dalga 14" if kind == "defeat" else "Harita 2 · Dalga 20", SC["t_head"], INK, "head", anchor="middle"))
    y += 64
    # KRP earned this run
    section(S, IX, y, IW, "Kutsal Rün Parçası", None, "sentinel")
    S.art(socket(IX, y + 34, 112, c=24, collar=8, seed="re-krp", depth=4) + glow(IX + 56, y + 90, 50, "#FFD86B", 0.6, 8) + krp_icon(IX + 20, y + 52, 72))
    S.text(tx(IX + 136, y + 84, "+3", SC["t_num"], "#FFC94A", weight=800))
    S.text(tx(IX + 136, y + 110, "bu koşu", SC["t_body"], TEXT_DIM))
    lx, lw = IX + 252, IW - 252
    for j, (lab, v) in enumerate((("Kamp bossu ×2", "+2"), ("Kutsal Rün Taşı", "+1"))):
        yy = y + 36 + j * 38
        _zebra(S, lx, yy, lw, j)
        S.art(uiglyph("enemy" if j == 0 else "relic", lx + 10, yy + 7, 22, "#F06A5A" if j == 0 else "#F2C14E", GROOVE, w=2.6))
        S.text(tx(lx + 44, yy + 24, lab, SC["t_body"], INK))
        S.text(tx(lx + lw - 14, yy + 25, v, SC["t_head"], GOOD, anchor="end"))
    yy = y + 36 + 2 * 38 + 8
    S.art(L(f"M{lx} {yy - 4} H{lx + lw}", GROOVE, 2) + L(f"M{lx} {yy - 2} H{lx + lw}", "#4A4655", 1))
    S.text(tx(lx + 14, yy + 22, "Harcanabilir", SC["t_body"], TEXT_DIM))
    S.art(krp_icon(lx + lw - 70, yy + 6, 22))
    S.text(tx(lx + lw - 14, yy + 24, "6", SC["t_head"], INK, anchor="end"))
    y += 172
    # camp bosses defeated
    section(S, IX, y, IW, "Yenilen kamp bossları", "2", "bell")
    for j, camp in enumerate(("Kamp 1", "Kamp 3", "Kamp 4")):
        bx_ = IX + j * 96
        done = j < 2
        S.text(tx(bx_ + 36, y + 128, camp, SC["t_cap"], INK if done else TEXT_MUTED, "head", anchor="middle"))
        S.art(socket(bx_, y + 36, 72, c=16, collar=6, tone="danger" if done else "disabled", seed=f"rb{j}", depth=3) +
              (glow(bx_ + 36, y + 72, 30, "#B266FF", 0.6, 0) if done else "") +
              uiglyph("enemy", bx_ + 18, y + 54, 36, "#B266FF" if done else "#6E6974", GROOVE, w=2.8))
        if done:
            S.art(block(bx_ + 48, y + 80, 26, 26, 6, "light", 2, seed="rbs", speck=False, cracked=False, chip=False) +
                  uiglyph("check", bx_ + 52, y + 83, 18, CARVED, "#FFFFFF", shadow=False))
    y += 144
    # experience progress (before → after; a lit rune crystal marks a new step)
    section(S, IX, y, IW, "Deneyim", None, "prism")
    for j, (k, a, b, new) in enumerate(rows_exp):
        yy = y + 32 + j * 40
        _zebra(S, IX, yy, IW, j, 38)
        S.art(uiglyph(STAT_GLYPH[k], IX + 10, yy + 8, 22, "#F2C14E", GROOVE, w=2.6))
        S.text(tx(IX + 44, yy + 25, STAT_TR[k], SC["t_body"], INK))
        S.text(tx(IX + IW - 96, yy + 26, str(a), SC["t_head"], TEXT_MUTED, anchor="end"))
        S.art(uiglyph("arrow_r", IX + IW - 86, yy + 10, 18, "#7A8298", GROOVE, shadow=False))
        S.text(tx(IX + IW - 44, yy + 26, str(b), SC["t_head"], GOOD, anchor="end"))
        if new:      # a new experience step: the Grace-tree sprout lit in rune light (it feeds a tree requirement)
            S.art(well(IX + IW - 34, yy + 6, 26, 26, 6, "#1E2A3A", None, depth=1) + glow(IX + IW - 21, yy + 19, 16, RUNE, 0.35, 0) +
                  uiglyph("tree", IX + IW - 31, yy + 9, 20, RUNE, GROOVE))
    y += 32 + 40 * len(rows_exp) + 24
    # actions
    bw = 3 * 168 + 2 * 16
    bx = X + W / 2 - bw / 2
    S.inst("rune / button / secondary / normal", bx - PAD, y - PAD, {0: "Ana menü"})
    S.inst("rune / button / secondary / normal", bx + 184 - PAD, y - PAD, {0: "Yeni koşu"})
    S.inst("rune / button / primary / normal", bx + 368 - PAD, y - PAD, {0: "Tekrar oyna"})
    assert y + 45 <= Y + H - 24, ("run end overflow", y + 45, Y + H - 24)
    SCREENS.append(S)


def build_meta():
    """Meta components (page 13, family 'meta')."""
    fam = "meta"
    for st in ("primary", "normal", "hover", "on", "danger", "disabled"):
        lab, g = {"primary": ("Devam et", "play"), "danger": ("Çıkış", "door")}.get(st, ("Lütuf Ağacı", "tree"))
        b, t = meta_button(PAD, PAD, 376, lab, g, st)
        add(fam, "menu-button", st, 376 + 2 * PAD, 53 + 2 * PAD, b, t)
    for st in ("owned", "buyable", "krp", "exp", "planned", "closed", "selected"):
        add(fam, "grace-node", st, 32 + 2 * PAD, 34 + 2 * PAD, grace_node(PAD + 16, PAD + 16, st if st != "selected" else "exp", "sentinel", sel=st == "selected"))
    for st in ("owned", "open", "closed", "bond"):
        d = f"M{PAD + 4} {PAD + 8} H{PAD + 116}"
        body = {"owned": L(d, GROOVE, 6) + L(d, "#F2C14E", 2.2), "open": L(d, GROOVE, 5) + L(d, RUNE, 1.8, ' stroke-opacity="0.85"'),
                "closed": L(d, GROOVE, 4) + L(d, "#3A3F55", 1.4),
                "bond": "".join(P(oct_(PAD + 4 + i * 12 - 2.5, PAD + 8 - 2.5, 5, 5, 1.5), "#8C8792") for i in range(10))}[st]
        add(fam, "grace-link", st, 120 + 2 * PAD, 16 + 2 * PAD, body)
    for st, ok in (("ok", True), ("poor", False)):
        b, t = cost_badge(PAD + 25, PAD, 2, ok)
        add(fam, "cost-badge", st, 50 + 2 * PAD, 22 + 2 * PAD, b, t)
    b, t = exp_badge(PAD + 23, PAD, 2, 3)
    add(fam, "exp-badge", "", 46 + 2 * PAD, 20 + 2 * PAD, b, t)
    for st, nm, pts in (("selected", "Fırtına", 12), ("normal", "Ateş Hattı", 30), ("renaming", "Buz Yolu", 0), ("empty", "", 0)):
        els = profile_card(PAD, PAD, 426, 192, nm, pts, st)
        S_ = Screen("tmp", 10, 10)
        S_.els = els
        body = "".join(e["svg"] if e["k"] == "art" else (f'<g transform="translate({e["x"]} {e["y"]})">{BYID_LATE(e["id"], e["over"])}</g>' if e["k"] == "inst" else "") for e in els)
        add(fam, "profile-card", st, 426 + 2 * PAD, 197 + 2 * PAD, body, [e["t"] for e in els if e["k"] == "text"])
    for kind in ("defeat", "victory"):
        b, t = title_banner(PAD, PAD, 520, kind)
        add(fam, "title-banner", kind, 520 + 2 * PAD, 72 + 2 * PAD, b, t)
    add(fam, "emblem", "", 160 + 2 * PAD, 160 + 2 * PAD, emblem(PAD + 80, PAD + 84, 128))


def BYID_LATE(cid, over):
    """Inline a component already built (buttons are built before 'meta') into a component body (art + its texts)."""
    c = next(c for c in COMPS if c.id == cid)
    ts = [dict(t, s=over.get(str(i), t["s"])) for i, t in enumerate(c.texts)]
    return c.body + "".join(text_svg(dict(t, s=tr_upper(t["s"]) if t["font"] == "head" else t["s"])) for t in ts)


BUILDERS.append(("meta", build_meta))
META_SCREENS = [screen_main_menu, screen_account, screen_grace, lambda: screen_run_end("defeat"), lambda: screen_run_end("victory")]


# ================================================================ 17. skill-tree language (round 7 scope addition, user
# 2026-11-20: "design all the meta UIs; the skill trees should feel like a big ARPG passive tree" — genre inspiration only,
# drawn in our own rune/stone language). Shared: viewport clipping, pan/zoom HUD (zoom keys, minimap), constellation
# nodes (path / notable / keystone / gate / hub), states (allocated / available / unreachable / planned), tooltip card.
UI_GLYPHS.update({
    "fit":    ["M4 9 V4 H9", "M15 4 H20 V9", "M20 15 V20 H15", "M9 20 H4 V15"],
    "search": ["M10 3.5 L14.6 5.4 L16.5 10 L14.6 14.6 L10 16.5 L5.4 14.6 L3.5 10 L5.4 5.4 Z", "M15 15 L20.5 20.5"],
    "gate":   ["F:M5 21 V9 L12 3 L19 9 V21 H15 V13 L12 10.5 L9 13 V21 Z"],
    "reset":  ["M6 12 A6 6 0 1 0 8 7.5", "F:M3 4 L9.5 5 L5 10 Z"],
})


def _clip_seg(x1, y1, x2, y2, R):
    """Liang–Barsky: the part of a segment inside R = (x0, y0, x1, y1), or None."""
    rx0, ry0, rx1, ry1 = R
    dx, dy = x2 - x1, y2 - y1
    t0, t1 = 0.0, 1.0
    for p, q in ((-dx, x1 - rx0), (dx, rx1 - x1), (-dy, y1 - ry0), (dy, ry1 - y1)):
        if p == 0:
            if q < 0:
                return None
        else:
            t = q / p
            if p < 0:
                t0 = max(t0, t)
            else:
                t1 = min(t1, t)
    if t0 > t1:
        return None
    return x1 + dx * t0, y1 + dy * t0, x1 + dx * t1, y1 + dy * t1


def cpoly(pts, R):
    """A polyline clipped to the viewport R as one path (consecutive visible pieces joined)."""
    d, last = [], None
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        c = _clip_seg(x1, y1, x2, y2, R)
        if not c:
            last = None
            continue
        a, b, c2, d2 = c
        if last is None or abs(last[0] - a) > 0.01 or abs(last[1] - b) > 0.01:
            d.append(f"M{f(a)} {f(b)}")
        d.append(f"L{f(c2)} {f(d2)}")
        last = (c2, d2)
    return "".join(d)


def inside(x, y, R, m=0):
    return R[0] + m <= x <= R[2] - m and R[1] + m <= y <= R[3] - m


HIDE_UNDER = []   # round 8: zoomed views — stones that would peek out from under the minimap are not drawn
KEEPOUT = []      # HUD rects (minimap, zoom keys, legend, top row) that tree labels must not run under
PLACED = []       # rects already used by labels / node stones in the current scene (labels never overlap them)


def rect_hits(rect, rects):
    x0, y0, x1, y1 = rect
    return any(not (x1 < kx0 or x0 > kx1 or y1 < ky0 or y0 > ky1) for kx0, ky0, kx1, ky1 in rects)


def name_label(S, cx, y, name, col, R, chars=14, node=None):
    """Zoomed-in node name: up to two 13 px lines on a small dark plate (reads over links). Tried below the stone, then
    (round 8) above, right and left of it; dropped only when every place leaves the viewport or hits a stone, label
    or HUD piece."""
    lines = wrap(name, chars)[:2]
    if len(lines) == 2 and len(lines[1]) <= 4:
        lines = [lines[0] + " " + lines[1]]
    w = max(len(l_) for l_ in lines) * 7.3 + 14
    h = 17 * len(lines) + 4
    cands = [(cx - w / 2, y)]
    if node:
        ncx, ncy, nr = node
        cands += [(ncx - w / 2, ncy - nr - 5 - h), (ncx + nr + 6, ncy - h / 2), (ncx - nr - 6 - w, ncy - h / 2)]
    for x0, y0 in cands:
        if not (R[0] + 6 <= x0 and x0 + w <= R[2] - 6 and R[1] + 6 <= y0 and y0 + h <= R[3] - 6):
            continue
        if rect_hits((x0, y0, x0 + w, y0 + h), KEEPOUT + PLACED):
            continue
        PLACED.append((x0 - 2, y0 - 2, x0 + w + 2, y0 + h + 2))
        S.art(P(oct_(x0, y0, w, h, 5), "#12141F", ' fill-opacity="0.82"'))
        for j, ln in enumerate(lines):
            S.text(tx(x0 + w / 2, y0 + 15 + j * 17, ln, SC["t_cap"], col, anchor="middle"))
        return True
    return False


def zoom_keys(S, x, y, pct):
    """Bottom-right zoom controls: + / − / fit as 44 px stone keys and the zoom value plate (pan = drag, wheel = zoom)."""
    for i, g in enumerate(("plus", "minus", "fit")):
        S.art(btn_body(x, y + i * 52, 44, 40, "light", "normal", "zk" + g)[0] + uiglyph(g, x + 11, y + i * 52 + 8, 22, CARVED, "#FFFFFF", shadow=False))
    S.art(well(x - 6, y + 160, 56, 26, 6, FIELD_LIT, None, depth=2))
    S.text(tx(x + 22, y + 178, pct, SC["t_cap"], INK, anchor="middle"))


def minimap(S, x, y, w, h, pts, view, cols):
    """Minimap well: every node as a dot (state colour), the current view as a gold frame."""
    S.art(panel_frame(x, y, w, h, c=12, rim=6, depth=4, seed="mini", frieze=False, gems=False, field=WELL))
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    bx0, by0, bx1, by1 = min(xs), min(ys), max(xs), max(ys)
    k = min((w - 24) / (bx1 - bx0), (h - 24) / (by1 - by0))
    ox, oy = x + w / 2 - (bx0 + bx1) / 2 * k, y + h / 2 - (by0 + by1) / 2 * k
    dots = "".join(P(oct_(ox + p[0] * k - 1.6, oy + p[1] * k - 1.6, 3.2, 3.2, 1), c) for p, c in zip(pts, cols))
    vx0, vy0, vx1, vy1 = view
    S.art(dots + f'<path d="{oct_(ox + vx0 * k, oy + vy0 * k, (vx1 - vx0) * k, (vy1 - vy0) * k, 3)}" fill="#F2C14E" fill-opacity="0.08" stroke="#F2C14E" stroke-width="2"/>')


# ---------------------------------------------------------------- Grace Tree: overview + detail (same tree language)
def grace_scene(S, X, Y, W, H, sel_id, zoom=1.0, focus=None, names=False):
    """Draw the Grace tree inside the frame (X, Y, W, H): rings, links, nodes, badges, sector plates — at `zoom` around
    `focus` (overview coordinates), clipped to the viewport (the tree pans/zooms instead of scrolling)."""
    g, reg = grace_data()
    N = {n["id"]: n for n in g["nodes"]}
    owned = {i for i in N if reg[i]["implementation_status"] == "start_open"} | {"D00", "D01", "D02", "DR01", "DT01", "DT02", "DM01"}
    st = grace_status(N, reg, owned, META_STATS, META_BAL)
    cx, cy = X + W / 2, Y + H / 2 + 6
    pos0, sector, gstep = grace_layout(N, cx, cy)
    fx, fy = focus or (cx, cy)
    T_ = lambda x, y: (cx + (x - fx) * zoom, cy + (y - fy) * zoom)
    pos = {i: T_(p[0], p[1]) + (p[2], p[3]) for i, p in pos0.items()}
    R = (X + 22, Y + 22, X + W - 22, Y + H - 22)
    k = 1.0 if zoom <= 1 else 1.35
    sig = {k_: s_ for k_, _, s_ in GRACE_SECTIONS}
    ocx, ocy = T_(cx, cy)
    rings = ""
    for key, (a0, a1) in sector.items():
        dm = max(pos0[i][3] for i in N if N[i]["section"][:3] == key)
        for d in range(0, dm + 1):
            r = (92 + gstep[key] * d) * zoom
            pts = [(ocx + r * math.cos(a0 + (a1 - a0) * t / 24), ocy + r * math.sin(a0 + (a1 - a0) * t / 24)) for t in range(25)]
            dd = cpoly(pts, R)
            if dd:
                rings += L(dd, "#1A1C2A", 3) + L(dd, "#2B2F46", 1, ' stroke-opacity="0.8"')
        a = a0 - math.radians(1.25)
        re_ = (92 + gstep[key] * dm + 24) * zoom
        dd = cpoly([(ocx + 64 * zoom * math.cos(a), ocy + 64 * zoom * math.sin(a)), (ocx + re_ * math.cos(a), ocy + re_ * math.sin(a))], R)
        if dd:
            rings += L(dd, "#1A1C2A", 3)
    S.art(rings)
    links = ""
    for i, n in N.items():
        for p in n["parents_all"] + n["parents_any"]:
            (x1, y1, _, _), (x2, y2, _, _) = pos[p], pos[i]
            mx, my = (x1 + x2) / 2, (y1 + y2) / 2
            qx, qy = ocx + (mx - ocx) * 0.86, ocy + (my - ocy) * 0.86
            pts = [((1 - t) ** 2 * x1 + 2 * (1 - t) * t * qx + t * t * x2, (1 - t) ** 2 * y1 + 2 * (1 - t) * t * qy + t * t * y2)
                   for t in [j / 12 for j in range(13)]]
            d = cpoly(pts, R)
            if not d:
                continue
            if st[p] == "owned" and st[i] == "owned":
                links += L(d, GROOVE, 6 * k) + L(d, "#F2C14E", 2.2 * k) + L(d, "#F2C14E", 8 * k, ' stroke-opacity="0.12"')
            elif st[p] == "owned" and st[i] in ("buyable", "krp", "exp"):
                links += L(d, GROOVE, 5 * k) + L(d, RUNE, 1.8 * k, ' stroke-opacity="0.85"')
            else:
                links += L(d, GROOVE, 4 * k) + L(d, "#3A3F55" if st[i] != "planned" else "#2E3142", 1.4 * k)
        for p in n.get("links_visual", []):
            (x1, y1, _, _), (x2, y2, _, _) = pos[p], pos[i]
            Ln = math.hypot(x2 - x1, y2 - y1)
            for t_ in range(1, int(Ln / (12 * k))):
                q = t_ * 12 * k / Ln
                bx_, by_ = x1 + (x2 - x1) * q, y1 + (y2 - y1) * q
                if inside(bx_, by_, R, 3):
                    links += P(oct_(bx_ - 2.5 * k, by_ - 2.5 * k, 5 * k, 5 * k, 1.5), "#8C8792")
    S.art(links)
    nodes, vis = "", []
    r_ = 16 * k
    for i, (x_, y_, a_, d_) in pos.items():
        if i == "D00" or not inside(x_, y_, R, r_ + 4) or rect_hits((x_ - r_ - 4, y_ - r_ - 4, x_ + r_ + 4, y_ + r_ + 4), HIDE_UNDER):
            continue
        rr = r_ * (1.18 if N[i]["cost"] >= 2 else 1.0)          # costlier discoveries are bigger stones (notable read)
        nodes += grace_node(x_, y_, st[i], sig[N[i]["section"][:3]], r=rr, sel=i == sel_id)
        vis.append(i)
    if inside(ocx, ocy, R, 44 * k):
        s_ = 80 * k
        nodes += socket(ocx - s_ / 2, ocy - s_ / 2, s_, c=18 * k, collar=7, tone="gold", seed="groot", depth=4) + \
            glow(ocx, ocy, 36 * k, "#FFD86B", 0.55, 8) + krp_icon(ocx - 24 * k, ocy - 26 * k, 48 * k)
    S.art(nodes)
    rr_ = lambda i: r_ * (1.18 if N[i]["cost"] >= 2 else 1.0)
    PLACED[:] = [(pos[i][0] - rr_(i) - 3, pos[i][1] - rr_(i) - 3, pos[i][0] + rr_(i) + 3, pos[i][1] + rr_(i) + 3) for i in vis]
    if inside(ocx, ocy, R, 44 * k):
        PLACED.append((ocx - 44 * k, ocy - 44 * k, ocx + 44 * k, ocy + 44 * k))
    prio = {"owned": 1, "buyable": 1, "exp": 1, "krp": 1, "closed": 2, "planned": 3}
    vis.sort(key=lambda i: (i != sel_id, prio[st[i]]))
    for i in vis:
        s_ = st[i]
        x_, y_, _, _ = pos[i]
        by_ = y_ + rr_(i) + 2
        if names and s_ == "exp":       # pills only at detail zoom; the overview shows the pip on the stone (round 8)
            q = next(q for q in N[i]["requirements"] if META_STATS.get(q["stat"], 0) < q["min"])
            put(S, exp_badge(x_, by_, META_STATS.get(q["stat"], 0), q["min"]))
            PLACED.append((x_ - 25, by_ - 1, x_ + 25, by_ + 19))
            by_ += 20
        elif names and s_ in ("buyable", "krp") and N[i]["cost"] > 0:
            put(S, cost_badge(x_, by_, N[i]["cost"], s_ == "buyable"))
            PLACED.append((x_ - 23, by_ - 1, x_ + 23, by_ + 19))
            by_ += 20
        if names:                         # detail zoom: every visible node is named (13 px, up to two lines, on a plate)
            name_label(S, x_, by_ + 2, N[i]["name_tr"], INK if s_ not in ("planned", "closed") else TEXT_MUTED, R,
                       node=(x_, y_, rr_(i)))
    # sector plates (round 8): searched outward along the sector's bisector (± a few degrees) for a place that hits
    # no stone, label, HUD piece or the title lintel and stays ≥ 14 px inside the frame
    obst = [(pos[i][0] - rr_(i) - 4, pos[i][1] - rr_(i) - 4, pos[i][0] + rr_(i) + 4, pos[i][1] + rr_(i) + 4)
            for i in N if i != "D00" and inside(pos[i][0], pos[i][1], R, -30)] + PLACED + KEEPOUT + \
        [(X + W / 2 - 196, Y - 28, X + W / 2 + 196, Y + 30)]
    for key, nm, s_ in GRACE_SECTIONS:
        a0, a1 = sector[key]
        am = (a0 + a1) / 2
        ids_ = [i for i in N if N[i]["section"][:3] == key]
        r_out = max(math.hypot(pos[i][0] - ocx, pos[i][1] - ocy) for i in ids_)
        w_ = cinzel_w(tr_upper(nm), SC["t_cap"]) + 44
        spot = None
        for dr in range(int(-60 * zoom), 200, 6):
            for da in (0, 3, -3, 6, -6, 10, -10, 15, -15):
                a = am + math.radians(da)
                lx, ly = ocx + (r_out + 30 + dr) * math.cos(a), ocy + (r_out + 30 + dr) * math.sin(a)
                rect = (lx - w_ / 2 - 3, ly - 15, lx + w_ / 2 + 3, ly + 15)
                if rect[0] < X + 26 or rect[2] > X + W - 26 or rect[1] < Y + 26 or rect[3] > Y + H - 26:
                    continue
                if not rect_hits(rect, obst):
                    spot = (lx, ly, rect)
                    break
            if spot:
                break
        if not spot:
            continue
        lx, ly, rect = spot
        obst.append(rect)
        S.art(block(lx - w_ / 2, ly - 12, w_, 24, 6, "dark", 3, seed="sec" + key, speck=False, cracked=False) +
              carved_rune(s_, lx - w_ / 2 + 7, ly - 8, 15, RUNE, lip=GROOVE, lip_op=0.9, w=3.0))
        S.text(tx(lx + 11, ly + 5, nm, SC["t_cap"], INK, "head", anchor="middle"))
    return N, st, pos0


def grace_detail_card(S, N, st, sel_id):
    rp_frame(S)
    sig = {k_: s_ for k_, _, s_ in GRACE_SECTIONS}
    n = N[sel_id]
    s_ = st[sel_id]
    y = RP_IY
    S.art(socket(RP_IX, y, 96, c=20, collar=7, seed="gsel", depth=4) +
          f'<g transform="translate({RP_IX + 48} {y + 48}) scale(2.4) translate({-(RP_IX + 48)} {-(y + 48)})">{grace_node(RP_IX + 48, y + 48, s_, sig[n["section"][:3]], r=16)}</g>')
    S.text(tx(RP_IX + 116, y + 34, n["name_tr"], SC["t_title"], INK, "head"))
    S.text(tx(RP_IX + 116, y + 60, dict((k, v) for k, v, _ in GRACE_SECTIONS)[n["section"][:3]], SC["t_body"], TEXT_DIM))
    chip = {"owned": ("check", "Sahip", "#F2C14E"), "buyable": ("plus", "Alınabilir", RUNE), "krp": ("lock", "KRP bekliyor", BAD),
            "exp": ("hourglass", "Deneyim bekliyor", INK), "planned": ("lock", "Yakında", TEXT_MUTED), "closed": ("lock", "Kapalı yol", TEXT_MUTED)}[s_]
    cwid = 40 + cinzel_w(tr_upper(chip[1]), SC["t_cap"])
    S.art(well(RP_IX + 116, y + 70, cwid, 26, 6, FIELD_LIT, None, depth=2) + uiglyph(chip[0], RP_IX + 122, y + 74, 18, chip[2], GROOVE))
    S.text(tx(RP_IX + 146, y + 88, chip[1], SC["t_cap"], INK, "head"))
    y += 120
    section(S, RP_IX, y, RP_IW, "Açar", None, "prism")
    text = re.sub(r"\*\*v1\.1:\*\*.*$", "", n["text_tr"]).strip()
    for j, line in enumerate(wrap(text, 46)[:3]):
        S.text(tx(RP_IX, y + 54 + j * 24, line, SC["t_body"], INK))
    y += 54 + 3 * 24
    section(S, RP_IX, y, RP_IW, "Bedel", None, "sentinel")
    S.art(glow(RP_IX + 24, y + 58, 26, "#FFD86B", 0.4, 0) + krp_icon(RP_IX + 4, y + 38, 40))
    S.text(tx(RP_IX + 56, y + 70, str(n["cost"]), SC["t_num"], INK, weight=800))
    S.text(tx(RP_IX + RP_IW, y + 66, f"Harcanabilir {META_BAL}", SC["t_body"], TEXT_DIM, anchor="end"))
    y += 96

    def node_rows(title, sigil, ids, y):
        section(S, RP_IX, y, RP_IW, title, None, sigil)
        yy = y + 32
        for j, p in enumerate(ids):
            _zebra(S, RP_IX, yy, RP_IW, j, 40)
            S.art(grace_node(RP_IX + 22, yy + 20, st[p], sig[N[p]["section"][:3]], r=14))
            S.text(tx(RP_IX + 48, yy + 26, N[p]["name_tr"], SC["t_body"], INK))
            ok = st[p] == "owned"
            S.art(uiglyph("check" if ok else "lock", RP_IX + RP_IW - 30, yy + 9, 20, GOOD if ok else TEXT_MUTED, GROOVE))
            yy += 42
        return yy + 14
    y = node_rows("Önkoşullar", "marker", n["parents_all"] + n["parents_any"], y)
    reqs = n.get("requirements", [])
    if reqs:
        section(S, RP_IX, y, RP_IW, "Deneyim şartı", None, "current")
        yy = y + 32
        for q in reqs:
            have = META_STATS.get(q["stat"], 0)
            ok = have >= q["min"]
            S.text(tx(RP_IX, yy + 18, STAT_TR[q["stat"]], SC["t_body"], INK))
            S.art(bar(RP_IX, yy + 28, RP_IW - 92, 16, min(1, have / q["min"]), GOOD if ok else "#F2C14E", segs=q["min"] if q["min"] <= 10 else 10))
            S.text(tx(RP_IX + RP_IW - 30, yy + 42, f"{min(have, q['min'])} / {q['min']}", SC["t_body"], GOOD if ok else INK, anchor="end"))
            S.art(uiglyph("check" if ok else "hourglass", RP_IX + RP_IW - 22, yy + 28, 18, GOOD if ok else TEXT_DIM, GROOVE))
            yy += 60
        y = yy + 8
    kids = [i for i, m in N.items() if sel_id in m["parents_all"] + m["parents_any"]][:3]
    if kids:
        y = node_rows("Sonra açılır", "hunter", kids, y)
    by = RP_BOT - 45
    tone = "gold" if s_ == "buyable" else "disabled"
    bx = RP_X + RP_W / 2 - 116
    S.art(block(bx, by, 232, 40, 8, tone, 5, seed="gunlock", speck_k=0.6, cracked=False, avoid=[(bx + 14, by + 6, 204, 28)]) +
          well(bx + 152, by + 7, 70, 26, 6, "#5A3A10" if tone == "gold" else "#67626D", None, depth=2) + krp_icon(bx + 157, by + 9, 20))
    S.text(tx(bx + 78, by + 25.5, "Aç", SC["t_body"], T(tone)["ink"], "head", anchor="middle"))
    S.text(tx(bx + 212, by + 25.5, str(n["cost"]), SC["t_body"], "#FFE9A8" if tone == "gold" else "#3A3640", anchor="end"))
    assert y <= by - 12, ("grace detail overflow", y, by)


def screen_grace_v2(sel_id="DT10", detail=False):
    S = Screen("rune / meta / lütuf ağacı" + (" · yakın" if detail else ""), 1920, 1080, anchor="meta 1920×1080 (over the game backdrop)")
    S.inst("rune / button / icon-prev / normal", SC["edge"] - PAD, TOP - PAD)
    meta_topplaque(S, SC["edge"] + 56, 360)
    X, Y, W, H = SC["edge"], PANEL_TOP, RP_X - 24 - SC["edge"], RP_H
    S.art(panel_frame(X, Y, W, H, c=20, rim=12, depth=8, seed="grace", frieze=True, frieze_lit=2, field=WELL))
    put(S, lintel(X + W / 2 - 192, Y - 24, 384, 44, seed="grace-l", title="Lütuf Ağacı", size=22))
    KEEPOUT[:] = [(X + 20, Y + H - 210, X + 300, Y + H), (X + W - 90, Y + H - 230, X + W, Y + H)]
    HIDE_UNDER[:] = [(X + 22, Y + H - 28 - 174, X + 28 + 260 + 6, Y + H - 22)] if detail else []
    if detail:
        g, reg = grace_data()
        N0 = {n["id"]: n for n in g["nodes"]}
        p0, _, _ = grace_layout(N0, X + W / 2, Y + H / 2 + 6)
        ids = [i for i in N0 if N0[i]["section"].startswith("3.4")]
        fx = sum(p0[i][0] for i in ids) / len(ids)
        fy = sum(p0[i][1] for i in ids) / len(ids)
        N, st, pos0 = grace_scene(S, X, Y, W, H, sel_id, zoom=2.7, focus=(fx, fy), names=True)
        # minimap (bottom-left) + zoom keys
        cx, cy = X + W / 2, Y + H / 2 + 6
        vw, vh = (W - 44) / 2.7, (H - 44) / 2.7
        cols = [{"owned": "#F2C14E", "buyable": RUNE, "krp": BAD, "exp": INK}.get(st.get(i, ""), "#4A4655") for i in pos0]
        minimap(S, X + 28, Y + H - 28 - 168, 260, 168, [(p[0], p[1]) for p in pos0.values()],
                (fx - vw / 2, fy - vh / 2, fx + vw / 2, fy + vh / 2), cols)
        zoom_keys(S, X + W - 28 - 50, Y + H - 28 - 190, "%270")
    else:
        KEEPOUT.append((X + 20, Y + H - 84, X + 640, Y + H))
        N, st, _ = grace_scene(S, X, Y, W, H, sel_id)
        lg = [("owned", "Sahip"), ("buyable", "Alınabilir"), ("krp", "KRP bekliyor"), ("exp", "Deneyim"), ("planned", "Yakında")]
        lx0, ly0 = X + 28, Y + H - 52
        S.art(well(lx0 - 8, ly0 - 22, 4 + sum(48 + len(t_) * 8.2 for _, t_ in lg), 44, 10, FIELD, None, depth=2))
        xx = lx0
        for s_, lab in lg:
            S.art(grace_node(xx + 12, ly0, s_, "prism", r=12))
            S.text(tx(xx + 30, ly0 + 5, lab, SC["t_cap"], INK))
            xx += 48 + len(lab) * 8.2
        zoom_keys(S, X + W - 28 - 50, Y + H - 28 - 190, "%100")
    grace_detail_card(S, N, st, sel_id)
    SCREENS.append(S)


# ---------------------------------------------------------------- Specialization web (Uzmanlık Ağı, 202 nodes)
SPEC_SECTIONS = {   # GDD section → (short name, anchor angle°, stave, family tint for the region's faint nebula)
    "4.6": ("Zehir", -166, "trapper", FAMILY["poison"]), "4.5": ("Su", -140, "current", FAMILY["water"]),
    "4.2": ("Ateş", -114, "hunter", FAMILY["fire"]), "4.3": ("Buz", -88, "piercer", FAMILY["ice"]),
    "4.4": ("Elektrik", -62, "ricochet", FAMILY["electric"]), "4.7": ("Simya", -22, "prism", "#D6FFF4"),
    "4.8": ("Kule", 28, "sentinel", "#C9B796"), "4.9": ("Tüccar", 80, "harvest", "#F7C452"),
    "4.10": ("Yapılar", 128, "marker", "#6FF0D0"), "4.11": ("Eserler", 172, "bell", "#F2C14E"),
    "4.12": ("Köprüler", None, "resonance", "#FFFFFF"), "4.1": ("Merkez", None, "resonance", "#FFFFFF")}
GATE_ANGLE = {"U01": -114, "U02": 28, "U03": 80, "U04": 128, "U05": 172}
OATH_TR = {"U01": "Rün Uyanışı", "U02": "Mimarın Yemini", "U03": "Kervan Yemini", "U04": "Kâşifin Yemini", "U05": "Eser Muhafızı"}


def spec_data():
    root = _root_dir()
    s = json.loads((root / "data/meta/specialization_v1.json").read_text())
    tr_nodes(s["nodes"])
    reg = {n["node_id"]: n for n in json.loads((root / "data/meta/meta_registry_v1.json").read_text())["nodes"] if n["tree"] == "specialization"}
    return s, reg


def sec_key(n):
    return n["section"].split(" ")[0].rstrip(".")


_SPEC_POS = {}


def spec_layout(N):
    """World layout (deterministic, round 7): hub at 0,0, five oath gates on a ring; every GDD cluster is a layered
    'arm' on its own ray — BFS depth from its entry runs outward along the ray, the nodes of one depth spread across
    the ray ordered by their parents' offsets (few crossings); keystones that need two stones sit between them; hybrid
    bridges sit between the arms they join. A short overlap pass keeps the structure. x is stretched ×1.45."""
    if _SPEC_POS:
        return _SPEC_POS
    import collections
    par = {i: n["neighbors_any"] + n["requires_active_all"] for i, n in N.items()}
    size = {i: {"road": 10, "notable": 16, "keystone": 24, "origin": 28}[n["type"]] for i, n in N.items()}
    size["U00"] = 36
    pos = {"U00": (0.0, 0.0)}
    for gid, a in GATE_ANGLE.items():
        pos[gid] = (150 * math.cos(math.radians(a)), 150 * math.sin(math.radians(a)))
    others = [i for i in N if sec_key(N[i]) == "4.1" and i not in pos]
    free_angles = [-36, 3, 54, 104, 150, -146, -14]
    for j, i in enumerate(others):
        a = math.radians(free_angles[j % len(free_angles)])
        pos[i] = (88 * math.cos(a), 88 * math.sin(a))
    lat = {}
    for key, (nm, ang, _, _) in SPEC_SECTIONS.items():
        if ang is None:
            continue
        ids = [i for i in N if sec_key(N[i]) == key]
        inner = lambda i: [p for p in par[i] if sec_key(N[p]) == key]
        depth = {}

        def dep(i, seen=()):
            if i in depth:
                return depth[i]
            ps = [p for p in inner(i) if p not in seen]
            depth[i] = 0 if not ps else 1 + max(dep(p, seen + (i,)) for p in ps)
            return depth[i]
        for i in ids:
            dep(i)
        layers = collections.defaultdict(list)
        for i in ids:
            layers[depth[i]].append(i)
        r0 = 262 if key in ("4.2", "4.3", "4.4", "4.5", "4.6") else 236
        step, gapw = (58, 50) if key in ("4.2", "4.3", "4.4", "4.5", "4.6") else (60, 58)
        a = math.radians(ang)
        ux, uy, vx, vy = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
        for d in sorted(layers):
            v = layers[d]
            v.sort(key=lambda i: (sum(lat[p] for p in inner(i) if p in lat) / max(1, len([p for p in inner(i) if p in lat])), i))
            for j, i in enumerate(v):
                ps = [lat[p] for p in inner(i) if p in lat]
                l_ = (j - (len(v) - 1) / 2) * gapw
                if ps and len(v) == 1:
                    l_ = sum(ps) / len(ps)
                lat[i] = l_
                rr = r0 + d * step
                pos[i] = (ux * rr + vx * l_, uy * rr + vy * l_)
    for i in N:      # hybrid bridges: between the stones they need, pushed a little outward
        if i not in pos:
            ps = [pos[p] for p in par[i] if p in pos]
            mx, my = (sum(p[0] for p in ps) / len(ps), sum(p[1] for p in ps) / len(ps)) if ps else (0.0, 420.0)
            r = math.hypot(mx, my) + 0.01
            pos[i] = (mx / r * (r + 46), my / r * (r + 46))
    P0 = {i: list(v) for i, v in pos.items()}
    cur = {i: list(v) for i, v in pos.items()}
    fixed = {"U00", *GATE_ANGLE}
    ids = list(cur)
    for it in range(90):
        F = {i: [0.0, 0.0] for i in ids}
        for x_ in range(len(ids)):
            ia = ids[x_]
            for y_ in range(x_ + 1, len(ids)):
                ib = ids[y_]
                dx, dy = cur[ia][0] - cur[ib][0], cur[ia][1] - cur[ib][1]
                dmin = size[ia] + size[ib] + 22
                d2 = dx * dx + dy * dy
                if d2 < dmin * dmin:
                    d = math.sqrt(d2) + 0.01
                    push = (dmin - d) * 0.5
                    F[ia][0] += dx / d * push
                    F[ia][1] += dy / d * push
                    F[ib][0] -= dx / d * push
                    F[ib][1] -= dy / d * push
        for i in ids:
            if i in fixed:
                continue
            cur[i][0] += max(-6, min(6, F[i][0] + (P0[i][0] - cur[i][0]) * 0.05))
            cur[i][1] += max(-6, min(6, F[i][1] + (P0[i][1] - cur[i][1]) * 0.05))
    for i in cur:
        _SPEC_POS[i] = (cur[i][0] * 1.45, cur[i][1])
    return _SPEC_POS


SPEC_ALLOC_PRIORITY = ["4.1", "4.2", "4.4", "4.7", "4.6"]


def spec_state(N, reg, pts=28):
    """Mock profile 'Fırtına' (oath: rune): allocate scheduled nodes reachable from the rune gate, fire first, until 28 points."""
    par_any = {i: n["neighbors_any"] for i, n in N.items()}
    par_all = {i: n["requires_active_all"] for i, n in N.items()}
    alloc, used = {"U00", "U01"}, 1
    reachable = lambda i: (any(p in alloc for p in par_any[i]) if par_any[i] else True) and all(p in alloc for p in par_all[i]) and (par_any[i] or par_all[i])
    excl = {}
    for gname, pair in SPEC_EXCL.items():
        for i in pair:
            excl[i] = [j for j in pair if j != i]
    changed = True
    while changed:
        changed = False
        for key in SPEC_ALLOC_PRIORITY:
            for i in sorted(N):
                n = N[i]
                if i in alloc or sec_key(n) != key or reg[i]["implementation_status"] != "scheduled" or n["type"] == "origin":
                    continue
                if any(j in alloc for j in excl.get(i, [])):
                    continue
                if reachable(i) and used + n["cost"] <= pts:
                    alloc.add(i)
                    used += n["cost"]
                    changed = True
                    break
            if changed:
                break
    st = {}
    for i, n in N.items():
        if i in alloc:
            st[i] = "alloc"
        elif reg[i]["implementation_status"] == "planned":
            st[i] = "planned"
        elif n["type"] == "origin":
            st[i] = "gate"
        elif reachable(i) and not any(j in alloc for j in excl.get(i, [])):
            st[i] = "avail"
        else:
            st[i] = "far"
    return st, used


SPEC_EXCL = {}


def web_node(cx, cy, kind, st, sigil, k=1.0, hit=False, hybrid=False, excl=False):
    """Constellation stone. kind: road (small bead) / notable (carved socket) / keystone (big tablet with a second carved
    frame) / origin (oath gate: an octagon turned 22.5°, gate glyph) / hub. st: alloc (gold-lit, glowing) / avail (rune
    light groove + soft halo = 'pulses' in game) / far (dark unreached stone) / planned (grey sealed, lock) / gate."""
    r = {"road": 10, "notable": 16, "keystone": 24, "origin": 28, "hub": 36}[kind] * k
    out = ""
    tone = {"planned": "disabled", "far": "dark"}.get(st, "light")
    if st == "alloc":
        out += glow(cx, cy, r + 14 * k, "#F2C14E", 0.5, 0)
    elif st == "avail":
        out += glow(cx, cy, r + 12 * k, RUNE, 0.35, 0)
    if hit:      # search match (round 8): a white reticle — soft white halo + four chunky inward wedges at the diagonals
        rr = r + 11 * k
        out += _circle(cx, cy, rr + 2 * k, "none", "#FFFFFF", 10 * k, 0.16)
        for i in range(4):
            a = math.radians(45 + i * 90)
            ox, oy = cx + rr * math.cos(a), cy + rr * math.sin(a)
            ix, iy = cx + (rr - 7 * k) * math.cos(a), cy + (rr - 7 * k) * math.sin(a)
            px, py = -math.sin(a) * 4.5 * k, math.cos(a) * 4.5 * k
            out += P(f"M{f(ox + px)} {f(oy + py)} L{f(ix)} {f(iy)} L{f(ox - px)} {f(oy - py)} Z", "#FFFFFF", f' stroke="{GROOVE}" stroke-width="{1.4 * k:.1f}"')
    if kind == "road":
        s = 2 * r
        out += block(cx - r, cy - r, s, s, r * 0.55, tone, 2, seed="wr", speck=False, cracked=False, chip=False)
        core = {"alloc": "#F2C14E", "avail": RUNE, "far": "#2A2D3D", "planned": "#6E6974", "gate": INK}[st]
        out += P(f"M{f(cx)} {f(cy - r * 0.42)} L{f(cx + r * 0.42)} {f(cy - 0.5)} L{f(cx)} {f(cy + r * 0.42 - 1)} L{f(cx - r * 0.42)} {f(cy - 0.5)} Z", core)
    elif kind == "origin":
        pts = [(cx + r * math.cos(math.radians(22.5 + i * 45)), cy + r * math.sin(math.radians(22.5 + i * 45))) for i in range(8)]
        d = "M" + " L".join(f"{f(px)} {f(py)}" for px, py in pts) + " Z"
        inner = [(cx + (r - 7 * k) * math.cos(math.radians(22.5 + i * 45)), cy + (r - 7 * k) * math.sin(math.radians(22.5 + i * 45))) for i in range(8)]
        d2 = "M" + " L".join(f"{f(px)} {f(py)}" for px, py in inner) + " Z"
        rim = "#FFC453" if st in ("alloc",) else "#AEB8CC"
        out += P(d, GROOVE) + f'<path d="{d}" fill="{rim}" stroke="{GROOVE}" stroke-width="2"/>' + P(d2, WELL)
        out += uiglyph("gate", cx - 12 * k, cy - 13 * k, 24 * k, "#F2C14E" if st == "alloc" else TEXT_DIM, GROOVE)
    else:
        s = 2 * r
        if kind == "keystone":   # the distinct frame: an outer carved ring of dark stone with 8 cut notches
            out += P(oct_(cx - r - 7 * k, cy - r - 7 * k, s + 14 * k, s + 14 * k, (s + 14 * k) * 0.29), GROOVE)
            out += P(oct_(cx - r - 5 * k, cy - r - 5 * k, s + 10 * k, s + 10 * k, (s + 10 * k) * 0.29),
                     "#C9A35A" if st == "alloc" else ("#5A6074" if st != "planned" else "#4A4652"))
            for i in range(8):
                a = math.radians(i * 45)
                px, py = cx + (r + 4 * k) * math.cos(a), cy + (r + 4 * k) * math.sin(a)
                out += P(oct_(px - 2 * k, py - 2 * k, 4 * k, 4 * k, 1), GROOVE)
        out += socket(cx - r, cy - r, s, c=s * 0.28, collar=max(3, 4 * k), tone=tone, seed="wn" + kind, depth=2)
        gc = {"alloc": "#F2C14E", "avail": INK, "far": "#565B70", "planned": "#77727E", "gate": INK}[st]
        gs = (18 if kind == "notable" else 26) * k
        out += carved_rune(sigil, cx - gs / 2, cy - gs / 2 - 0.5, gs, gc, lip=GROOVE, lip_op=0.9 if st != "planned" else 0.4, w=3.0)
        if st == "planned":      # round 8: 'Yakında' = the stone keeps its glyph, a small sealed lock pip on its rim
            q = max(11, r * 0.8)
            px, py = cx + r * 0.66 - q / 2, cy + r * 0.66 - q / 2
            out += P(oct_(px - 1.5, py - 1.5, q + 3, q + 3, (q + 3) * 0.3), GROOVE) + P(oct_(px, py, q, q, q * 0.3), "#8C8792")
            out += uiglyph("lock", px + 1.5, py + 1.2, q - 3, "#3A3640", "#ADA8B2", shadow=False)
        if st == "alloc":
            out += groove_ring(cx - r + 3, cy - r + 3, s - 6, s - 6, s * 0.24, col="#F2C14E", width=1.6, glow=False)
        elif st == "avail":
            out += groove_ring(cx - r + 3, cy - r + 3, s - 6, s - 6, s * 0.24, width=1.8)
    if hybrid:       # bridge node (+): a small rune-light diamond with a carved plus on the upper right
        bx, by = cx + r * 0.8, cy - r * 0.8
        q = 6 * k
        out += P(f"M{f(bx)} {f(by - q - 2)} L{f(bx + q + 2)} {f(by)} L{f(bx)} {f(by + q + 2)} L{f(bx - q - 2)} {f(by)} Z", GROOVE)
        out += P(f"M{f(bx)} {f(by - q)} L{f(bx + q)} {f(by)} L{f(bx)} {f(by + q)} L{f(bx - q)} {f(by)} Z", "#9FEFFF")
        out += L(f"M{f(bx - q * 0.5)} {f(by)} H{f(bx + q * 0.5)} M{f(bx)} {f(by - q * 0.5)} V{f(by + q * 0.5)}", GROOVE, 1.6 * k)
    return out


def excl_mark(x1, y1, x2, y2, k=1.0):
    """Exclusive pair: a blood-stone bar between the two stones with a split diamond in the middle (pick one)."""
    d = f"M{f(x1)} {f(y1)} L{f(x2)} {f(y2)}"
    mx, my = (x1 + x2) / 2, (y1 + y2) / 2
    q = 8 * k
    return (L(d, GROOVE, 7 * k) + L(d, "#AA3328", 2.4 * k, ' stroke-opacity="0.9"') +
            P(f"M{f(mx)} {f(my - q - 2)} L{f(mx + q + 2)} {f(my)} L{f(mx)} {f(my + q + 2)} L{f(mx - q - 2)} {f(my)} Z", GROOVE) +
            P(f"M{f(mx)} {f(my - q)} L{f(mx + q)} {f(my)} L{f(mx)} {f(my + q)} L{f(mx - q)} {f(my)} Z", "#B83C30") +
            L(f"M{f(mx - q * 0.45)} {f(my + q * 0.45)} L{f(mx + q * 0.45)} {f(my - q * 0.45)}", "#FFF1E6", 1.8 * k))


TYPE_TR = {"road": "Yol", "notable": "Önemli", "keystone": "Kilit taşı", "origin": "Yemin kapısı"}


def web_tooltip(x, y, nid, N, st, gN):
    """Hover card (340 wide): stone + name, kind · cost chip, effect (≤ 4 lines), requirements, 'Yakında' plate if planned."""
    n = N[nid]
    w = 360
    text = re.sub(r"\*\*v1\.1:\*\*.*$", "", n["text_tr"]).strip()
    lines = wrap(text, 42)[:4]
    reqs = []
    if n["neighbors_any"]:
        reqs.append("Bağlantı: " + " / ".join(N[p]["name_tr"] for p in n["neighbors_any"][:2]))
    if n["requires_active_all"]:
        reqs.append("Gerekli: " + " + ".join(N[p]["name_tr"] for p in n["requires_active_all"][:2]))
    if n["required_discovery_all"]:
        reqs.append("Lütuf: " + " + ".join(gN[p]["name_tr"] for p in n["required_discovery_all"][:2] if p in gN))
    reqs = [r_ for r_ in reqs if len(r_) <= 44] + [r_[:42] + "…" for r_ in reqs if len(r_) > 44]
    h = 84 + len(lines) * 22 + 12 + len(reqs) * 20 + 16
    S_ = Screen("tmp", 10, 10)
    S_.art(shadow_drop(x, y, w, h + 3, 10, 5) + block(x, y, w, h, 10, dict(TONES["dark"], outline="#C3BCC8", side="#857E8E", face=FIELD,
           lit=FIELD_LIT, hi="#6E6A78"), 3, seed="wtip", cracked=False))
    S_.art(web_node(x + 38, y + 38, n["type"] if n["type"] != "road" else "notable", st[nid], SPEC_SECTIONS[sec_key(n)][2], k=0.9))
    S_.text(tx(x + 72, y + 34, n["name_tr"], SC["t_head"], INK, "head"))
    chip = f"{TYPE_TR[n['type']]} · {n['cost']} puan"
    cw = len(chip) * 7.4 + 20
    S_.art(well(x + 72, y + 44, cw, 22, 5, FIELD_ALT, None, depth=1))
    S_.text(tx(x + 82, y + 60, chip, SC["t_cap"], TEXT_DIM))
    if st[nid] == "planned":
        S_.art(block(x + w - 108, y + 44, 92, 22, 5, "disabled", 2, seed="soon", speck=False, cracked=False, chip=False))
        S_.text(tx(x + w - 62, y + 60, "Yakında", SC["t_cap"], "#55515D", "head", anchor="middle"))
    yy = y + 98
    for ln in lines:
        S_.text(tx(x + 16, yy, ln, SC["t_body"], INK))
        yy += 22
    yy += 4
    S_.art(L(f"M{x + 16} {yy - 8} H{x + w - 16}", GROOVE, 2) + L(f"M{x + 16} {yy - 6} H{x + w - 16}", "#4A4655", 1))
    for r_ in reqs:
        S_.text(tx(x + 16, yy + 12, r_, SC["t_cap"], TEXT_DIM))
        yy += 20
    return S_.els, h


WEB_PLATES = []


def web_scene(S, R, zoom, focus, names=False, hits=(), tip=None):
    s, reg = spec_data()
    N = {n["id"]: n for n in s["nodes"]}
    SPEC_EXCL.clear()
    SPEC_EXCL.update(s["exclusive_groups"])
    pos0 = spec_layout(N)
    st, used = spec_state(N, reg)
    WEB_PLATES.clear()
    PLACED.clear()
    vcx, vcy = (R[0] + R[2]) / 2, (R[1] + R[3]) / 2
    fx, fy = focus
    T_ = lambda p: (vcx + (p[0] - fx) * zoom, vcy + (p[1] - fy) * zoom)
    pos = {i: T_(p) for i, p in pos0.items()}
    k = 0.62 if zoom < 0.8 else 1.0
    # region nebulae + gate ring (faint, behind everything)
    neb = ""
    for key, (nm, ang, sg, col) in SPEC_SECTIONS.items():
        ids = [i for i in N if sec_key(N[i]) == key]
        mx = sum(pos[i][0] for i in ids) / len(ids)
        my = sum(pos[i][1] for i in ids) / len(ids)
        ext = max(math.hypot(pos[i][0] - mx, pos[i][1] - my) for i in ids) + 40 * zoom
        if key not in ("4.1", "4.12") and inside(mx, my, (R[0] - ext, R[1] - ext, R[2] + ext, R[3] + ext)):
            neb += glow(mx, my, ext, col, 0.10, 0)
    hx, hy = pos["U00"]
    for rr in (150, 92):
        pts = [(hx + rr * zoom * 1.45 * math.cos(t * math.pi / 32), hy + rr * zoom * math.sin(t * math.pi / 32)) for t in range(65)]
        dd = cpoly(pts, R)
        if dd:
            neb += L(dd, "#1A1C2A", 4 * k) + L(dd, "#2B2F46", 1.2, ' stroke-opacity="0.8"')
    S.art(neb)
    # links
    links = ""
    big = [g_ for g_ in ("U00", *GATE_ANGLE)]
    big_r = lambda g_: (36 if g_ == "U00" else 28) * k + 10

    def route(a_, b_):
        """Straight, or (round 8) a quadratic curve bent away from any gate/hub stone the straight line would cross."""
        (x1, y1), (x2, y2) = pos[a_], pos[b_]
        dx, dy = x2 - x1, y2 - y1
        L2 = dx * dx + dy * dy + 0.01
        for g_ in big:
            if g_ in (a_, b_):
                continue
            gx, gy = pos[g_]
            t = max(0, min(1, ((gx - x1) * dx + (gy - y1) * dy) / L2))
            qx, qy = x1 + dx * t, y1 + dy * t
            dist = math.hypot(gx - qx, gy - qy)
            if dist < big_r(g_) and 0.05 < t < 0.95:
                nx, ny = -dy / math.sqrt(L2), dx / math.sqrt(L2)
                side = -1 if (gx - qx) * nx + (gy - qy) * ny > 0 else 1
                off = 2.2 * (big_r(g_) + 8 - dist * (1 if side * ((gx - qx) * nx + (gy - qy) * ny) < 0 else -1))
                cx_, cy_ = (x1 + x2) / 2 + nx * side * off, (y1 + y2) / 2 + ny * side * off
                pts = [((1 - u) ** 2 * x1 + 2 * (1 - u) * u * cx_ + u * u * x2, (1 - u) ** 2 * y1 + 2 * (1 - u) * u * cy_ + u * u * y2)
                       for u in [j / 16 for j in range(17)]]
                return cpoly(pts, R)
        c = _clip_seg(x1, y1, x2, y2, R)
        return f"M{f(c[0])} {f(c[1])} L{f(c[2])} {f(c[3])}" if c else ""
    for i, n in N.items():
        for p in n["neighbors_any"] + n["requires_active_all"]:
            d = route(p, i)
            if not d:
                continue
            a, b = st[p], st[i]
            if a in ("alloc",) and b == "alloc":
                links += L(d, "#F2C14E", 10 * k, ' stroke-opacity="0.14"') + L(d, GROOVE, 6 * k) + L(d, "#F2C14E", 2.6 * k)
            elif a == "alloc" and b == "avail":
                links += L(d, GROOVE, 5 * k) + L(d, RUNE, 2 * k, ' stroke-opacity="0.85"')
            elif "planned" in (a, b):
                links += L(d, GROOVE, 4 * k) + L(d, "#2B2E40", 1.4 * k)
            else:
                links += L(d, GROOVE, 4.5 * k) + L(d, "#3E4358", 1.6 * k)
    for gname, (a_, b_) in s["exclusive_groups"].items():
        c = _clip_seg(*pos[a_], *pos[b_], R)
        if c:
            links += excl_mark(*c, k=k)
    S.art(links)
    nodes, vis = "", []
    for i, (x_, y_) in pos.items():
        n = N[i]
        kind = "hub" if i == "U00" else n["type"]
        rad = {"road": 10, "notable": 16, "keystone": 24, "origin": 28, "hub": 36}[kind] * k
        if not inside(x_, y_, R, rad + 6) or rect_hits((x_ - rad - 4, y_ - rad - 4, x_ + rad + 4, y_ + rad + 4), HIDE_UNDER):
            continue
        if kind == "hub":
            nodes += glow(x_, y_, 56 * k, "#FFD86B", 0.5, 8) + socket(x_ - 36 * k, y_ - 36 * k, 72 * k, c=18 * k, collar=6, tone="gold", seed="whub", depth=4) + \
                emblem(x_, y_ + 2 * k, 70 * k)
        else:
            nodes += web_node(x_, y_, kind, st[i] if kind != "origin" or i != "U01" else "alloc", SPEC_SECTIONS[sec_key(n)][2], k,
                              hit=i in hits, hybrid=sec_key(n) == "4.12", excl=bool(n.get("exclusive_group")))
        vis.append(i)
    S.art(nodes)
    if names:
        rad_ = lambda i: {"road": 10, "notable": 16, "keystone": 24, "origin": 28}.get(N[i]["type"], 36) * k
        PLACED[:] = [(pos[i][0] - rad_(i), pos[i][1] - rad_(i), pos[i][0] + rad_(i), pos[i][1] + rad_(i)) for i in vis]
        prio = {"alloc": 0, "avail": 1, "gate": 1, "far": 2, "planned": 3}
        vis.sort(key=lambda i: (prio[st[i]], {"keystone": 0, "origin": 0, "notable": 1}.get(N[i]["type"], 2)))
        for i in vis:
            n = N[i]
            if n["type"] in ("notable", "keystone", "origin"):
                x_, y_ = pos[i]
                rad = {"notable": 16, "keystone": 24, "origin": 28}[n["type"]] * k
                name_label(S, x_, y_ + rad + (4 if n["type"] != "keystone" else 9), n["name_tr"],
                           INK if st[i] in ("alloc", "avail", "gate") else TEXT_MUTED, R, node=(x_, y_, rad + (5 if n["type"] == "keystone" else 0)))
    # region plates (outside each cluster, inside the frame)
    for key, (nm, ang, sg, col) in SPEC_SECTIONS.items():
        if key == "4.1":
            continue
        ids = [i for i in N if sec_key(N[i]) == key]
        mx = sum(pos[i][0] for i in ids) / len(ids)
        my = sum(pos[i][1] for i in ids) / len(ids)
        if key == "4.12":
            continue
        dx, dy = mx - hx, my - hy
        dl = math.hypot(dx, dy) + 0.01
        ext = max((pos[i][0] - mx) * dx / dl + (pos[i][1] - my) * dy / dl for i in ids)
        lx, ly = mx + dx / dl * (ext + 44 * k), my + dy / dl * (ext + 40 * k)
        w_ = cinzel_w(tr_upper(nm), SC["t_cap"]) + 44
        if not inside(lx, ly, R, -40):
            continue
        lx = min(max(lx, R[0] + 8 + w_ / 2), R[2] - 8 - w_ / 2)
        ly = min(max(ly, R[1] + 20), R[3] - 20)
        WEB_PLATES.append((lx - w_ / 2 - 4, ly - 16, lx + w_ / 2 + 4, ly + 16))
        S.art(block(lx - w_ / 2, ly - 12, w_, 24, 6, "dark", 3, seed="ws" + key, speck=False, cracked=False) +
              carved_rune(sg, lx - w_ / 2 + 7, ly - 8, 15, col if key not in ("4.12",) else RUNE, lip=GROOVE, lip_op=0.9, w=3.0))
        S.text(tx(lx + 11, ly + 5, nm, SC["t_cap"], INK, "head", anchor="middle"))
    return N, st, used, pos, pos0


def web_hud(S, used, cap=31, search="yanma", hits=0, pct="%62"):
    """The web's HUD: back · profile tabs (≤ 6, rename) · title + points plate; oath selector, search, free reset; zoom."""
    S.inst("rune / button / icon-prev / normal", SC["edge"] - PAD, TOP - PAD)
    x = SC["edge"] + 52
    for i, nm in enumerate(("Fırtına", "Ateş Hattı", "Taş Kalesi", "Buz Yolu")):
        put(S, top_tab(x, 214, "profile", nm, str(i + 1), i == 0))
        x += 222
    S.art(btn_body(x, TOP, 44, SC["bar_h"], "dark", "normal", "ptab+", depth=SC["bar_d"])[0] + uiglyph("plus", x + 11, TOP + 11, 22, INK, GROOVE))
    x += 52
    S.art(btn_body(x, TOP, 44, SC["bar_h"], "light", "normal", "pren", depth=SC["bar_d"])[0] + uiglyph("pen", x + 11, TOP + 11, 22, CARVED, "#FFFFFF", shadow=False))
    px, pw = 1336, 560
    S.art(top_plaque(px, pw, "web-pts") + uiglyph("tree", px + 14, TOP + 11, 22, "#F2C14E", GROOVE))
    S.text(tx(px + 44, BASE, "Uzmanlık Ağı", SC["t_head"], INK, "head"))
    S.art(P(f"M{px + 238} {TOP + 8} h3 v28 h-3 Z", GROOVE) + P(f"M{px + 241} {TOP + 8} h1.5 v28 h-1.5 Z", "#4A4655"))
    S.text(tx(px + 256, BASE, f"{used} / {cap}", SC["t_head"], INK))
    for i in range(48):                      # 48 = hard cap; lit = capacity bought; gold = spent
        bx = px + 344 + (i % 24) * 8.4
        by = TOP + 12 + (i // 24) * 11
        col = "#F2C14E" if i < used else ("#4A5068" if i < cap else "#1E2030")
        S.art(P(f"M{f(bx)} {by} h6.4 v8 h-6.4 Z", col))
    # under the top edge, inside the frame: oath selector + search; free reset on the right
    y = PANEL_TOP + 24
    ox = SC["edge"] + 24
    S.art(block(ox, y, 300, 40, 8, "dark", 4, seed="oath", speck_k=0.3, cracked=False) + well(ox + 6, y + 5, 30, 30, 6, WELL, None, depth=1) +
          uiglyph("gate", ox + 10, y + 8, 22, "#F2C14E", GROOVE) +
          f'<g transform="rotate(90 {ox + 280} {y + 20})">{uiglyph("speed1", ox + 270, y + 10, 20, INK, GROOVE)}</g>')
    S.text(tx(ox + 46, y + 26, "Yemin · Rün Uyanışı", SC["t_body"], INK, "head"))
    sx = ox + 316
    S.art(well(sx, y, 320, 40, 8, WELL, None, depth=2) + uiglyph("search", sx + 10, y + 9, 22, TEXT_DIM, GROOVE) +
          P(f"M{sx + 42 + len(search) * 8.6} {y + 10} h2 v20 h-2 Z", RUNE))
    S.text(tx(sx + 42, y + 26, search, SC["t_body"], INK))
    if hits:
        S.art(block(sx + 320 - 70, y + 8, 60, 24, 6, "light", 2, seed="hits", speck=False, cracked=False, chip=False))
        S.text(tx(sx + 320 - 40, y + 25, f"{hits} iz", SC["t_cap"], CARVED, anchor="middle"))
    rx = 1896 - 24 - 232
    S.art(block(rx, y, 232, 40, 8, "light", 5, seed="wreset", speck_k=0.5, cracked=False, avoid=[(rx + 14, y + 6, 204, 28)]) +
          uiglyph("reset", rx + 14, y + 9, 22, CARVED, "#FFFFFF", shadow=False))
    S.text(tx(rx + 124, y + 26, "Sıfırla · ücretsiz", SC["t_body"], CARVED, "head", anchor="middle"))


def screen_spec(detail=False):
    S = Screen("rune / meta / uzmanlık ağı" + (" · yakın" if detail else ""), 1920, 1080, anchor="meta 1920×1080 (over the game backdrop)")
    X, Y, W, H = SC["edge"], PANEL_TOP, 1920 - 2 * SC["edge"], RP_H
    S.art(panel_frame(X, Y, W, H, c=20, rim=12, depth=8, seed="web", frieze=True, frieze_lit=2, field=WELL))
    R = (X + 22, Y + 74, X + W - 22, Y + H - 22)
    KEEPOUT[:] = [(X + 20, Y + H - 210, X + 340, Y + H), (X + W - 90, Y + H - 230, X + W, Y + H),
                  (X + 20, Y + H - 86, X + 1150, Y + H)]           # + the legend row (round 8: also when zoomed)
    HIDE_UNDER[:] = [(X + 22, Y + H - 28 - 174, X + 28 + 300 + 6, Y + H - 22)] if detail else []
    s, reg = spec_data()
    N0 = {n["id"]: n for n in s["nodes"]}
    p0 = spec_layout(N0)
    xs, ys = [p[0] for p in p0.values()], [p[1] for p in p0.values()]
    hits = [i for i, n in N0.items() if "yanma" in (n["name_tr"] + " " + n["text_tr"]).lower()]
    if detail:
        ids = [i for i in N0 if sec_key(N0[i]) in ("4.2",)]
        focus = (sum(p0[i][0] for i in ids) / len(ids) + 40, sum(p0[i][1] for i in ids) / len(ids) + 60)
        zoom = 1.55
    else:
        focus = ((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2)
        zoom = min((R[2] - R[0] - 60) / (max(xs) - min(xs)), (R[3] - R[1] - 50) / (max(ys) - min(ys)))
    # round 8: a probe pass finds the hover card's place first, then the real pass keeps every label out of it
    N, st, used, pos, pos0 = web_scene(Screen("tmp", 10, 10), R, zoom, focus, names=detail, hits=set(hits))
    g, _ = grace_data()
    gN = {n["id"]: n for n in g["nodes"]}
    if detail:
        vw, vh = (R[2] - R[0]) / zoom, (R[3] - R[1]) / zoom
        cols = [{"alloc": "#F2C14E", "avail": RUNE, "far": "#4A5068", "planned": "#33364A", "gate": INK}[st[i]] for i in pos0]
        mini_args = (X + 28, Y + H - 28 - 168, 300, 168, list(pos0.values()), (focus[0] - vw / 2, focus[1] - vh / 2, focus[0] + vw / 2, focus[1] + vh / 2), cols)
        tip = next(i for i in N if sec_key(N[i]) == "4.2" and N[i]["type"] == "keystone" and st[i] == "planned" and inside(*pos[i], R, 40)) \
            if any(sec_key(N[i]) == "4.2" and N[i]["type"] == "keystone" and st[i] == "planned" and inside(*pos[i], R, 40) for i in N) else \
            next(i for i in N if N[i]["type"] == "keystone" and inside(*pos[i], R, 40))
    else:
        cands = [i for i in N if st[i] == "avail" and N[i]["type"] == "notable" and inside(*pos[i], R, 60)]
        tip = cands[0] if cands else next(i for i in N if st[i] == "avail")
    els, th = web_tooltip(0, 0, tip, N, st, gN)
    tx0, ty0 = pos[tip]
    k_ = 0.62 if zoom < 0.8 else 1.0
    tr_ = {"road": 10, "notable": 16, "keystone": 24, "origin": 28}[N[tip]["type"]] * k_
    lab_w = (min(14, len(N[tip]["name_tr"])) * 7.3 + 14) / 2 if detail else 0
    srad = lambda i: {"road": 10, "notable": 16, "keystone": 24, "origin": 28}.get(N[i]["type"], 36) * k_ + 6
    stones = [(pos[i][0] - srad(i), pos[i][1] - srad(i), pos[i][0] + srad(i), pos[i][1] + srad(i)) for i in N if inside(*pos[i], R) and i != tip]
    obst = stones * 3 + PLACED + WEB_PLATES + KEEPOUT

    def cost(x0, y0):
        x1, y1 = x0 + 360, y0 + th
        if x0 < R[0] + 8 or x1 > R[2] - 8 or y0 < R[1] + 8 or y1 > R[3] - 8:
            return 1e9
        a = 0.0
        for kx0, ky0, kx1, ky1 in obst:
            w_ = min(x1, kx1) - max(x0, kx0)
            h_ = min(y1, ky1) - max(y0, ky0)
            if w_ > 0 and h_ > 0:
                a += w_ * h_
        return a
    gap = max(tr_, lab_w) + 28
    cands = []
    for dy_ in (-th / 2, -th + 30, -30, -th / 2 - 16, -th / 2 + 16, -th + 14):
        cands += [(tx0 + gap, ty0 + dy_), (tx0 - gap - 360, ty0 + dy_)]
    for dx_ in (-180, -60, -300):
        cands += [(tx0 + dx_, ty0 + tr_ + 44), (tx0 + dx_, ty0 - tr_ - 14 - th)]
    ox, oy = min(cands, key=lambda c: cost(*c))
    KEEPOUT.append((ox - 4, oy - 4, ox + 364, oy + th + 4))
    web_scene(S, R, zoom, focus, names=detail, hits=set(hits))
    web_hud(S, used, hits=len(hits), pct=f"%{round(zoom * 100)}")
    zoom_keys(S, X + W - 28 - 50, Y + H - 28 - 190, f"%{round(zoom * 100)}")
    if detail:
        minimap(S, *mini_args)
    tip_screen = Screen("tmp", 10, 10)
    tip_screen.els = els
    embed(S, tip_screen, ox, oy)
    S.art(_circle(tx0, ty0, {"road": 10, "notable": 16, "keystone": 24, "origin": 28}[N[tip]["type"]] * (0.62 if zoom < 0.8 else 1) + 7,
                  "none", "#FFFFFF", 2, 0.9))
    if True:   # legend: the stone kinds and their states, compact; bottom-left, or right of the minimap when zoomed
        lg = [("road", "alloc", "Yol · 1"), ("notable", "avail", "Önemli · 2"), ("keystone", "far", "Kilit taşı · 3"), ("notable", "planned", "Yakında")]
        lx0, ly0 = (X + 30, Y + H - 56) if not detail else (X + 28 + 300 + 30, Y + H - 56)
        wtot = sum(54 + len(t_) * 8 for _, _, t_ in lg) + 200
        S.art(well(lx0 - 8, ly0 - 26, wtot, 52, 10, FIELD, None, depth=2))
        xx = lx0
        for kind, s_, lab in lg:
            S.art(web_node(xx + 16, ly0, kind, s_, "hunter", k=0.62))
            S.text(tx(xx + 36, ly0 + 5, lab, SC["t_cap"], INK))
            xx += 54 + len(lab) * 8
        S.art(excl_mark(xx, ly0, xx + 40, ly0, 0.7))
        S.text(tx(xx + 50, ly0 + 5, "Ya biri", SC["t_cap"], INK))
        xx += 110
        S.art(web_node(xx, ly0 + 2, "road", "far", "hunter", k=0.62, hybrid=True))
        S.text(tx(xx + 18, ly0 + 5, "Köprü", SC["t_cap"], INK))
    SCREENS.append(S)


META_SCREENS[:] = [screen_main_menu, screen_account, lambda: screen_grace_v2("DT10", False), lambda: screen_grace_v2("DT10", True),
                   lambda: screen_spec(False), lambda: screen_spec(True),
                   lambda: screen_run_end("defeat"), lambda: screen_run_end("victory")]


if __name__ == "__main__":
    main()
