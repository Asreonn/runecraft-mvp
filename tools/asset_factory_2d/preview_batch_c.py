"""Compare the Batch C factory sheet with Claude's concept at the same coordinates."""
from io import BytesIO
import sys

from PIL import Image, ImageChops, ImageStat

from .core.errors import ARTIFACTS, ROOT, atomic_write, write_json
from .core.service import Service
from .preview_f import png_bytes

SHEET = "screen.preview.f_batch_c"
CONCEPT = ROOT / "docs/asset_factory/review/00_directions/batch_C/BATCH_C_SHEET.png"
REVIEW = ROOT / "docs/asset_factory/review/02_components/batch_c"

# Left, top, right, bottom. Leave room for glows, shadows and captions.
SECTIONS = {
    "card.offer": (32, 124, 840, 491),
    "card.pack": (867, 124, 1538, 507),
    "slot.artifact": (1553, 124, 2028, 343),
    "handle.panel": (1553, 354, 1917, 625),
    "chip.drag": (32, 523, 582, 758),
    "toast": (867, 523, 1455, 681),
    "banner.wave": (867, 668, 1455, 831),
    "row.damage": (32, 809, 578, 1155),
    "skill_tree": (672, 809, 1295, 1155),
    "button.nav": (32, 1169, 485, 1629),
    "settings_controls": (672, 1169, 1275, 1640),
    "row.save": (1553, 809, 2240, 1131),
}


def statistics(difference, bounds):
    region = difference.crop(bounds)
    red, green, blue = region.split()
    histogram = ImageChops.lighter(ImageChops.lighter(red, green), blue).histogram()
    return {
        "bounds": list(bounds),
        "mean_absolute_rgb_error": ImageStat.Stat(region).mean,
        "changed_pixels": sum(histogram[1:]),
        "pixels_over_10_rgb": sum(histogram[11:]),
        "total_pixels": region.width * region.height,
    }


def skill_tree_reference():
    from .preview_batch_d import direction_directory

    sys.path.insert(0, str(direction_directory()))
    try:
        import batch_c

        class RevisedSkillTree(batch_c.BatchC):
            def node(self, cx, cy, state, sigil, rank=None):
                super().node(cx, cy, state, sigil)
                if rank:
                    C, octagon, stroke = batch_c.C, batch_c.octagon, batch_c.stroke_attr
                    self.s.poly(octagon(cx - 17, cy + 37, 34, 20, 5), C("color.night.900"),
                                extra=stroke(C("color.stone.500"), 1.2))
                    color = C("color.bone.100") if state == "available" else C("color.gold.200")
                    self.text(cx, cy + 52, rank, 14, color, batch_c.SANS, 900, "middle")

            def cap(self, x, y, text, anchor="middle"):
                if text in ("maxed", "owned", "available"):
                    y += 18
                super().cap(x, y, text, anchor)

        target = ARTIFACTS / "batch_d_comparison" / "SKILL_TREE.png"
        target.parent.mkdir(parents=True, exist_ok=True)
        concept = RevisedSkillTree()
        concept.sheet()
        batch_c.render(concept.doc((0, 0, 2400, 1640)), target)
        return target
    finally:
        sys.path.pop(0)


def main(skill_tree_only=False):
    service = Service()
    service.refresh()
    service.fonts.refresh()
    plan = service._plan(SHEET, {}, None, None, 1, None, None)
    factory = service._runner().render(plan.svg).png
    if skill_tree_only:
        from .preview_batch_d import compare

        review = REVIEW / "skill_tree"
        result = compare(review, "SKILL_TREE", skill_tree_reference(), factory, SECTIONS["skill_tree"])
        write_json(review / "comparison.json", result)
        print(f"Batch C skill-tree comparison → {review.relative_to(ROOT)}")
        return
    concept = CONCEPT.read_bytes()
    with Image.open(BytesIO(concept)) as reference, Image.open(BytesIO(factory)) as rendered:
        if reference.size != rendered.size:
            raise ValueError(f"Batch C canvas mismatch: {reference.size} vs {rendered.size}")
        difference = ImageChops.difference(reference.convert("RGB"), rendered.convert("RGB"))
    atomic_write(REVIEW / "BATCH_C_CONCEPT.png", concept)
    atomic_write(REVIEW / "BATCH_C_FACTORY.png", factory)
    atomic_write(REVIEW / "BATCH_C_DIFF_X3.png", png_bytes(difference.point(lambda value: min(255, value * 3))))
    results = {"sheet": statistics(difference, (0, 0, *difference.size))}
    for name, bounds in SECTIONS.items():
        results[name] = statistics(difference, bounds)
        write_json(REVIEW / name / "comparison.json", results[name])
    write_json(REVIEW / "comparison.json", results)
    print(f"Batch C comparison → {REVIEW.relative_to(ROOT)}")


if __name__ == "__main__":
    main(skill_tree_only="--skill-tree" in sys.argv[1:])
