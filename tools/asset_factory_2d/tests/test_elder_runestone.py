"""Production F2 geometry, rule checks, native slicing and visual reproducibility."""
import math
import shutil
import unittest
from xml.etree import ElementTree
from copy import deepcopy
from dataclasses import replace
from io import BytesIO
from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image

from ..core.compiler import Compiler
from ..core.design_rules import layers_at
from ..core.errors import ARTIFACTS, ROOT, FactoryError, read_json
from ..core.registry import Registry
from ..core.service import Service
from ..exporters import nine_slice
from ..postprocess.rune_icons import icon_bytes
from ..renderer.svg import SVG
from .test_core import Fixture

COMPONENTS = tuple("component." + name for name in (
    "panel.main", "panel.secondary", "panel.modal", "plaque.resource", "plaque.wave",
    "lintel.stone", "tab.switch", "button.primary", "button.secondary", "button.danger",
    "card.choice", "tooltip.obsidian", "slot.rune", "section_header.carved",
    "bar.health", "bar.progress", "bar.mana",
))
MATERIALS = ("granite", "lightstone", "tablet", "obsidian", "goldmetal", "redstone", "socket")
DECORATIONS = ("rune_channel.track", "keystone.stone", "rarity_gem.inlay", "beads.grade",
               "section_rule.carved", "corner_glyph.rune")
VIGNETTE = "screen.preview.f_vignette"


class ExpressionTests(Fixture):
    def test_nested_numeric_and_string_expressions(self):
        id = "icon.test.expression"
        self.put(id, size={"w": {"$calc": ["+", "$param.base", 3]}, "h": 16},
                 params={"base": {"type": "number", "default": {"$calc": ["floor", 10.9]}}},
                 layers=[{"type": "text", "text": {"$concat": ["G", "$param.base"]}}])
        spec = Compiler(self.registry()).compile(id)
        self.assertEqual(spec["size"]["w"], 13)
        self.assertEqual(spec["layers"][0]["text"], "G10")

    def test_invalid_expression_keeps_pointer(self):
        id = "icon.test.expression"
        self.put(id, size={"w": {"$calc": ["/", 10, 0]}, "h": 16})
        error = self.error("E_EXPR", lambda: Compiler(self.registry()).compile(id))
        self.assertEqual(error.path, "/size/w")


class FAudit(unittest.TestCase):
    def test_materials_compile_from_typed_tokens(self):
        registry = Registry()
        compiler = Compiler(registry)
        for material in MATERIALS:
            with self.subTest(material=material):
                spec = compiler.compile("primitive.material." + material)
                self.assertTrue(spec["layers"])
        granite = compiler.compile("primitive.material.granite")["layers"][0]["fill"]
        self.assertEqual(granite["base"], registry.tokens.values["material.granite.base"])
        self.assertEqual(granite["count"], registry.tokens.values["material.granite.density"])
        self.assertEqual(granite["tile"], 64)
        stone = compiler.compile("primitive.material.lightstone")["layers"][0]["fill"]["base"]
        self.assertEqual(stone["stops"][0]["color"], registry.tokens.values["material.lightstone.top"])
        for ornament in DECORATIONS:
            with self.subTest(ornament=ornament):
                self.assertTrue(compiler.compile("decoration." + ornament)["layers"])

    def test_required_components_resolve_every_state_and_variant(self):
        compiler = Compiler(Registry())
        for id in COMPONENTS:
            with self.subTest(id=id):
                cases = list(compiler.selections(id, all_states=True, all_variants=True))
                self.assertTrue(all(compiler.compile(id, variants=v, state=s)["stretch"] for v, s in cases))
                if id.startswith("component.button."):
                    self.assertEqual({s for _, s in cases}, {"default", "hover", "pressed", "disabled", "focus"})
                elif id == "component.card.choice":
                    self.assertEqual(len(cases), 10)
                elif id == "component.slot.rune":
                    self.assertEqual({v["grade"] for v, _ in cases}, {"g1", "g2", "g3", "g4", "g5"})
                    self.assertTrue({"empty", "filled", "hover", "selected", "locked"} <= {s for _, s in cases})

    def test_rule_checks_real_material_and_features(self):
        registry = Registry()
        for id, source, replacement in (
            ("component.panel.main", "primitive.material.granite", "primitive.material.lightstone"),
            ("component.panel.modal", "decoration.keystone.stone", "decoration.corner_glyph.rune"),
        ):
            with self.subTest(id=id):
                original = registry.sources[id]
                raw = deepcopy(original.spec)
                if "keystone" in source:
                    for layer in raw["layers"]:
                        if layer.get("ref") == source:
                            layer["visible"] = False
                else:
                    next(layer for layer in raw["layers"] if layer.get("ref") == source)["ref"] = replacement
                registry.sources[id] = replace(original, spec=raw)
                try:
                    with self.assertRaises(FactoryError) as caught:
                        Compiler(registry).compile(id)
                    self.assertEqual(caught.exception.errors[0].code, "R_MATERIAL_ROLE")
                finally:
                    registry.sources[id] = original

    def test_slot_uses_processed_project_voxel_render_at_reference_proportion(self):
        compiler = Compiler(Registry())
        id = "component.slot.rune"
        spec = compiler.compile(id, state="selected", variants={"element": "ice", "grade": "g3"})
        images = [layer for _, layer in layers_at(spec["layers"]) if layer["type"] == "image"]
        self.assertEqual(len(images), 1)
        self.assertEqual(images[0]["src"], "assets/ui/rune_ice_g3.png")
        self.assertEqual(images[0]["postprocess"], "rune")
        self.assertAlmostEqual(images[0]["w"] / spec["size"]["w"], 0.84)
        rules = compiler.registry.design_rules
        with self.assertRaises(FactoryError) as caught:
            images[0]["w"] = 1
            rules.check(id, "filled", spec["size"], spec["layers"])
        self.assertEqual(caught.exception.errors[0].code, "R_RUNE_RENDER")


@unittest.skipUnless(shutil.which("resvg"), "resvg is required for raster acceptance")
class FRender(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        ARTIFACTS.mkdir(parents=True, exist_ok=True)
        scratch = TemporaryDirectory(prefix="f-test-", dir=ARTIFACTS)
        cls.addClassCleanup(scratch.cleanup)
        cls.service = Service(artifacts=Path(scratch.name), jobs=2)
        cls.service.refresh()
        cls.service.fonts.refresh()

    def test_scaled_sockets_and_cards_select_processed_raster(self):
        svg = SVG(self.service.fonts)
        slot = self.service.compiler.compile("component.slot.rune", state="filled",
                                             variants={"element": "ice", "grade": "g3"})
        for scale, size in ((1, 96), (2, 256)):
            with self.subTest(scale=scale):
                svg.compile(slot, scale=scale)
                self.assertIn(f"tests/artifacts/factory2d/icons/rune/ice_g3_{size}.png", svg.used_images)
                self.assertIn("assets/ui/rune_ice_g3.png", svg.used_images)
        card = self.service.compiler.compile("component.card.choice")
        svg.compile(card)
        self.assertIn("tests/artifacts/factory2d/icons/rune/ice_g3_256.png", svg.used_images)

    def test_grade_beads_start_at_top_and_are_evenly_distributed(self):
        for grade in (1, 2, 3, 4, 5):
            spec = self.service.compiler.compile("decoration.beads.grade", params={"count": grade, "w": 84, "h": 84})
            svg = ElementTree.fromstring(SVG(self.service.fonts).compile(spec))
            group = next(child for child in svg if child.get("id") == "layer-00001")
            self.assertEqual(len(group), grade)
            for i, bead in enumerate(group):
                x, y = map(float, bead.attrib["transform"].removeprefix("translate(").removesuffix(")").split())
                radians = -math.pi / 2 + math.tau * i / grade
                self.assertAlmostEqual(x, 42 + 43 * math.cos(radians), places=5)
                self.assertAlmostEqual(y, 42 + 43 * math.sin(radians), places=5)

    def test_rune_derivative_regenerates_identical_bytes(self):
        src = "assets/ui/rune_ice_g3.png"
        with TemporaryDirectory(prefix="icon-test-", dir=ARTIFACTS) as folder:
            root = Path(folder)
            (root / src).parent.mkdir(parents=True)
            shutil.copyfile(ROOT / src, root / src)
            target, original, source_hash = icon_bytes(root, src, 58)
            self.assertEqual(target.name, "ice_g3_64.png")
            target.write_bytes(b"damaged")
            _, restored, again = icon_bytes(root, src, 58)
            self.assertEqual(restored, original)
            self.assertEqual(again, source_hash)
            self.assertEqual(len(source_hash), 64)

    def test_vignette_determinism_rich_text_and_bounded_glow(self):
        spec = self.service.compiler.compile(VIGNETTE)
        first = SVG(self.service.fonts).compile(spec)
        second = SVG(self.service.fonts).compile(spec)
        self.assertEqual(first, second)
        self.assertIn(b"<pattern", first)
        self.assertIn(b"<feMerge", first)
        self.assertIn(b"<tspan", first)
        self.assertIn(b'text-decoration="underline"', first)
        runner = self.service._runner()
        first_png, second_png = [r.png for r in runner.batch([first, second])]
        self.assertEqual(first_png, second_png)
        with Image.open(BytesIO(first_png)) as screenshot:
            self.assertEqual(screenshot.size, (1920, 1080))

    def test_each_native_component_slice_corners_at_two_scales_and_three_sizes(self):
        for id in COMPONENTS:
            result = self.service.render(id, scales=(1, 2), format="png")
            self.assertEqual(len(result["jobs"]), 2)
            for job in result["jobs"]:
                with self.subTest(id=id, scale=job["scale"]):
                    paths = list(map(Path, job["out"]))
                    texture = next(path for path in paths if path.name.endswith(".texture.png"))
                    sidecar = read_json(next(path for path in paths if path.name.endswith(".slice.json")))
                    tres = next(path for path in paths if path.suffix == ".tres").read_text()
                    self.assertIn(texture.name, tres)
                    self.assertEqual(sidecar["content"], "reflow")
                    with Image.open(texture) as opened:
                        original = opened.convert("RGBA")
                    self.assertEqual(list(original.size), sidecar["source_size"])
                    self.assertIsNotNone(original.getbbox())
                    w, h = original.size
                    l, t, r, b = sidecar["margins"]
                    if id in ("component.panel.main", "component.panel.modal"):
                        self.assertEqual((w - l - r) % int(120 * job["scale"]), 0)
                        self.assertEqual(sidecar["edges"], "tile")
                    for add_w, add_h in ((13, 19), (75, 34), (169, 89)):
                        target = nine_slice.compose(original, (w + add_w, h + add_h), sidecar)
                        for x, tw in ((0, l), (1, r)):
                            for y, th in ((0, t), (1, b)):
                                source_x, source_y = (w - tw if x else 0), (h - th if y else 0)
                                dest_x = source_x + (add_w if x else 0)
                                dest_y = source_y + (add_h if y else 0)
                                a = original.crop((source_x, source_y, source_x + tw, source_y + th))
                                z = target.crop((dest_x, dest_y, dest_x + tw, dest_y + th))
                                self.assertEqual(a.tobytes(), z.tobytes())

    def test_resized_modal_reflows_lintel_and_keeps_native_corner_texture(self):
        id = "component.panel.modal"
        result = self.service.render(id, size=(980, 650))
        paths = list(map(Path, result["out"]))
        meta = read_json(next(path for path in paths if path.name.endswith(".slice.json")))
        with Image.open(next(p for p in paths if p.name.endswith(".texture.png"))) as texture:
            self.assertEqual(texture.size, (860, 560))
        with Image.open(next(p for p in paths if p.suffix == ".png" and ".texture" not in p.name)) as preview:
            self.assertGreater(preview.width, 980)
            self.assertGreater(preview.height, 650)
        self.assertEqual(meta["source_size"], [860, 560])
        original = self.service.compiler.compile(id)
        wider = self.service.compiler.compile(id, params={"w": 980, "h": 650})

        def lintel(spec):
            return next(layer for layer in spec["layers"] if layer.get("source_ref") == "component.lintel.stone")

        self.assertEqual(lintel(wider)["layers"], lintel(original)["layers"])
        self.assertEqual(lintel(wider)["transform"]["translate"][0]
                         - lintel(original)["transform"]["translate"][0], 60)
