"""Batch D catalog, sigil coverage, class rules and deterministic review output."""
from io import BytesIO
from math import cos, radians, sin
from pathlib import Path
import shutil
from tempfile import TemporaryDirectory
import unittest

from PIL import Image, ImageChops

from ..core.design_rules import layers_at
from ..core.errors import ARTIFACTS, ROOT, FactoryError, read_json
from ..core.service import Service
from ..core.sigils import ability_sigil, artifact_sigil
from ..postprocess.rune_icons import BODY_OUTPUT, body_icon_bytes
from ..preview_batch_d import BATCH_D, ICON_SHEETS, OPTIONS, render
from .test_batch_c import find_layer

COMPONENTS = (
    "control.speed", "badge.level", "bar.xp", "chip.enemy_count", "bar.castle", "bar.boss",
    "card.enemy", "chip.status", "row.ability", "tabs.scope", "scrollbar", "badge.count",
    "dialog.confirm", "stage.structure", "control.zoom", "card.tower", "row.stat",
)
ICON_DIR = ROOT / "docs/asset_factory/review/00_directions/icons"


class BatchDTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.service = Service()
        cls.service.refresh()
        cls.service.fonts.refresh()
        cls.compiler = cls.service.compiler
        cls.rules = cls.service.registry.design_rules

    def test_determinism(self):
        for asset in (BATCH_D, OPTIONS, *ICON_SHEETS.values()):
            with self.subTest(asset=asset):
                first = render(self.service, asset)
                self.assertEqual(first, render(self.service, asset))
                self.assertIsNone(Image.open(BytesIO(first)).verify())

    def test_r_shape_identity_rejects_swapped_portrait_classes(self):
        tower = self.compiler.compile("component.card.tower")
        self.assertEqual(tower["version"], "2.0.0")
        _, face = find_layer(tower, "tower-portrait-face")
        self.assertEqual(face["w"], face["h"])
        del face["corner"]
        with self.assertRaisesRegex(FactoryError, "octagonal"):
            self.rules.check(tower["id"], None, tower["size"], tower["layers"])

        for id in ("component.card.enemy", "component.bar.boss"):
            with self.subTest(id=id):
                enemy = self.compiler.compile(id)
                _, face = find_layer(enemy, "enemy-frame-face")
                self.assertEqual(face["shape_class"], "enemy_redstone")
                face["shape_class"] = "tower"
                with self.assertRaisesRegex(FactoryError, "enemy redstone"):
                    self.rules.check(id, None, enemy["size"], enemy["layers"])

    def test_badge_inset_requires_real_inlay_and_rejects_tower_frame_overlap(self):
        for name in ("offer", "pack"):
            id = f"component.card.{name}"
            spec = self.compiler.compile(id)
            path, crest = find_layer(spec, "edge-rarity-gem")
            self.assertEqual(crest["rule_class"], "decoration_inlay")
            exceptions = self.service.registry.sources[id].spec["exceptions"]
            self.assertTrue(any(e["path"] == path and e.get("class") == "decoration_inlay" for e in exceptions))
            crest["source_ref"] = "component.badge.count"
            with self.assertRaisesRegex(FactoryError, "matching rarity inlay"):
                self.rules.check(id, None, spec["size"], spec["layers"], exceptions)

        tower = self.compiler.compile("component.card.tower")
        _, rune = find_layer(tower, "socketed-rune-badge")
        rune["y"] = 10
        with self.assertRaisesRegex(FactoryError, "parent frame"):
            self.rules.check(tower["id"], None, tower["size"], tower["layers"])

    def test_font_floors_and_catalog_dimensions(self):
        rule = self.rules.rules["R_TEXT_MIN"]
        for name in COMPONENTS:
            id = "component." + name
            for variants, state in self.compiler.selections(id, all_variants=True, all_states=True):
                spec = self.compiler.compile(id, variants=variants, state=state)
                for path, layer in layers_at(spec["layers"]):
                    if layer["type"] == "text":
                        size = layer["typography"]["fontSize"]
                        self.assertGreaterEqual(size, rule["min_px"], (id, state, path))
                        self.assertGreaterEqual(size * 720 / 1080, rule["min_physical_px"], (id, state, path))
        chip = self.compiler.compile("component.chip.enemy_count")
        self.assertEqual(next(layer["w"] for _, layer in layers_at(chip["layers"]) if layer["type"] == "image"), 32)
        handle = self.compiler.compile("component.handle.panel")
        self.assertEqual((handle["size"]["w"], handle["size"]["h"]), (30, 74))

    def test_sigil_sets_match_paths_styles_and_game_data(self):
        abilities = read_json(ROOT / "data/rune_mechanics_v1.json")["runes"]
        ability_paths = read_json(ICON_DIR / "ability_sigils.json")
        artifact_paths = read_json(ICON_DIR / "artifact_sigils.json")
        ui_paths = read_json(ICON_DIR / "ui_icons.json")
        self.assertEqual(sum(map(len, ability_paths.values())), 70)
        self.assertEqual((len(artifact_paths), len(ui_paths)), (28, 54))   # 9 Dec: rank, crown (grade marks); faith, gem (meta keeper); HUD v3 added skull, hammer, scales, castle, bars; notices: blocked, spent, gain; mana; 4 Dec: st_blessed, st_marching, st_stopped, st_slowed_fire, skull_badge
        tokens = self.service.registry.tokens.values

        def path_layer(id, params=None):
            spec = self.compiler.compile(id, params=params)
            self.assertEqual((spec["size"]["w"], spec["size"]["h"]), (48, 48))
            layers = [layer for _, layer in layers_at(spec["layers"])]
            self.assertTrue(all("glow" not in layer for layer in layers), id)
            return next(layer for layer in layers if layer["type"] == "path")

        sets = {
            "icon.sigil.ability.": {id for source in ability_paths.values() for id in source},
            # + Run v3 artifact seals (Claude 2026-12-08): one JSON per seal under icons/sigil/artifact/v3*.json
            "icon.sigil.artifact.": {id.lower() for id in artifact_paths}
                | {p.stem for p in (ROOT / "tools/asset_factory_2d/icons/sigil/artifact").glob("v3*.json")},
            "icon.ui.": set(ui_paths),
        }
        for prefix, names in sets.items():
            self.assertEqual({id.removeprefix(prefix) for id in self.service.registry.sources if id.startswith(prefix)}, names)
        self.assertEqual({a["id"] for rune in abilities.values() for a in rune["abilities"]}, sets["icon.sigil.ability."])
        for family, source in ability_paths.items():
            for id, d in source.items():
                layer = path_layer(ability_sigil(id))
                self.assertEqual(layer["d"], d)
                self.assertEqual(layer["stroke_pair"]["inlay"]["color"], tokens[f"color.element.{family}"])
        for id, entry in artifact_paths.items():
            layer = path_layer(f"icon.sigil.artifact.{id.lower()}")
            self.assertEqual(layer["d"], entry["path"])
            self.assertEqual(layer["stroke_pair"]["inlay"]["color"], tokens["color.gold.200"])
        for id, d in ui_paths.items():
            layer = path_layer(f"icon.ui.{id}")
            self.assertEqual(layer["d"], d)
            self.assertNotIn("stroke_pair", layer)
            self.assertEqual(layer["stroke"]["color"], tokens["color.ink.800"])
        artifacts = read_json(ROOT / "data/artifacts_v1.json")["artifacts"]
        self.assertEqual(len(artifacts), 68)
        for entry in artifacts.values():
            id, params = artifact_sigil(entry)
            layer = path_layer(id, params)
            self.assertEqual(layer["stroke_pair"]["inlay"]["color"], tokens["color.gold.200"])

    def test_tower_mask_preserves_unmarked_pixels_and_recovers_from_source(self):
        src = "assets/ui/bodies/hunter_g3.png"
        path, fire, inputs = body_icon_bytes(ROOT, src, 92, "#FF9A3C")
        _, ice, _ = body_icon_bytes(ROOT, src, 92, "#A6E2F7")
        with Image.open(BytesIO(fire)) as first, Image.open(BytesIO(ice)) as other:
            changed = ImageChops.difference(first.convert("RGB"), other.convert("RGB"))
            self.assertIsNotNone(changed.getbbox())
            self.assertEqual(first.getchannel("A").tobytes(), other.getchannel("A").tobytes())
            mask = BODY_OUTPUT / "hunter_g3_mask_96.png"
            if (ROOT / mask).exists():
                self.assertIn(mask.as_posix(), inputs)
                with Image.open(ROOT / mask) as stencil:
                    for pixel, coverage in zip(changed.tobytes(), (c for c in stencil.tobytes() for _ in range(3))):
                        if coverage == 0:
                            self.assertEqual(pixel, 0)
        self.assertEqual(path.name, "hunter_g3_96.png")
        with TemporaryDirectory(prefix="batch-d-body-", dir=ARTIFACTS) as directory:
            root = Path(directory)
            (root / src).parent.mkdir(parents=True)
            shutil.copyfile(ROOT / src, root / src)
            _, fallback, _ = body_icon_bytes(root, src, 92, "#FF9A3C")
            with Image.open(BytesIO(fire)) as cached, Image.open(BytesIO(fallback)) as regenerated:
                self.assertEqual(cached.tobytes(), regenerated.tobytes())

    def test_craft_filled_drop_and_four_and_five_chip_orbits(self):
        from .test_craft import FIXTURE

        graph = self.compiler.compile("component.altar.graft_tree", params={
            "drop_target": 0, "grafts": FIXTURE["grafts"],
        })
        drop = next(layer for _, layer in layers_at(graph["layers"]) if layer.get("id") == "ability-slot")
        graft = next(layer for _, layer in layers_at(drop["layers"]) if layer["type"] == "image")
        self.assertEqual(graft["opacity"], 0.5)
        self.assertEqual(graft["src"], "assets/ui/rune_electric_g2.png")
        self.assertEqual(graft["postprocess"], "rune")
        _, face = find_layer(drop, "socket-face")
        self.assertEqual(face["w"], 62)
        self.assertTrue(any("dash" in layer.get("stroke", {}) for _, layer in layers_at(drop["layers"])))

        for count, radius, start, step in ((4, 58, -84, 56), (5, 66, -96, 48)):
            choices = [{"sigil": "gust", "label": f"Choice {i}"} for i in range(count)]
            ring = self.compiler.compile("component.ring.graft", params={"choices": choices})
            outline, items = ring["layers"][0]["layers"]
            self.assertEqual(outline["r"], radius)
            self.assertEqual(len(items["layers"]), count)
            for i, chip in enumerate(items["layers"]):
                x, y = chip["transform"]["translate"]
                phase = radians(start + i * step)
                self.assertAlmostEqual(x + 17, radius * cos(phase))
                self.assertAlmostEqual(y + 17, radius * sin(phase))


if __name__ == "__main__":
    unittest.main()
