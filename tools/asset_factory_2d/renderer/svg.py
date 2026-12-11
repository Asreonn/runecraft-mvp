"""Deterministic SVG compilation and input provenance."""
import base64
import hashlib
import math
import re
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from html import escape
from pathlib import Path

from PIL import ImageFont

from .geometry import (
    XML_TEXT, choice, count, element, fmt, geometry, mirror_pair, numeric, pair, transform,
)
from .paint import Paint, rgb
from ..core.errors import FactoryError, ROOT, pointer
from ..core.tokens import WEIGHTS, interval, normalize
from ..postprocess.rune_icons import (
    CHEST_OUTPUT, OUTPUT as RUNE_OUTPUT, RUNE_SOURCE, body_icon_bytes, chest_bytes, icon_bytes,
    load_manifest, world_icon_bytes,
)

VERSION = "factory2d-svg/1.7.0"
FONT_EXTENSIONS = {".ttf", ".otf", ".ttc"}
MAX_SIDE = 16384
MAX_PIXELS = 64 * 1024 * 1024


@dataclass(frozen=True)
class Font:
    file: Path
    family: str
    weight: int
    sha256: str


class FontBook:
    def __init__(self, root=ROOT):
        self.root = root
        self.directory = root / "fonts"
        self.files = {}

    def refresh(self):
        files = {}
        for path in sorted(self.directory.iterdir()) if self.directory.is_dir() else ():
            if path.suffix.lower() not in FONT_EXTENSIONS or not path.resolve().is_relative_to(self.directory):
                continue
            info = path.stat()
            fingerprint = (info.st_mtime_ns, info.st_ctime_ns, info.st_size)
            old = self.files.get(path)
            if not old or old[0] != fingerprint:
                try:
                    family, style = ImageFont.truetype(str(path), 12).getname()
                except OSError as exc:
                    raise FactoryError("E_FONT", str(exc), file=path) from exc
                weight = WEIGHTS.get(style.lower().replace(" ", "-"), 400)
                old = fingerprint, Font(path, family, weight, hashlib.sha256(path.read_bytes()).hexdigest())
            files[path] = old
        self.files = files

    def resolve(self, value):
        names = normalize("fontFamily", value)
        names = names if isinstance(names, list) else [names]
        fonts = [font for _, font in self.files.values()]
        families = []
        used = {}
        weight = None
        for name in names:
            if Path(name).suffix.lower() in FONT_EXTENSIONS:
                selected = self.root / name if "/" in name else self.directory / name
                match = next((font for font in fonts if font.file == selected), None)
                if match is None:
                    continue
                name = match.family
                if weight is None:
                    weight = match.weight
            matches = [font for font in fonts if font.family.casefold() == name.casefold()]
            if matches:
                family = matches[0].family
                if family not in families:
                    families.append(family)
                for font in matches:
                    used[font.file.relative_to(self.root).as_posix()] = font.sha256
        if not families:
            raise ValueError(f"No matching project font for {value!r}")
        return ", ".join(families), weight or 400, used

    def measure(self, text, typography):
        """Measure a single line in the same project font used for rendering."""
        if not isinstance(text, str) or "\n" in text or len(text) > 4096:
            raise ValueError("Expected a single line of up to 4096 characters")
        if not self.files:
            self.refresh()
        style = normalize("typography", typography)
        _, _, paths = self.resolve(style["fontFamily"])
        font = ImageFont.truetype(str(self.root / next(iter(paths))), max(1, round(style["fontSize"])))
        try:
            axes = font.get_variation_axes()
        except OSError:
            axes = []
        if any(axis["name"] == b"Weight" for axis in axes):
            font.set_variation_by_axes([
                min(axis["maximum"], max(axis["minimum"], style["fontWeight"]))
                if axis["name"] == b"Weight" else axis["default"] for axis in axes
            ])
        return font.getlength(text) + len(text) * style["letterSpacing"]


def pixel_size(size, scale):
    if any(v <= 0 for v in size) or scale <= 0:
        raise FactoryError("E_SIZE", "Size and scale must be positive", "/size")
    try:
        width, height = [int(v * scale + 0.5) for v in size]
    except (ValueError, OverflowError) as exc:
        raise FactoryError("E_SIZE", "Invalid raster size or scale", "/size") from exc
    if not (1 <= width <= MAX_SIDE and 1 <= height <= MAX_SIDE and width * height <= MAX_PIXELS):
        raise FactoryError("E_SIZE", f"Raster exceeds {MAX_SIDE}px per side or {MAX_PIXELS} pixels", "/size")
    return width, height


class SVG:
    def __init__(self, fonts, root=ROOT):
        self.fonts = fonts
        self.root = root
        self.defs = {}
        self.defined = {}
        self.used_fonts = {}
        self.used_images = {}
        self.layer_count = 0
        self.rune_manifest = None

    def compile(self, spec, size=None, scale=1, *, include_bleed=True):
        self.defs.clear()
        self.defined.clear()
        self.used_fonts.clear()
        self.used_images.clear()
        self.layer_count = 0
        self.scale = scale
        size = size if size is not None else (spec["size"]["w"], spec["size"]["h"])
        w, h = size
        self.id = spec["id"]
        bleed = spec.get("layout", {}).get("preview_bleed", [0] * 4) if include_bleed else [0] * 4
        try:
            left, top, right, bottom = [numeric({"v": value}, "v", minimum=0) for value in bleed]
        except (ValueError, TypeError) as exc:
            raise FactoryError("E_SIZE", "Preview bleed requires four nonnegative margins",
                               "/layout/preview_bleed", id=self.id) from exc
        viewport = w + left + right, h + top + bottom
        width, height = pixel_size(viewport, scale)
        # Masks and filters need to cover local coordinates even in translated
        # groups. The raster viewport still clips their final output.
        reach = max(w, h) + 4096
        self.paint = Paint(self.define, {"x": fmt(-reach), "y": fmt(-reach),
                                         "width": fmt(3 * reach), "height": fmt(3 * reach)})
        layers = self.layers(spec["layers"], "/layers")
        definitions = "".join(self.defs[key] for key in sorted(self.defs))
        if definitions:
            layers = element("defs", {}, definitions) + layers
        return (element("svg", {
            "xmlns": "http://www.w3.org/2000/svg", "xmlns:xlink": "http://www.w3.org/1999/xlink",
            "width": width, "height": height, "viewBox": " ".join(map(fmt, (-left, -top, *viewport))),
        }, layers) + "\n").encode()

    def define(self, tag, attrs, content):
        signature = (tag, tuple(sorted(attrs.items())), content)
        if signature in self.defined:
            return self.defined[signature]
        key = f"def-{len(self.defs) + 1:05}"
        self.defs[key] = element(tag, attrs | {"id": key}, content)
        url = f"url(#{key})"
        self.defined[signature] = url
        return url

    def layers(self, layers, path, *, definition=False):
        return "".join(self.layer(layer, pointer(path, index), definition=definition)
                       for index, layer in enumerate(layers))

    def layer(self, layer, path, *, definition=False):
        self.layer_count += 1
        layer_number = self.layer_count
        if layer_number > 20000:
            raise FactoryError("E_LAYER_LIMIT", "Expanded SVG exceeds 20000 layers", path, id=self.id)
        try:
            kind = layer["type"]
            if kind == "group":
                content = self.layers(layer.get("layers", []), pointer(path, "layers"), definition=definition)
            elif kind == "repeat":
                content = self._repeat(layer, path, definition)
            elif kind == "image":
                content = self._image(layer)
            else:
                tag, attrs, text = self._shape(layer)
                draw = lambda paint: element(tag, attrs | paint, text)
                open_shape = kind in ("line", "polyline", "arc_channel") or (kind == "arc" and not layer.get("closed", False))
                content = self.paint.shape(draw, layer, open_shape=open_shape)
                if definition and "fill" not in layer:
                    content = draw({"fill": "white"})
            effects = {}
            if "opacity" in layer:
                effects["opacity"] = fmt(interval(layer["opacity"]))
            if "blend" in layer:
                effects["style"] = "mix-blend-mode:" + choice(layer["blend"], ("screen",), "blend")
            if "clip" in layer:
                effects["clip-path"] = self.paint.clip(self._clip(layer["clip"], pointer(path, "clip")))
            if "mask" in layer:
                effects["mask"] = self.paint.mask(self.layer(layer["mask"], pointer(path, "mask"), definition=True))
            if "glow" in layer:
                filter_url = self.paint.glow(layer["glow"])
                if filter_url is not None:
                    effects["filter"] = filter_url
            if "blur" in layer:
                if "filter" in effects:
                    raise ValueError("Apply blur and glow on separate layers")
                effects["filter"] = self.paint.blur(layer["blur"])
            if kind in ("group", "repeat", "image") and "shadow" in layer:
                content = element("g", {"filter": self.paint.group_shadow(layer["shadow"])}, content)
            name = layer.get("id")
            if name is not None:
                if not isinstance(name, str) or not re.fullmatch(r"[a-zA-Z_][-.a-zA-Z0-9_]*", name):
                    raise ValueError("Layer id must be an SVG identifier")
            current_transform = transform(layer.get("transform"))
            if current_transform:
                effects["transform"] = current_transform
            if not definition:
                effects["id"] = f"layer-{layer_number:05}" + (f"-{name}" if name else "")
            return element("g", effects, content) if effects else content
        except (ValueError, KeyError, TypeError, OverflowError, OSError) as exc:
            raise FactoryError("E_LAYER", str(exc), path, id=self.id) from exc

    def _shape(self, layer):
        kind = layer["type"]
        if kind != "text":
            tag, attrs = geometry(kind, layer)
            return tag, attrs, None
        style = layer.get("typography", {})
        if not isinstance(style, dict):
            raise ValueError("Expected a typography object")
        text = layer["text"]
        if XML_TEXT.search(text):
            raise ValueError("Text contains characters prohibited in XML")
        family, weight, used = self.fonts.resolve(layer.get("fontFamily", style.get("fontFamily")))
        self.used_fonts.update(used)
        anchor = choice(layer.get("align", "left"), ("left", "center", "right", "start", "middle", "end"), "align")
        fontsize = numeric(layer, "size", style.get("fontSize"), positive=True)
        weight = normalize("fontWeight", layer.get("weight", style.get("fontWeight", weight)))
        attrs = {
            "x": fmt(numeric(layer, "x", 0)), "y": fmt(numeric(layer, "y", 0)),
            "font-family": family, "font-weight": weight, "font-size": fmt(fontsize),
            "letter-spacing": fmt(numeric(layer, "letterSpacing", style.get("letterSpacing", 0))),
            "text-anchor": {"left": "start", "center": "middle", "right": "end"}.get(anchor, anchor),
            "xml:space": "preserve",
        }
        if "text_outline" in layer:
            outline = layer["text_outline"]
            attrs.update(self.paint.fill(outline["color"], "stroke"))
            attrs.update({
                "stroke-width": fmt(numeric(outline, "width", positive=True)),
                "paint-order": "stroke",
            })
        if layer.get("underline", False):
            attrs["text-decoration"] = "underline"
        lines = text.split("\n")
        if "runs" in layer:
            spans = []
            measured_runs = choice(layer.get("runs_layout", "inline"), ("inline", "measured"), "runs_layout") == "measured"
            run_x = numeric(layer, "x", 0)
            for run in layer["runs"]:
                styling = self.paint.fill(run["fill"]) if "fill" in run else {}
                if "weight" in run:
                    styling["font-weight"] = normalize("fontWeight", run["weight"])
                if run.get("underline", False):
                    styling["text-decoration"] = "underline"
                if measured_runs:
                    styling["x"] = fmt(run_x)
                    run_x += self.fonts.measure(run["text"], {
                        "fontFamily": layer.get("fontFamily", style.get("fontFamily")),
                        "fontSize": fontsize,
                        "fontWeight": run.get("weight", weight),
                        "lineHeight": style.get("lineHeight", 1.2),
                        "letterSpacing": numeric(layer, "letterSpacing", style.get("letterSpacing", 0)),
                    })
                spans.append(element("tspan", styling, escape(run["text"])))
            contents = "".join(spans)
        elif len(lines) > 1:
            gap = numeric(style, "lineHeight", 1.2, positive=True) * fontsize
            contents = "".join(element("tspan", {"x": attrs["x"], "dy": "0" if i == 0 else fmt(gap)},
                                       escape(line)) for i, line in enumerate(lines))
        else:
            contents = escape(text)
        if "arc" in layer:
            if len(lines) != 1 or "runs" in layer:
                raise ValueError("Arc text requires a single plain line")
            arc = layer["arc"]
            angle = numeric(arc, "angle")
            radius = numeric(arc, "radius", positive=True)
            span = numeric(arc, "half_span", 50, positive=True)
            baseline = numeric(arc, "baseline_offset", 0, minimum=0)
            cutoff = numeric(arc, "reverse_at_sine", 0)
            if not -1 <= cutoff <= 1 or span >= 180:
                raise ValueError("Invalid arc text orientation threshold or span")
            direction = 1 if math.sin(math.radians(angle)) < cutoff else -1
            _, shape = geometry("arc", {
                "cx": numeric(arc, "cx", 0), "cy": numeric(arc, "cy", 0),
                "r": radius - baseline * direction,
                "start": angle - span * direction, "end": angle + span * direction,
            })
            ref = self.define("path", shape, None)[4:-1]
            attrs.pop("x")
            attrs.pop("y")
            attrs["text-anchor"] = "middle"
            contents = element("textPath", {"xlink:href": ref, "startOffset": "50%"}, contents)
        return "text", attrs, contents

    def _clip(self, layer, path, inherited=""):
        matrix = " ".join(filter(None, (inherited, transform(layer.get("transform")))))
        if layer["type"] == "group":
            return "".join(self._clip(child, pointer(pointer(path, "layers"), i), matrix)
                           for i, child in enumerate(layer.get("layers", [])))
        if layer["type"] in ("image", "repeat"):
            raise FactoryError("E_LAYER", "Clip requires geometry or text", path, id=self.id)
        tag, attrs, text = self._shape(layer)
        if matrix:
            attrs["transform"] = matrix
        return element(tag, attrs, text)

    def _repeat(self, layer, path, definition):
        amount = count(layer.get("count"), 0, 1024)
        if "layer" in layer and "layers" in layer:
            raise ValueError("Choose layer or layers for a repeat")
        layers = layer["layers"] if "layers" in layer else [layer["layer"]]
        if "scatter" in layer:
            if any(key in layer for key in ("step", "mirror", "radial")):
                raise ValueError("Scattered repeat has its own placement")
            scatter = layer["scatter"]
            x, y = pair(scatter["origin"])
            w, h = pair(scatter["extent"])
            seed = count(scatter["seed"], 0, 0xFFFFFFFF)

            def sample():
                nonlocal seed
                seed = (1664525 * seed + 1013904223) & 0xFFFFFFFF
                return seed / 4294967296.0

            groups = []
            for _ in range(amount):
                at = {"translate": [x + w * sample(), y + h * sample()]}
                content = self.layers(layers, pointer(path, "layers"), definition=definition)
                groups.append(element("g", {"transform": transform(at)}, content))
            return "".join(groups)
        if "radial" in layer:
            if "step" in layer or "mirror" in layer:
                raise ValueError("Radial repeat has its own placement")
            radial = layer["radial"]
            cx, cy = pair(radial["center"])
            rx, ry = pair(radial["radius"])
            if rx < 0 or ry < 0:
                raise ValueError("Radial repeat radii must be nonnegative")
            angle = math.radians(numeric(radial, "start", -90))
            groups = []
            for i in range(amount):
                phase = angle + math.tau * i / amount
                x, y = cx + rx * math.cos(phase), cy + ry * math.sin(phase)
                placement = {"translate": [x, y]}
                if "rotate" in radial:
                    placement["rotate"] = math.degrees(phase) + numeric(radial, "rotate")
                content = self.layers(layers, pointer(path, "layers"), definition=definition)
                groups.append(element("g", {"transform": transform(placement)}, content))
            return "".join(groups)
        step = layer.get("step", [0, 0])
        if isinstance(step, list):
            step = {"translate": step}
        if not isinstance(step, dict) or step.keys() - {"translate", "rotate", "scale"}:
            raise ValueError("Repeat step expects translate, rotate and scale")
        x, y = pair(step.get("translate", [0, 0]))
        rotation = numeric(step, "rotate", 0)
        factor = step.get("scale", [1, 1])
        sx, sy = pair(factor) if isinstance(factor, list) else [numeric(step, "scale")] * 2
        mirror = layer.get("mirror", False)
        if mirror is not False:
            mirror_pair(mirror)
        results = []
        for i in range(amount):
            placement = transform({"translate": [x * i, y * i], "rotate": rotation * i,
                                   "scale": [sx ** i, sy ** i], "mirror": mirror if i % 2 else False})
            content = self.layers(layers, pointer(path, "layers"), definition=definition)
            results.append(element("g", {"transform": placement}, content))
        return "".join(results)

    def _image(self, layer):
        src = layer["src"]
        if not isinstance(src, str) or Path(src).is_absolute():
            raise ValueError("Image src must be project-relative")
        path = (self.root / src).resolve()
        if not path.is_relative_to(self.root) or path.suffix.lower() not in {".svg", ".png"}:
            raise ValueError("Image src must name a project-relative PNG or SVG")
        width, height = (numeric(layer, key, positive=True) for key in ("w", "h"))
        process = layer.get("postprocess")
        if process not in (None, "rune", "chest", "body", "world_icon"):
            raise ValueError(f"Unknown image postprocess {process!r}")
        if process == "rune" and RUNE_SOURCE.fullmatch(src):
            if self.rune_manifest is None:
                self.rune_manifest = load_manifest(self.root / RUNE_OUTPUT)
            path, content, source_hash = icon_bytes(self.root, src, max(width, height) * self.scale,
                                                    self.rune_manifest)
            self.used_images[src] = source_hash
        elif process == "chest":
            path, content, source_hash = chest_bytes(self.root, src, load_manifest(self.root / CHEST_OUTPUT))
            self.used_images[src] = source_hash
        elif process == "body":
            tint, _ = rgb(layer["tint"])
            path, content, inputs = body_icon_bytes(self.root, src, max(width, height) * self.scale, tint)
            self.used_images.update(inputs)
        elif process == "world_icon":
            path, content, source_hash = world_icon_bytes(self.root, src, layer["source_size"])
            self.used_images[src] = source_hash
        else:
            content = path.read_bytes()
        media = "image/png" if path.suffix.lower() == ".png" else "image/svg+xml"
        if media == "image/png":
            if not content.startswith(b"\x89PNG\r\n\x1a\n"):
                raise ValueError(f"{src} is missing its PNG signature")
        else:
            try:
                nested = ET.fromstring(content)
            except ET.ParseError as exc:
                raise ValueError(f"Invalid SVG image {src}: {exc}") from exc
            if nested.tag != "{http://www.w3.org/2000/svg}svg":
                raise ValueError(f"{src} needs an SVG root with the SVG namespace")
            if nested.find(".//{http://www.w3.org/2000/svg}text") is not None:
                self.used_fonts.update({font.file.relative_to(self.root).as_posix(): font.sha256
                                        for _, font in self.fonts.files.values()})
        self.used_images[path.relative_to(self.root).as_posix()] = hashlib.sha256(content).hexdigest()
        attrs = {
            "x": fmt(numeric(layer, "x", 0)), "y": fmt(numeric(layer, "y", 0)),
            "width": fmt(width), "height": fmt(height),
            "preserveAspectRatio": choice(layer.get("fit", "xMidYMid meet"),
                                         ("none", "xMidYMid meet", "xMidYMid slice"), "fit"),
            "xlink:href": f"data:{media};base64," + base64.b64encode(content).decode("ascii"),
        }
        return element("image", attrs)
