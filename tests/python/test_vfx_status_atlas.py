"""Only the overhead UI uses an atlas. Body marks follow the actual mesh."""
import json
from pathlib import Path
import re
import unittest


ROOT = Path(__file__).resolve().parents[2]


class StatusLayers(unittest.TestCase):
    def test_badge_cells_have_factory_art(self):
        source = (ROOT / "scripts/vfx/status_skin.gd").read_text()
        keys = json.loads(re.search(r"const ICON_KEYS := (\[.*?\])", source, re.S)[1])
        mapping = json.loads(re.search(r"const FACTORY_ICONS := (\{.*?\})", source, re.S)[1])
        self.assertEqual(len(keys), len(set(keys)))
        self.assertEqual(set(keys), set(mapping))
        for key in keys:
            self.assertEqual(mapping[key], "st_" + key)

    def test_skin_uses_body_and_simulation_time(self):
        source = (ROOT / "shaders/vfx/status_skin.gdshader").read_text()
        for item in ["VERTEX", "st_mode", "st_tick", "st_time", "st_y0", "st_h"]:
            self.assertIn(item, source)
        for item in ["TIME", "sampler2D", "INV_VIEW_MATRIX", "atlas"]:
            self.assertNotIn(item, source)


if __name__ == "__main__":
    unittest.main()
