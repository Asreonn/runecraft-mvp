"""Render the factory craft panel against the approved OrbitSeal concept."""
import hashlib
import sys
from io import BytesIO

from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageStat

from .core.errors import ARTIFACTS, ROOT, atomic_write, write_json
from .core.service import Service
from .preview_f import png_bytes
from .renderer.svg import SVG

PANEL = "screen.preview.f_craft_panel"
APPROVED = ROOT / "docs/asset_factory/review/00_directions/craft_F/variants"
REVIEW = ROOT / "docs/asset_factory/review/02_components/craft"
SCRATCH = ARTIFACTS / "craft_comparison"


def concept_module():
    candidates = (ROOT / "work_ref/f2d_directions", ROOT / "work/f2d_directions")
    directory = next(path for path in candidates if (path / "craft_variants.py").is_file())
    sys.path.insert(0, str(directory))
    try:
        import craft_variants
        return craft_variants
    finally:
        sys.path.remove(str(directory))


def factory_panel(service, concept, crop, scale, *, charged=False):
    x, y, width, height = crop
    panel = service.compiler.compile(PANEL, state="charged" if charged else "rest")
    backdrop = str(concept.K.BG_CROP_SRC.relative_to(ROOT))
    scene = panel | {"id": PANEL, "layers": [
        {"type": "rect", "w": width, "h": height, "fill": "#000000"},
        {"type": "image", "src": backdrop, "x": -x, "y": -y, "w": 1920, "h": 1080},
        {"type": "rect", "w": width, "h": height, "fill": "#0E101C2E"},
        {"type": "group", "layers": panel["layers"],
         "transform": {"translate": [concept.K.PX - x, concept.K.PY - y]}},
    ]}
    svg = SVG(service.fonts, ROOT)
    return service._runner().render(svg.compile(scene, (width, height), scale, include_bleed=False)).png


def compare(name, reference, render, font, reproduced=None):
    with Image.open(reference) as first, Image.open(BytesIO(render)) as second:
        original, factory = first.convert("RGB"), second.convert("RGB")
    if original.size != factory.size:
        raise ValueError(f"{name}: different raster sizes {original.size} and {factory.size}")
    difference = ImageChops.difference(original, factory)
    width, height = original.size
    strip = Image.new("RGB", (width * 3, height + 50), "#161720")
    draw = ImageDraw.Draw(strip)
    panels = (("Claude · konsept", original), ("2D Factory", factory),
              ("Mutlak RGB farkı ×3", difference.point(lambda value: min(255, value * 3))))
    for index, (label, frame) in enumerate(panels):
        x = index * width
        draw.text((x + 16, 8), label, font=font, fill="#F4ECDC")
        strip.paste(frame, (x, 50))
    atomic_write(REVIEW / f"{name}_FACTORY.png", render)
    atomic_write(REVIEW / f"{name}_COMPARISON.png", png_bytes(strip))
    red, green, blue = difference.split()
    max_channel = ImageChops.lighter(ImageChops.lighter(red, green), blue)
    histogram = max_channel.histogram()
    return {
        "size": [width, height], "mean_absolute_rgb_error": ImageStat.Stat(difference).mean,
        "changed_pixels": width * height - histogram[0], "pixels_over_10_rgb": sum(histogram[11:]),
        "total_pixels": width * height,
        "concept_matches_checked_in_png": (hashlib.sha256(reference.read_bytes()).digest()
                                           == hashlib.sha256(reproduced.read_bytes()).digest()
                                           if reproduced else None),
    }


def main():
    concept = concept_module()
    # Run orbit() exactly as in the concept CLI, including its backdrop crop.
    # Redirect its output so the approved comparison inputs stay intact.
    concept.K.SCR = SCRATCH / "concept_frames"
    concept.VOUT = SCRATCH / "concept"
    concept.orbit()
    crop = (concept.K.PX - 12, 70, concept.K.PW + 24, 540)
    service = Service()
    service.refresh()
    service.fonts.refresh()
    font = ImageFont.truetype(str(ROOT / "fonts/Nunito.ttf"), 25)
    results = {}
    for charged in (False, True):
        name = "ALTAR_OrbitSeal" + ("_charged" if charged else "")
        reference = APPROVED / f"{name}.png"
        results[name] = compare(name, reference, factory_panel(service, concept, crop, 1.5, charged=charged),
                                font, concept.VOUT / reference.name)

    # Use CraftF.panel through OrbitSeal with the rest-state graft fixture.
    # The panel crop includes its tabs and the shadows around the outer edges.
    concept.K.BG_CROP_SRC = concept.K.BG
    panel_crop = (concept.K.PX - 14, 0, concept.K.PW + 28, 1080)
    reference = SCRATCH / "CONCEPT_FULL_PANEL.png"
    panel = concept.OrbitSeal()
    panel.scene(dict(host=("fire", 3), donors=[], crop=True))
    concept.render(panel.doc(panel_crop), reference)
    results["FULL_PANEL"] = compare("FULL_PANEL", reference, factory_panel(service, concept, panel_crop, 1), font)
    write_json(REVIEW / "comparison.json", results)
    print(f"Craft comparison → {REVIEW.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
