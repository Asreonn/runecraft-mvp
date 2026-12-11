"""Regenerate the Batch D and icon review comparisons from the factory specs."""
from io import BytesIO
import sys

from PIL import Image, ImageChops

from .core.errors import ARTIFACTS, ROOT, atomic_write, write_json
from .core.service import Service
from .preview_batch_c import statistics
from .preview_f import png_bytes

REVIEW = ROOT / "docs/asset_factory/review"
SCRATCH = ARTIFACTS / "batch_d_comparison"
BATCH_D = "screen.preview.f_batch_d"
OPTIONS = "screen.preview.f_batch_d_options"
STAGE_CROP = (24, 100, 396, 424)
CASTLE_CROP = (54, 572, 350, 928)
ICON_SHEETS = {
    "ABILITY_SIGILS": "screen.preview.f_ability_sigils",
    "ARTIFACT_SIGILS": "screen.preview.f_artifact_sigils",
    "UI_ICONS": "screen.preview.f_ui_icons",
}


def direction_directory():
    for path in (ROOT / "work_ref/f2d_directions", ROOT / "work/f2d_directions"):
        if (path / "batch_d_fix.py").is_file():
            return path
    raise FileNotFoundError("The staged Claude concept scripts are required for the comparison")


def rebuild_concepts():
    sys.path.insert(0, str(direction_directory()))
    try:
        import batch_d_fix

        # Redraw the sheet using Claude's selected A methods in the superseded positions.
        class SelectedBatchD(batch_d_fix.Fix):
            def castle_bar(self, x, y, progress, label):
                self.castle_a(x if x == 1000 else 1240, y - 8, progress, label)

            def stage(self, cx, y, structure, name):
                self.stage_a(cx - 150, y, structure, name)

            def enemy_chip(self, x, y, kind, count):
                C = batch_d_fix.C
                octagon = batch_d_fix.octagon
                stroke = batch_d_fix.stroke_attr
                self.s.poly(octagon(x, y, 64, 64, 14), C("color.night.800"),
                            extra=stroke(C("color.red.400") + "99", 1.4))
                self.s.image(x + 16, y + 14, 32, 32, batch_d_fix.ICONS / f"enemy/enemy_{kind}_64.png")
                self.s.poly(octagon(x + 36, y + 44, 38, 24, 6), C("color.night.900"),
                            extra=stroke(C("color.stone.500"), 1.2))
                self.text(x + 55, y + 61, f"×{count}", 15, C("color.bone.50"), batch_d_fix.SANS, 900, "middle")

        SCRATCH.mkdir(parents=True, exist_ok=True)
        sheet = SelectedBatchD()
        batch_d_fix.BatchD.sheet(sheet)
        batch_d_fix.render(sheet.doc((0, 0, 2400, 1290)), SCRATCH / "BATCH_D.png")
        previous = batch_d_fix.OUT
        batch_d_fix.OUT = SCRATCH
        try:
            batch_d_fix.main()
        finally:
            batch_d_fix.OUT = previous
        # The source scripts also write path JSON. Keep those regenerated copies in the scratch directory.
        import ability_sigils
        import artifact_sigils
        import ui_icons

        for module in (ability_sigils, artifact_sigils, ui_icons):
            previous = module.OUT
            module.OUT = SCRATCH
            try:
                module.main()
            finally:
                module.OUT = previous
    finally:
        sys.path.pop(0)


def render(service, id):
    plan = service._plan(id, {}, None, None, 1, None, None)
    return service._runner().render(plan.svg).png


def compare(directory, name, concept, factory, crop=None):
    with Image.open(concept) as reference, Image.open(BytesIO(factory)) as actual:
        if reference.size != actual.size:
            raise ValueError(f"{name}: canvas mismatch {reference.size} vs {actual.size}")
        original = reference.convert("RGB")
        rendered = actual.convert("RGB")
    if crop is not None:
        original, rendered = original.crop(crop), rendered.crop(crop)
    diff = ImageChops.difference(original, rendered)
    for suffix, frame in (("CONCEPT", original), ("FACTORY", rendered),
                          ("DIFF_X3", diff.point(lambda n: min(255, n * 3)))):
        filename = f"{name}_{suffix}" if name else suffix
        atomic_write(directory / f"{filename}.png", png_bytes(frame))
    return statistics(diff, (0, 0, *diff.size))


def main():
    rebuild_concepts()
    service = Service()
    service.refresh()
    service.fonts.refresh()
    directory = REVIEW / "02_components/batch_d"
    result = {"sheet": compare(directory, "BATCH_D", SCRATCH / "BATCH_D.png", render(service, BATCH_D))}
    options = render(service, OPTIONS)
    concept = SCRATCH / "FIX_STAGE_CASTLE.png"
    result["stage_a"] = compare(directory, "STAGE_A", concept, options, STAGE_CROP)
    result["castle_a"] = compare(directory, "CASTLE_A", concept, options, CASTLE_CROP)
    write_json(directory / "comparison.json", result)
    directory = REVIEW / "02_components/icons"
    write_json(directory / "comparison.json", {
        name: compare(directory, name, SCRATCH / f"{name}.png", render(service, id))
        for name, id in ICON_SHEETS.items()
    })


if __name__ == "__main__":
    main()
