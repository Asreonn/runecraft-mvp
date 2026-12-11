"""SVG paints and effects shared by geometry and text."""
from .geometry import choice, count, element, fmt, numeric, pair
from ..core.tokens import color, interval, normalize, number


def rgb(value):
    if value in ("none", "transparent"):
        return "none", "1"
    channels = color(value)
    return "#" + "".join(f"{round(channel * 255):02x}" for channel in channels[:3]), fmt(channels[3])


def stroke_style(value, width):
    if isinstance(value, dict):
        style = normalize("strokeStyle", value)
        return {"stroke-dasharray": " ".join(map(fmt, style["dashArray"])), "stroke-linecap": style["lineCap"]}
    if value == "solid":
        return {}
    if value == "dashed":
        return {"stroke-dasharray": f"{fmt(width * 3)} {fmt(width * 2)}"}
    if value == "dotted":
        return {"stroke-dasharray": f"0 {fmt(width * 2)}", "stroke-linecap": "round"}
    raise ValueError(f"Stroke style {value!r} requires an explicit border or bevel treatment")


class Paint:
    def __init__(self, define, bounds):
        self.define = define
        self.bounds = bounds
        self.patterns = {}

    def fill(self, value, name="fill"):
        if isinstance(value, dict):
            value = self.gradient(value)
            return {name: value}
        if isinstance(value, list) and value and isinstance(value[0], dict):
            return {name: self.gradient({"type": "linear", "stops": value})}
        value, opacity = rgb(value)
        return {name: value, f"{name}-opacity": opacity}

    def gradient(self, data):
        kind = choice(data.get("type", "linear"), ("linear", "radial"), "gradient type")
        raw_stops = data.get("stops")
        if not isinstance(raw_stops, list):
            raise ValueError("Gradient requires a list of stops")
        stops = normalize("gradient", [
            {key: value for key, value in stop.items() if key != "opacity"} if isinstance(stop, dict) else stop
            for stop in raw_stops
        ])
        attrs = {}
        if "units" in data:
            attrs["gradientUnits"] = choice(data["units"], ("objectBoundingBox", "userSpaceOnUse"), "gradient units")
        if kind == "linear":
            tag = "linearGradient"
            x1, y1 = pair(data.get("from", [0, 0]))
            x2, y2 = pair(data.get("to", [1, 1]))
            attrs.update(dict(zip(("x1", "y1", "x2", "y2"), map(fmt, (x1, y1, x2, y2)))))
        else:
            tag = "radialGradient"
            cx, cy = pair(data.get("center", [0.5, 0.5]))
            attrs.update(cx=fmt(cx), cy=fmt(cy), r=fmt(numeric(data, "radius", 0.5, positive=True)))
            if "focus" in data:
                fx, fy = pair(data["focus"])
                attrs.update(fx=fmt(fx), fy=fmt(fy))
        content = []
        for raw, stop in zip(raw_stops, stops):
            shade, alpha = rgb(stop["color"])
            opacity = fmt(float(alpha) * interval(raw.get("opacity", 1))) if "opacity" in raw else alpha
            content.append(element("stop", {"offset": fmt(stop["position"]), "stop-color": shade, "stop-opacity": opacity}))
        return self.define(tag, attrs, "".join(content))

    def speckle(self, data):
        tile = count(data.get("tile"), 2, 512)
        amount = count(data.get("count"), 0, 4096)
        size = count(data.get("size"), 1, tile)
        seed = count(data.get("seed", 77), 0, 0xFFFFFFFF)
        opacity = interval(data.get("opacity", 1))
        offset = pair(data.get("offset", [0, 0]))
        colors = data.get("colors")
        if not isinstance(colors, list) or not colors:
            raise ValueError("Speckle requires a nonempty color list")
        colors = tuple(rgb(value) for value in colors)
        key = (tile, amount, size, seed, opacity, colors, *offset)
        if key in self.patterns:
            return self.patterns[key]

        def next_int(limit):
            nonlocal seed
            seed = (1664525 * seed + 1013904223) & 0xFFFFFFFF
            return (seed * limit) >> 32

        pixels = []
        for _ in range(amount):
            x, y = next_int(tile), next_int(tile)
            fill, alpha = colors[next_int(len(colors))]
            pixels.append(element("rect", {"x": x, "y": y, "width": size, "height": size,
                                            "fill": fill, "opacity": fmt(float(alpha) * opacity)}))
        attrs = {"patternUnits": "userSpaceOnUse", "width": tile, "height": tile}
        if any(offset):
            attrs.update(x=fmt(offset[0]), y=fmt(offset[1]))
        url = self.define("pattern", attrs,
                          "".join(pixels))
        self.patterns[key] = url
        return url

    def blur(self, value):
        radius = numeric({"blur": value}, "blur", positive=True)
        return self.define("filter", {"x": "-50%", "y": "-50%", "width": "200%", "height": "200%"},
                           element("feGaussianBlur", {"stdDeviation": fmt(radius)}))

    def glow(self, value):
        if not isinstance(value, dict):
            raise ValueError("Glow requires a shadow token or a blur object")
        blur = numeric(value, "blur", minimum=0)
        if blur == 0:
            return None
        operations = [element("feGaussianBlur", {"in": "SourceGraphic", "stdDeviation": fmt(blur), "result": "blur"})]
        blend = "blur"
        if "color" in value:
            shade, alpha = rgb(value["color"])
            operations.append(element("feFlood", {"flood-color": shade, "flood-opacity": alpha, "result": "tint"}))
            operations.append(element("feComposite", {"in": "tint", "in2": "blur", "operator": "in",
                                                      "result": "colored_blur"}))
            blend = "colored_blur"
        operations.append(element("feMerge", {}, element("feMergeNode", {"in": blend})
                                  + element("feMergeNode", {"in": "SourceGraphic"})))
        return self.define("filter", {
            "x": "-60%", "y": "-90%", "width": "220%", "height": "280%",
            "color-interpolation-filters": "sRGB",
        }, "".join(operations))

    def group_shadow(self, value):
        shadow = normalize("shadow", value)
        if not isinstance(shadow, dict) or shadow.get("inset", False) or shadow["spread"]:
            raise ValueError("Group shadow takes one drop shadow with zero spread")
        shade, alpha = rgb(shadow["color"])
        return self.define("filter", {
            "x": "-45%", "y": "-70%", "width": "190%", "height": "250%",
            "color-interpolation-filters": "sRGB",
        }, "".join((
            element("feGaussianBlur", {"in": "SourceAlpha", "stdDeviation": fmt(shadow["blur"]),
                                       "result": "blur"}),
            element("feOffset", {"in": "blur", "dx": fmt(shadow["offsetX"]), "dy": fmt(shadow["offsetY"]),
                                 "result": "offset"}),
            element("feFlood", {"flood-color": shade, "flood-opacity": alpha, "result": "tint"}),
            element("feComposite", {"in": "tint", "in2": "offset", "operator": "in", "result": "shadow"}),
            element("feMerge", {}, element("feMergeNode", {"in": "shadow"})
                    + element("feMergeNode", {"in": "SourceGraphic"})),
        )))

    def groove(self, draw, data):
        x, y = pair(data.get("offset", [1, 1.5]))
        light = self._stroke(draw, {"width": data.get("light_width", 1.5), "color": data["light"]})
        dark = self._stroke(draw, {"width": data.get("width", 2), "color": data["dark"]})
        return element("g", {"transform": f"translate({fmt(x)} {fmt(y)})"}, light) + dark

    def stroke_pair(self, draw, data):
        """A groove under an independently tinted inlay on the same geometry."""
        under = self._stroke(draw, data["groove"])
        if "offset" in data:
            x, y = pair(data["offset"])
            under = element("g", {"transform": f"translate({fmt(x)} {fmt(y)})"}, under)
        inlay = self._stroke(draw, data["inlay"])
        if "opacity" in data:
            inlay = element("g", {"opacity": fmt(interval(data["opacity"]))}, inlay)
        return under + inlay

    def clip(self, shape):
        return self.define("clipPath", {"clipPathUnits": "userSpaceOnUse"}, shape)

    def mask(self, content):
        return self.define("mask", self.bounds | {"maskUnits": "userSpaceOnUse"}, content)

    def _stroke(self, draw, data, *, default_align="center", inset=0):
        if not isinstance(data, dict):
            raise ValueError("Expected a stroke object")
        width = numeric(data, "width", minimum=0)
        if "color" not in data and "fill" not in data:
            raise ValueError("Stroke requires color or fill")
        align = choice(data.get("align", default_align), ("inside", "center", "outside"), "stroke align")
        if inset and align != "inside":
            raise ValueError("Inset bands require inside stroke alignment")
        if not width:
            return ""
        attrs = self.fill(data.get("fill", data.get("color")), "stroke")
        attrs.update(stroke_style(data.get("style", "solid"), width))
        attrs.update(fill="none", **{
            "stroke-width": fmt(width if align == "center" else 2 * (width + inset)),
            "stroke-linejoin": choice(data.get("join", "miter"), ("miter", "round", "bevel"), "stroke join"),
        })
        if "cap" in data:
            attrs["stroke-linecap"] = choice(data["cap"], ("butt", "round", "square"), "stroke cap")
        if "dash" in data:
            dash = normalize("dashArray", data["dash"])
            attrs["stroke-dasharray"] = " ".join(map(fmt, dash))
        wrapped = draw(attrs)
        if align == "inside":
            wrapped = element("g", {"clip-path": self.clip(draw({}))}, wrapped)
        elif align == "outside":
            mask = self.mask(element("rect", self.bounds | {"fill": "white"}) + draw({"fill": "black"}))
            wrapped = element("g", {"mask": mask}, wrapped)
        if inset:
            erased = draw({"fill": "none", "stroke": "black", "stroke-width": fmt(2 * inset),
                           "stroke-linejoin": attrs["stroke-linejoin"]})
            mask = self.mask(element("rect", self.bounds | {"fill": "white"}) + erased)
            wrapped = element("g", {"mask": mask}, wrapped)
        return wrapped

    def _shadow(self, silhouette, data, inset=False):
        parsed = normalize("shadow", data)
        shadows = parsed if isinstance(parsed, list) else [parsed]
        pieces = []
        for shadow in shadows:
            if shadow.get("inset", inset) != inset:
                continue
            shade, alpha = rgb(shadow["color"])
            operations = []
            spread = shadow["spread"]
            source = "SourceAlpha"
            if spread:
                grow = (spread > 0) != inset
                operations.append(element("feMorphology", {"in": source, "operator": "dilate" if grow else "erode",
                                                           "radius": fmt(abs(spread)), "result": "spread"}))
                source = "spread"
            operations.append(element("feGaussianBlur", {"in": source, "stdDeviation": fmt(shadow["blur"] / 2),
                                                         "result": "blur"}))
            operations.append(element("feOffset", {"in": "blur", "dx": fmt(shadow["offsetX"]),
                                                   "dy": fmt(shadow["offsetY"]), "result": "shifted"}))
            source = "shifted"
            if inset:
                operations.append(element("feComposite", {"in": "SourceAlpha", "in2": "shifted",
                                                          "operator": "out", "result": "inner"}))
                source = "inner"
            operations.extend((
                element("feFlood", {"flood-color": shade, "flood-opacity": alpha, "result": "tint"}),
                element("feComposite", {"in": "tint", "in2": source, "operator": "in"}),
            ))
            filter_url = self.define("filter", self.bounds | {
                "filterUnits": "userSpaceOnUse", "color-interpolation-filters": "sRGB",
            }, "".join(operations))
            pieces.append(element("g", {"filter": filter_url}, silhouette))
        return "".join(pieces)

    def _bevel(self, draw, value):
        if not isinstance(value, dict):
            raise ValueError("Expected a bevel object")
        depth = numeric(value, "width", 1, positive=True)
        layers = []
        for key, shift in (("light", depth), ("dark", -depth)):
            if key not in value:
                raise ValueError("Bevel requires light and dark colors")
            offset = element("g", {"transform": f"translate({fmt(shift)} {fmt(shift)})"}, draw({"fill": "black"}))
            mask = self.mask(draw({"fill": "white"}) + offset)
            layers.append(element("g", {"mask": mask}, draw(self.fill(value[key]))))
        return "".join(layers)

    def shape(self, draw, layer, *, open_shape=False):
        paint = layer.get("fill", "none" if open_shape else "#000000")
        speckles = isinstance(paint, dict) and paint.get("type") == "speckle"
        fill = self.fill(paint["base"] if speckles else paint)
        if open_shape:
            # Open paths retain the SVG fill rule only when the author names a fill.
            for key in ("bevel", "inner_shadow", "inset", "border", "double_border"):
                if key in layer:
                    raise ValueError(f"{key} requires closed geometry")
        result = []
        silhouette = draw({"fill": "white"})
        if open_shape:
            silhouette = "" if "fill" not in layer else silhouette
            if "stroke" in layer:
                stroke = layer["stroke"]
                if not isinstance(stroke, dict) or stroke.get("align", "center") != "center":
                    raise ValueError("Open shapes support center-aligned strokes")
                if "shadow" in layer:
                    silhouette += self._stroke(draw, {**stroke, "fill": "#FFFFFF"})
        if "shadow" in layer and silhouette:
            result.append(self._shadow(silhouette, layer["shadow"]))
        if "outline" in layer:
            data = {"align": "outside", **layer["outline"]}
            result.append(self._stroke(draw, data))
        result.append(draw(fill))
        if speckles:
            result.append(draw({"fill": self.speckle(paint)}))
        if "shadow" in layer and not open_shape:
            result.append(self._shadow(silhouette, layer["shadow"], inset=True))
        if "inner_shadow" in layer:
            result.append(self._shadow(silhouette, layer["inner_shadow"], inset=True))
        if "bevel" in layer:
            result.append(self._bevel(draw, layer["bevel"]))
        if "stroke" in layer:
            result.append(self._stroke(draw, layer["stroke"]))
        if "groove" in layer:
            result.append(self.groove(draw, layer["groove"]))
        if "stroke_pair" in layer:
            result.append(self.stroke_pair(draw, layer["stroke_pair"]))
        if "border" in layer:
            data = layer["border"]
            if isinstance(data, dict) and data.get("style") == "double":
                band = numeric(data, "width", minimum=0) / 3
                data = {**data, "width": band, "style": "solid"}
                result.append(self._stroke(draw, data, default_align="inside", inset=2 * band))
            result.append(self._stroke(draw, data, default_align="inside"))
        if "inset" in layer:
            data = layer["inset"]
            result.append(self._stroke(draw, data, default_align="inside",
                                       inset=numeric(data, "offset", 1, minimum=0)))
        if "double_border" in layer:
            data = layer["double_border"]
            outer, inner = data["outer"], data["inner"]
            inset = number(outer["width"]) + numeric(data, "gap", 1, minimum=0)
            result.extend((self._stroke(draw, outer, default_align="inside"),
                           self._stroke(draw, inner, default_align="inside", inset=inset)))
        return "".join(result)
