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


BOLT = '<path d="M14 1.5 L5.5 13.5 H11 L9 22.5 L18.5 9.5 H13 Z" {fc}/>'
POISON_DROP = ('<path d="M12 2 C15 6.2 18 9.2 18 12.8 A6 6 0 0 1 6 12.8 C6 9.2 9 6.2 12 2 Z" {fc}/>'
               '<circle cx="18.5" cy="4" r="1.5" {fc}/><circle cx="21" cy="8" r="1" {fc}/>'
               '<circle cx="10" cy="13.5" r="1.8" fill="#000" fill-opacity="0.45"/>')
BLOOD_DROP = '<path d="M12 1.5 C15.4 6.4 18.6 9.8 18.6 13.4 A6.6 6.6 0 0 1 5.4 13.4 C5.4 9.8 8.6 6.4 12 1.5 Z" {fc}/>'
WAVE = '<path d="M3 15 C5 9 9 5 14 5 C18 5 21 7.5 21 11 C18.5 9 15.5 9.5 15 12.5 C14.5 15.5 17 17 21 16 C19 19.5 15.5 21 11.5 21 C7.5 21 4 19 3 15 Z" {fc}/>'
WAVE_SMALL = '<path d="M3 13 C4.5 8.5 8 5.5 11.5 5.5 C14.5 5.5 16.5 7.3 16.5 9.8 C14.6 8.4 12.4 8.8 12 11 C11.7 12.6 12.4 13.6 13.6 14 C9 15.2 4.6 15 3 13 Z" {fc}/>'
ROCK = '<path d="M7 5 L16 3.5 L21.5 9 L20 17 L12 20 L5 16.5 L4 9 Z" {fc}/><path d="M9.5 9 L13 8 L14.5 12" stroke="#000" stroke-opacity="0.4" stroke-width="1.6" fill="none"/>'
EYE = '<path d="M1.5 12 C4.5 6.5 8 4.5 12 4.5 C16 4.5 19.5 6.5 22.5 12 C19.5 17.5 16 19.5 12 19.5 C8 19.5 4.5 17.5 1.5 12 Z" ' + st(2) + '/><circle cx="12" cy="12" r="3.4" {fc}/>'
FIST = ('<path d="M7 5.5 H17.5 A3 3 0 0 1 20.5 8.5 V15 C20.5 18 18.5 20 15.5 20 H10 C8 20 6.5 18.5 6.5 16.5 V13 L5 11.5 V8 Z" {fc}/>'
        '<path d="M10.5 5.8 V10.5 M14 5.8 V10.5 M17.5 6 V10.5 M6.5 13 H11" stroke="#000" stroke-opacity="0.45" stroke-width="1.5" fill="none"/>')
BEETLE = ('<ellipse cx="12" cy="14" rx="6" ry="7.6" {fc}/><circle cx="12" cy="5.2" r="3" {fc}/>'
          '<path d="M12 7.5 V21.5" stroke="#000" stroke-opacity="0.45" stroke-width="1.4"/>'
          '<path d="M6.5 10 L2.5 8 M6 14 L1.5 14 M6.5 18 L2.5 20.5 M17.5 10 L21.5 8 M18 14 L22.5 14 M17.5 18 L21.5 20.5 M10 3 L8 0.8 M14 3 L16 0.8" ' + st(1.6) + '/>')
VOLCANO = '<path d="M1 22.5 L8 10 H16 L23 22.5 Z" {fc}/><path d="M9 10 L10.5 13 L12 11 L13.5 13 L15 10" stroke="#000" stroke-opacity="0.45" stroke-width="1.4" fill="none"/>'


def STAR(cx, cy, r):
    import math
    pts = []
    for i in range(8):
        a = -math.pi / 2 + i * math.pi / 4
        rr = r if i % 2 == 0 else r * 0.42
        pts.append("%.2f %.2f" % (cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    return '<path d="M%s Z" {fc}/>' % " L".join(pts)


def SUN(cx, cy, r, r0, r1):
    import math
    rays = " ".join("M%.2f %.2f L%.2f %.2f" % (cx + math.cos(a) * r0, cy + math.sin(a) * r0, cx + math.cos(a) * r1, cy + math.sin(a) * r1)
                    for a in [i * math.pi / 4 for i in range(8)])
    return '<circle cx="%s" cy="%s" r="%s" {fc}/><path d="%s" %s/>' % (cx, cy, r, rays, st(2))


def METEOR(cx, cy, r):
    """A rock flying down-left with three trailing streaks to its upper right."""
    k = r / 5.2
    tail = "M%.2f %.2f L%.2f %.2f M%.2f %.2f L%.2f %.2f M%.2f %.2f L%.2f %.2f" % (
        cx + 2.6 * k, cy - 4.4 * k, cx + 8.5 * k, cy - 10 * k, cx + 4.4 * k, cy - 1.2 * k, cx + 9.5 * k, cy - 5.8 * k,
        cx - 0.6 * k, cy - 4.8 * k, cx + 3.5 * k, cy - 9 * k)
    return '<circle cx="%.2f" cy="%.2f" r="%.2f" {fc}/><path d="%s" %s/>' % (cx - 1 * k, cy + 1 * k, r * 0.9, tail, st(max(1.4, 2 * min(1.0, k))))


def CRYSTAL(cx, top, h):
    w = h * 0.42
    return '<path d="M%.2f %.2f L%.2f %.2f L%.2f %.2f L%.2f %.2f L%.2f %.2f Z" {fc}/>' % (
        cx, top, cx + w, top + h * 0.32, cx + w * 0.7, top + h, cx - w * 0.7, top + h, cx - w, top + h * 0.32)


# Tower class emblems on the 24 grid (monochrome)
CLASS = {
    "sharpshooter": '<circle cx="12" cy="12" r="8" ' + st(2) + '/><path d="M12 1.5 V7 M12 17 V22.5 M1.5 12 H7 M17 12 H22.5" ' + st(2) + '/><circle cx="12" cy="12" r="2.4" {fc}/>',
    "volley": '<path d="M3 21 L10.5 7.5 M3 21 L16.5 13.5 M3 21 L13.5 11" ' + st(2) + '/>'
              + '<path d="M10.5 3 L13 8.5 L8 7.5 Z M20.5 13 L15 15.5 L16.5 10.5 Z M17.5 6.5 L15.5 12.5 L12.5 9 Z" {fc}/>',
    "siege": '<circle cx="11" cy="13" r="8.5" {fc}/><path d="M8 8.5 L11 12 L9 15.5 M11 12 L14.5 11.5" stroke="#000" stroke-opacity="0.5" stroke-width="1.6" fill="none"/>'
             + '<path d="M18.5 2 L19.4 4.6 L22 5.5 L19.4 6.4 L18.5 9 L17.6 6.4 L15 5.5 L17.6 4.6 Z" {fc}/>',
    "nova": '<circle cx="12" cy="12" r="3.6" {fc}/><circle cx="12" cy="12" r="7.4" ' + st(1.8) + ' stroke-dasharray="3 2.4"/>'
            + '<path d="M12 0.8 V3.2 M12 20.8 V23.2 M0.8 12 H3.2 M20.8 12 H23.2 M4.1 4.1 L5.8 5.8 M18.2 18.2 L19.9 19.9 M19.9 4.1 L18.2 5.8 M5.8 18.2 L4.1 19.9" ' + st(1.8) + '/>',
    "focus": '<path d="M2 22 L17 7" ' + st(3.4) + '/><path d="M2 22 L17 7" stroke="#000" stroke-opacity="0.35" stroke-width="1.2"/>'
             + '<circle cx="18.5" cy="5.5" r="3.6" {fc}/><path d="M22.5 1.5 L21 3 M23 6.5 H21.8 M17.5 0.8 V2" ' + st(1.5) + '/>',
    # an open bear trap: two jaws with teeth on a base plate
    "trapper": '<path d="M2.5 13 A9.5 9.5 0 0 1 21.5 13" ' + st(2.2) + '/><path d="M2.5 13 A9.5 6 0 0 0 21.5 13" ' + st(2.2) + '/>'
               + '<path d="M5.5 9.5 L7 12.2 L8.5 8 L10 11.6 L12 7.4 L14 11.6 L15.5 8 L17 12.2 L18.5 9.5" ' + st(1.6) + '/>'
               + '<path d="M6 21.5 H18 M12 18.6 V21.5" ' + st(2.2) + '/>',
}


def tower_pack(cls):
    """A crenellated turret with the class emblem carved (dark) into its body."""
    body = ('<path d="M4 2 H8 V4.5 H10.5 V2 H13.5 V4.5 H16 V2 H20 V8 L18.5 9.5 V22.5 H5.5 V9.5 L4 8 Z" {fc}/>'
            '<path d="M5.5 9.5 H18.5" stroke="#000" stroke-opacity="0.35" stroke-width="1.2"/>')
    if cls is None:
        return body + '<path d="M10 13 A2.2 2.2 0 1 1 13.2 15 C12.4 15.5 12 16 12 17 M12 19.4 V19.6" stroke="#000" stroke-opacity="0.6" stroke-width="2" stroke-linecap="round" fill="none"/>'
    emb = CLASS[cls].replace("{c}", "#000").replace("{fc}", 'fill="#000"')
    return body + '<g transform="translate(12 16) scale(0.36) translate(-12 -12)" opacity="0.62">%s</g>' % emb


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
    "ability/ice_shards": '<path d="M2.5 11.5 H13.5 V22.5 H2.5 Z" ' + st(2) + '/><path d="M6 14 L8 17 L6.5 20.5 M8 17 L11 16" ' + st(1.6) + '/>'
        + '<path d="M14.5 9.5 L21.5 1.5 L19.5 11 Z M16.5 14.5 L23 12.5 L19.5 18.5 Z M9.5 8.5 L10.5 0.8 L13.8 6.5 Z" ' + F + '/>',
    # a snowflake with two broken rings expanding from it
    "ability/frost_nova": snowflake(12, 12, 4.4, 1.7)
        + '<path d="M12 4.2 A7.8 7.8 0 0 1 19.8 12 M12 19.8 A7.8 7.8 0 0 1 4.2 12" ' + st(1.8) + '/>'
        + '<path d="M21.5 9 A10 10 0 0 1 15 21.5 M2.5 15 A10 10 0 0 1 9 2.5" ' + st(1.5) + ' stroke-opacity="0.7"/>',
    # ---- Electric
    "ability/electric_hit": BOLT + HIT,
    "ability/chain": '<circle cx="3.5" cy="18.5" r="2.8" {fc}/><circle cx="20.5" cy="18.5" r="2.8" {fc}/><circle cx="12" cy="4" r="2.8" {fc}/>'
        + '<path d="M5.2 15.8 L9.2 12.4 L8 10.8 L10.6 7 M13.4 7 L16 10.8 L14.8 12.4 L18.8 15.8" ' + st(2.4) + '/>',
    "ability/overload": '<circle cx="12" cy="12" r="9.5" ' + st(1.8) + '/>' + '<path d="M13.5 4.5 L7.5 13 H11.5 L10 19.5 L16.5 10.5 H12.5 Z" {fc}/>'
        + '<path d="M12 0.6 V2 M12 22 V23.4 M0.6 12 H2 M22 12 H23.4" ' + st(1.6) + '/>',
    # ---- Poison (drop + rising bubbles; water drops have no bubbles)
    "ability/poison_tick": POISON_DROP + TICKS,
    "ability/toxic_stack": '<path d="M12 1.5 C14 4.5 16 6.6 16 8.6 A4 4 0 0 1 8 8.6 C8 6.6 10 4.5 12 1.5 Z" {fc}/>'
        + '<path d="M6.5 11.5 C8.3 14.2 10.2 16.1 10.2 18 A3.7 3.7 0 0 1 2.8 18 C2.8 16.1 4.7 14.2 6.5 11.5 Z" {fc}/>'
        + '<path d="M17.5 11.5 C19.3 14.2 21.2 16.1 21.2 18 A3.7 3.7 0 0 1 13.8 18 C13.8 16.1 15.7 14.2 17.5 11.5 Z" {fc}/>',
    "ability/heal_suppression": '<path d="M12 21 C5 16 2 12.5 2 8.6 A4.8 4.8 0 0 1 12 6.3 A4.8 4.8 0 0 1 22 8.6 C22 12.5 19 16 12 21 Z" ' + st(2) + '/>'
        + '<path d="M9 11 H15 M12 8 V14" ' + st(2) + ' stroke-opacity="0.45"/><path d="M3 21 L21 3" ' + st(2.4) + '/>',
    "ability/contagion": '<path d="M12 3 C14.2 6.2 16.4 8.4 16.4 10.6 A4.4 4.4 0 0 1 7.6 10.6 C7.6 8.4 9.8 6.2 12 3 Z" {fc}/>'
        + '<circle cx="4" cy="20" r="2.4" {fc}/><circle cx="20" cy="20" r="2.4" {fc}/>'
        + '<path d="M9 16.5 L6 18.5 M15 16.5 L18 18.5" ' + st(1.8) + ' stroke-dasharray="1.6 2"/>',
    # ---- Water
    "ability/water_hit": WAVE + HIT,
    "ability/wet": '<path d="M12 2 C14.5 5.6 17 8.2 17 10.8 A5 5 0 0 1 7 10.8 C7 8.2 9.5 5.6 12 2 Z" {fc}/>'
        + '<path d="M6 18 V20 M12 19 V22.5 M18 18 V20" ' + st(2) + '/>',
    "ability/push": WAVE_SMALL + '<path d="M3 19 H20 M15.5 14.5 L20 19 L15.5 23.5" ' + st(2.2) + '/>',
    "ability/wave": '<path d="M1.5 19 C4 19 5 15 7.5 11 C10.5 6.5 15.5 3.5 20 6 C16 6 14.5 9 15.5 11.5 C16.5 14 19.5 14 22.5 12.5 V22.5 H1.5 Z" {fc}/>',
    # ---- Stone
    "ability/stone_hit": ROCK + HIT,
    "ability/armor_shred": '<path d="M12 2 L20.5 5 V11 C20.5 16 17 19.6 12 22 C7 19.6 3.5 16 3.5 11 V5 Z" ' + st(2) + '/>'
        + '<path d="M13.5 3.5 L10.5 9.5 L14 12 L10 20" ' + st(2) + '/>',
    "ability/fragments": '<path d="M8.5 9 L14.5 7.5 L17 12.5 L13.5 16.5 L7.5 15 Z" {fc}/>'
        + '<path d="M2 4.5 L6 3 L6.5 7 Z M18.5 2 L22.5 4.5 L19 7 Z M18 19 L22 17.5 L21.5 22 Z M3 18 L6.5 20.5 L2.5 22.5 Z" {fc}/>',
    "ability/concussion": STAR(6, 10.5, 3.6) + STAR(13.5, 6, 4.2) + STAR(19, 13, 3.4) + '<path d="M2 19 C8 23 16 23 22 19" ' + st(2.2) + '/>',
    "ability/light_beam": '<path d="M2.5 21.5 L18 6" ' + st(4) + '/>' + '<circle cx="19.5" cy="4.5" r="3" {fc}/>'
        + '<path d="M19.5 -0.2 V0.2 M23.8 4.5 H23.4 M22.6 1.4 L22.3 1.7" ' + st(1.6) + '/>',
    "ability/dazzle": EYE + '<path d="M3 3 L21 21" ' + st(2.2) + '/>',
    "ability/pierce": '<path d="M7 4 V20 M13 4 V20" ' + st(2) + ' stroke-opacity="0.55"/>' + '<path d="M1.5 12 H20 M16 7.5 L21 12 L16 16.5" ' + st(2.2) + '/>',
    "ability/illuminate": SUN(12, 12, 4.4, 8.8, 10.8),
    # ---- Blood
    "ability/bleed": BLOOD_DROP + '<path d="M3.5 21 H6.5 M10.5 21 H13.5 M17.5 21 H20.5" ' + st(2) + '/>',
    "ability/intensity": '<path d="M4 14 C5 15.6 6.2 16.8 6.2 18 A2.2 2.2 0 0 1 1.8 18 C1.8 16.8 3 15.6 4 14 Z" {fc}/>'
        + '<path d="M10.5 9.5 C12 11.8 13.6 13.6 13.6 15.4 A3.1 3.1 0 0 1 7.4 15.4 C7.4 13.6 9 11.8 10.5 9.5 Z" {fc}/>'
        + '<path d="M18.5 3 C20.6 6.2 22.6 8.6 22.6 11 A4.1 4.1 0 0 1 14.4 11 C14.4 8.6 16.4 6.2 18.5 3 Z" {fc}/>',
    "ability/rupture": '<path d="M12 6 C13.8 8.7 15.6 10.7 15.6 12.6 A3.6 3.6 0 0 1 8.4 12.6 C8.4 10.7 10.2 8.7 12 6 Z" {fc}/>'
        + '<path d="M12 1 V3.5 M20.5 4.5 L18.6 6.4 M23 13 H20.5 M3.5 4.5 L5.4 6.4 M1 13 H3.5 M6 21 L7.6 19 M18 21 L16.4 19" ' + st(2) + '/>',
    # ---- Meteor
    "ability/meteor_strike": '<circle cx="10.5" cy="13.5" r="6.6" {fc}/>'
        + '<path d="M15.2 6.8 L21.5 0.8 M17.6 10.6 L23 5.6 M11.2 5.8 L15.6 1.4" ' + st(2) + '/>',
    "ability/meteor_area": '<ellipse cx="12" cy="17" rx="10" ry="4.5" ' + st(2) + '/>' + '<ellipse cx="12" cy="17" rx="4.5" ry="1.8" {fc}/>'
        + '<path d="M12 2.5 V9 M5.5 5.5 L8 10 M18.5 5.5 L16 10" ' + st(2) + '/>',
    "ability/meteor_fragments": '<circle cx="12" cy="12" r="4.6" {fc}/>'
        + '<path d="M2 3 L6.5 4 L4 7.5 Z M22 3 L20 7.5 L17.5 4 Z M2.5 21 L4 16.5 L7 19.5 Z M21.5 21 L17 19.5 L20 16.5 Z" {fc}/>',
    "ability/meteor_shower": METEOR(8, 6.5, 2.6) + METEOR(18.5, 9, 2.6) + METEOR(12, 17, 2.8),
    # ---- Volcano
    "ability/lava_blob": VOLCANO + '<circle cx="18.5" cy="4" r="2.6" {fc}/><path d="M12 7.5 C13.5 4.5 15 3.8 16 3.8" ' + st(1.6) + ' stroke-dasharray="1.4 1.8"/>',
    "ability/splash": '<path d="M12 4 C13.8 6.6 15.4 8.4 15.4 10.2 A3.4 3.4 0 0 1 8.6 10.2 C8.6 8.4 10.2 6.6 12 4 Z" {fc}/>'
        + '<path d="M2 21 H22 M4.5 17 L2.5 13.5 M8 16.5 L7 12.5 M16 16.5 L17 12.5 M19.5 17 L21.5 13.5" ' + st(2) + '/>',
    "ability/wide_eruption": VOLCANO + '<circle cx="5" cy="4" r="2" {fc}/><circle cx="12" cy="2.6" r="2" {fc}/><circle cx="19" cy="4" r="2" {fc}/>',
    "ability/lava_pool": '<path d="M2 17 C2 13.8 6.5 12.5 12 12.5 C17.5 12.5 22 13.8 22 17 C22 20.2 17.5 21.5 12 21.5 C6.5 21.5 2 20.2 2 17 Z" {fc}/>'
        + '<circle cx="8" cy="8" r="2" ' + st(1.6) + '/><circle cx="15" cy="5" r="1.4" ' + st(1.5) + '/><circle cx="17" cy="9.5" r="1" {fc}/>',
    # ---- Golem
    "ability/golem_punch": FIST + '<path d="M1.5 9 H4.5 M1.5 13 H4 M1.5 17 H4.5" ' + st(1.8) + '/>',
    "ability/stone_skin": '<path d="M12 1.8 L21 5 V11 C21 16.6 17.3 20.3 12 22.6 C6.7 20.3 3 16.6 3 11 V5 Z" {fc}/>'
        + '<path d="M7 9 L11 7.5 L12.5 11 L9 13 Z M13.5 13.5 L17 12.5 L16 16.5 L12.5 17 Z" fill="#000" fill-opacity="0.45"/>',
    "ability/ground_slam": '<path d="M6 1.5 H18 A2 2 0 0 1 20 3.5 V10 L17.5 12.5 H6.5 L4 10 V3.5 A2 2 0 0 1 6 1.5 Z" {fc}/>'
        + '<path d="M9 1.8 V6.5 M12.5 1.8 V6.5 M16 1.8 V6.5" stroke="#000" stroke-opacity="0.45" stroke-width="1.4"/>'
        + '<path d="M1 18 H23 M12 14.5 V18 L9 22.5 M12 18 L16 22 M5.5 18 L3 22 M18.5 18 L21 22" ' + st(2) + '/>',
    "ability/beetle_bite": BEETLE,
    "ability/brood": '<ellipse cx="7" cy="14.5" rx="4" ry="5.4" {fc}/><ellipse cx="17" cy="14.5" rx="4" ry="5.4" {fc}/><ellipse cx="12" cy="7.5" rx="4" ry="5.4" {fc}/>',
    "ability/swarm_focus": '<circle cx="12" cy="12" r="8" ' + st(2) + '/><path d="M12 1 V6 M12 18 V23 M1 12 H6 M18 12 H23" ' + st(2) + '/>'
        + '<circle cx="12" cy="12" r="2.6" {fc}/>',
    # ---- Mana
    "ability/mana_siphon": CRYSTAL(12, 3, 8.5) + '<path d="M1.5 20 H7 M4.5 17 L7.5 20 L4.5 23 M22.5 20 H17 M19.5 17 L16.5 20 L19.5 23" ' + st(1.8) + '/>',
    "ability/mana_mark": '<circle cx="12" cy="12" r="9.5" ' + st(1.8) + '/>' + '<path d="M12 5.5 L17 12 L12 18.5 L7 12 Z" {fc}/>',
    "ability/crystallize": CRYSTAL(12, 2, 9) + CRYSTAL(5.5, 9, 5.5) + CRYSTAL(18.5, 9, 5.5),
    # ---- Statuses (shown on enemies / tooltips)
    "status/burn": flame(12, 2, 0.95),
    "status/poison": POISON_DROP,
    "status/bleed": BLOOD_DROP,
    "status/slow": '<path d="M2 4 L7 9 L2 14 M8.5 4 L13.5 9 L8.5 14" ' + st(2.2) + ' stroke-opacity="0.45"/>'
        + '<path d="M19 5 V20 M15.5 16.5 L19 20 L22.5 16.5" ' + st(2.2) + '/><path d="M2 20 H13.5" ' + st(2.2) + '/>',
    "status/cold": snowflake(12, 12, 9.5),
    "status/wet": '<path d="M7 3 C8.6 5.4 10.2 7.2 10.2 9 A3.2 3.2 0 0 1 3.8 9 C3.8 7.2 5.4 5.4 7 3 Z" {fc}/>'
        + '<path d="M16.5 9 C18.4 11.8 20.2 13.8 20.2 15.8 A3.7 3.7 0 0 1 12.8 15.8 C12.8 13.8 14.6 11.8 16.5 9 Z" {fc}/>'
        + '<path d="M6 16 V18 M9 19 V22" ' + st(2) + '/>',
    "status/shred": '<path d="M12 2 L20.5 5 V11 C20.5 16 17 19.6 12 22 C7 19.6 3.5 16 3.5 11 V5 Z" {fc}/>'
        + '<path d="M13.6 2.6 L10.4 9.4 L13.8 12 L10.2 21.4" stroke="#000" stroke-width="2.2" stroke-opacity="0.75" fill="none"/>',
    "status/blind": EYE + '<path d="M3 3 L21 21" ' + st(2.2) + '/>',
    "status/lit": SUN(12, 12, 4.6, 8.6, 11),
    "status/stun": STAR(6, 10, 3) + STAR(14, 6.5, 3.6) + STAR(18.5, 14, 3) + '<path d="M2.5 19 C8 22 16 22 21.5 19" ' + st(1.8) + '/>',
    "status/charge": BOLT,
    "status/mana_mark": '<circle cx="12" cy="12" r="9.5" ' + st(1.8) + '/>' + '<path d="M12 5.5 L17 12 L12 18.5 L7 12 Z" {fc}/>',
    # ---- Passives (tier shown by a I-V badge, never inside the glyph)
    "passive/swift_decay": '<path d="M5 2 H19 M5 22 H19 M7 2 C7 8 12 9.5 12 12 C12 14.5 7 16 7 22 M17 2 C17 8 12 9.5 12 12 C12 14.5 17 16 17 22" ' + st(2) + '/>'
        + '<path d="M9 20 L12 16.5 L15 20 Z" {fc}/><path d="M21.5 6 L23 4.5 M21.5 10 H23.5" ' + st(1.6) + '/>',
    "passive/chain_master": '<rect x="1.5" y="8" width="10" height="8" rx="4" ' + st(2.2) + '/><rect x="12.5" y="8" width="10" height="8" rx="4" ' + st(2.2) + '/>'
        + '<path d="M8.5 12 H15.5" ' + st(2.2) + '/>',
    "passive/lingering": '<circle cx="11" cy="13" r="8.5" ' + st(2) + '/><path d="M11 8 V13 L14.5 15" ' + st(2) + '/>'
        + '<path d="M17 3.5 H23 M20 0.5 V6.5" ' + st(2) + '/>',
    "passive/breaking_point": '<path d="M2 18 H22" ' + st(2) + ' stroke-opacity="0.5"/><path d="M4 18 V13 M9 18 V10 M14 18 V7" ' + st(3) + '/>'
        + '<path d="M19 18 V3" ' + st(3) + '/><path d="M16.5 7 L19 3 L21.5 7" ' + st(2) + '/>',
    "passive/expanse": '<circle cx="12" cy="12" r="3" {fc}/><path d="M12 1.5 V7 M9.5 4 L12 1.5 L14.5 4 M12 22.5 V17 M9.5 20 L12 22.5 L14.5 20 M1.5 12 H7 M4 9.5 L1.5 12 L4 14.5 M22.5 12 H17 M20 9.5 L22.5 12 L20 14.5" ' + st(2) + '/>',
    "passive/soul_tether": '<circle cx="6" cy="16" r="4" {fc}/><circle cx="18" cy="8" r="4" ' + st(2) + '/><path d="M9.5 13.5 C11 11 12.5 10.5 14.5 10" ' + st(2) + ' stroke-dasharray="1.8 2"/>',
    "passive/echo": '<circle cx="5" cy="12" r="3" {fc}/><path d="M10 6 A8 8 0 0 1 10 18 M14.5 3 A12 12 0 0 1 14.5 21 M19 0.5 A15.5 15.5 0 0 1 19 23.5" ' + st(2) + '/>',
    "passive/blood_oath": '<path d="M19.5 1.5 L22.5 4.5 L10 17 L7 14 Z" {fc}/><path d="M5 12 L12 19 M6 18 L3 21" ' + st(2.2) + '/>'
        + '<path d="M18 15 C19.4 17 20.6 18.4 20.6 19.8 A2.6 2.6 0 0 1 15.4 19.8 C15.4 18.4 16.6 17 18 15 Z" {fc}/>',
    "passive/momentum": '<path d="M2 5 L9 12 L2 19 M9 5 L16 12 L9 19 M16 5 L23 12 L16 19" ' + st(2.4) + '/>',
    "passive/harvest": '<path d="M3 22 L11 14" ' + st(2.6) + '/><path d="M10 15 C6.5 8.5 9 2.5 16 1.5 C20.5 1 23.5 4 22.5 7.5 C20 4.5 15 4.5 13 8.5 C12 10.6 11.6 12.8 10 15 Z" {fc}/>',
    # ---- Tower classes (monochrome emblems; also carved into the tower pack icons)
    "class/sharpshooter": CLASS["sharpshooter"],
    "class/volley": CLASS["volley"],
    "class/siege": CLASS["siege"],
    "class/nova": CLASS["nova"],
    "class/focus": CLASS["focus"],
    "class/trapper": CLASS["trapper"],
    # ---- Pack sigils (user, 2026-11-02: every pack its own icon by kind; the tablet behind it is shared)
    # passive packs by theme (real passive families): tempo, affliction, spread, duration, harvest, wild
    "pack/passive_tempo": '<circle cx="12" cy="12" r="10" ' + st(2) + '/><path d="M7 7.5 L11.5 12 L7 16.5 M12.5 7.5 L17 12 L12.5 16.5" ' + st(2.4) + '/>',
    "pack/passive_affliction": '<path d="M12 2 C6.5 2 3 5.6 3 10.4 C3 13.4 4.5 15.4 6.5 16.4 V19.5 H17.5 V16.4 C19.5 15.4 21 13.4 21 10.4 C21 5.6 17.5 2 12 2 Z" {fc}/>'
        + '<circle cx="8.6" cy="10.6" r="2.4" fill="#000" fill-opacity="0.6"/><circle cx="15.4" cy="10.6" r="2.4" fill="#000" fill-opacity="0.6"/>'
        + '<path d="M12 13 L10.8 15.4 H13.2 Z" fill="#000" fill-opacity="0.6"/><path d="M9 19.5 V22 M12 19.5 V22.5 M15 19.5 V22" ' + st(1.6) + '/>',
    "pack/passive_spread": '<circle cx="12" cy="13" r="3.2" {fc}/><circle cx="3.5" cy="5" r="2.2" {fc}/><circle cx="20.5" cy="5" r="2.2" {fc}/><circle cx="12" cy="22" r="1.8" {fc}/>'
        + '<path d="M9.6 10.8 L5.2 6.6 M14.4 10.8 L18.8 6.6 M12 16.3 V19.8" ' + st(1.8) + '/>',
    "pack/passive_duration": '<path d="M6 2 H18 M6 22 H18 M7.5 2 C7.5 8 12 9.5 12 12 C12 14.5 7.5 16 7.5 22 M16.5 2 C16.5 8 12 9.5 12 12 C12 14.5 16.5 16 16.5 22" ' + st(2) + '/>'
        + '<path d="M9.5 20 C9.5 18 12 16.5 12 16.5 C12 16.5 14.5 18 14.5 20 Z" {fc}/><path d="M1.5 9 A10.5 10.5 0 0 0 1.5 15 M22.5 9 A10.5 10.5 0 0 1 22.5 15" ' + st(1.6) + '/>',
    "pack/passive_harvest": '<path d="M4 22 L12 14" ' + st(2.6) + '/><path d="M11 15 C7.5 8.5 10 2.5 17 1.5 C21.5 1 24 4 23 7.5 C20.5 4.5 16 4.5 14 8.5 C13 10.6 12.6 12.8 11 15 Z" {fc}/>'
        + '<path d="M5 6 C6.4 8 7.6 9.4 7.6 10.8 A2.6 2.6 0 0 1 2.4 10.8 C2.4 9.4 3.6 8 5 6 Z" {fc}/>',
    "pack/passive_wild": '<path d="M12 1.5 L14.2 9.8 L22.5 12 L14.2 14.2 L12 22.5 L9.8 14.2 L1.5 12 L9.8 9.8 Z" {fc}/>'
        + '<path d="M19 2 L19.8 4.2 L22 5 L19.8 5.8 L19 8 L18.2 5.8 L16 5 L18.2 4.2 Z M5 16 L5.7 17.8 L7.5 18.5 L5.7 19.2 L5 21 L4.3 19.2 L2.5 18.5 L4.3 17.8 Z" {fc}/>',
    # tower packs: a turret silhouette with the class emblem carved into it
    "pack/tower_sharpshooter": tower_pack("sharpshooter"),
    "pack/tower_volley": tower_pack("volley"),
    "pack/tower_siege": tower_pack("siege"),
    "pack/tower_nova": tower_pack("nova"),
    "pack/tower_focus": tower_pack("focus"),
    "pack/tower_trapper": tower_pack("trapper"),
    "pack/tower_any": tower_pack(None),
    # ---- UI / menu glyphs (AF11, user 2026-11-03: "menu icons should fit the new icon system")
    "ui/castle": '<path d="M2 22.5 V9 H5 V11 H7.5 V9 H10.5 V11 H13.5 V9 H16.5 V11 H19 V9 H22 V22.5 Z" {fc}/>'
        + '<path d="M9.5 22.5 V17.5 A2.5 2.5 0 0 1 14.5 17.5 V22.5" fill="#000" fill-opacity="0.55"/>'
        + '<path d="M10 2 V7 M10 2 L15 3.5 L10 5" ' + S + '/>',
    "ui/tower": '<path d="M5 2 H8.5 V4.5 H10.5 V2 H13.5 V4.5 H15.5 V2 H19 V8 L17.5 9.5 V22.5 H6.5 V9.5 L5 8 Z" {fc}/>'
        + '<path d="M10.5 22.5 V18 A1.5 1.5 0 0 1 13.5 18 V22.5 M12 11.5 V14" stroke="#000" stroke-opacity="0.55" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" fill="none"/>',
    "ui/craft": '<circle cx="12" cy="12" r="10" ' + st(1.8) + '/><path d="M12 4 L19 16 H5 Z M12 20 L5 8 H19 Z" ' + st(1.6) + '/><circle cx="12" cy="12" r="2.2" {fc}/>',
    "ui/enemy": '<path d="M12 2 C6.5 2 3 5.8 3 10.6 C3 13.6 4.4 15.6 6.5 16.8 V20.5 A1.5 1.5 0 0 0 8 22 H16 A1.5 1.5 0 0 0 17.5 20.5 V16.8 C19.6 15.6 21 13.6 21 10.6 C21 5.8 17.5 2 12 2 Z" {fc}/>'
        + '<circle cx="8.6" cy="11" r="2.4" fill="#000" fill-opacity="0.6"/><circle cx="15.4" cy="11" r="2.4" fill="#000" fill-opacity="0.6"/>'
        + '<path d="M10 17.5 V22 M14 17.5 V22" stroke="#000" stroke-opacity="0.55" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" fill="none"/>',
    "ui/exit": '<path d="M3 2 H14 V22 H3 Z" {fc}/><circle cx="11" cy="12.5" r="1.3" fill="#000" fill-opacity="0.6"/>'
        + '<path d="M16 12 H22.5 M19.5 9 L22.5 12 L19.5 15" ' + S + '/>',
    "ui/save": '<path d="M3 3 A1 1 0 0 1 4 2 H17.5 L22 6.5 V21 A1 1 0 0 1 21 22 H4 A1 1 0 0 1 3 21 Z" {fc}/>'
        + '<path d="M7 2.8 H16 V8 H7 Z" fill="#000" fill-opacity="0.5"/><path d="M6.5 13 H17.5 V21 H6.5 Z" fill="#000" fill-opacity="0.35"/>',
    "ui/load": '<path d="M2 5 A1 1 0 0 1 3 4 H9 L11 6.5 H21 A1 1 0 0 1 22 7.5 V20 A1 1 0 0 1 21 21 H3 A1 1 0 0 1 2 20 Z" {fc}/>'
        + '<path d="M12 9.5 V17 M8.8 14 L12 17.2 L15.2 14" stroke="#000" stroke-opacity="0.55" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" fill="none"/>',
    "ui/shop": '<path d="M2 8 L4 2.5 H20 L22 8 C22 9.8 20.6 11 19 11 C17.4 11 16 9.8 16 8 C16 9.8 14.6 11 13 11 H11 C9.4 11 8 9.8 8 8 C8 9.8 6.6 11 5 11 C3.4 11 2 9.8 2 8 Z" {fc}/>'
        + '<path d="M4 12.5 V22 H20 V12.5" ' + st(2) + '/><path d="M9 22 V16.5 H15 V22" ' + st(2) + '/>',
    "ui/warn": '<path d="M12 2 L23 21.5 H1 Z" {fc}/><path d="M12 9 V14.5 M12 17.8 V18" stroke="#000" stroke-opacity="0.6" stroke-width="2.6" stroke-linecap="round" fill="none"/>',
    "ui/link": '<path d="M10 14 L14 10 M8.5 10.5 L5.5 13.5 A3.5 3.5 0 0 0 10.5 18.5 L13.5 15.5 M15.5 13.5 L18.5 10.5 A3.5 3.5 0 0 0 13.5 5.5 L10.5 8.5" ' + st(2.4) + '/>',
    "ui/gear": '<path d="M10.2 1.5 H13.8 L14.4 4.4 L16.6 5.3 L19 3.6 L21.4 6 L19.7 8.4 L20.6 10.6 L23.5 11.2 V14.8 L20.6 15.4 L19.7 17.6 L21.4 20 L19 22.4 L16.6 20.7 L14.4 21.6 L13.8 24 H10.2 L9.6 21.6 L7.4 20.7 L5 22.4 L2.6 20 L4.3 17.6 L3.4 15.4 L0.5 14.8 V11.2 L3.4 10.6 L4.3 8.4 L2.6 6 L5 3.6 L7.4 5.3 L9.6 4.4 Z" {fc} transform="translate(12 12) scale(0.9) translate(-12 -12.75)"/>'
        + '<circle cx="12" cy="12" r="3.6" fill="#000" fill-opacity="0.6"/>',
    "ui/hourglass": '<path d="M5 2 H19 M5 22 H19" ' + st(2.2) + '/><path d="M6.5 2.5 C6.5 8 11 9.5 11 12 C11 14.5 6.5 16 6.5 21.5 M17.5 2.5 C17.5 8 13 9.5 13 12 C13 14.5 17.5 16 17.5 21.5" ' + st(1.8) + '/>'
        + '<path d="M8.5 7 H15.5 C14.5 9 12.5 10 12 11 C11.5 10 9.5 9 8.5 7 Z M7.6 21 C8 18.4 10.4 16.4 12 15.6 C13.6 16.4 16 18.4 16.4 21 Z" {fc}/>',
    "ui/lock": '<path d="M7 10.5 V7.5 A5 5 0 0 1 17 7.5 V10.5" ' + st(2.4) + '/><rect x="4" y="10" width="16" height="12.5" rx="2" {fc}/>'
        + '<path d="M12 14.5 V18" stroke="#000" stroke-opacity="0.6" stroke-width="2.6" stroke-linecap="round"/>',
    "ui/mana": '<path d="M12 1.5 C15.6 6.4 19 10 19 14 A7 7 0 0 1 5 14 C5 10 8.4 6.4 12 1.5 Z" {fc}/><path d="M8.6 14.5 A3.5 3.5 0 0 0 11.5 18" stroke="#000" stroke-opacity="0.4" stroke-width="1.8" stroke-linecap="round" fill="none"/>',
    "ui/stone": '<path d="M12 1.5 L19.5 9 L12 22.5 L4.5 9 Z" {fc}/><path d="M4.5 9 H19.5 M9 9 L12 22.5 L15 9 M8 5 L9 9 L12 1.5 L15 9 L16 5" stroke="#000" stroke-opacity="0.35" stroke-width="1.2" stroke-linejoin="round" fill="none"/>',
    "ui/expand": '<path d="M2.5 8.5 V2.5 H8.5 M15.5 2.5 H21.5 V8.5 M21.5 15.5 V21.5 H15.5 M8.5 21.5 H2.5 V15.5" ' + st(2.6) + '/>',
    "ui/menu": '<path d="M3 6 H21 M3 12 H21 M3 18 H21" ' + st(2.6) + '/>',
    "ui/close": '<path d="M5 5 L19 19 M19 5 L5 19" ' + st(3) + '/>',
    "ui/chev_down": '<path d="M4.5 8.5 L12 16 L19.5 8.5" ' + st(3) + '/>',
    "ui/chev_right": '<path d="M8.5 4.5 L16 12 L8.5 19.5" ' + st(3) + '/>',
    "ui/collapse": '<path d="M5 4.5 L12.5 12 L5 19.5 M12 4.5 L19.5 12 L12 19.5" ' + st(2.8) + '/>',
    "ui/pause": '<rect x="5" y="3" width="5" height="18" rx="1" {fc}/><rect x="14" y="3" width="5" height="18" rx="1" {fc}/>',
    "ui/play": '<path d="M6 3 L20.5 12 L6 21 Z" {fc}/>',
    "ui/speed": '<path d="M2 4 L11.5 12 L2 20 Z M12 4 L21.5 12 L12 20 Z" {fc}/>',
    "ui/act_inspect": '<circle cx="10" cy="10" r="7" ' + st(2.6) + '/><path d="M15 15 L22 22" ' + st(3.4) + '/><circle cx="10" cy="10" r="3" {fc}/>',
    "ui/act_remove": '<path d="M2.5 15 V21.5 H21.5 V15" ' + st(2.4) + '/><path d="M12 16.5 V3 M6.5 8.5 L12 3 L17.5 8.5" ' + st(2.6) + '/>',
    "ui/bag": '<path d="M8 2.5 H16 L14.2 6.4 C18.6 8.4 21 12.4 21 16.4 C21 20 18.6 22 15 22 H9 C5.4 22 3 20 3 16.4 C3 12.4 5.4 8.4 9.8 6.4 Z" {fc}/>'
        + '<path d="M9.6 6.6 H14.4" stroke="#000" stroke-opacity="0.55" stroke-width="2" stroke-linecap="round"/>'
        + '<path d="M12 11.5 L14.6 14.8 L12 18.1 L9.4 14.8 Z" fill="#000" fill-opacity="0.45"/>',
    "ui/act_sell": '<path d="M9 2 L14.5 7.5 L9 17.5 L3.5 7.5 Z" {fc}/><path d="M13.5 20.5 A7 7 0 0 0 20.5 9.5 M17.5 9.5 H20.5 V6.5" ' + st(2.2) + '/>',
}


# user, 2026-11-02: single-colour glyphs, each tinted with its family's colour (rune.* tokens) for recognition;
# passives stay bone (icon.fg). The tint is applied by the context in Penpot / Godot, the glyph stays one colour.
TINT = {"fire": "#FF9A3C", "ice": "#A6E2F7", "electric": "#B79BFF", "poison": "#A6E35C", "water": "#5AA8F0", "stone": "#C9B796",
        "light": "#F6E08A", "blood": "#E4505E", "meteor": "#FF74DA", "volcano": "#FF6A1A", "golem": "#6FF0D0", "hive": "#F7C452",
        "mana": "#D6FFF4", "ui_mana": "#5CB9FF", "ui_stone": "#C69CFF"}
FAMILY = {"fire_hit": "fire", "burn": "fire", "fire_trail": "fire", "ice_hit": "ice", "chill": "ice", "freeze": "ice",
          "ice_shards": "ice", "frost_nova": "ice", "electric_hit": "electric", "chain": "electric", "overload": "electric",
          "poison_tick": "poison", "toxic_stack": "poison", "heal_suppression": "poison", "contagion": "poison",
          "water_hit": "water", "wet": "water", "push": "water", "wave": "water", "stone_hit": "stone", "armor_shred": "stone",
          "fragments": "stone", "concussion": "stone", "light_beam": "light", "dazzle": "light", "pierce": "light",
          "illuminate": "light", "bleed": "blood", "intensity": "blood", "rupture": "blood", "meteor_strike": "meteor",
          "meteor_area": "meteor", "meteor_fragments": "meteor", "meteor_shower": "meteor", "lava_blob": "volcano",
          "splash": "volcano", "wide_eruption": "volcano", "lava_pool": "volcano", "golem_punch": "golem",
          "stone_skin": "golem", "ground_slam": "golem", "beetle_bite": "hive", "brood": "hive", "swarm_focus": "hive",
          "mana_siphon": "mana", "mana_mark": "mana", "crystallize": "mana",
          "status/burn": "fire", "status/poison": "poison", "status/bleed": "blood", "status/slow": "ice", "status/cold": "ice",
          "status/wet": "water", "status/shred": "stone", "status/blind": "light", "status/lit": "light", "status/stun": "stone",
          "status/charge": "electric", "status/mana_mark": "mana", "ui/mana": "ui_mana", "ui/stone": "ui_stone"}


# ---- Rune Kit vNext abilities that only had borrowed icons (user 2026-11-22: "the mechanic icons are gone — polish them,
# fit them to the new system and add them back"). Same 24 grid, one colour, 2 px strokes; the shape says the mechanic.
VNEXT_ICONS = {
    # fire G4: embers jump from the burning target to its neighbours (short fork)
    "ability/ember_splash": flame(8.5, 3, 0.62)
        + '<path d="M12.5 12.5 L17.5 7.5 M12.8 14.5 L19.5 14.5 M12.5 16.5 L16.5 20.5" ' + st(1.8) + '/>'
        + '<circle cx="19.2" cy="5.8" r="2.1" {fc}/><circle cx="21.4" cy="14.5" r="2.1" {fc}/><circle cx="18.2" cy="22" r="1.7" {fc}/>',
    # fire G5: a ring of heat rolling outward from a small flame
    "ability/heat_wave": flame(12, 6.6, 0.5)
        + '<path d="M4.2 8 A9 9 0 0 0 4.2 16 M19.8 8 A9 9 0 0 1 19.8 16" ' + st(2) + '/>'
        + '<path d="M2 6.5 A11 11 0 0 0 2 17.5 M22 6.5 A11 11 0 0 1 22 17.5" ' + st(1.6) + ' stroke-opacity="0.7"/>',
    # electric G3: charged targets linked into a web, a bolt in the middle
    "ability/conductive": '<circle cx="4" cy="5" r="2.6" {fc}/><circle cx="20" cy="5" r="2.6" {fc}/><circle cx="12" cy="20.5" r="2.6" {fc}/>'
        + '<path d="M6.6 5 H17.4 M5.4 7.3 L10.6 18.2 M18.6 7.3 L13.4 18.2" ' + st(1.6) + ' stroke-dasharray="2.2 2"/>'
        + '<path d="M13 7.5 L9.5 12.8 H12 L11 16.5 L14.8 11.2 H12.3 Z" {fc}/>',
    # electric G5: one bolt that splits into two forks
    "ability/fork_arc": '<path d="M12 1.5 L9.5 7 H13 L11 11.5" ' + st(2.4) + '/>'
        + '<path d="M11 11.5 L6.5 15 L8 16.8 L3 22.5 M11 11.5 L16 14.5 L14.6 16.6 L20.5 22.5" ' + st(2.2) + '/>',
    # poison G5: a toxin that keeps refreshing — drop inside a circling arrow
    "ability/resistant_toxin": '<path d="M12 6 C13.8 8.6 15.4 10.3 15.4 12.4 A3.4 3.4 0 0 1 8.6 12.4 C8.6 10.3 10.2 8.6 12 6 Z" {fc}/>'
        + '<path d="M20.5 12 A8.5 8.5 0 1 1 17.6 5.6" ' + st(2) + '/><path d="M18.6 1.8 L18 6.2 L22.3 6.6" ' + st(2) + '/>',
    # water G4: the hit flows back and lands again (wave + return arrow)
    "ability/backflow": WAVE_SMALL
        + '<path d="M21 9.5 V16 A3.5 3.5 0 0 1 17.5 19.5 H8.5" ' + st(2) + '/><path d="M11.3 16.7 L8.3 19.5 L11.3 22.3" ' + st(2) + '/>',     # QA: arrow tip clear of the 24 edge
    # stone G4: a straight crack running through the ground, chips flying off its end
    "ability/fracture_line": '<path d="M1.5 20 L6 15.5 L5 13 L10 10 L9.2 7.6 L14.5 4.5" ' + st(2.2) + '/>'
        + '<path d="M1 22.5 H23" ' + st(1.6) + ' stroke-opacity="0.55"/>'
        + '<path d="M17 2 L21.5 1 L20.4 5.4 Z M17.8 8 L22.5 7.2 L20.6 11 Z" {fc}/>',
    # light G4: one beam enters a prism, three leave it at angles
    "ability/prism": '<path d="M12 4 L19 17 H5 Z" ' + st(2) + '/>'
        + '<path d="M0.8 13.2 L8.6 10.8" ' + st(2.2) + '/>'
        + '<path d="M15.8 9.4 L23 5 M18 12.6 L23.2 12.6 M20 16.4 L23 18.4" ' + st(1.8) + '/>',     # QA: rays start outside the prism
    # blood G3: a wound that bleeds more while the enemy walks (drop + motion strides)
    "ability/open_wound": '<path d="M14 2 C16.8 6 19.3 8.8 19.3 11.8 A5.3 5.3 0 0 1 8.7 11.8 C8.7 8.8 11.2 6 14 2 Z" {fc}/>'
        + '<path d="M1.5 9 H6 M0.8 13 H5.6 M1.5 17 H6.4" ' + st(2) + '/>'
        + '<path d="M9.5 21.5 L12 19.5 L14.5 21.5 L17 19.5 L19.5 21.5" ' + st(1.6) + '/>',
    # blood G5: two marked enemies share their damage — two drops on one artery line
    "ability/arterial_link": '<path d="M5.5 3 C7.6 6 9.4 8 9.4 10.2 A3.9 3.9 0 0 1 1.6 10.2 C1.6 8 3.4 6 5.5 3 Z" {fc}/>'
        + '<path d="M18.5 10 C20.6 13 22.4 15 22.4 17.2 A3.9 3.9 0 0 1 14.6 17.2 C14.6 15 16.4 13 18.5 10 Z" {fc}/>'
        + '<path d="M7.5 14.5 C10 20 12 7 16.5 11" ' + st(2) + '/><circle cx="11.6" cy="12.6" r="1.4" {fc}/>',
    # meteor G4: after the impact a second ring rises from the crater
    "ability/aftershock": METEOR(8, 6, 3.4)
        + '<path d="M3 21 H21" ' + st(2) + '/>'
        + '<path d="M5.5 21 A6.5 4.2 0 0 1 18.5 21" ' + st(1.8) + '/><path d="M1.5 21 A10.5 7 0 0 1 22.5 21" ' + st(1.5) + ' stroke-opacity="0.6"/>',
    # volcano G5: the crater heats up — each attack hotter (rising bars over a crater)
    "ability/heating_crater": '<path d="M1.5 22.5 L6 16 H18 L22.5 22.5 Z" {fc}/>'
        + '<path d="M7.5 13 V11 M12 13 V7.5 M16.5 13 V3.5" ' + st(2.6) + '/>'
        + '<path d="M14.5 5.5 L16.5 3 L18.5 5.5" ' + st(1.8) + '/>',
    # golem G4: the golem steps in front of an ally and takes the hit (shield + blocked arrow)
    "ability/intercept": '<path d="M14 2.5 L21 5 V11 C21 16 18 19.5 14 21.5 C10 19.5 7 16 7 11 V5 Z" {fc}/>'
        + '<path d="M0.8 12 H5" ' + st(2.2) + '/><path d="M2.8 9.6 L5.2 12 L2.8 14.4" ' + st(2) + '/>'
        + '<path d="M5.6 6.8 L7.2 8.6 M5.6 17.2 L7.2 15.4" ' + st(1.6) + '/>',
    # golem G5: every step sends a wave rolling forward along the ground
    "ability/quake_step": '<path d="M2 20.5 H22" ' + st(2) + '/>'
        + '<path d="M2 15.5 L5 12.5 L8 15.5 L11 12.5 L14 15.5 L17 12.5 L20 15.5" ' + st(2) + '/>'
        + '<path d="M3.5 4 H9 V8.5 H3.5 Z" {fc}/><path d="M17 6.5 H22.5 M19.8 3.8 L22.5 6.5 L19.8 9.2" ' + st(1.8) + '/>',
    # hive G4: bugs pass the target on from one to the next (relay chain of three)
    "ability/swarm_relay": '<ellipse cx="4.5" cy="18" rx="2.6" ry="3.2" {fc}/><ellipse cx="12" cy="11" rx="2.6" ry="3.2" {fc}/><ellipse cx="19.5" cy="4.5" rx="2.6" ry="3.2" {fc}/>'
        + '<path d="M6.8 15.6 L9.6 13.2 M14.4 8.6 L17.2 6.2" ' + st(1.8) + ' stroke-dasharray="1.8 1.6"/>'
        + '<path d="M17 20 H22 M19.6 17.6 L22 20 L19.6 22.4" ' + st(1.8) + '/>',
    # hive G5: the mother hive — a comb cell with a support aura around it
    "ability/mother_hive": '<path d="M12 6 L17 8.9 V14.7 L12 17.6 L7 14.7 V8.9 Z" {fc}/>'
        + '<circle cx="12" cy="11.8" r="10.2" ' + st(1.6) + ' stroke-dasharray="3 2.4"/>',
    # mana G2: the next real hit pays out mana — sickle reaping a crystal
    "ability/harvest": CRYSTAL(15.5, 7, 15)
        + '<path d="M3 21.5 L9.5 9 M9.5 9 C6.5 4.5 2.2 4 1.2 6.2 C4 6 6.6 7 8.2 11" ' + st(2) + '/>',
    # mana G4: when a marked enemy dies its mark echoes on — crystal with two echo arcs
    "ability/mana_echo": CRYSTAL(7.5, 4, 16)     # QA: echo arcs no longer touch the crystal
        + '<path d="M16.5 7.5 A6 6 0 0 1 16.5 16.5" ' + st(2) + '/>'
        + '<path d="M19.5 5.5 A8.5 8.5 0 0 1 19.5 18.5" ' + st(1.6) + ' stroke-opacity="0.7"/>',
}
ICONS.update(VNEXT_ICONS)
FAMILY.update({"ember_splash": "fire", "heat_wave": "fire", "conductive": "electric", "fork_arc": "electric",
               "resistant_toxin": "poison", "backflow": "water", "fracture_line": "stone", "prism": "light",
               "open_wound": "blood", "arterial_link": "blood", "aftershock": "meteor", "heating_crater": "volcano",
               "intercept": "golem", "quake_step": "golem", "swarm_relay": "hive", "mother_hive": "hive",
               "harvest": "mana", "mana_echo": "mana"})


# ---- Tower bodies (user 2026-11-19/22: "redesign the tower icons, runic and collectable"; the 14 v2 bodies borrowed
# ability / passive / class glyphs). Same 24 grid, one colour, 2 px strokes, one filled mass per glyph; the shape says
# the body's mechanic. Rarity and grade come from the slot frame, never from the glyph.
# SUPERSEDED 2026-11-22 (user): tower icons are the Penpot Rune Language tower collection (page 12 rune / token / <id>),
# rebuilt on 02 Icons `icon / tower / <id>` by production/ui_design/tools/build_tower_runes.py. Kept for history only;
# not merged into ICONS so a redraw from this file can never overwrite them.
TOWER_ICONS = {
    # focus: a reticle on one target, stacks build up beside it
    "tower/hunter": '<circle cx="10" cy="12" r="7.2" ' + st(2) + '/><path d="M10 2 V6 M10 18 V22 M0.8 12 H4.8 M15.2 12 H17" ' + st(2) + '/>'
        + '<circle cx="10" cy="12" r="2.4" {fc}/><path d="M19.5 4.5 H23 M19.5 9 H23 M19.5 13.5 H23" ' + st(2.4) + '/>',
    # bounce: a shot that bounces between targets
    "tower/ricochet": '<circle cx="3.6" cy="19.5" r="2.6" {fc}/><circle cx="11.5" cy="5" r="2.6" {fc}/><circle cx="19.5" cy="17" r="2.6" {fc}/>'
        + '<path d="M5.2 17 L10.2 7.6 M13.2 7.2 L17.6 14.2" ' + st(2) + '/><path d="M20.5 9.5 L23 13.5 L18.6 13.8" ' + st(1.8) + '/>',
    # split: one beam enters a cut gem and leaves as two
    "tower/prism": '<path d="M11.5 2.5 L18 10.5 L11.5 21 L5 10.5 Z" {fc}/><path d="M5 10.5 H18 M11.5 2.5 L9.6 10.5 L11.5 21" stroke="#000" stroke-opacity="0.35" stroke-width="1.3" fill="none"/>'
        + '<path d="M0.6 10.5 H4" ' + st(2.4) + '/><path d="M19 8.8 L23.2 4.2 M19 12.4 L23.2 17" ' + st(2.2) + '/>',
    # echo: a bell with its ring repeating on both sides
    "tower/bell": '<path d="M12 3.5 C8.2 3.5 7 6.6 7 10 V14.5 L5 17.5 H19 L17 14.5 V10 C17 6.6 15.8 3.5 12 3.5 Z" {fc}/>'
        + '<circle cx="12" cy="20" r="2" {fc}/><path d="M12 1 V3.5" ' + st(2) + '/>'
        + '<path d="M3.2 7 A8 8 0 0 0 3.2 15 M20.8 7 A8 8 0 0 1 20.8 15" ' + st(1.8) + '/>',
    # pierce: one arrow running through two targets in a line
    "tower/piercer": '<circle cx="8" cy="12" r="3.2" ' + st(2) + '/><circle cx="15.5" cy="12" r="3.2" ' + st(2) + '/>'
        + '<path d="M0.8 12 H20.5" ' + st(2.4) + '/><path d="M18.5 7.8 L23 12 L18.5 16.2 Z" {fc}/>',
    # mark: a pin hangs over the target; it takes more damage
    "tower/marker": '<path d="M12 1.5 A5.2 5.2 0 0 1 17.2 6.7 C17.2 10 12 15 12 15 C12 15 6.8 10 6.8 6.7 A5.2 5.2 0 0 1 12 1.5 Z" {fc}/>'
        + '<circle cx="12" cy="6.7" r="1.9" fill="#000" fill-opacity="0.45"/>'
        + '<ellipse cx="12" cy="19.5" rx="8.5" ry="3" ' + st(2) + '/>',
    # aura: a tuning fork; its hum speeds up the towers around it
    "tower/resonance": '<path d="M8 2 V10.5 A4 4 0 0 0 16 10.5 V2" ' + st(2.6) + '/><path d="M12 14.5 V22.5" ' + st(3) + '/>'
        + '<path d="M3.8 4.5 A9 9 0 0 0 3.8 14 M20.2 4.5 A9 9 0 0 1 20.2 14" ' + st(1.6) + ' stroke-opacity="0.75"/>',
    # death wave: a fallen enemy releases a ring
    "tower/harvest": '<path d="M8.4 8.4 L15.6 15.6 M15.6 8.4 L8.4 15.6" ' + st(3) + '/>'
        + '<circle cx="12" cy="12" r="8.6" ' + st(2) + ' stroke-dasharray="3.4 2.4"/>'
        + '<path d="M12 0.6 V2.4 M12 21.6 V23.4 M0.6 12 H2.4 M21.6 12 H23.4" ' + st(2) + '/>',
    # traps: the open trap emblem (unchanged meaning)
    "tower/trapper": CLASS["trapper"],
    # proximity: a shield that hits harder up close (short reach arc)
    "tower/sentinel": '<path d="M9.5 2 L17 4.6 V10.5 C17 15.6 13.8 19.4 9.5 21.6 C5.2 19.4 2 15.6 2 10.5 V4.6 Z" {fc}/>'
        + '<path d="M9.5 6.5 V15.5" stroke="#000" stroke-opacity="0.35" stroke-width="1.4"/>'
        + '<path d="M19.5 7 A7.5 7.5 0 0 1 19.5 16" ' + st(2) + '/><circle cx="22.2" cy="11.5" r="1.5" {fc}/>',
    # rhythm: three beats and the strong fourth
    "tower/rhythm": '<path d="M2 15 H5.4 V21.5 H2 Z M7.4 15 H10.8 V21.5 H7.4 Z M12.8 15 H16.2 V21.5 H12.8 Z" {fc}/>'
        + '<path d="M18.2 3.5 H22.4 V21.5 H18.2 Z" {fc}/><path d="M1.5 23.2 H22.8" ' + st(1.4) + ' stroke-opacity="0.6"/>',
    # slow tile: water runs over a ground tile and holds enemies back
    "tower/current": '<path d="M12 13 L22.5 18 L12 23 L1.5 18 Z" ' + st(2) + '/>'
        + '<path d="M3 5 C5.5 2.5 8 7.5 10.5 5 C13 2.5 15.5 7.5 18 5 C19.4 3.6 20.6 4.2 21.5 5" ' + st(2.2) + '/>'
        + '<path d="M3 10 C5.5 7.5 8 12.5 10.5 10 C13 7.5 15.5 12.5 18 10 C19.4 8.6 20.6 9.2 21.5 10" ' + st(2.2) + '/>',
    # disrupt: a cracked guard plate (heal cut + armour break)
    "tower/disruptor": '<path d="M3 3.5 L11 2 L9.4 8.2 L12.2 11.4 L9.6 15.8 L11 22 L5.2 19.4 C3.6 16.8 3 14 3 11 Z" {fc}/>'
        + '<path d="M13.6 2.4 L21 3.5 V11 C21 14.4 20.2 17.4 18.6 19.6 L13.8 21.8 L12.6 16.2 L15.2 11.4 L12.4 8 Z" {fc}/>',
    # execute: the axe finishes weakened enemies
    "tower/executioner": '<path d="M4 22.5 L15.5 7.5" ' + st(3) + '/>'
        + '<path d="M11 6.5 L16 1.2 C20.6 2.4 23.4 6.8 22.8 12.6 L18.6 13.6 C18.4 10.6 16.2 8.2 13.4 8.4 Z" {fc}/>'
        + '<path d="M2 20 L5.2 23" ' + st(2.6) + '/>',
}
# ICONS.update(TOWER_ICONS)   # superseded, see the note above TOWER_ICONS


def tint(name: str) -> str:
    key = name if name.startswith(("status/", "ui/")) else name.split("/")[-1]
    return TINT.get(FAMILY.get(key, ""), FG)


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
        (tmp / (f.stem + "_tint.svg")).write_text(svg(body, tint(name)))
        subprocess.run(["rsvg-convert", "-w", "24", "-h", "24", str(tmp / (f.stem + "_tint.svg")), "-o", str(tmp / (f.stem + "_tint24.png"))], check=True)
        for px in (24, 48):
            png = tmp / ("%s_%d.png" % (f.stem, px))
            subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px), str(f), "-o", str(png)], check=True)
            tiles.append(png)
    # sheet: per icon a 24 px and a 48 px tile on the panel colour, label underneath
    cells = []
    for name in ICONS:
        stem = name.replace("/", "__")
        cell = tmp / ("cell_" + stem + ".png")
        subprocess.run(["magick", "-size", "124x96", "xc:#141418",
                        str(tmp / (stem + "_24.png")), "-geometry", "+12+20", "-composite",
                        str(tmp / (stem + "_48.png")), "-geometry", "+44+8", "-composite",
                        str(tmp / (stem + "_tint24.png")), "-geometry", "+92+20", "-composite",
                        "-fill", "#8C877D", "-pointsize", "10", "-annotate", "+6+88", name.split("/")[-1], str(cell)], check=True)
        cells.append(str(cell))
    subprocess.run(["magick", "montage", *cells, "-tile", "8x", "-geometry", "+2+2", "-background", "#0C0C0F", str(out)], check=True)


if __name__ == "__main__":
    preview(Path(sys.argv[1] if len(sys.argv) > 1 else "tests/artifacts/icons_v8/preview.png"))
