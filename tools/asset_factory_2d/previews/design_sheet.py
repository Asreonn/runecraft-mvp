#!/usr/bin/env python3
"""Gate-1 poster: real factory SVG specimens, exhaustive selection manifest, tiled raster."""

from __future__ import annotations

import base64
import hashlib
import html
import io
import json
import math
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image, ImageFont

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools"))
from asset_factory_2d.core.service import Service
from asset_factory_2d.renderer.resvg import Resvg
from asset_factory_2d.renderer.svg import SVG

W = 7680
PAD = 100
CW = W - 2 * PAD
FONT_DIR = ROOT / "fonts"
_FONTS = {}


def measure(text, family, weight, size):
    key = (family, weight, size)
    if key not in _FONTS:
        filename = "Eczar.ttf" if "Eczar" in family else "Nunito.ttf"
        font = ImageFont.truetype(str(FONT_DIR / filename), round(size))
        try:
            font.set_variation_by_axes([weight])
        except Exception:
            pass
        _FONTS[key] = font
    return _FONTS[key].getlength(text)


def esc(v):
    return html.escape(str(v), quote=True)


def text(x, y, s, size=28, family="Nunito", weight=500, color="#ECE6D6"):
    s = str(s).replace("→", ">")
    return f'<text x="{x}" y="{y}" font-family="{family}" font-size="{size}" font-weight="{weight}" text-anchor="start" fill="{color}">{esc(s)}</text>'


def uri(data, mime):
    return "data:" + mime + ";base64," + base64.b64encode(data).decode()


class Sheet:
    def __init__(self, service):
        self.s = service
        self.sections = []
        self.parts = []
        self.defs = []
        self.y = 0
        self.manifest = []
        self.index = 0

    def section(self, title, height):
        n = len(self.sections) + 1
        y = self.y
        self.y += height
        self.sections.append(dict(n=n, title=title, x=PAD, y=y, w=CW, h=height))
        self.parts.append(f'<g id="s{n}"></g>')
        self.parts.append(text(PAD, y + 64, f"{n:02d}  {title}", 44, "Eczar", 600, color="#E8C77D"))
        return y + 110

    def image(self, payload, mime, x, y, w, h):
        ident = f"asset{self.index}"
        self.index += 1
        if mime == "image/svg+xml":
            source = payload.decode()
            # Namespace every renderer ID before reusing vector content in the master.
            for old in re.findall(r' id="([^"]+)"', source):
                source = (
                    source.replace('id="' + old + '"', 'id="' + ident + "_" + old + '"')
                    .replace("url(#" + old + ")", "url(#" + ident + "_" + old + ")")
                    .replace('href="#' + old + '"', 'href="#' + ident + "_" + old + '"')
                )
            source = re.sub(
                r"<svg\b[^>]*>",
                lambda m: re.sub(
                    r'\b(width|height)="[^"]*"', lambda a: f'{a[1]}="{w if a[1] == "width" else h}"', m[0]
                ),
                source,
                count=1,
            )
            definition = f'<g id="{ident}">' + source + "</g>"
        else:
            definition = f'<image id="{ident}" width="{w}" height="{h}" href="{uri(payload, mime)}"/>'
        self.defs.append((y, h, definition))
        self.parts.append(f'<use href="#{ident}" x="{x}" y="{y}"/>')

    def specimen(self, id, variants=None, state=None, size=None, params=None, scale=1):
        spec = self.s.compiler.compile(id, variants=variants, state=state, params=params)
        payload = SVG(self.s.fonts, ROOT).compile(spec, size=size, scale=scale)
        return spec, payload

    def dimensions(self, payload):
        node = ET.fromstring(payload)
        return float(node.attrib["width"]), float(node.attrib["height"])

    def record(self, id, variants, state, **extra):
        key = (id, json.dumps(variants, sort_keys=True), state)
        matched = next(
            (
                r
                for r in self.manifest
                if (r["id"], json.dumps(r["variants"], sort_keys=True), r["state"]) == key
            ),
            None,
        )
        if matched is None:
            self.manifest.append(dict(id=id, variants=variants, state=state, **extra))
        else:
            matched.update(extra)

    def family(self, title, ids):
        selections = []
        stateorder = {
            "default": 0,
            "hover": 1,
            "pressed": 2,
            "disabled": 3,
            "focus": 4,
            "active": 1,
            "inactive": 2,
            "selected": 1,
        }
        for id in ids:
            rows = list(self.s.compiler.selections(id, all_states=True, all_variants=True))
            rarityorder = {"common": 0, "uncommon": 1, "rare": 2, "epic": 3, "legendary": 4}
            rows.sort(
                key=lambda a: (tuple(rarityorder.get(v, v) for v in a[0].values()), stateorder.get(a[1], 9))
            )
            for variant, state in rows:
                spec, payload = self.specimen(id, variant, state, scale=2)
                w, h = self.dimensions(payload)
                selections.append((id, variant, state, payload, w, h))
        width = sum(r[4] + 40 for r in selections)
        if width > CW:
            raise ValueError(f"{title} 2x row exceeds poster: {width}")
        rowh = math.ceil(max(r[5] for r in selections)) + 135
        y = self.section(title + " · every selection at 2×", 110 + rowh)
        x = PAD
        for id, variant, state, payload, w, h in selections:
            self.image(payload, "image/svg+xml", x, y, w, h)
            labels = [
                id,
                state or "default",
                " · ".join(f"{k}={v}" for k, v in variant.items()) or "base variant",
            ]
            for j, label in enumerate(labels):
                self.parts.append(text(x, y + rowh - 95 + j * 32, label, 24))
            self.record(id, variant, state, display_scale=2, poster=True)
            x += w + 40

    def slot_matrix(self):
        id = "component.slot.rune"
        env = self.s.compiler.envelope(id)
        elements = sorted(env["variants"]["element"])
        states = ["empty", "filled", "hover", "selected", "locked"]
        left = PAD + 220
        cellw = (CW - 220) / len(elements)
        rowh = 330
        y = self.section("Rune sockets · states × elements at G3 · orbiting grade beads", 110 + 6 * rowh)
        for row, state in enumerate(states):
            yy = y + row * rowh
            self.parts.append(text(PAD, yy + 95, state, 30, "Nunito", 700))
            for col, element in enumerate(elements):
                variant = {"element": element, "grade": "g3"}
                _, payload = self.specimen(id, variant, state, scale=2)
                w, h = self.dimensions(payload)
                x = left + col * cellw
                self.image(payload, "image/svg+xml", x + 20, yy, w, h)
                self.parts.append(text(x + 20, yy + 285, element, 24))
                self.record(id, variant, state, display_scale=2, poster=True)
        yy = y + 5 * rowh
        self.parts.append(text(PAD, yy + 95, "Grades", 30, "Nunito", 700))
        for col, grade in enumerate(["g1", "g2", "g3", "g4", "g5"]):
            variant = {"element": "fire", "grade": grade}
            _, payload = self.specimen(id, variant, "filled", scale=2)
            w, h = self.dimensions(payload)
            x = left + col * cellw
            self.image(payload, "image/svg+xml", x + 20, yy, w, h)
            self.parts.append(text(x + 20, yy + 285, "fire · " + grade.upper(), 24))
            self.record(id, variant, "filled", display_scale=2, poster=True)
        for j, line in enumerate(
            [
                "70 element/state specimens + G1–G5 ladder on this poster.",
                "All 420 declared selections are rendered as separate PNG strips.",
                "Open the offline HTML catalog for every element, grade and state.",
            ]
        ):
            self.parts.append(text(left + 5 * cellw + 40, yy + 60 + j * 55, line, 30))

    def slot_files(self, out):
        target = out / "slot_strips"
        target.mkdir(exist_ok=True)
        renderer = Resvg(FONT_DIR)
        index = []
        id = "component.slot.rune"
        selections = list(self.s.compiler.selections(id, all_states=True, all_variants=True))
        states = [
            st
            for st in ["default", "empty", "filled", "hover", "selected", "locked"]
            if any(state == st for _, state in selections)
        ]
        for state in states:
            atlas = Sheet(self.s)
            rows = [v for v, st in selections if st == state]
            cw, ch = 420, 350
            atlas.y = math.ceil(len(rows) / 14) * ch
            for i, variant in enumerate(rows):
                x = (i % 14) * cw
                y = (i // 14) * ch
                _, payload = self.specimen(id, variant, state, scale=2)
                w, h = self.dimensions(payload)
                atlas.image(payload, "image/svg+xml", x + 20, y + 10, w, h)
                for j, line in enumerate([state, variant["element"] + " · " + variant["grade"].upper()]):
                    atlas.parts.append(text(x + 20, y + 285 + j * 32, line, 24))
                self.record(id, variant, state, strip=True)
            png = renderer.render(atlas.doc().encode()).png
            with Image.open(io.BytesIO(png)) as image:
                for i, variant in enumerate(rows):
                    filename = f"{state}__{variant['element']}__{variant['grade']}.png"
                    file = target / filename
                    x = (i % 14) * cw
                    y = (i // 14) * ch
                    image.crop((x, y, x + cw, y + ch)).save(file)
                    index.append(
                        dict(
                            id=id,
                            state=state,
                            variants=variant,
                            file="slot_strips/" + filename,
                            sha256=hashlib.sha256(file.read_bytes()).hexdigest(),
                            size=[cw, ch],
                        )
                    )
        (out / "slot_strip_manifest.json").write_text(json.dumps(index, indent=1))
        return index

    def doc(self, y=0, h=None):
        h = self.y if h is None else h
        return (
            f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{W}" height="{h}" viewBox="0 {y} {W} {h}"><defs>'
            + "".join(d for ay, ah, d in self.defs if ay + ah >= y and ay <= y + h)
            + '</defs><rect x="0" y="'
            + str(y)
            + '" width="7680" height="'
            + str(h)
            + '" fill="#17171E"/>'
            + "".join(self.parts)
            + "</svg>"
        )


def main(argv):
    out = (
        ROOT
        / (argv[argv.index("--out") + 1] if "--out" in argv else "docs/asset_factory/review/01_design_system")
    ).resolve()
    if not out.is_relative_to(ROOT):
        raise ValueError("Sheet output must stay inside the project")
    out.mkdir(parents=True, exist_ok=True)
    service = Service()
    started = time.perf_counter()
    service.refresh()
    resolve_ms = round((time.perf_counter() - started) * 1000, 2)
    service.fonts.refresh()
    build_started = time.perf_counter()
    sh = Sheet(service)
    tokens = service.registry.tokens.values
    y = sh.section("RuneCraft · Elder Runestone F2 · Gate 1", 260)
    sh.parts += [
        text(PAD, y, "User-selected direction F2 · Factory specimens · review pending", 36),
        text(
            PAD,
            y + 62,
            "Authored JSON > Compiler > SVG · all component states shown; full socket selections linked in offline HTML",
            30,
        ),
    ]
    colors = [
        (k, v) for k, v in tokens.items() if k.startswith("color.") and isinstance(v, list) and len(v) == 4
    ]
    cols = 10
    rowh = 170
    y = sh.section("Palette · primitive and semantic roles", 140 + math.ceil(len(colors) / cols) * rowh)
    sh.defs.append(
        (
            y,
            sh.y - y,
            """
        <pattern id="alpha-checker" width="16" height="16" patternUnits="userSpaceOnUse">
          <rect width="16" height="16" fill="#282C3C"/>
          <path d="M0 0h8v8H0z M8 8h8v8H8z" fill="#545968"/>
        </pattern>
    """,
        )
    )
    for i, (name, v) in enumerate(colors):
        x = PAD + (i % cols) * (CW / cols)
        yy = y + (i // cols) * rowh
        color = "#" + "".join(f"{round(a * 255):02X}" for a in v[:3])
        swatch = f'<rect x="{x}" y="{yy}" width="70" height="60"'
        if v[3] < 1:
            sh.parts.append(f'{swatch} fill="url(#alpha-checker)"/>')
        sh.parts.append(
            f'{swatch} fill="{color}" fill-opacity="{v[3]:.6g}" stroke="#ECE6D6" stroke-width="2"/>'
        )
        label = color if v[3] == 1 else f"{color}{round(v[3] * 255):02X}"
        sh.parts.append(text(x + 85, yy + 35, label, 26))
        # Split at semantic boundaries; preserve every character without truncation.
        chunks = []
        chunk = ""
        for word in name.split("."):
            cand = chunk + ("." if chunk else "") + word
            if measure(cand, "Nunito", 500, 24) > CW / cols - 20:
                chunks.append(chunk)
                chunk = word
            else:
                chunk = cand
        chunks.append(chunk)
        for j, c in enumerate(chunks):
            sh.parts.append(text(x, yy + 86 + j * 28, c, 24))
    y = sh.section("Text contrast · primary and secondary against surface roles", 320)

    def luminance(c):
        rgb = [a / 12.92 if a <= 0.04045 else ((a + 0.055) / 1.055) ** 2.4 for a in c[:3]]
        return sum(a * b for a, b in zip(rgb, [0.2126, 0.7152, 0.0722]))

    for i, role in enumerate(["deep", "primary", "inset", "raised"]):
        bg = tokens["color.surface." + role]
        x = PAD + i * CW / 4
        for j, ink in enumerate(["primary", "secondary"]):
            a, b = sorted([luminance(bg), luminance(tokens["color.text." + ink])])
            ratio = (b + 0.05) / (a + 0.05)
            sh.parts.append(text(x, y + 60 + j * 70, f"text.{ink} / {role}: {ratio:.2f}:1", 28))
    materials = [
        ("granite", "Main panels / modals", "Carved rune channels on main only"),
        ("lightstone", "HUD plaques / lintels", "Active tabs and secondary actions"),
        ("tablet", "Choice cards", "Raised body + rarity gemstone"),
        ("obsidian", "Tooltip glass", "One glowing edge; no tails"),
        ("goldmetal", "Primary actions", "Gold metal confirm / craft"),
        ("redstone", "Danger actions", "Red stone destructive action"),
        ("socket", "Rune slots", "Element glow + orbiting beads"),
    ]
    y = sh.section("Materials · seven distinct authored surfaces", 680)
    for i, (name, role, note) in enumerate(materials):
        x = PAD + i * (CW / 7)
        id = "primitive.material." + name
        spec, payload = sh.specimen(id, params={"w": 960, "h": 400})
        sh.image(payload, "image/svg+xml", x, y, 960, 400)
        sh.parts += [
            text(x, y + 445, name, 34, "Eczar", 600),
            text(x, y + 490, role, 28),
            text(x, y + 535, note, 26),
        ]
        sh.record(id, {}, "default", poster=True, display_size=[960, 400])
    roles = [(k, v) for k, v in tokens.items() if k.startswith("type.") and isinstance(v, dict)]
    y = sh.section("Typography · Eczar / Nunito · English + Türkçe", 150 + len(roles) * 180)
    for i, (name, value) in enumerate(roles):
        yy = y + i * 180
        family = "Eczar" if "Eczar" in str(value.get("fontFamily")) else "Nunito"
        sh.parts += [
            text(
                PAD,
                yy + 30,
                family
                + " "
                + str(value.get("fontWeight", 400))
                + " · "
                + str(value.get("fontSize", 20))
                + "/"
                + str(round(value.get("fontSize", 20) * value.get("lineHeight", 1.2)))
                + " · "
                + name.removeprefix("type."),
                24,
            ),
            text(
                PAD,
                yy + 130,
                "Ancient runestones awaken — Choose your next power",
                max(24, value.get("fontSize", 20) * 2),
                family,
                value.get("fontWeight", 600),
            ),
            text(
                PAD + 3500,
                yy + 130,
                "Kadim rün taşları uyanıyor — Gücünü şimdi seç",
                max(24, value.get("fontSize", 20) * 2),
                family,
                value.get("fontWeight", 600),
            ),
        ]
    dims = [
        (k, v)
        for k, v in tokens.items()
        if k.startswith(("space.", "corner.", "border.")) and isinstance(v, (int, float))
    ]
    groups = [
        ("Spacing scale", [(k, v) for k, v in dims if re.fullmatch(r"space.\d+", k)]),
        ("Semantic insets", [(k, v) for k, v in dims if k.startswith("space.inset.")]),
        ("Semantic gaps", [(k, v) for k, v in dims if k.startswith("space.gap.")]),
        (
            "Other semantic spacing",
            [
                (k, v)
                for k, v in dims
                if k.startswith("space.")
                and not re.fullmatch(r"space.\d+", k)
                and not k.startswith(("space.inset.", "space.gap."))
            ],
        ),
        ("Corner geometry", [(k, v) for k, v in dims if k.startswith("corner.")]),
        ("Border geometry", [(k, v) for k, v in dims if k.startswith("border.")]),
    ]
    groups = [(label, rows) for label, rows in groups if rows]
    height = 140 + sum(65 + math.ceil(len(rows) / 6) * 130 for _, rows in groups)
    y = sh.section("Spacing and geometry · grouped token dimensions", height)
    for label, rows in groups:
        sh.parts.append(text(PAD, y + 30, label, 34, "Eczar", 600))
        y += 65
        for i, (name, v) in enumerate(rows):
            x = PAD + (i % 6) * CW / 6
            yy = y + (i // 6) * 130
            sh.parts += [
                text(x, yy + 28, f"{name} · {v}px", 28),
                f'<path d="M{x},{yy + 70} h{max(32, min(v * 8, 1000))}" stroke="#E8C77D" stroke-width="16"/>',
                text(x, yy + 115, "Dimension shown at ×8", 24),
            ]
        y += math.ceil(len(rows) / 6) * 130
    families = [
        ("Panels", ["panel.main", "panel.secondary", "panel.modal"]),
        ("HUD plaques", ["plaque.resource", "plaque.wave"]),
        ("Stone lintel", ["lintel.stone"]),
        ("Tabs", ["tab.switch"]),
        ("Buttons · primary / secondary / danger", ["button.primary", "button.secondary", "button.danger"]),
        ("Choice cards · rarity × selection", ["card.choice"]),
        ("Obsidian tooltip", ["tooltip.obsidian"]),
        ("Carved section heading", ["section_header.carved"]),
        ("Resource bars", ["bar.health", "bar.progress", "bar.mana"]),
    ]
    for title, ids in families:
        sh.family(title, ["component." + id for id in ids])
    sh.slot_matrix()
    y = sh.section("Stretch · three native sizes at 2× + exported texture guides", 1310)
    x = PAD
    for size in [(360, 220), (640, 320), (960, 460)]:
        spec = service.compiler.compile("component.panel.main", params={"w": size[0], "h": size[1]})
        payload = SVG(service.fonts, ROOT).compile(spec, scale=2)
        w, h = sh.dimensions(payload)
        sh.image(payload, "image/svg+xml", x, y, w, h)
        sh.parts.append(text(x, y + 990, f"{size[0]} × {size[1]} authored · 2× display", 30))
        x += w + 100
    exported = ROOT / "tests/artifacts/factory2d/f_catalog/component.panel.main--state=default.texture.png"
    slicepath = exported.with_name("component.panel.main--state=default.slice.json")
    if exported.exists() and slicepath.exists():
        meta = json.loads(slicepath.read_text())
        sw, shh = meta["source_size"]
        gx = PAD + 4600
        sh.image(exported.read_bytes(), "image/png", gx, y, sw, shh)
        left, top, right, bottom = meta["margins"]
        for ax in [left, sw - right]:
            sh.parts.append(
                f'<line x1="{gx + ax}" y1="{y}" x2="{gx + ax}" y2="{y + shh}" stroke="#F2C14E" stroke-width="3" stroke-dasharray="12 8"/>'
            )
        for ay in [top, shh - bottom]:
            sh.parts.append(
                f'<line x1="{gx}" y1="{y + ay}" x2="{gx + sw}" y2="{y + ay}" stroke="#F2C14E" stroke-width="3" stroke-dasharray="12 8"/>'
            )
        for j, line in enumerate(
            [
                "Exported native texture · 1×",
                f"{sw} × {shh}px",
                f"Margins L/T/R/B: {left}/{top}/{right}/{bottom}px",
                "Edges: " + meta["edges"] + " · center: " + meta["center"],
                "PNG + @2x PNG + .slice.json + .tres",
                "Content is laid out separately.",
            ]
        ):
            sh.parts.append(text(gx + 520, y + 45 + j * 70, line, 30))
    else:
        sh.parts.append(text(PAD + 4600, y + 60, "Native export evidence pending", 32))
    sh.parts += [
        text(
            PAD,
            y + 1080,
            "Reflow recompiles text and decoration at each native size. Corners retain their authored geometry.",
            32,
        ),
        text(
            PAD,
            y + 1140,
            "Processed 3D rune renders occupy 84% of the socket; G1–G5 beads orbit the rim from the top.",
            30,
        ),
    ]
    motion = [(k, v) for k, v in tokens.items() if k.startswith(("motion.", "duration.", "easing."))]
    y = sh.section("Motion · duration scale 0–420ms · easing tokens", 150 + max(1, len(motion)) * 52)
    for i, (name, v) in enumerate(motion):
        yy = y + i * 52
        sh.parts.append(text(PAD, yy + 28, name, 26))
        sh.parts.append(text(PAD + 2600, yy + 28, json.dumps(v), 26))
        if isinstance(v, (int, float)) and v > 0:
            sh.parts.append(
                f'<rect x="4200" y="{yy + 6}" width="{min(float(v) / 420, 1) * 3000}" height="18" fill="#E8C77D"/>'
            )
    rules = json.loads((service.directory / "design_system/rules/design_rules.json").read_text())
    y = sh.section("Design rules · authoritative rule catalog", 150 + len(rules["rules"]) * 108)
    for i, r in enumerate(rules["rules"]):
        yy = y + i * 108
        sh.parts.append(text(PAD, yy + 28, r["id"] + " · " + r["severity"], 28, "Nunito", 700))
        words = r["text"].split()
        lines = [""]
        for word in words:
            if measure(lines[-1] + " " + word, "Nunito", 500, 26) > CW - 30:
                lines.append(word)
            else:
                lines[-1] += (" " if lines[-1] else "") + word
        for j, line in enumerate(lines):
            sh.parts.append(text(PAD, yy + 66 + j * 30, line, 26))
    y = sh.section("Matched F2 vignette · component references / target comparison", 2580)
    spec, payload = sh.specimen("screen.preview.f_vignette", scale=2)
    sh.image(payload, "image/svg+xml", PAD, y, 3600, 2025)
    target = ROOT / "tools/asset_factory_2d/previews/references/direction_F2.png"
    sh.image(target.read_bytes(), "image/png", PAD + 3800, y, 3600, 2025)
    sh.parts += [
        text(PAD, y + 2080, "Factory: screen.preview.f_vignette", 30),
        text(PAD + 3800, y + 2080, "User-selected target: direction_F2.png", 30),
    ]
    comparison = ROOT / "docs/asset_factory/review/01_design_system/F2_COMPARISON.png"
    if comparison.exists():
        with Image.open(comparison) as im:
            pw, ph = im.size
        factor = min(CW / pw, 300 / ph)
        sh.image(comparison.read_bytes(), "image/png", PAD, y + 2130, round(pw * factor), round(ph * factor))
    statuspath = ROOT / "docs/asset_factory/data/gate1_status.json"
    status = (
        json.loads(statuspath.read_text())
        if statuspath.exists()
        else {"lines": [["warn", "Measured status pending"]]}
    )
    y = sh.section("Measured evidence · pending gates stay pending", 150 + len(status["lines"]) * 52)
    for i, (kind, line) in enumerate(status["lines"]):
        sh.parts.append(
            text(
                PAD,
                y + i * 52 + 28,
                kind.upper() + " · " + line.replace("this sheet:", "Previous measured sheet build:"),
                26,
            )
        )
    slot_index = sh.slot_files(out)
    started = time.perf_counter()
    svg = sh.doc()
    (out / "DESIGN_SYSTEM_MASTER.svg").write_text(svg)
    build_ms = round((time.perf_counter() - build_started) * 1000, 2)
    started = time.perf_counter()
    # Render bounded horizontal strips, then join losslessly. No omitted sections.
    final = Image.new("RGB", (W, sh.y))
    renderer = Resvg(FONT_DIR)
    for top in range(0, sh.y, 2048):
        height = min(2048, sh.y - top)
        raster = renderer.render(sh.doc(top, height).encode())
        with Image.open(io.BytesIO(raster.png)) as im:
            final.paste(im.convert("RGB"), (0, top))
    final.save(out / "DESIGN_SYSTEM_MASTER.png")
    render_ms = round((time.perf_counter() - started) * 1000, 2)
    tokenout = {
        "version": "2.0.0",
        "status": "user-selected direction; gate-1 pending",
        "count": len(tokens),
        "tokens": tokens,
    }
    (out / "design_tokens.json").write_text(json.dumps(tokenout, ensure_ascii=False, indent=1))
    (out / "design_rules.json").write_text(json.dumps(rules, ensure_ascii=False, indent=1))
    guide = """# RuneCraft — Elder Runestone F2

The user selected direction F2. Gate 1 visual approval remains pending.

## Source and reproducibility

Every specimen comes from factory JSON through the shared Compiler and SVG renderer. `specimen_manifest.json` enumerates every declared state and variant combination, including explicit default states. The poster uses a compact 75-cell socket matrix; all 420 socket selections have separate PNG strips with selection labels, hashes and local download links in the offline HTML. `design_tokens.json` contains all resolved tokens; `design_rules.json` is the authoritative rule catalog. Master SVG keeps component artwork as reusable vector definitions and approved rune PNG renders. HTML embeds fonts, artwork, token catalog and rules for offline review. Master PNG is assembled losslessly from bounded raster strips, with no omitted sections. Captions use a 24px poster minimum.

## Material roles

Granite with rune channels belongs to main panels and modals. Secondary panels use granite without competing ornament. Light runestone belongs to HUD plaques, lintels and active tabs. Raised tablets hold choice cards and their rarity gems. Obsidian glass belongs to tooltips with one glowing edge. Gold metal, light stone and red stone distinguish primary, secondary and danger buttons. Rune slots use carved sockets, element glow and G1–G5 rarity beads. Rune icons are approved 3D game renders at 84% of the socket.

## Typography and geometry

Eczar carries titles, carved headings and primary actions; Nunito carries readable body copy, tooltips and counters. The poster shows every resolved typography role with English and Turkish samples at twice authored size, with a 24px presentation floor. Authored font size, weight and leading remain visible in each role label; tracking and full values remain in the token catalog. Spacing, corners and borders come from tokens; labels show exact authored dimensions. Native panel examples recompile w/h at three sizes so ornament and text reflow without stretching corners.

## Rules and motion

Specs use semantic/component token references, with deliberate exceptions documented in the source. Material roles are enforced by R_MATERIAL_ROLE; R_NO_TAILS prohibits ornamental tails; R_RUNE_RENDER requires approved game renders. The complete rule catalog appears on the poster and in HTML. Motion duration charts share a 0–420ms scale with a fixed value column; easing tuples retain their exact values.

## Evidence and approval

The vignette is compiled from screen.preview.f_vignette, which references factory components over the canonical scene capture. The F2 target appears on the poster and in the comparison image. The final section reads verified test totals and timings from gate1_status.json. Sheet lint checks caption size, text overlaps and horizontal escapes. Human visual approval and runtime GPU acceptance remain pending.
"""
    (out / "DESIGN_SYSTEM.md").write_text(guide)
    metadata = dict(
        width=W,
        height=sh.y,
        svg_build_ms=build_ms,
        svg_build_includes_slot_strip_generation=True,
        resvg_render_ms=render_ms,
        resolve_ms=resolve_ms,
        sections=sh.sections,
        git=subprocess.check_output(["git", "rev-parse", "--short", "HEAD"], text=True).strip(),
        specimen_count=len(sh.manifest),
        slot_strip_count=len(slot_index),
        poster_slot_count=75,
        poster_unique_selection_count=sum(r.get("poster", False) for r in sh.manifest),
        raster_strip_count=math.ceil(sh.y / 2048),
    )
    (out / "sheet_meta.json").write_text(json.dumps(metadata, indent=1))
    (out / "specimen_manifest.json").write_text(json.dumps(sh.manifest, indent=1))
    fontcss = "".join(
        "@font-face{font-family:"
        + family
        + ";font-style:normal;font-weight:100 900;src:url("
        + uri((FONT_DIR / (family + ".ttf")).read_bytes(), "font/ttf")
        + ")} "
        for family in ["Eczar", "Nunito"]
    )
    slot_html = "".join(
        '<figure><a href="'
        + esc(r["file"])
        + '" download><img width="210" height="175" loading="lazy" src="'
        + uri((out / r["file"]).read_bytes(), "image/png")
        + '" alt="'
        + esc(r["state"] + " " + str(r["variants"]))
        + '"></a><figcaption>'
        + esc(r["state"] + " · " + r["variants"]["element"] + " · " + r["variants"]["grade"])
        + "</figcaption></figure>"
        for r in slot_index
    )
    nav = "".join(
        f'<li><a href="#s{s["n"]}" data-y="{s["y"]}">{s["n"]:02d} {esc(s["title"])}</a></li>'
        for s in sh.sections
    )
    # Inline the actual SVG: HTML remains portable even when copied alone.
    (out / "DESIGN_SYSTEM_MASTER.html").write_text(
        f"""<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>RuneCraft F2 · Gate 1</title>
<style>
{fontcss}
body {{ margin: 0; background: #17171e; color: #ece6d6; font: 18px Nunito, sans-serif; }}
nav, details {{ padding: 24px; }}
a {{ color: #e8c77d; }}
body > svg {{ display: block; width: 100%; height: auto; }}
pre {{ white-space: pre-wrap; }}
.slots {{ display: flex; flex-wrap: wrap; gap: 12px; }}
.slots figure {{ margin: 0; background: #242636; padding: 6px; }}
.slots figcaption {{ font-size: 14px; }}
</style>
<body>
<nav>
  <h1>RuneCraft · Elder Runestone F2</h1>
  <p>Gate 1 review pending · {len(sh.manifest)} factory selections</p>
  <ol>{nav}</ol>
  <a href="#socket-catalog">Socket catalog</a>
</nav>
{svg}
<details id="socket-catalog">
  <summary>All {len(slot_index)} socket selection strips</summary>
  <div class="slots">{slot_html}</div>
</details>
<details>
  <summary>Resolved token catalog</summary>
  <pre>{esc(json.dumps(tokenout, ensure_ascii=False, indent=2))}</pre>
</details>
<details>
  <summary>Design rules</summary>
  <pre>{esc(json.dumps(rules, ensure_ascii=False, indent=2))}</pre>
</details>
<script>
const poster = document.querySelector('body > svg');
document.querySelectorAll('a[data-y]').forEach(link => {{
  link.addEventListener('click', event => {{
    event.preventDefault();
    const bounds = poster.getBoundingClientRect();
    window.scrollTo(0, window.scrollY + bounds.top + Number(link.dataset.y) * bounds.width / {W});
  }});
}});
document.querySelector('a[href="#socket-catalog"]').addEventListener('click', () => {{
  document.querySelector('#socket-catalog').open = true;
}});
</script>
</body>
</html>"""
    )
    print(json.dumps(metadata))


if __name__ == "__main__":
    main(sys.argv[1:])
