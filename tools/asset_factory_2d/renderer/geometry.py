"""Render geometry in SVG user units."""
import math
import re
from html import escape

from ..core.tokens import number
from ..core.orbit import polar

PATH_DATA = re.compile(r"[Mm][MmZzLlHhVvCcSsQqTtAaEe0-9.,+\-\s]*")
XML_TEXT = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\ud800-\udfff\ufffe\uffff]")


def fmt(value):
    text = f"{number(value):.6f}".rstrip("0").rstrip(".")
    return "0" if text == "-0" else text


def element(tag, attrs, content=None):
    attributes = "".join(f' {key}="{escape(str(value), quote=True)}"' for key, value in sorted(attrs.items()))
    if content is None:
        return f"<{tag}{attributes}/>"
    return f"<{tag}{attributes}>{content}</{tag}>"


def numeric(obj, key, default=None, *, minimum=None, positive=False):
    value = number(obj.get(key, default))
    if positive and value <= 0:
        raise ValueError(f"{key} must be positive")
    if minimum is not None and value < minimum:
        raise ValueError(f"{key} must be at least {minimum}")
    return value


def choice(value, choices, field):
    if value not in choices:
        raise ValueError(f"{field} must be one of {', '.join(choices)}")
    return value


def count(value, lo, hi):
    if type(value) not in (int, float) or not lo <= value <= hi or int(value) != value:
        raise ValueError(f"Expected an integer from {lo} to {hi}")
    return int(value)


def pair(value):
    if not isinstance(value, list) or len(value) != 2:
        raise ValueError("Expected an [x, y] pair")
    return [number(v) for v in value]


def points(value, minimum):
    if not isinstance(value, list) or len(value) < minimum:
        raise ValueError(f"Expected at least {minimum} points")
    return " ".join(",".join(map(fmt, pair(point))) for point in value)


def transform(data):
    if data is None:
        return ""
    if not isinstance(data, dict) or data.keys() - {"translate", "rotate", "scale", "mirror"}:
        raise ValueError("Expected a transform with translate, rotate, scale or mirror")
    result = []
    if "translate" in data:
        x, y = pair(data["translate"])
        result.append(f"translate({fmt(x)} {fmt(y)})")
    if "rotate" in data:
        angle = data["rotate"]
        if isinstance(angle, list):
            if len(angle) != 3:
                raise ValueError("Rotation requires [degrees, cx, cy]")
            angle = " ".join(map(fmt, angle))
        else:
            angle = fmt(angle)
        result.append(f"rotate({angle})")
    if "scale" in data:
        scale = data["scale"]
        x, y = pair(scale) if isinstance(scale, list) else [number(scale)] * 2
        result.append(f"scale({fmt(x)} {fmt(y)})")
    mirror = data.get("mirror", False)
    if mirror is not False:
        x, y = mirror_pair(mirror)
        result.append(f"scale({x} {y})")
    return " ".join(result)


def mirror_pair(mirror):
    if mirror is True:
        mirror = "x"
    choice(mirror, ("x", "y", "xy"), "mirror")
    return (-1 if "x" in mirror else 1, -1 if "y" in mirror else 1)


def _rect(layer):
    x, y = (numeric(layer, key, 0) for key in ("x", "y"))
    w, h = (numeric(layer, key, positive=True) for key in ("w", "h"))
    corner = layer.get("corner", 0)
    if not isinstance(corner, list):
        corner = [corner] * 4
    if len(corner) != 4:
        raise ValueError("Corner list requires top-left, top-right, bottom-right, bottom-left")
    styles = []
    sizes = []
    for entry in corner:
        style = "radius"
        if isinstance(entry, dict):
            if len(entry) != 1:
                raise ValueError("Choose radius or chamfer for each corner")
            style, entry = next(iter(entry.items()))
            choice(style, ("radius", "chamfer"), "corner")
        size = number(entry)
        if size < 0:
            raise ValueError("Corner size cannot be negative")
        styles.append(style)
        sizes.append(size)
    tl, tr, br, bl = sizes
    factor = min(1.0, *(edge / total for edge, total in (
        (w, tl + tr), (h, tr + br), (w, br + bl), (h, bl + tl),
    ) if total > 0)) if any(sizes) else 1.0
    tl, tr, br, bl = [v * factor for v in sizes]
    if not any(sizes):
        return "rect", dict(zip(("x", "y", "width", "height"), map(fmt, (x, y, w, h))))

    def segment(command, vx, vy):
        return f"{command}{fmt(vx)} {fmt(vy)}"

    d = [segment("M", x + tl, y)]
    for i, (start, end, radius) in enumerate((
        ((x + w - tr, y), (x + w, y + tr), tr),
        ((x + w, y + h - br), (x + w - br, y + h), br),
        ((x + bl, y + h), (x, y + h - bl), bl),
        ((x, y + tl), (x + tl, y), tl),
    )):
        d.append(segment("L", *start))
        if radius:
            style = styles[(i + 1) % 4]
            r = fmt(radius)
            d.append(segment(f"A{r} {r} 0 0 1 " if style == "radius" else "L", *end))
    return "path", {"d": " ".join([*d, "Z"])}


def _arc(layer):
    cx, cy = (numeric(layer, key, 0) for key in ("cx", "cy"))
    rx = numeric(layer, "rx", layer.get("r"), positive=True)
    ry = numeric(layer, "ry", rx, positive=True)
    start, end = numeric(layer, "start", 0), numeric(layer, "end", 360)
    delta = end - start
    if not 0 < abs(delta) <= 360:
        raise ValueError("Arc sweep must be nonzero and at most 360 degrees")

    def at(deg):
        angle = math.radians(deg)
        return f"{fmt(cx + rx * math.cos(angle))} {fmt(cy + ry * math.sin(angle))}"

    ends = (start + delta / 2, end) if abs(delta) == 360 else (end,)
    sweep = "1" if delta > 0 else "0"
    large = "1" if 180 < abs(delta) < 360 else "0"
    command = f"A{fmt(rx)} {fmt(ry)} 0 {large} {sweep} "
    d = f"M{at(start)} " + " ".join(command + at(angle) for angle in ends)
    if layer.get("closed", False):
        d += " Z"
    return "path", {"d": d}


def _annulus(layer):
    outer = numeric(layer, "r", positive=True)
    inner = numeric(layer, "inner", positive=True)
    if inner >= outer:
        raise ValueError("Annulus inner radius must be smaller than its outer radius")
    rings = [_arc(layer | {"r": r, "rx": r, "ry": r, "start": 180, "end": 540,
                          "closed": True})[1]["d"] for r in (outer, inner)]
    return "path", {"d": " ".join(rings), "fill-rule": "evenodd", "clip-rule": "evenodd"}


def _arc_channel(layer):
    radius = numeric(layer, "r", positive=True)
    stub = numeric(layer, "stub_radius", minimum=0)
    angle = numeric(layer, "stub_angle")
    cx, cy = (numeric(layer, key, 0) for key in ("cx", "cy"))
    x0, y0 = polar(angle, stub)
    x1, y1 = polar(angle, radius)
    _, arc = _arc(layer)
    return "path", {"d": f"M{fmt(cx + x0)} {fmt(cy + y0)} L{fmt(cx + x1)} {fmt(cy + y1)} " + arc["d"]}


def geometry(kind, layer):
    if kind == "rect":
        return _rect(layer)
    if kind == "regular_polygon":
        n = count(layer.get("n"), 3, 128)
        cx, cy = (numeric(layer, key, 0) for key in ("cx", "cy"))
        r = numeric(layer, "r", positive=True)
        rotation = math.radians(numeric(layer, "rotation", -90))
        coords = [[cx + r * math.cos(rotation + i * math.tau / n),
                   cy + r * math.sin(rotation + i * math.tau / n)] for i in range(n)]
        return "polygon", {"points": points(coords, 3)}
    if kind in ("polygon", "polyline"):
        return kind, {"points": points(layer.get("points"), 3 if kind == "polygon" else 2)}
    if kind in ("circle", "ellipse"):
        attrs = {key: fmt(numeric(layer, key, 0)) for key in ("cx", "cy")}
        for key in ("r",) if kind == "circle" else ("rx", "ry"):
            attrs[key] = fmt(numeric(layer, key, positive=True))
        return kind, attrs
    if kind == "line":
        return kind, {key: fmt(numeric(layer, key)) for key in ("x1", "x2", "y1", "y2")}
    if kind == "arc":
        return _arc(layer)
    if kind == "annulus":
        return _annulus(layer)
    if kind == "arc_channel":
        return _arc_channel(layer)
    paths = layer.get("d", layer.get("paths"))
    paths = paths if isinstance(paths, list) else [paths]
    if kind == "path" and len(paths) != 1:
        raise ValueError("A path takes one d string")
    if not paths or any(not isinstance(d, str) or not PATH_DATA.fullmatch(d.strip()) for d in paths):
        raise ValueError("Expected SVG path commands starting with M or m")
    attrs = {"d": " ".join(d.strip() for d in paths)}
    if kind == "compound_path":
        attrs.update({"fill-rule": "evenodd", "clip-rule": "evenodd"})
    return "path", attrs
