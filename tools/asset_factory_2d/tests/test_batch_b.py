"""HUD compositions keep the Batch D portrait and the approved F2 geometry."""

import math
import unittest

from ..core.compiler import Compiler
from ..core.design_rules import layers_at
from ..core.registry import Registry


class BatchBTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.compiler = Compiler(Registry())

    def test_f2_vignette_reuses_hud_components(self):
        spec = self.compiler.compile("screen.preview.f_vignette")
        layers = {layer.get("source_ref"): layer for layer in spec["layers"]}
        for asset, expected in {
            "plaque.resource": [24, 16],
            "plaque.wave_start": [740, 16],
            "card.tower": [24, 744],
            "tooltip.rich": [1060, 850],
        }.items():
            with self.subTest(asset=asset):
                self.assertEqual(layers["component." + asset]["transform"]["translate"], expected)
        tower = layers["component.card.tower"]
        nested = [layer for _, layer in layers_at(tower["layers"])]
        self.assertTrue(any(layer.get("id") == "tower-body-render" and layer["postprocess"] == "body"
                            for layer in nested))
        self.assertEqual(sum(layer.get("source_ref") == "component.row.stat" for layer in nested), 3)

    def test_tower_action_geometry_preserves_default_and_f2_coordinates(self):
        id = "component.card.tower"
        for state, expected in (("default", [[22, 256], [226, 256]]), ("f2_hud", [[22, 258], [220, 258]])):
            spec = self.compiler.compile(id, state=state)
            buttons = [layer for layer in spec["layers"] if layer.get("source_ref") == "decoration.button.reference"]
            self.assertEqual([button["transform"]["translate"] for button in buttons], expected)

    def test_every_filled_rune_grade_uses_the_rim_orbit(self):
        id = "component.slot.rune"
        for state in ("default", "filled", "hover", "selected"):
            for grade in range(1, 6):
                with self.subTest(state=state, grade=grade):
                    slot = self.compiler.compile(id, state=state, variants={"grade": f"g{grade}"})
                    bead = next(layer for _, layer in layers_at(slot["layers"])
                                if layer.get("source_ref") == "decoration.beads.grade")
                    orbit = bead["layers"][0]
                    self.assertEqual(orbit["count"], grade)
                    self.assertEqual(orbit["radial"], {"center": [42, 42], "radius": [43, 43], "start": -90})
        for state in ("empty", "locked"):
            slot = self.compiler.compile(id, state=state)
            self.assertFalse(any(layer.get("source_ref") == "decoration.beads.grade"
                                 for _, layer in layers_at(slot["layers"])))

    def test_standalone_bead_viewport_includes_the_ink_edge(self):
        spec = self.compiler.compile("decoration.beads.grade", params={"w": 96, "h": 96})
        edge = 1 + 0.06 * 96 + 2
        self.assertTrue(all(margin >= math.ceil(edge) for margin in spec["layout"]["preview_bleed"]))
