#!/usr/bin/env python3
"""Tests for Run v3 Faith Tree data (data/meta/faith_tree_v1.json) and tools/tree_layout_check.py."""

from __future__ import annotations

import copy
import json
import subprocess
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TREE_PATH = ROOT / "data" / "meta" / "faith_tree_v1.json"
CHECKER_PATH = ROOT / "tools" / "tree_layout_check.py"

sys.path.insert(0, str(ROOT / "tools"))
import tree_layout_check as checker  # noqa: E402

EXISTING_STATS = {
    "area_radius",
    "artifact_common_weight",
    "artifact_luck",
    "artifact_power",
    "artifact_slots",
    "attack_speed",
    "body_targets",
    "catalogue_capacity",
    "chain_bounces",
    "chain_range",
    "crit_chance",
    "crit_dot",
    "crit_mult",
    "crit_status",
    "damage",
    "dot_duration",
    "dot_max_stacks",
    "dot_tick_rate",
    "effect_flag",
    "extra_merchant",
    "field_duration",
    "field_radius",
    "graft_crit",
    "kill_mana",
    "legendary_capacity",
    "mana_income",
    "range",
    "resident_capacity",
    "rune_pool_exclude",
    "rune_power",
    "shop_first_discount",
    "shop_offer_lock",
    "shop_price",
    "shop_quality",
    "shop_rerolls",
    "showcase_extra",
    "status_duration",
    "support_potency",
    "support_radius",
    "threshold_reduce",
    "tower_cost",
    "tower_limit",
    "trade_open_price",
    "travelling_merchants",
}


def load_json(rel: str) -> dict:
    with (ROOT / rel).open("r", encoding="utf-8") as f:
        return json.load(f)


class FaithTreeTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.tree = load_json("data/meta/faith_tree_v1.json")
        cls.by_id = {n["id"]: n for n in cls.tree["nodes"]}
        cls.run_v3 = load_json("data/run_v3.json")

    def test_cli_checker_passes(self) -> None:
        proc = subprocess.run(
            [sys.executable, str(CHECKER_PATH), str(TREE_PATH)],
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(proc.returncode, 0, f"checker failed:\n{proc.stdout}\n{proc.stderr}")
        self.assertIn("total=0", proc.stdout)

    def test_checker_clean_in_process(self) -> None:
        res = checker.check_tree(self.tree)
        self.assertEqual(res["total_problems"], 0, checker.format_report(res))
        self.assertEqual(res["kind_counts"]["keystone"], 14)
        self.assertEqual(res["kind_counts"]["root"], 8)

    def test_schema_and_name_keys(self) -> None:
        seen_names: set[str] = set()
        valid_kinds = {"small", "notable", "keystone", "mechanic", "root"}
        valid_unlock_types = {
            "rune_family", "body", "body_group", "merchant", "event_group", "map_element", "cap"
        }
        for n in self.tree["nodes"]:
            for key in ("id", "kind", "ranks", "cost", "edges", "pos", "effects", "start_open", "name_key"):
                self.assertIn(key, n, f"{n.get('id')} missing {key}")
            self.assertIn(n["kind"], valid_kinds)
            self.assertEqual(n["name_key"], f"ft_{n['id']}")
            self.assertNotIn(n["name_key"], seen_names)
            seen_names.add(n["name_key"])
            if n.get("unlock") is not None:
                self.assertIn(n["unlock"]["type"], valid_unlock_types)
            for e in n["effects"]:
                st = e["stat"]
                self.assertTrue(
                    st in EXISTING_STATS or st.startswith("v3_"),
                    f"{n['id']}: stat '{st}' is neither existing nor v3_-prefixed",
                )

    def test_costs_match_run_v3_json(self) -> None:
        nc = self.run_v3["faith"]["node_cost"]
        self.assertEqual(checker.SMALL_RANK_COSTS, nc["small_ranks"])
        self.assertEqual(checker.KIND_COSTS["notable"], nc["notable"])
        self.assertEqual(checker.KIND_COSTS["keystone"], nc["keystone"])
        self.assertEqual(checker.KIND_COSTS["mechanic"], nc["mechanic"])
        for n in self.tree["nodes"]:
            if n["start_open"]:
                self.assertEqual(n["cost"], 0, f"start_open node {n['id']} must cost 0")

    def test_geography_and_ordering(self) -> None:
        # Inner ring left-to-right: Fire, Ice, Water, Electric
        inner_xs = [self.by_id[f"{f}_ROOT"]["pos"][0] for f in ("FIRE", "ICE", "WATER", "ELECTRIC")]
        self.assertEqual(inner_xs, sorted(inner_xs))
        self.assertEqual(len(set(inner_xs)), 4)

        # Axes left-to-right and exact inner-arm adjacency
        axes = ("AXIS_TICK", "AXIS_AREA", "AXIS_CONTROL", "AXIS_CONDUCT", "AXIS_CHAIN")
        axis_xs = [self.by_id[f"{a}_E1"]["pos"][0] for a in axes]
        self.assertEqual(axis_xs, sorted(axis_xs))
        self.assertEqual(set(self.by_id["AXIS_TICK_E1"]["edges"]), {"FIRE_K2"})
        # layout v2 (tools/faith_tree_build.py): an axis grows from the facing first twig nodes of its two runes
        self.assertEqual(set(self.by_id["AXIS_AREA_E1"]["edges"]), {"FIRE_K1", "ICE_K1"})
        self.assertEqual(set(self.by_id["AXIS_CONTROL_E1"]["edges"]), {"ICE_K2", "WATER_K1"})
        self.assertEqual(set(self.by_id["AXIS_CONDUCT_E1"]["edges"]), {"WATER_K2", "ELECTRIC_K1"})
        self.assertEqual(set(self.by_id["AXIS_CHAIN_E1"]["edges"]), {"ELECTRIC_K2"})

        # Outer families left-to-right
        outer = ("BLOOD", "POISON", "VOLCANO", "METEOR", "GOLEM", "STONE", "HIVE", "WIND", "MANA", "LIGHT")
        outer_xs = [self.by_id[f"{f}_M"]["pos"][0] for f in outer]
        self.assertEqual(outer_xs, sorted(outer_xs))

        # Horizontal craft shoots at trunk height (layout v2: just under the trunk line, mirrored)
        for i in range(1, 5):
            lx, ly = self.by_id[f"CRAFT_L{i}"]["pos"]
            rx, ry = self.by_id[f"CRAFT_R{i}"]["pos"]
            self.assertTrue(0.0 <= ly <= 20.0)
            self.assertEqual(ly, ry)
            self.assertEqual(lx, -rx)
            self.assertLess(lx, 0.0)
            self.assertGreater(rx, 0.0)

        # Lower half left-to-right: Merchants, Towers, Events
        self.assertLess(self.by_id["MERCHANT_ROOT"]["pos"][0], self.by_id["TOWER_ROOT"]["pos"][0])
        self.assertLess(self.by_id["TOWER_ROOT"]["pos"][0], self.by_id["EVENT_ROOT"]["pos"][0])

    def test_unlock_coverage_matches_game_catalogues(self) -> None:
        # 14 rune families
        rm = load_json("data/rune_mechanics_v1.json")
        expected_runes = set(rm["runes"].keys())
        unlocked_runes = {
            n["unlock"]["value"]
            for n in self.tree["nodes"]
            if n.get("unlock") and n["unlock"]["type"] == "rune_family"
        }
        self.assertEqual(unlocked_runes, expected_runes)

        # 14 attacker bodies + 14 supporter bodies
        attackers = set(load_json("data/tower_bodies_v2.json")["bodies"].keys())
        supporters = set(load_json("data/supporter_bodies_v1.json")["bodies"].keys())
        unlocked_bodies: list[str] = []
        for n in self.tree["nodes"]:
            u = n.get("unlock")
            if not u:
                continue
            if u["type"] == "body":
                unlocked_bodies.append(u["value"])
            elif u["type"] == "body_group":
                unlocked_bodies.extend(u["value"])
        self.assertEqual(len(unlocked_bodies), len(set(unlocked_bodies)), "duplicate body unlock")
        self.assertEqual(set(unlocked_bodies), attackers | supporters)

        # merchant professions (data/merchants_v4.json is the live catalogue; v3 "types" are the legacy names)
        merchants_cfg = load_json("data/merchants_v4.json")["professions"]
        unlocked_merchants = {
            n["unlock"]["value"]
            for n in self.tree["nodes"]
            if n.get("unlock") and n["unlock"]["type"] == "merchant"
        }
        self.assertEqual(unlocked_merchants, set(merchants_cfg))

        # Locked event groups from events_v1.json
        events_cfg = load_json("data/events_v1.json")["groups"]
        locked_groups = {k for k, v in events_cfg.items() if not v.get("start_open", False)}
        unlocked_groups: set[str] = set()
        for n in self.tree["nodes"]:
            u = n.get("unlock")
            if u and u["type"] == "event_group":
                val = u["value"]
                if isinstance(val, list):
                    unlocked_groups.update(val)
                else:
                    unlocked_groups.add(val)
        self.assertEqual(unlocked_groups, locked_groups)

        # Map elements from map_v3.json
        map_elements = set(load_json("data/map_v3.json")["elements"]["types"].keys())
        unlocked_elements: set[str] = set()
        for n in self.tree["nodes"]:
            u = n.get("unlock")
            if u and u["type"] == "map_element":
                val = u["value"]
                if isinstance(val, list):
                    unlocked_elements.update(val)
                else:
                    unlocked_elements.add(val)
        self.assertTrue(map_elements.issubset(unlocked_elements))

    # ------------------------------------------------------------------ checker mutation tests

    def _mutated(self) -> dict:
        return copy.deepcopy(self.tree)

    def test_checker_detects_edge_crossing(self) -> None:
        t = self._mutated()
        # Swap positions of ICE_ROOT and WATER_ROOT so their edges cross
        by_id = {n["id"]: n for n in t["nodes"]}
        by_id["ICE_ROOT"]["pos"], by_id["WATER_ROOT"]["pos"] = (
            by_id["WATER_ROOT"]["pos"],
            by_id["ICE_ROOT"]["pos"],
        )
        res = checker.check_tree(t)
        self.assertGreater(res["problem_counts"]["edge_crossings"], 0)

    def test_checker_detects_disc_overlap(self) -> None:
        t = self._mutated()
        by_id = {n["id"]: n for n in t["nodes"]}
        x, y = by_id["CRAFT_L1"]["pos"]
        by_id["CRAFT_L2"]["pos"] = [x - 20.0, y]
        res = checker.check_tree(t)
        self.assertGreater(res["problem_counts"]["disc_overlaps"], 0)

    def test_checker_detects_label_overlaps(self) -> None:
        # Label-label overlap (nodes 100 px apart horizontally, label width 120)
        t = self._mutated()
        by_id = {n["id"]: n for n in t["nodes"]}
        x, y = by_id["CRAFT_L3"]["pos"]
        by_id["CRAFT_L4"]["pos"] = [x - 100.0, y]
        res = checker.check_tree(t)
        self.assertGreater(res["problem_counts"]["label_overlaps"], 0)

        # Label-disc overlap (put CRAFT_L4's disc inside CRAFT_L3's label box)
        t2 = self._mutated()
        by_id2 = {n["id"]: n for n in t2["nodes"]}
        x3, y3 = by_id2["CRAFT_L3"]["pos"]
        by_id2["CRAFT_L4"]["pos"] = [x3 - 55.0, y3 + 35.0]
        res2 = checker.check_tree(t2)
        self.assertGreater(res2["problem_counts"]["label_overlaps"], 0)

        # Label-edge overlap (move CRAFT_L1 up so ROOT-CRAFT_L2 edge passes through label, or move MERCHANT_ROOT)
        t3 = self._mutated()
        by_id3 = {n["id"]: n for n in t3["nodes"]}
        by_id3["MERCHANT_ROOT"]["pos"] = [-1040.0, 140.0]  # diagonal crosses CRAFT_L1 label at x=-220, y~30
        res3 = checker.check_tree(t3)
        self.assertGreater(res3["problem_counts"]["label_overlaps"], 0)

    def test_checker_detects_disconnected_node(self) -> None:
        t = self._mutated()
        by_id = {n["id"]: n for n in t["nodes"]}
        by_id["CRAFT_L4"]["edges"] = []
        res = checker.check_tree(t)
        self.assertGreater(res["problem_counts"]["disconnected"], 0)

    def test_checker_detects_half_plane_violations(self) -> None:
        t1 = self._mutated()
        by_id1 = {n["id"]: n for n in t1["nodes"]}
        by_id1["FIRE_KEY"]["pos"] = [by_id1["FIRE_KEY"]["pos"][0], 200.0]
        res1 = checker.check_tree(t1)
        self.assertGreater(res1["problem_counts"]["half_plane"], 0)

        t2 = self._mutated()
        by_id2 = {n["id"]: n for n in t2["nodes"]}
        by_id2["CRAFT_L4"]["pos"] = [-760.0, -10.0]
        res2 = checker.check_tree(t2)
        self.assertGreater(res2["problem_counts"]["half_plane"], 0)

    def test_checker_detects_two_keystones_in_one_arm(self) -> None:
        t = self._mutated()
        by_id = {n["id"]: n for n in t["nodes"]}
        by_id["FIRE_N1"]["kind"] = "keystone"
        by_id["FIRE_N1"]["cost"] = 250
        res = checker.check_tree(t)
        self.assertGreater(res["problem_counts"]["keystones"], 0)

    def test_checker_detects_bad_costs(self) -> None:
        t = self._mutated()
        by_id = {n["id"]: n for n in t["nodes"]}
        by_id["FIRE_K1"]["cost"] = [20, 30, 40, 50, 60]
        by_id["FIRE_N1"]["cost"] = 120
        by_id["POISON_M"]["cost"] = 250
        res = checker.check_tree(t)
        self.assertEqual(res["problem_counts"]["costs"], 3)


if __name__ == "__main__":
    unittest.main(verbosity=2)
