"""Export native nine-slice metadata and compose deterministic preview PNGs."""
from io import BytesIO

from PIL import Image

from ..core.errors import FactoryError
from ..renderer.svg import pixel_size

SIDES = ("left", "top", "right", "bottom")


def chrome(spec):
    """Keep borders and other slice-safe art in the native stylebox texture."""
    def strip(layers):
        for layer in layers:
            if layer.get("content", False):
                continue
            if "layers" in layer:
                layer = layer | {"layers": list(strip(layer["layers"]))}
            if "layer" in layer:
                children = list(strip([layer["layer"]]))
                if not children:
                    continue
                layer = layer | {"layer": children[0]}
            yield layer

    return spec | {"layers": list(strip(spec["layers"]))}


def _margins(value):
    if isinstance(value, dict) and value.keys() == set(SIDES):
        value = [value[k] for k in SIDES]
    if (not isinstance(value, list) or len(value) != 4
            or any(type(v) not in (int, float) or not 0 <= v <= 16384 or int(v) != v for v in value)):
        raise ValueError("Margins require four nonnegative integers (left, top, right, bottom)")
    return [int(v) for v in value]


def metadata(spec, scale):
    size = spec["size"]
    stretch = spec["stretch"]
    try:
        if stretch.get("mode") != "nine_slice":
            raise ValueError("Expected nine_slice mode")
        margins = _margins(stretch.get("margins"))
        content = _margins(stretch.get("content_margins", margins))
        center, edges = (stretch.get(key, "stretch") for key in ("center", "edges"))
        if any(v not in ("stretch", "tile") for v in (center, edges)):
            raise ValueError("Center and edge modes must be stretch or tile")
        source = pixel_size((size["w"], size["h"]), scale)
        px, content_px = ([int(v * scale + 0.5) for v in group] for group in (margins, content))
        if px[0] + px[2] >= source[0] or px[1] + px[3] >= source[1]:
            raise ValueError("Opposite texture margins must leave a nonempty center")
        min_size = [
            max(px[i] + px[i + 2], content_px[i] + content_px[i + 2],
                int(size.get("min", [0, 0])[i] * scale + 0.5))
            for i in (0, 1)
        ]
        return {
            "id": spec["id"], "scale": scale, "source_size": source, "margins": px,
            "content_margins": content_px, "min_size": min_size, "center": center, "edges": edges,
        }
    except (ValueError, TypeError) as exc:
        raise FactoryError("E_SLICE", str(exc), "/stretch", id=spec["id"]) from exc


def stylebox(meta, texture):
    # StyleBoxTexture exposes a single mode per axis, shared by the edges
    # and center. Preserve edge tiling in the native resource.
    mode = int(meta["edges"] == "tile")
    lines = [
        '[gd_resource type="StyleBoxTexture" load_steps=2 format=3]', '',
        f'[ext_resource type="Texture2D" path="res://{texture}" id="1_texture"]', '',
        '[resource]', 'texture = ExtResource("1_texture")',
        f"axis_stretch_horizontal = {mode}", f"axis_stretch_vertical = {mode}",
    ]
    for side, margin, content in zip(SIDES, meta["margins"], meta["content_margins"]):
        lines.extend((f"texture_margin_{side} = {margin}.0", f"content_margin_{side} = {content}.0"))
    return ("\n".join(lines) + "\n").encode()


def _patch(image, width, height, mode):
    if mode == "stretch":
        return image.resize((width, height), Image.Resampling.BILINEAR)
    target = Image.new("RGBA", (width, height))
    target.paste(image, (0, 0))
    x = image.width
    while x < width:
        target.paste(target.crop((0, 0, min(x, width - x), min(height, image.height))), (x, 0))
        x *= 2
    y = image.height
    while y < height:
        target.paste(target.crop((0, 0, width, min(y, height - y))), (0, y))
        y *= 2
    return target


def compose(image, size, meta):
    """Copy corners, resample or tile the five interior patches."""
    w, h = size
    if w < meta["min_size"][0] or h < meta["min_size"][1]:
        raise FactoryError("E_SLICE", f"Target {w}x{h} is smaller than {meta['min_size']}", "/size")
    left, top, right, bottom = meta["margins"]
    xp, yp = (0, left, image.width - right, image.width), (0, top, image.height - bottom, image.height)
    xd, yd = (0, left, w - right, w), (0, top, h - bottom, h)
    output = Image.new("RGBA", size)
    for row in range(3):
        for col in range(3):
            tw, th = xd[col + 1] - xd[col], yd[row + 1] - yd[row]
            if not tw or not th:
                continue
            patch = image.crop((xp[col], yp[row], xp[col + 1], yp[row + 1]))
            if col == 1 or row == 1:
                mode = meta["center"] if col == row == 1 else meta["edges"]
                patch = _patch(patch, tw, th, mode)
            output.paste(patch, (xd[col], yd[row]))
    return output


def resize_png(data, size, meta):
    with Image.open(BytesIO(data)) as image:
        result = compose(image.convert("RGBA"), size, meta)
    buffer = BytesIO()
    result.save(buffer, format="PNG")
    return buffer.getvalue()
