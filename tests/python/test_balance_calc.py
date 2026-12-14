#!/usr/bin/env python3
"""Run v3 calculator contracts. Run with plain Python and no engine."""
import json
import math
import re
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "balance_calc"))
import defence as D
import model as M
import run_calc as cli
from camp_threat import director_wave
from enemy_scaling import scaled_stats


class EnemyAndWave(unittest.TestCase):
    def test_tiers_follow_authored_maps_and_tier_step(self):
        for index, info in enumerate(M.RUN["run"]["maps"], 1):
            base = M.RUN["tier"]["biome_base"][info["biome"] - 1]
            boss = M.RUN["tier"]["boss_add"] if info["kind"] == "boss" else 0
            self.assertEqual(M.tier_of(index, 2), base + boss + 2)

    def test_wave_hp_axes_respond_to_data(self):
        config = M.RUN["wave"]
        initial = M.SPEC["waves"]["initial_hp_mult"]
        pace = M.PACE["enemy_hp"]
        base = M.SPEC["waves"]["hp_base"]
        self.assertAlmostEqual(M.wave_hp_base(1, 1), base * pace * initial * config["enemy_hp_scale"])
        self.assertAlmostEqual(M.wave_hp_base(1, 2) / M.wave_hp_base(1, 1), config["hp_growth_in_map"] / initial)
        self.assertAlmostEqual(M.wave_hp_base(6, 6, 1) / M.wave_hp_base(6, 6), M.RUN["tier"]["hp_growth"])

    def test_v3_double_scaling_regression(self):
        source = (ROOT / "scripts/game.gd").read_text()
        self.assertRegex(source, r"func enemy_map_index\(\) -> int:\s+if campaign == null or RunV3\.active\(self\):\s+return 1")
        for kind in M.SPEC["enemies"]:
            for index, wave in ((1, 1), (3, 5), (6, 6)):
                with self.subTest(kind=kind, index=index, wave=wave):
                    hp = M.wave_hp_base(index, wave)
                    row = M.kind_row(kind)
                    row["hp"] = M.RUN["bestiary"]["hp_override"].get(kind, row["hp"])
                    expect = scaled_stats(row, hp, M.SPEC, wave, 1)
                    current = M.enemy_stats(kind, hp, wave, index)
                    for key in ("hp", "armor", "shield", "control_resist"):
                        self.assertEqual(current[key], expect[key])
                    self.assertAlmostEqual(current["speed"], expect["speed"] * M.REF["wave"]["speed_tiles_s"])
        # map 5 (the pre-fix formula stays under the enemy HP cap there with the 13 Dec balance numbers)
        hp = M.wave_hp_base(5, 5)
        current = M.enemy_stats("brute", hp, 5, 5)["hp"]
        old = M.enemy_stats("brute", hp, 5, 5, "pre-fix")["hp"]
        self.assertLess(old, M.SPEC["enemies"]["brute"]["scaling"]["hp"]["cap"])
        self.assertAlmostEqual(old / current, M.SPEC["enemies"]["brute"]["scaling"]["hp"]["map"] ** 4)

    def test_pre_fix_is_historical_and_does_not_change_roster(self):
        self.assertEqual(M.wave_demand(1, 1)["ehp"], M.wave_demand(1, 1, "pre-fix")["ehp"])
        current = M.wave_demand(6, 6)
        previous = M.wave_demand(6, 6, "pre-fix")
        self.assertGreater(previous["ehp"], current["ehp"])
        self.assertEqual(previous["count"], current["count"])
        self.assertEqual(previous["income"], current["income"])

    def test_armor_reduces_damage_to_shield(self):
        self.assertAlmostEqual(M.effective_hp(80, 20, 0.20), 125)

    def test_more_tier_more_demand_in_same_army_case(self):
        low = M.wave_demand(6, 6)
        high = M.wave_demand(6, 6, tier_add=1)
        self.assertGreater(high["budget_regular"], low["budget_regular"])
        self.assertGreater(high["ehp"], low["ehp"])

    def test_lower_hp_growth_does_not_buy_more_towers(self):
        normal = M.wave_demand(6, 6)
        lower = M.wave_demand(6, 6, hp_growth=1.35)
        self.assertEqual(lower["income"], normal["income"])
        self.assertAlmostEqual(lower["ehp"] / normal["ehp"],
                               (1.35 / M.RUN["tier"]["hp_growth"]) ** (normal["tier"] - 1))

    def test_native_director_draw_matches_fresh_opening(self):
        camp = {"id": 0, "composition": M.CAMPS["archetypes"][M.map_info(1)["camps"][0]]["profiles"][0]}
        threat = M.RUN["wave"]["budgets"]["normal"][0]
        gated = {**M.CAMPS, "kind_first_wave": {}, "kind_first_biome": {}}
        row = director_wave(camp, {"index": 1, "regular": threat, "total": threat,
                                   "weights": {"normal": 1}}, 1, 1, M.SPEC, gated)
        self.assertEqual(M.wave_demand(1, 1)["camps"][0]["kind_counts"], {"normal": len(row["troops"])})

    def test_introduced_kind_is_a_single_fresh_spawn(self):
        wave = M.RUN["wave"]["intro_wave"]
        intro = M.wave_demand(1, wave)
        self.assertIsNotNone(intro["intro"])
        self.assertEqual(intro["camps"][0]["kind_counts"][intro["intro"]], 1)
        self.assertIsNone(M.wave_demand(1, wave, veteran=True)["intro"])

    def test_no_countdown_and_only_disjoint_nonfinal_double_waves(self):
        self.assertTrue(M.wave_demand(1, 1)["manual_start"])
        self.assertIsNone(M.wave_demand(1, 1)["countdown_s"])
        self.assertEqual([w for w in range(1, 6) if M.double_wave_allowed(1, w)], [1])
        self.assertFalse(any(M.double_wave_allowed(2, w) for w in range(1, 7)))

    def test_spawn_gap_reads_pattern_and_pack(self):
        self.assertEqual(M.spawn_gap(1), M.SPEC["waves"]["packs"][0][2])
        self.assertEqual(M.spawn_gap(6), M.SPEC["waves"]["army"]["camp_patterns"][1]["cadence"])
        self.assertEqual(M.spawn_gap(26), M.SPEC["waves"]["army"]["camp_patterns"][5]["gap_cap"])

    def test_rank_timing_has_boss_single_and_rank_cap(self):
        actual = M.nominal_releases(["normal"] * 4 + ["boss"] * 2, 0.22)
        for expected, observed in zip((0, 0, 0, 0.6, 0.82, 1.04), actual, strict=True):
            self.assertAlmostEqual(expected, observed)

    def test_elite_quota_is_assigned_only_to_regular_enemies(self):
        d = M.wave_demand(6, 6)
        elites = [camp["elite_counts"] for camp in d["camps"]]
        self.assertGreater(d["tier"], 1)
        self.assertTrue(all("boss" not in vals for vals in elites))
        escorts = sum(camp["elite_escorts"] for camp in d["camps"])
        self.assertEqual(escorts, 2)
        self.assertAlmostEqual(sum(sum(e.values()) for e in elites) - escorts, M._elite_quota(d["tier"]))

    def test_champion_hp_uses_run_v3_table(self):
        d = M.wave_demand(1, 5)
        camp = next(row for row in d["camps"] if row["champion"])
        b = camp["type_stats"]["boss"]
        hp = M.wave_hp_base(1, 5) * M.RUN["champions"][camp["archetype"]]["hp"]
        self.assertAlmostEqual(b["hp"], hp)
        self.assertAlmostEqual(camp["champion_ehp"], M.effective_hp(hp, b["shield"], b["armor"]))

    def test_town_champion_escorts_are_counted(self):
        row = next(c for c in M.wave_demand(3, 5)["camps"] if c["archetype"] == "town")
        self.assertGreaterEqual(row["kind_counts"]["brute"], 2)
        self.assertEqual(row["kind_counts"]["boss"], 1.0)


class EconomyAndProgress(unittest.TestCase):
    def test_roads_price_reads_roads_shop_and_rounds_before_discount(self):
        n = 3
        roads = M.CAMPS["economy"]
        growth = roads["tower_price"]["growth"]
        self.assertEqual(M.roads_body_price(n), math.ceil(M.roundi(roads["tower_cost_base"] * growth ** n)
                                                         * M.SHOP["tower_body_price_mult"]))
        self.assertGreater(M.catalogue_body_quote(6, n), M.roads_body_price(n))

    def test_run_v3_checkout_is_the_catalogue_quote(self):
        # 10 Dec 2026: game.castle_body_price delegates to the bazaar in run v3
        source = (ROOT / "scripts" / "game.gd").read_text()
        self.assertIn("merchants.v3_castle_body_price(body_id, grade)", source)
        for index in (1, 6):
            for n in (0, 5, 11):
                self.assertEqual(M.paid_body_price(n, index=index), M.catalogue_body_quote(index, n))

    def test_body_price_multipliers_match_both_godot_paths(self):
        source = (ROOT / "scripts" / "game.gd").read_text()
        rarity = json.loads(re.search(r"const BODY_RARITY_PRICE := (\{.*?\})", source).group(1))
        grade = json.loads(re.search(r"const BODY_GRADE_PRICE := (\[.*?\])", source).group(1))
        self.assertEqual(M.MERCH3["prices"]["body_rarity_mult"], rarity)
        self.assertEqual(M.MERCH3["prices"]["body_grade_mult"], grade)

    def test_body_price_increases_with_rarity_grade_and_buys(self):
        self.assertLess(M.paid_body_price(0), M.paid_body_price(5))
        self.assertLess(M.paid_body_price(0), M.paid_body_price(0, "rare"))
        self.assertLess(M.paid_body_price(0), M.paid_body_price(0, grade=5))

    def test_rune_prices_follow_family_map_and_cap(self):
        e = M.ECON["rune_buy_g1_mana"]
        self.assertEqual(M.rune_price("fire", 1, 0), e["default"])
        self.assertEqual(M.rune_price("meteor", 1, 0), e["summon"])
        self.assertEqual(M.rune_price("fire", 6, 100), M.roundi(e["default"] * M.SHOP["rune_price_max_mult"] * M.merchant_map_scale(6)))
        self.assertLess(M.rune_price("fire", 1, 0), M.rune_price("fire", 1, 5))

    def test_rune_grade_quotes_follow_data_and_increase(self):
        costs = [M.rune_build_cost("fire", g, 1, 0)[0] for g in range(1, 6)]
        self.assertEqual(costs[1], M.rune_price("fire", 1, 0) + M.rune_price("fire", 1, 1) + M.combine_fee(1))
        self.assertEqual(costs, sorted(set(costs)))
        self.assertEqual(M.rune_build_cost("fire", 5, 1, 0)[1], 16)

    def test_half_rounds_away_from_zero(self):
        self.assertEqual([M.roundi(x) for x in (-2.5, -0.5, 0.5, 2.5)], [-3, -1, 1, 3])

    def test_pack_band_price_and_visitor_premium(self):
        p = M.MERCH3["prices"]
        self.assertEqual(M.pack_price("artifact", "small", 1, 2),
                         M.roundi(p["artifacts"]["common"] * p["artifact_pack_pricing"]["shown_factor"]["2"]))
        self.assertGreater(M.pack_price("body", "small", 4, premium=M.MERCH4["merchant"]["buy_once_mult"]),
                           M.pack_price("body", "small", 1))

    def test_graft_fee_follows_economy_data(self):
        row = M.SPEC["economy"]["graft_fee"]
        self.assertAlmostEqual(M.graft_fee(5), row["base_mana"] * row["growth"] ** 3)

    def test_full_clear_pays_spec_income_and_per_type_rewards(self):
        w = M.wave_demand(1, 1)
        self.assertEqual(w["income"]["kill_mana"], w["count"] * M.RUN["economy"]["kill_mana"])
        self.assertEqual(w["income"]["kill_stones"], w["count"] * M.roundi(M.ECON["stones_per_kill"]["normal"] * M.RUN["economy"]["stones_per_kill_scale"]))
        reward = M.RUN["economy"]["wave_clear"]
        self.assertEqual(w["income"]["wave_clear_mana"], reward["base"] + reward["per_wave"])
        old = M.wave_demand(1, 1, legacy_income=True)
        self.assertEqual(old["count"], w["count"])
        self.assertEqual(old["income"]["wave_clear_mana"], M._wave_clear(1))
        self.assertEqual(old["income"]["kill_mana"], w["count"] * M.ECON["mana_per_kill"])

    def test_grade_cap_and_faith_are_independent_of_legacy_xp(self):
        self.assertEqual(M.starting_grade_cap(), M.FAITH_TREE["nodes"][0]["unlock"]["value"]["max_rune_grade"])
        curve = M.LEVEL["curve"]
        self.assertEqual(M.xp_to_next(3), M.roundi(curve["a"] * 3 ** curve["p"]))
        row = M.progression(160, 0)
        self.assertEqual(row["legacy_grace"], 3)
        self.assertEqual(row["faith_level"], 0)
        self.assertEqual(M.progression(0, 600)["new_mechanics_after_run_max"], 1)

    def test_affordability_respects_cap_and_final_map_skip_salvage(self):
        d = {(m, w): M.wave_demand(m, w) for m in range(1, M.MAP_COUNT + 1)
             for w in range(1, len(M.schedule(m)) + 1)}
        wallet = M.simulate_economy(d, "sentinel", "fire", 6, M.starting_grade_cap())
        self.assertTrue(all(row["towers"] <= 6 and max(row["grades"], default=0) <= M.starting_grade_cap()
                            for row in wallet.values()))
        self.assertIn("salvage_mana", wallet[1, len(M.schedule(1))])
        final = M.MAP_COUNT
        self.assertNotIn("salvage_mana", wallet[final, len(M.schedule(final))])


class DefenceAndCli(unittest.TestCase):
    def test_sim_probe_is_repeatable_and_has_positive_damage(self):
        first = D.measure_recipe("fire1")
        self.assertEqual(first, D.measure_recipe("fire1"))
        self.assertGreater(first["crowd"]["damage"], first["single"]["damage"])
        self.assertAlmostEqual(sum(first["crowd"]["fractions"].values()), 1)

    def test_graft_and_artifact_use_shared_python_engine(self):
        recipe = "fire3{burn:[ice3:freeze]}"
        base = D.measure_recipe(recipe)["crowd"]["damage"]
        oath = D.measure_recipe(recipe, ("V3S_BLOOD_OATH",))["crowd"]["damage"]
        self.assertAlmostEqual(oath / base, D.effect_examples()["blood_oath_damage_mult"])

    def test_dot_categories_use_cause_not_substring(self):
        self.assertEqual(D.damage_fractions({"poison_tick": 4, "poison_hit": 3, "trail": 3}),
                         {"direct": 0.3, "tick": 0.4, "field": 0.3})

    def test_body_rune_power_increases_with_grade(self):
        row = [D.rune_mult("sentinel", grade) for grade in range(1, 6)]
        self.assertEqual(row, sorted(set(row)))

    def test_summon_without_body_attack_ignores_attack_mechanic(self):
        sample = {"dps": 1.0, "fractions": {"direct": 1.0, "field": 0, "tick": 0}}
        self.assertEqual(D.runtime_dps(sample, "hunter", 1, "meteor", crowd=False),
                         D.runtime_dps(sample, "hunter", 1, "meteor", crowd=True))

    def test_support_stacking_uses_caps(self):
        stack = M.SUPPORT["stack"]
        self.assertAlmostEqual(D.support_effect(10, 10), (1 + stack["amp_cap"]) * (1 + stack["vuln_cap"]))
        self.assertAlmostEqual(D.support_effect(0.1, 0.2), 1.32)

    def test_more_equal_towers_give_more_capacity(self):
        geo = D.Geometry(D.reference_geometry(1))
        placed = geo.place(6)
        d = M.wave_demand(1, 3)
        one = D.capacity(d, geo, placed, [(10, 5)])[0]
        several = D.capacity(d, geo, placed, [(10, 5)] * 6)[0]
        self.assertGreater(one, 0)
        self.assertGreater(several, one)
        self.assertLess(d["ehp"] / several, d["ehp"] / one)

    def test_geometry_ends_at_gate_and_reads_high_ground(self):
        raw = {"template": "dump", "castle": [2, 0], "routes": [{"route": [[0, 0], [1, 0], [2, 0]]}],
               "buildable": [[0, 5]], "high": [[0, 5]]}
        geometry = D.Geometry(raw)
        self.assertEqual(len(geometry.routes[0]), 2)
        self.assertEqual(geometry.masks[0, 5], (1,))

    def test_simultaneous_route_time_is_counted_once(self):
        self.assertEqual(D._duration([(4, 9), (5, 12), (14, 18)]), 12)

    def test_cache_key_reads_its_sources(self):
        key = D.cache_key()
        real_read = Path.read_bytes

        def changed_input(path):
            raw = real_read(path)
            return raw + b" " if path.name == "rune_mechanics_v1.json" else raw

        with patch.object(Path, "read_bytes", changed_input):
            self.assertNotEqual(D.cache_key(), key)

    def test_map_selector_deduplicates_and_accepts_ranges(self):
        self.assertEqual(cli.select_maps("6,1,3-4,3"), [1, 3, 4, 6])

    def test_json_calculation_works_without_engine_artifacts_and_is_deterministic(self):
        args = [([1], [0], ["focused"], ["actual"], False, None, M.starting_grade_cap())] * 2
        results = [json.dumps(cli.calculate(*case), allow_nan=False) for case in args]
        self.assertEqual(*results)
        rows = json.loads(results[0])["scenarios"][0]["rows"]
        self.assertEqual(len(rows), len(M.schedule(1)))
        self.assertEqual(rows[0]["geometry"], "reference")
        self.assertGreater(rows[0]["capacity"], 0)


if __name__ == "__main__":
    unittest.main(verbosity=2)
