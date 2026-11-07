#!/usr/bin/env python3
"""Structure progression, weighted value vectors and overlay parity without Godot."""
import copy
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from structure_value import StructureValues, scaled_value, roundi


class StructureValueTests(unittest.TestCase):
    def setUp(self):
        self.env = patch.dict(os.environ)
        self.env.start()
        os.environ.pop("RUNECRAFT_BALANCE_OVERRIDE", None)
        # Model logic is pinned to the pre-BA18 placeholder data; the locked numbers live in data/.
        fixture = ROOT / "tests/fixtures/pre_ba18"
        self.model = StructureValues(structures=json.loads((fixture / "structures_v1.json").read_text()),
                                     mechanics=json.loads((fixture / "mechanics_pre_ba18.json").read_text()))

    def tearDown(self):
        self.env.stop()

    def test_missing_progression_is_identity_at_all_progress(self):
        for m, c, d in ((1, 1, 0), (2, 4, 3), (99, 999, 9)):
            for kind, cfg in self.model.structures["rewards"].items():
                self.assertEqual(self.model.reward_config(kind, m, c, d), cfg)
            self.assertEqual(self.model.costs("tribe", m, c, d), {"mana": 0, "stones": 8})
            self.assertEqual(self.model.costs("cave", m, c, d),
                             {"mana": self.model.structures["cave"]["depth_costs"][d], "stones": 0})

    def test_scale_origin_growth_rounding_and_clamp(self):
        rule = {"per_map": .5, "per_camp": .25, "per_depth": .2}
        self.assertEqual(scaled_value(100, rule, 1, 1, 0), 100)
        self.assertEqual(scaled_value(100, rule, 2, 3, 1), 220)
        self.assertEqual(scaled_value(1, {"per_camp": .5}, 1, 2), 2)
        self.assertEqual(roundi(-1.5), -2)
        self.assertEqual(scaled_value(10, {"per_depth": -2}, depth=1), 0)
        self.assertEqual(scaled_value(10, {"max": 7}), 7)
        self.assertEqual(scaled_value(10, {"min": 20}), 20)

    def test_item_progression_clamps_to_supported_grades_and_rarities(self):
        self.model.structures["progression"] = {"rewards": {
            "rune": {"grade": {"per_camp": 1}},
            "passive": {"tier": {"per_camp": 1}},
            "body": {"rarity": {"per_camp": 1}}}}
        for kind, key in (("rune", "grade"), ("passive", "tier")):
            self.assertEqual(self.model.reward_config(kind, camp=3)[key], 3)
            self.assertEqual(self.model.reward_config(kind, camp=999)[key], 5)
        self.assertEqual(self.model.reward_config("body", camp=3)["rarity"], "rare")
        self.assertEqual(self.model.reward_config("body", camp=999)["rarity"], "legendary")

    def test_pool_last_depth_repeat_and_original_fallback(self):
        self.model.structures["pools_by_depth"] = {"cave": [
            [{"kind": "empty", "weight": 1}], [{"kind": "mana", "weight": 3}]]}
        self.assertEqual(self.model.reward_pool("cave", 0), [{"kind": "empty", "weight": 1}])
        self.assertEqual(self.model.reward_pool("cave", 8), [{"kind": "mana", "weight": 3}])
        self.assertEqual(self.model.reward_pool("caravan", 8), self.model.structures["pools"]["caravan"])

    def test_mixed_cave_costs_and_short_stone_array(self):
        self.model.structures["cave"]["depth_stones_costs"] = [4, 9]
        self.model.structures["progression"] = {
            "cave_mana_cost": {"per_map": 1}, "cave_stones_cost": {"per_camp": .5},
            "tribe_stones_cost": {"per_map": 2}}
        self.assertEqual(self.model.costs("cave", 2, 3, 3), {"mana": 240, "stones": 18})
        self.assertEqual(self.model.costs("tribe", 2, 3), {"mana": 0, "stones": 24})
        self.assertEqual(self.model.costs("cave", depth=10), {"mana": 0, "stones": 0})

    def test_baseline_weighted_currency_and_items_stay_separate(self):
        result = self.model.expected("cave")
        self.assertEqual(result["expected_currency"], {"mana": 25, "stones": 2})
        self.assertEqual(result["net_currency"], {"mana": -5, "stones": 2})
        self.assertAlmostEqual(result["probability_per_roll"]["rune"], .15)
        self.assertGreater(result["expected_item_price_proxy"]["mana"], 0)
        self.assertGreater(result["expected_item_price_proxy"]["stones"], 0)
        self.assertNotIn("value", result)

    def test_trap_subtracts_mana_only_and_scales(self):
        self.model.structures["pools"]["caravan"] = [
            {"kind": "mana", "weight": 1}, {"kind": "trap", "weight": 1}]
        self.model.structures["progression"] = {"rewards": {"trap": {"amount": {"per_map": 1}}}}
        self.assertEqual(self.model.expected("caravan")["expected_currency"], {"mana": 25, "stones": 0})
        self.assertEqual(self.model.expected("caravan", map_index=2)["expected_currency"], {"mana": 0, "stones": 0})

    def test_normal_rights_and_seraph_two_rolls_charge_depth_once(self):
        one = self.model.expected("cave")
        two = self.model.expected("cave", rights=2)
        self.assertEqual(one["cost"], two["cost"])
        self.assertEqual(two["expected_currency"], {k: 2*v for k, v in one["expected_currency"].items()})

    def test_rune_proxy_includes_sequential_price_growth_and_all_combines(self):
        self.assertEqual(self.model.rune_quote("fire", 1), 40)
        self.assertEqual(self.model.rune_quote("fire", 2), 40 + 43 + 10)
        self.assertEqual(self.model.rune_quote("fire", 3), 40 + 43 + 47 + 50 + 2*10 + 20)
        self.assertGreater(self.model.rune_quote("fire", 3, recent_buys=10), self.model.rune_quote("fire", 3))

    def test_direct_item_proxy_reads_shop_prices(self):
        self.model.shop["prices"]["quality_mult"]["rare"] = 7
        self.model.shop["prices"]["passive_mult"] = 2
        self.assertEqual(self.model.item_proxy("body", {"rarity": "rare"}), {"mana": 0, "stones": 56})
        self.assertEqual(self.model.item_proxy("passive", {"tier": 3}), {"mana": 0, "stones": 112})
        self.assertEqual(self.model.item_proxy("artifact_token", {}), {"mana": 0, "stones": 0})

    def test_explicit_conversion_sensitivity_and_exploration(self):
        row = self.model.expected("stones", exploration_mana=10, conversion_rates=[1, 5])
        self.assertEqual(row["net_currency"], {"mana": -10, "stones": 8})
        self.assertEqual([v["net_mana_equivalent"] for v in row["conversion_sensitivity"]], [-2, 30])

    def test_stop_prefix_includes_zero_and_does_not_force_bottom(self):
        self.model.structures["pools"]["cave"] = [{"kind": "mana", "weight": 1}]
        self.model.structures["cave"]["depth_costs"] = [30, 500, 500]
        row = self.model.report(conversion_rates=[1])["cave_fixed_stop_sensitivity"][0]
        self.assertEqual(row["best_fixed_stop_depth"], 1)
        row = self.model.report(exploration_mana=100, conversion_rates=[1])["cave_fixed_stop_sensitivity"][0]
        self.assertFalse(row["entry_positive_at_best_stop"])

    def test_empty_pool_rejected_and_choice_not_averaged(self):
        self.model.structures["pools"]["cave"] = [{"kind": "empty", "weight": 0}]
        with self.assertRaises(ValueError): self.model.expected("cave")
        with self.assertRaises(ValueError): self.model.expected("runestone")

    def test_loader_reads_real_override_and_preserves_source_files(self):
        root = ROOT / "tests/artifacts"
        root.mkdir(exist_ok=True)
        before = (ROOT / "data/structures_v1.json").read_bytes()
        with tempfile.TemporaryDirectory(prefix="structure-value-", dir=root) as directory:
            override = Path(directory) / "override.json"
            override.write_text(json.dumps({"files": {"data/structures_v1.json": {
                "progression": {"rewards": {"mana": {"amount": {"per_map": 1}}}}}}}))
            os.environ["RUNECRAFT_BALANCE_OVERRIDE"] = str(override)
            base = StructureValues().reward_config("mana")["amount"]
            self.assertEqual(StructureValues().reward_config("mana", map_index=2)["amount"], 2 * base)
        self.assertEqual((ROOT / "data/structures_v1.json").read_bytes(), before)

    def test_cli_emits_real_report_and_rejects_outside_project_output(self):
        result = subprocess.run([sys.executable, str(ROOT / "tools/structure_value.py"),
                                 "--exploration-tiles", "10"], capture_output=True, text=True, timeout=10)
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(result.stdout)
        self.assertEqual(report["cases"][0]["exploration_mana_per_visit"], 20)
        self.assertEqual(len(report["cases"][0]["cave_depths"]), 10)
        rejected = subprocess.run([sys.executable, str(ROOT / "tools/structure_value.py"),
                                   "--output", str(ROOT.parent / "outside.json")],
                                  capture_output=True, text=True, timeout=10)
        self.assertNotEqual(rejected.returncode, 0)
        self.assertIn("inside the project", rejected.stderr)


if __name__ == "__main__":
    unittest.main()
