"""Batch E states, component reuse, expanded grafts and concept parity."""
from io import BytesIO
import math
import re
import unittest

from PIL import Image, ImageChops

from ..core.design_rules import layers_at
from ..core.service import Service
from ..preview_batch_c import statistics
from ..preview_batch_d import render
from ..preview_batch_e import CONCEPTS, SCREENS

STATES = {
    "lintel.defeat": {"default"},
    "lintel.victory": {"default"},
    "portrait.boss": {"defeated", "undefeated"},
    "xp.block": {"normal", "level_up"},
    "card.artifact": {"default", "hover", "selected"},
    "slot.artifact.large": {"default"},
    "belt.artifact": {"normal", "replace"},
    "plaque.profile": {"default"},
    "well.number": {"default"},
    "chip.label": {"default"},
    "card.profile": {"selected", "empty"},
}


def layers(spec):
    return [layer for _, layer in layers_at(spec["layers"])]


def refs(spec):
    return {layer["source_ref"] for layer in layers(spec) if "source_ref" in layer}


class BatchETests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.service = Service()
        cls.service.refresh()
        cls.service.fonts.refresh()
        cls.compiler = cls.service.compiler

    def test_new_components_have_tokenized_states(self):
        for name, states in STATES.items():
            id = "component." + name
            with self.subTest(component=id):
                source = self.service.registry.require(id)
                self.assertNotRegex(source.payload.decode(), re.compile(r'"#[0-9a-fA-F]{3,8}"'))
                self.assertEqual(set(source.spec["states"]), states)
                for state in states:
                    spec = self.compiler.compile(id, state=state)
                    self.assertTrue(spec["layers"], (id, state))

    def test_boss_xp_card_and_belt_states(self):
        for state in ("defeated", "undefeated"):
            boss = self.compiler.compile("component.portrait.boss", state=state)
            self.assertEqual(any(layer["type"] == "image" for layer in layers(boss)), state == "defeated")
            self.assertEqual("icon.sigil.check" in refs(boss), state == "defeated")
            self.assertEqual("icon.sigil.skull" in refs(boss), state == "undefeated")

        for state in ("normal", "level_up"):
            xp = self.compiler.compile("component.xp.block", state=state)
            self.assertEqual("icon.ui.up" in refs(xp), state == "level_up")
            self.assertIn("component.bar.xp", refs(xp))

        for state, lift in (("default", 0), ("hover", -4), ("selected", -10)):
            card = self.compiler.compile("component.card.artifact", state=state)
            self.assertEqual(card["layers"][0]["transform"]["translate"], [0, lift])
            self.assertIn("component.card.choice", refs(card))
            self.assertIn("component.slot.artifact.large", refs(card))
            self.assertTrue(any(layer.get("text") == "1 " and layer.get("weight") == 900 for layer in layers(card)))

        for state in ("normal", "replace"):
            belt = self.compiler.compile("component.belt.artifact", state=state)
            self.assertEqual(sum(layer.get("source_ref") == "component.slot.artifact" for layer in layers(belt)), 6)
            self.assertEqual(any(layer.get("stroke", {}).get("dash") == [6, 4] for layer in layers(belt)), state == "normal")
            self.assertEqual("icon.sigil.cross" in refs(belt), state == "replace")

    def test_resume_chip_appears_only_on_standalone_menu(self):
        for name in ("MAIN_MENU", "MAIN_MENU_ACCOUNT"):
            spec = self.compiler.compile(SCREENS[name])
            self.assertIn("component.button.nav", refs(spec))
            self.assertIn("component.slot.rune", refs(spec))
            self.assertEqual(any(layer.get("text") == "Map 3 · W14" for layer in layers(spec)), name == "MAIN_MENU")
        self.assertIn("component.row.save", refs(self.compiler.compile(SCREENS["MAIN_MENU_ACCOUNT"])))

    def test_compact_and_expanded_graft_layouts(self):
        source = self.service.registry.require(SCREENS["RITUAL_EXPANDED"]).spec
        tree = next(layer for layer in source["layers"] if layer.get("ref") == "component.altar.graft_tree")
        compact = self.compiler.compile(tree["ref"], params=tree["params"] | {"expand": False, "selected_slot": -1})
        self.assertEqual(compact["layout"]["graph_depth"], 3)
        self.assertTrue(compact["layout"]["has_deeper_grafts"])
        self.assertFalse(any(layer.get("id") == "selected-graft-rim" for layer in layers(compact)))

        spec = self.compiler.compile(tree["ref"], params=tree["params"])
        self.assertEqual(spec["layout"]["graph_depth"], 4)
        self.assertFalse(spec["layout"]["has_deeper_grafts"])
        slots = [layer for layer in layers(spec) if layer.get("id") == "layer-slot"]
        self.assertEqual(len(slots), 12)
        for slot in slots[-2:]:
            self.assertAlmostEqual(math.hypot(*(axis + 13 for axis in slot["transform"]["translate"])), 250)
        rim = next(layer for layer in layers(spec) if layer.get("id") == "selected-graft-rim")
        self.assertAlmostEqual(rim["w"], 40)
        for key, origin in zip(("x", "y"), slots[9]["transform"]["translate"]):
            self.assertAlmostEqual(rim[key] + 5, origin)

    def test_preview_screens_match_all_seven_concepts(self):
        for name, id in SCREENS.items():
            with self.subTest(screen=name):
                with Image.open(BytesIO(render(self.service, id))) as factory, Image.open(CONCEPTS / f"{name}.png") as concept:
                    self.assertEqual(factory.size, (1920, 1080))
                    self.assertEqual(factory.size, concept.size)
                    delta = ImageChops.difference(concept.convert("RGB"), factory.convert("RGB"))
                result = statistics(delta, (0, 0, *delta.size))
                self.assertLess(max(result["mean_absolute_rgb_error"]), 1, result)


if __name__ == "__main__":
    unittest.main()
