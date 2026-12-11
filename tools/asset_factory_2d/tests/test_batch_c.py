"""Batch C state coverage, concept geometry, and repeatable rendering."""
import shutil
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from ..core.design_rules import layers_at
from ..core.errors import ARTIFACTS, ROOT, FactoryError
from ..core.registry import walk
from ..core.service import Service
from ..postprocess.rune_icons import chest_bytes
from ..preview_batch_c import SHEET
from ..renderer.geometry import geometry


STATES = {
    "card.offer": ("default", "hover", "poor", "sold"),
    "card.pack": ("rare", "epic", "legendary"),
    "slot.artifact": ("empty", "filled", "selected", "locked"),
    "handle.panel": ("open", "collapsed"),
    "chip.drag": ("combine", "socket"),
    "toast": ("default",),
    "banner.wave": ("default",),
    "row.damage": ("default", "top"),
    "node.skill": ("maxed", "owned", "available", "locked"),
    "link.skill": ("owned", "available", "locked"),
    "button.nav": ("default", "hover", "active", "disabled"),
    "control.toggle": ("off", "on"),
    "control.slider": ("default",),
    "control.select": ("closed", "open"),
    "row.save": ("default", "hover"),
}
SIGILS = ("check", "chev_l", "chev_r", "chev_d", "arrow", "eye", "crown", "play",
          "tree", "book", "gear", "door", "cross", "load", "might", "ward")


def find_layer(spec, id):
    return next((path, layer) for path, layer in layers_at(spec["layers"]) if layer.get("id") == id)


class BatchCTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.service = Service()
        cls.service.refresh()
        cls.service.fonts.refresh()
        cls.compiler = cls.service.compiler
        cls.rules = cls.service.registry.design_rules

    def compile(self, name, state=None, **params):
        return self.compiler.compile(f"component.{name}", state=state, params=params)

    def exceptions(self, name, rule):
        source = self.service.registry.sources[f"component.{name}"].spec
        return {item["path"] for item in source.get("exceptions", []) if item["rule"] == rule}

    def test_all_catalog_states_and_sigils_use_tokenized_art(self):
        for name, states in STATES.items():
            id = f"component.{name}"
            source = self.service.registry.sources[id].spec
            self.assertEqual(set(source["states"]), set(states))
            for path, value in walk(source):
                if isinstance(value, str):
                    self.assertFalse(value.startswith(("#", "rgb(", "rgba(")), (id, path))
            for state in states:
                with self.subTest(id=id, state=state):
                    spec = self.compile(name, state)
                    self.assertEqual(spec["stretch"]["mode"], "layout")
                    self.assertEqual(spec["size"]["min"], spec["size"]["max"])
        for name in SIGILS:
            with self.subTest(sigil=name):
                selected = self.compiler.compile("decoration.sigil.select", params={"sigil": name})
                self.assertEqual([layer["source_ref"] for _, layer in layers_at(selected["layers"])
                                  if "source_ref" in layer], [f"icon.sigil.{name}"])

    def test_r_shape_identity_requires_pointed_artifact_hexagons(self):
        id = "component.slot.artifact"
        for state in STATES["slot.artifact"]:
            spec = self.compiler.compile(id, state=state)
            _, face = find_layer(spec, "artifact-face")
            tag, attrs = geometry(face["type"], face)
            self.assertEqual(tag, "polygon")
            points = [tuple(map(float, p.split(","))) for p in attrs["points"].split()]
            self.assertEqual(len(points), 6)
            tips = [point for point in points if point[1] in (0, 72)]
            self.assertEqual([y for _, y in tips], [0, 72])
            for x, _ in tips:
                self.assertAlmostEqual(x, face["cx"], places=6)
            self.assertEqual(face["r"], 36)
            for invalid in ({"n": 8}, {"rotation": 0}):
                good = {key: face[key] for key in invalid}
                face.update(invalid)
                with self.subTest(state=state, invalid=invalid), self.assertRaises(FactoryError) as caught:
                    self.rules.check(id, state, spec["size"], spec["layers"])
                self.assertEqual(caught.exception.errors[0].code, "R_SHAPE_IDENTITY")
                face.update(good)

    def test_r_badge_inset_and_decoration_inlay(self):
        floor = self.rules.rules["R_BADGE_INSET"]["min_px"]
        frame_stroke_half = 1

        def assert_inset(spec, x, y, w, h, border=0):
            insets = (x, y, spec["size"]["w"] - x - w, spec["size"]["h"] - y - h)
            self.assertGreaterEqual(min(insets) - border / 2 - frame_stroke_half, floor)

        for name in ("card.offer", "card.pack"):
            for state in STATES[name]:
                with self.subTest(name=name, state=state):
                    spec = self.compile(name, state)
                    _, price = find_layer(spec, "price-well")
                    face = price["layers"][0]
                    assert_inset(spec, *price["transform"]["translate"], face["w"], face["h"], face["stroke"]["width"])
                    path, crest = find_layer(spec, "edge-rarity-gem")
                    self.assertEqual(crest["transform"]["translate"][1], -8)
                    self.assertEqual(crest["rule_class"], "decoration_inlay")
                    self.assertEqual(self.exceptions(name, "R_BADGE_INSET"), {path})
                    if name == "card.pack":
                        _, gem = find_layer(spec, "inner-rarity-gem")
                        side = gem["layers"][0]["r"] * 2
                        assert_inset(spec, *gem["transform"]["translate"], side, side)
        for state in STATES["row.save"]:
            spec = self.compile("row.save", state)
            _, chip = find_layer(spec, "save-index")
            assert_inset(spec, chip["x"], chip["y"], chip["w"], chip["h"], chip["stroke"]["width"])
        for state in ("maxed", "owned", "available"):
            spec = self.compile("node.skill", state)
            _, chip = find_layer(spec, "rank-chip")
            self.assertEqual(chip["x"] + chip["w"] / 2, spec["size"]["w"] / 2)
            self.assertEqual(chip["y"], 62 + 6)
            self.assertEqual(chip["y"] + chip["h"], spec["size"]["h"])
            self.assertFalse(self.exceptions("node.skill", "R_BADGE_INSET"))

    def test_r_text_min_at_design_scale_and_720p(self):
        rule = self.rules.rules["R_TEXT_MIN"]
        physical_scale = 720 / 1080
        for name, states in STATES.items():
            for state in states:
                spec = self.compile(name, state)
                for path, layer in layers_at(spec["layers"]):
                    if layer["type"] != "text":
                        continue
                    size = layer["typography"]["fontSize"]
                    self.assertGreaterEqual(size, rule["min_px"], (name, state, path))
                    self.assertGreaterEqual(size * physical_scale, rule["min_physical_px"], (name, state, path))

    def test_pack_uses_processed_game_chests_and_recovers_missing_derivative(self):
        for state, kind in zip(STATES["card.pack"], ("supply", "merchant", "sealed")):
            id = "component.card.pack"
            plan = self.service._plan(id, {}, state, None, 1, None, None)
            src = f"assets/ui/chest_{kind}.png"
            derived = f"tests/artifacts/factory2d/icons/chest/chest_{kind}_256.png"
            self.assertEqual(set(path for path in plan.images if "chest_" in path), {src, derived})
            with TemporaryDirectory(prefix="batch-c-chest-", dir=ARTIFACTS) as directory:
                root = Path(directory)
                (root / src).parent.mkdir(parents=True)
                shutil.copyfile(ROOT / src, root / src)
                target, regenerated, source_hash = chest_bytes(root, src)
                self.assertEqual(regenerated, (ROOT / derived).read_bytes())
                target.unlink()
                self.assertEqual(chest_bytes(root, src), (target, regenerated, source_hash))

    def test_content_parameters_reflow_measured_titles_and_number_offsets(self):
        banner = self.compile("banner.wave")
        wider = self.compile("banner.wave", title="Wave 120")
        self.assertGreater(wider["size"]["w"], banner["size"]["w"])
        note = self.compile("toast")
        wider = self.compile("toast", amount="+80 000")
        self.assertGreater(wider["layers"][-1]["x"], note["layers"][-1]["x"])
        row = self.compile("row.damage", families=["fire", "ice", "water"], weights=[13, 15, 22], percent=72)
        segments = [(segment["transform"]["translate"][0], segment["layers"][0]["w"])
                    for segment in row["layers"][5]["layers"]]
        for (x, w), (expected_x, expected_w) in zip(segments, ((56, 54.16), (112.16, 62.8), (176.96, 93.04)),
                                                 strict=True):
            self.assertAlmostEqual(x, expected_x)
            self.assertAlmostEqual(w, expected_w)

    def test_all_states_and_sheet_render_deterministically(self):
        cases = [(f"component.{name}", state) for name, states in STATES.items() for state in states]
        for id, state in [*cases, (SHEET, None)]:
            with self.subTest(id=id, state=state):
                first, second = (self.service._plan(id, {}, state, None, 1, None, None) for _ in range(2))
                self.assertEqual(first.svg, second.svg)
                runner = self.service._runner()
                self.assertEqual(runner.render(first.svg).png, runner.render(second.svg).png)
