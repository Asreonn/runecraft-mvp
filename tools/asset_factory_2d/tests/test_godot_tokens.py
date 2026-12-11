import hashlib
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from ..core.errors import ARTIFACTS, FACTORY, ROOT, read_json
from ..core.registry import Registry
from ..exporters import godot_tokens


class GodotTokensTests(unittest.TestCase):
    def test_live_export_is_complete_and_deterministic(self):
        tokens = Registry(FACTORY, token_directory=FACTORY / "design_system/tokens").tokens
        ARTIFACTS.mkdir(parents=True, exist_ok=True)
        with TemporaryDirectory(prefix="godot-tokens-", dir=ARTIFACTS) as directory:
            path = godot_tokens.export(tokens, ROOT, Path(directory))
            data = read_json(path)
            runtime = {name for name, entry in tokens.entries.items() if not entry.factory_only}
            self.assertEqual(set(data), runtime)
            self.assertNotIn("craft.geometry.label_size", data)
            self.assertEqual(data["material.granite.groove_light"], "#78809866")
            self.assertEqual(data["panel.main.padding"], 24)
            for name, entry in tokens.entries.items():
                if not entry.factory_only and entry.kind == "typography":
                    original = tokens.values[name]
                    self.assertEqual(data[name], {
                        "family_file": f'res://fonts/{original["fontFamily"]}.ttf',
                        "weight": original["fontWeight"], "size": original["fontSize"],
                        "line_height": original["lineHeight"], "letter_spacing": original["letterSpacing"],
                    })
            first_digest = hashlib.sha256(path.read_bytes()).hexdigest()
            godot_tokens.export(tokens, ROOT, Path(directory))
            self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(), first_digest)
            self.assertEqual(path.read_bytes(), (ROOT / "data/ui/ui_tokens_v1.json").read_bytes())
