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

        # Duet round 10 retained the legacy IDs and added 51 UI glyphs.
        # The authored v2 geometry is a pair of filled compound paths.
        extra_ui = set("""
            book chest clock coin enemy flag heart hourglass key map scroll shop star stone sword tower
            cl_focus cl_nova cl_sharpshooter cl_siege cl_trapper cl_volley pa_echo pa_harvest pk_tower_any
            st_bleed st_blind st_burn st_charge st_cold st_lit st_mana_mark st_poison st_shred st_slow st_stun st_wet
            tw_bell tw_current tw_disruptor tw_executioner tw_harvest tw_hunter tw_marker tw_piercer tw_prism
            tw_resonance tw_rhythm tw_ricochet tw_sentinel tw_trapper
            end_run camp_exit path_marker
            letter_blood letter_city letter_merchants letter_military letter_mine letter_rune letter_temple letter_trade
            tw_support_accumulator tw_support_annulus tw_support_constellation tw_support_core tw_support_crossing
            tw_support_director tw_support_horizon tw_support_pulse tw_support_resonator tw_support_sacrifice
            tw_support_threshold tw_support_tracker tw_support_twins tw_support_weaver
        """.split())   # Duet 13 Dec (duet-requests-2026-12-13): letters, end run, camp exit, path marker, 14 supporter glyphs
        sets = {
            "icon.sigil.ability.": {id for source in ability_paths.values() for id in source},
            "icon.sigil.artifact.": {id.lower() for id in artifact_paths}
                | {p.stem for p in (ROOT / "tools/asset_factory_2d/icons/sigil/artifact").glob("v3*.json")},
            "icon.ui.": set(ui_paths) | extra_ui,
        }
        self.assertEqual([len(ids) for ids in sets.values()], [70, 71, 130])
        for prefix, names in sets.items():
            self.assertEqual({id.removeprefix(prefix) for id in self.service.registry.sources if id.startswith(prefix)}, names)
        self.assertEqual({a["id"] for rune in abilities.values() for a in rune["abilities"]}, sets["icon.sigil.ability."])

        def check_icon(id, tint, params=None):
            spec = self.compiler.compile(id, params=params)
            self.assertEqual((spec["size"]["w"], spec["size"]["h"]), (48, 48), id)
            layers = [layer for _, layer in layers_at(spec["layers"])]
            self.assertTrue(all("glow" not in layer for layer in layers), id)
            paths = [layer for layer in layers if layer["type"] != "group"]
            self.assertEqual([layer["type"] for layer in paths], ["compound_path"] * 2, id)
            self.assertEqual([layer.get("opacity", 1) for layer in paths], [1, 0.5], id)
            source = ROOT / "tools/asset_factory_2d/icons" / (id.removeprefix("icon.").replace(".", "/") + ".json")
            definition = read_json(source)
            self.assertEqual(definition["version"], "2.0.0")
            authored = [layer["d"] for _, layer in layers_at(definition["layers"]) if layer["type"] == "compound_path"]
            self.assertEqual([layer["d"] for layer in paths], authored, id)
            for layer in paths:
                self.assertTrue(layer["d"], id)
                self.assertEqual(layer["fill"], tokens[tint], id)

        for family, source in ability_paths.items():
            for id in source:
                check_icon(ability_sigil(id), f"color.element.{family}")
        for id in sets["icon.sigil.artifact."]:
            check_icon("icon.sigil.artifact." + id, "batch_c.palette.gold_200")
        for id in sets["icon.ui."]:
            check_icon("icon.ui." + id, "batch_c.palette.ink_800")
        artifacts = read_json(ROOT / "data/artifacts_v1.json")["artifacts"]
        self.assertEqual(len(artifacts), 68)
        for entry in artifacts.values():
            id, params = artifact_sigil(entry)
            check_icon(id, "batch_c.palette.gold_200", params)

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
