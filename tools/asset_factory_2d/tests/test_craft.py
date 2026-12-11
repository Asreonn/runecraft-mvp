"""Factory acceptance for the approved craft materials, geometry and motion data."""
from copy import deepcopy
from dataclasses import replace
from io import BytesIO
from itertools import chain
from pathlib import Path
import unittest
from xml.etree import ElementTree

from PIL import Image

from ..core.compiler import Compiler
from ..core.design_rules import layers_at
from ..core.errors import FACTORY, FactoryError, read_json
from ..core.registry import Registry, walk
from ..core.schema import Validator
from ..core.service import Service
from ..preview_craft import PANEL
from ..renderer.geometry import geometry
from ..renderer.svg import SVG

FIXTURE = read_json(Path(__file__).parent / "fixtures/craft_grafts.json")
SVG_NS = {"svg": "http://www.w3.org/2000/svg"}
CRAFT_STATES = {
    "component.altar.disc": {"rest", "charged"},
    "component.altar.lip_label": {"default", "locked", "shifted"},
    "component.slot.host": {"empty", "filled", "charged"},
    "component.slot.ability": {"open", "grafted", "locked", "drop_target"},
    "component.slot.layer": {"open", "filled"},
    "component.ring.graft": {"default", "hover", "picked"},
    "component.button.craft": {"default", "hover", "pressed", "disabled", "glow"},
    "component.button.icon": {"default", "hover", "pressed", "disabled"},
}


class CraftTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.service = Service()
        cls.service.refresh()
        cls.service.fonts.refresh()
        cls.compiler = cls.service.compiler

    def test_named_states_and_responsive_declarations(self):
        for id, expected in CRAFT_STATES.items():
            cases = [state for _, state in self.compiler.selections(id, all_states=True) if state]
            self.assertEqual(set(cases), expected)
            for state in cases:
                with self.subTest(id=id, state=state):
                    spec = self.compiler.compile(id, state=state)
                    self.assertEqual(spec["stretch"]["mode"], "layout")
                    self.assertIn("min", spec["size"])
                    self.assertIn("max", spec["size"])
                    self.assertEqual(spec["layout"]["adaptation"], [
                        "reallocate", "relayout", "reflow", "compact", "scroll", "bounded_scale",
                    ])
                    self.assertEqual(spec["layout"]["minimum_scale"], 0.85)
        sigils = {"burn", "chain", "chill", "expand", "flare", "frost", "gust", "lock",
                  "spark", "tailwind", "trail", "updraft", "venom"}
        self.assertLessEqual({f"icon.sigil.{name}" for name in sigils}, self.service.registry.sources.keys())
        button = self.service._plan("component.button.craft", {}, "default", None, 1, {"w": 300}, None)
        self.assertEqual(button.spec["size"]["w"], 300)
        self.assertIsNone(button.slice)

    def test_design_rules_check_material_and_octagonal_geometry(self):
        registry = Registry()
        id = "component.button.craft"
        source = registry.sources[id]
        wrong_material = deepcopy(source.spec)
        material = wrong_material["layers"][1]["layers"][0]
        material["ref"] = "primitive.material.lightstone"
        material["params"].pop("disabled")
        registry.sources[id] = replace(source, spec=wrong_material)
        with self.assertRaises(FactoryError) as caught:
            Compiler(registry).compile(id)
        self.assertEqual(caught.exception.errors[0].code, "R_MATERIAL_ROLE")

        for id, state in (("component.slot.host", "empty"), ("component.slot.ability", "locked"),
                          ("component.slot.layer", "filled")):
            with self.subTest(id=id):
                spec = self.compiler.compile(id, state=state)
                face = next(layer for _, layer in layers_at(spec["layers"]) if layer.get("id") == "socket-face")
                face["corner"] = 0
                with self.assertRaises(FactoryError) as caught:
                    self.service.registry.design_rules.check(id, state, spec["size"], spec["layers"])
                self.assertEqual(caught.exception.errors[0].code, "R_SHAPE_IDENTITY")

    def test_graft_tree_positions_match_orbitseal(self):
        graph = self.compiler.compile("component.altar.graft_tree", params={"grafts": FIXTURE["grafts"]})
        positions = list(layers_at(graph["layers"]))
        first = [layer for _, layer in positions if layer.get("id") == "ability-slot"]
        outer = [layer for _, layer in positions if layer.get("id") == "layer-slot"]
        self.assertEqual(len(first), len(FIXTURE["ability_centres"]))
        self.assertEqual(len(outer), len(FIXTURE["layer_slots"]))
        ability_slots = ((layer, centre, 56) for layer, centre in zip(first, FIXTURE["ability_centres"]))
        outer_slots = ((layer, slot["centre"], slot["size"]) for layer, slot in zip(outer, FIXTURE["layer_slots"]))
        for layer, centre, size in chain(ability_slots, outer_slots):
            for value, expected in zip(layer["transform"]["translate"], centre):
                self.assertAlmostEqual(value + size / 2, expected, delta=0.5)
        self.assertTrue(graph["layout"]["has_deeper_grafts"])
        visible_order = [layer["id"] for _, layer in positions
                         if layer.get("id") in {"layer-channel", "ability-slot", "layer-slot"}]
        self.assertEqual(visible_order, ["layer-channel"] * 4 + ["ability-slot"] * 5 + ["layer-slot"] * 7)
        screen_fixture = self.service.registry.require(PANEL).spec["params"]["grafts"]["default"]
        self.assertEqual(screen_fixture, FIXTURE["grafts"])

    def test_annulus_hole_and_upright_label_sweeps(self):
        annulus = {"id": "test.annulus", "size": {"w": 40, "h": 40},
                   "layers": [{"type": "annulus", "cx": 20, "cy": 20, "r": 18, "inner": 10,
                               "fill": "#FFFFFF"}]}
        svg = SVG(self.service.fonts)
        with Image.open(BytesIO(self.service._runner().render(svg.compile(annulus)).png)) as image:
            self.assertEqual(image.getpixel((20, 20))[3], 0)
            self.assertEqual(image.getpixel((20, 4))[3], 255)
        self.assertIn("M100 0 L160 0 M", geometry("arc_channel", {
            "r": 160, "stub_radius": 100, "stub_angle": 0, "start": -12, "end": 12,
        })[1]["d"])

        for angle, sweep, radius in ((-90, 1, 110.4), (90, 0, 119.6), (162, 0, 119.6)):
            with self.subTest(angle=angle):
                label = self.compiler.compile("component.altar.lip_label", params={"angle": angle})
                root = ElementTree.fromstring(svg.compile(label))
                paths = root.findall(".//svg:textPath", SVG_NS)
                self.assertEqual(len(paths), 2)
                for path in paths:
                    self.assertEqual(path.get("startOffset"), "50%")
                    target = path.get("{http://www.w3.org/1999/xlink}href")
                    definition = root.find(f".//svg:path[@id='{target[1:]}']", SVG_NS)
                    self.assertIn(f"A{radius} {radius} 0 0 {sweep}", definition.get("d"))

    def test_host_color_glyph_rotation_and_charge_flow(self):
        params = {"host_family": "ice", "rotation": 8, "label_mask": 0, "lit": 0.5, "glyph_glow": 1}
        disc = self.compiler.compile("component.altar.disc", state="charged", params=params)
        tokens = self.service.registry.tokens.values
        pairs = [layer["stroke_pair"] for _, layer in layers_at(disc["layers"]) if "stroke_pair" in layer]
        self.assertEqual(pairs[0]["inlay"]["color"], tokens["color.element.ice"])
        self.assertEqual(pairs[0]["opacity"], tokens["craft.altar.seal_charged_opacity"])
        glyphs = [layer for _, layer in layers_at(disc["layers"]) if layer.get("id") == "lip-glyph"]
        self.assertEqual(len(glyphs), 18)
        self.assertAlmostEqual(glyphs[0]["transform"]["rotate"], 8)
        self.assertAlmostEqual(glyphs[1]["transform"]["rotate"], 28)
        self.assertEqual(glyphs[-1]["layers"][1]["opacity"], 0)
        self.assertEqual(glyphs[0]["layers"][1]["opacity"], 1)

    def test_slot_state_and_bead_orbit(self):
        host = self.compiler.compile("component.slot.host", state="empty", params={"breath": 0.7})
        dashed = next(layer for _, layer in layers_at(host["layers"]) if "dash" in layer.get("stroke", {}))
        self.assertEqual(dashed["opacity"], 0.7)
        self.assertEqual(dashed["stroke"]["dash"], [6, 5])

        target = self.compiler.compile("component.slot.ability", state="drop_target")
        self.assertEqual(target["size"]["w"], 62)
        graph = self.compiler.compile("component.altar.graft_tree", params={"drop_target": 2})
        labels = [layer for _, layer in layers_at(graph["layers"]) if layer.get("id") == "ability-label"]
        flare = next(layer for _, layer in layers_at(labels[2]["layers"]) if layer["type"] == "text")
        self.assertEqual(flare["arc"]["angle"], 42)

        beads = self.compiler.compile("decoration.beads.grade", params={"w": 56, "h": 56, "count": 2})
        self.assertEqual(beads["layers"][0]["radial"], {"center": [28, 28], "radius": [29, 29], "start": -90})
        xml = ElementTree.fromstring(SVG(self.service.fonts).compile(beads))
        transforms = {node.get("transform") for node in xml.findall(".//svg:g", SVG_NS)}
        self.assertTrue({"translate(28 -1)", "translate(28 57)"} <= transforms)

    def test_rerender_is_byte_deterministic(self):
        for id, state in ((PANEL, "rest"), ("component.altar.graft_tree", "charged")):
            with self.subTest(id=id):
                params = {"grafts": FIXTURE["grafts"]}
                plans = [self.service._plan(id, {}, state, None, 1, params, None) for _ in range(2)]
                self.assertEqual(plans[0].svg, plans[1].svg)
                renders = [self.service._runner().render(plan.svg).png for plan in plans]
                self.assertEqual(*renders)

    def test_motion_schemas_and_typed_token_references(self):
        schema = Validator(read_json(FACTORY / "schemas/craft_motion.json"))
        tokens = self.service.registry.tokens
        paths = sorted((FACTORY / "motion").glob("craft_*.json"))
        self.assertEqual([p.stem for p in paths], ["craft_drag_drop", "craft_graft_ring", "craft_ritual"])
        for file in paths:
            with self.subTest(file=file.name):
                motion = read_json(file)
                self.assertEqual(schema.validate(motion), [])
                self.assertEqual(motion["id"].replace("motion.craft.", "craft_"), file.stem)
                self.assertEqual(tokens.values[motion["reduced_motion"]["duration"][1:]], 0)
                for path, value in walk(motion):
                    if not isinstance(value, str) or not value.startswith("@"):
                        continue
                    token = value[1:]
                    kind = tokens.entries[token].kind
                    self.assertIn(tokens.entries[token].layer, ("semantic", "component"))
                    if path.split("/")[-1] in {"start", "until", "duration", "stagger"}:
                        self.assertEqual(kind, "duration")
                    if path.endswith("/easing"):
                        self.assertEqual(kind, "cubicBezier")
                if motion["id"].endswith(".ritual"):
                    lift = next(item for item in motion["tracks"] if item["effect"] == "lift")
                    self.assertEqual(lift["params"]["order"], "deepest_first")
                    self.assertEqual(tokens.values[lift["stagger"][1:]], 60)
