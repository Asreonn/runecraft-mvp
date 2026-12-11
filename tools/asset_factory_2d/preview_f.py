"""Render the approved F2 vignette and publish the reference comparison."""
from io import BytesIO

from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageStat

from .core.errors import ARTIFACTS, FACTORY, ROOT, atomic_write, write_json
from .core.service import Service

VIGNETTE = "screen.preview.f_vignette"
STAGED_REFERENCE = ROOT / "work_ref/f2d_directions/direction_F2.png"
REFERENCE = FACTORY / "previews/references/direction_F2.png"
REVIEW = ROOT / "docs/asset_factory/review/01_design_system"


def png_bytes(image):
    buffer = BytesIO()
    image.save(buffer, format="PNG")
    return buffer.getvalue()


def main():
    service = Service()
    result = service.render(VIGNETTE, output=str(ARTIFACTS / "direction_f2"), format="png")
    preview = ARTIFACTS / "direction_f2" / f"{VIGNETTE}.png"
    payload = preview.read_bytes()
    with Image.open(REFERENCE) as original, Image.open(BytesIO(payload)) as rendered:
        original, rendered = original.convert("RGB"), rendered.convert("RGB")
        if original.size != (1920, 1080) or original.size != rendered.size:
            raise ValueError("Reference and factory vignette must both be 1920×1080")
        difference = ImageChops.difference(original, rendered)
        width, height = original.size
        strip = Image.new("RGB", (width * 3, height + 56), "#161720")
        draw = ImageDraw.Draw(strip)
        font = ImageFont.truetype(str(ROOT / "fonts/Nunito.ttf"), 32)
        panels = (("Selected F2 reference", original), ("Factory vignette", rendered),
                  ("Absolute RGB difference ×3", difference.point(lambda v: min(255, v * 3))))
        for index, (label, image) in enumerate(panels):
            x = index * width
            draw.text((x + 24, 6), label, font=font, fill="#F4ECDC")
            strip.paste(image, (x, 56))
        pixels = width * height
        stats = ImageStat.Stat(difference).mean
        nonzero_mask = ImageChops.lighter(difference.getchannel("R"), difference.getchannel("G"))
        nonzero_mask = ImageChops.lighter(nonzero_mask, difference.getchannel("B"))
        changed = pixels - nonzero_mask.histogram()[0]
        write_json(ARTIFACTS / "direction_f2/comparison.json", {
            "size": [width, height], "mean_absolute_rgb_error": stats,
            "changed_pixels": changed, "total_pixels": pixels,
            "reference": str(REFERENCE.relative_to(ROOT)), "ms": result["jobs"][0]["ms"],
        })
        comparison = png_bytes(strip)
    if STAGED_REFERENCE.is_file():
        atomic_write(STAGED_REFERENCE.with_name("direction_F2_factory.png"), payload)
        atomic_write(STAGED_REFERENCE.with_name("direction_F2_comparison.png"), comparison)
    atomic_write(REVIEW / "F2_COMPARISON.png", comparison)


if __name__ == "__main__":
    main()
