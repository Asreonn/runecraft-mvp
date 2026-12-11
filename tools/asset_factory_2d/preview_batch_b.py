"""Compare approved F2 HUD regions with factory renders at native coordinates."""

from hashlib import sha256
from io import BytesIO

from PIL import Image, ImageChops

from .core.errors import ROOT, atomic_write, write_json
from .core.service import Service
from .preview_batch_c import statistics
from .preview_f import REFERENCE, png_bytes

SCENE = "screen.preview.f_vignette"
REVIEW = ROOT / "docs/asset_factory/review/02_components/hud"
REGIONS = {
    "RESOURCE": (12, 6, 430, 99),
    "WAVE": (728, 6, 1210, 157),
    "TOWER_CARD": (10, 730, 468, 1080),
    "TOOLTIP": (1046, 837, 1460, 1001),
}


def main():
    service = Service()
    service.refresh()
    service.fonts.refresh()
    plan = service._plan(SCENE, {}, None, None, 1, None, None)
    raster = service._runner().render(plan.svg).png
    reference = REFERENCE.read_bytes()
    with Image.open(BytesIO(reference)) as left, Image.open(BytesIO(raster)) as right:
        if left.size != right.size:
            raise ValueError(f"F2 canvas differs: reference {left.size}, factory {right.size}")
        target, factory = left.convert("RGB"), right.convert("RGB")

    regions = {}
    for name, bounds in REGIONS.items():
        original, actual = target.crop(bounds), factory.crop(bounds)
        difference = ImageChops.difference(original, actual)
        outputs = {}
        images = {"concept": original, "factory": actual, "diff_x3": difference.point(lambda v: min(255, v * 3))}
        for role, image in images.items():
            filename = f"{name}_{role.upper()}.png"
            data = png_bytes(image)
            atomic_write(REVIEW / filename, data)
            outputs[role] = {"file": filename, "sha256": sha256(data).hexdigest()}
        result = statistics(difference, (0, 0, *difference.size))
        regions[name] = result | {"bounds": list(bounds), "images": outputs}

    write_json(
        REVIEW / "comparison.json",
        {
            "scene": SCENE,
            "reference": str(REFERENCE.relative_to(ROOT)),
            "reference_sha256": sha256(reference).hexdigest(),
            "factory_sha256": sha256(raster).hexdigest(),
            "size": list(factory.size),
            "regions": regions,
        },
    )
    print(f"{len(regions)} F2 HUD comparisons in {REVIEW.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
