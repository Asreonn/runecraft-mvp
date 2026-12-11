"""Enemies V3 behaviour integration and Godot data parity; no engine launch here."""
import copy
import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "rules/python"))
import camp_threat
import enemy_v3
from sim import Ctx, Enemy, Field, World as CombatWorld


def godot_dictionary(path, constant):
    """Read JSON-compatible authored dictionaries, including trailing GDScript commas."""
    text = (ROOT / path).read_text()
    start = text.index("{", text.index("const " + constant))
    depth, quoted, escaped = 0, False, False
    for i in range(start, len(text)):
        char = text[i]
        if quoted:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                quoted = False
        elif char == '"':
            quoted = True
        elif char == "{":
            depth += 1
        elif char == "}":
            depth -= 1
            if depth == 0:
                return json.loads(re.sub(r",\s*([}\]])", r"\1", text[start:i + 1]))
    raise AssertionError(f"Unclosed Godot dictionary {constant}")


class Tower:
    def __init__(self, tid, x):
        self.id, self.x = tid, x


class World:
    def __init__(self):
        self.t = 0.0
        self.enemy_base_hp = 100.0
        self.route_end = 18.0
        self.enemies = []
        self.towers = [Tower(1, 1.0), Tower(2, 6.0)]
        self.enemy_v3_zones = []
        self.enemy_v3_portals = []
        self.enemy_v3_zone_seq = 0
        self.enemy_tower_status = {}

    def alive(self):
        return [e for e in self.enemies if e.alive and not e.leaked]

    def relocate_enemy(self, enemy, destination):
        enemy.x = destination


class EnemiesV3Tests(unittest.TestCase):
    def test_godot_default_kind_stats_and_behaviour_parity(self):
        rows = godot_dictionary("scripts/enemy.gd", "DEFAULT_TYPES")
        self.assertEqual(set(rows), set(enemy_v3.KIND_STATS))
        for kind, row in enemy_v3.KIND_STATS.items():
            for key, value in row.items():
                self.assertEqual(rows[kind][key], value, f"{kind}.{key}")

    def test_godot_threat_value_parity(self):
        self.assertEqual(godot_dictionary("scripts/camp_threat.gd", "THREAT_VALUES"), camp_threat.THREAT_VALUES)

    def test_live_mechanics_retains_authored_v3_stats(self):
        from resolver import SPEC
        for kind, row in enemy_v3.KIND_STATS.items():
            actual = copy.deepcopy(row)
            actual.update(SPEC.get("enemies", {}).get(kind, {}))
            for key in ("hp", "speed", "armor", "support", "on_death_children", "summon", "on_death_zone",
                        "tower_aura", "tower_pulse", "on_first_hit", "on_death_portal"):
                if key in row and not (kind == "boss" and key == "armor"):
                    self.assertEqual(actual[key], row[key], f"live {kind}.{key}")
            stones = SPEC.get("economy", {}).get("stones_per_kill", {}).get(kind, actual["stones"])
            self.assertEqual(stones, row["stones"], kind)
        self.assertFalse(SPEC["enemies"]["mage"].get("aura"))

    def assert_structure_close(self, actual, expected, path=""):
        if isinstance(expected, dict):
            self.assertEqual(set(actual), set(expected), path)
            for key in expected:
                self.assert_structure_close(actual[key], expected[key], path + "." + str(key))
        elif isinstance(expected, list):
            self.assertEqual(len(actual), len(expected), path)
            for index, (got, want) in enumerate(zip(actual, expected)):
                self.assert_structure_close(got, want, path + f"[{index}]")
        elif isinstance(expected, (int, float)) and not isinstance(expected, bool):
            self.assertAlmostEqual(actual, expected, places=7, msg=path)
        else:
            self.assertEqual(actual, expected, path)

    def test_godot_runtime_fixture_stats_behaviours_and_director_parity(self):
        from enemy_scaling import scaled_stats
        fixture_path = ROOT / "tests/artifacts/enemies-v3-parity.json"
        if not fixture_path.is_file():
            self.skipTest("Godot Enemies V3 parity fixture absent; run final Godot V3 checks first")
        fixture = json.loads(fixture_path.read_text())
        self.assertTrue(fixture["cases"])
        self.assertTrue(fixture["director"])
        self.assertEqual(camp_threat._threat_values(fixture["spec"]), fixture["power"])
        for case in fixture["cases"]:
            kind = case["kind"]
            row = fixture["types"][kind]
            actual = scaled_stats(row, case["hp_base"], fixture["spec"], case["wave"], case["map_index"])
            self.assert_structure_close(actual, case["stats"], kind)
            actor = Enemy(0, 0., 1., 1.)
            enemy_v3.apply_kind(actor, kind, case["hp_base"], fixture["spec"], case["wave"], case["map_index"])
            for attr, key in (("max_hp", "hp"), ("base_speed", "speed"), ("armor", "armor"),
                              ("control_resist", "control_resist"), ("shield", "shield"), ("support", "support"), ("aura", "aura")):
                self.assert_structure_close(getattr(actor, attr), case["stats"][key], kind + "." + attr)
            for key in ("on_death_children", "summon", "on_death_zone", "tower_aura", "tower_pulse", "on_first_hit", "on_death_portal"):
                self.assertEqual(actor.behavior.get(key), case["stats"].get(key), kind + "." + key)
        for case in fixture["director"]:
            result = camp_threat.director_wave(case["camp"], case["attack"], case["wave"], case["seed"],
                fixture["spec"], fixture["rules"], case["biome"], case.get("previous_s_kinds", []))
            self.assert_structure_close(result, case["result"], "director")

    def test_behaviour_scaling_uses_authored_curves_without_mutation(self):
        actor = Enemy(0, 0., 1., 1.)
        cfg = {"waves": {"per_type_scaling": True}, "enemies": {"piper": {
            "scaling": {"tower_aura": {"value": {"camp": .2, "cap": .5}}}}}}
        enemy_v3.apply_kind(actor, "piper", 100, cfg, wave=11)
        self.assertAlmostEqual(actor.behavior["tower_aura"]["value"], .35)
        self.assertEqual(enemy_v3.KIND_STATS["piper"]["tower_aura"]["value"], .25)

    def test_real_poison_delivery_suppresses_lingering_regeneration(self):
        import enemy_support
        world = CombatWorld([], hp=1000, enemy_kinds=["normal"])
        ally = world.enemies[0]
        world.hit("poison3", ally)
        self.assertTrue(ally.has("poison"))
        suppression = enemy_support.heal_suppression(ally)
        self.assertGreater(suppression, 0.)
        ally.hp = 500.
        ally.st[("blessed", "source")] = {"left": .5, "hp_regen": .02}
        enemy_v3.regenerate(ally, .25)
        self.assertAlmostEqual(ally.hp, 500. + ally.max_hp * .02 * .25 * (1. - suppression))

    def test_kind_instances_do_not_share_mutable_config(self):
        world = World()
        first = enemy_v3.spawn(world, "support", 0)
        second = enemy_v3.spawn(world, "support", 0)
        first.support["armor_up"] = .9
        self.assertEqual(second.support["armor_up"], .08)
        self.assertEqual(enemy_v3.KIND_STATS["support"]["support"]["armor_up"], .08)

    def test_kind_stats_shield_and_scaling(self):
        from enemy_scaling import scaled_stats
        from resolver import SPEC
        world = CombatWorld([], hp=100, enemy_kinds=["shielded", "necromancer"], wave=12, map_index=2)
        for actor in world.enemies:
            row = copy.deepcopy(enemy_v3.KIND_STATS[actor.kind])
            row.update(SPEC["enemies"][actor.kind])
            expected = scaled_stats(row, 100, SPEC, 12, 2)
            for attr, key in (("max_hp", "hp"), ("base_speed", "speed"), ("armor", "armor"),
                              ("control_resist", "control_resist"), ("max_shield", "shield")):
                self.assertEqual(getattr(actor, attr), expected[key], f"{actor.kind}.{key}")

    def test_split_counts_generations_parent_stats_and_route(self):
        world = World()
        root = enemy_v3.spawn(world, "splitter", 2)
        root.route_id = 7
        root.alive = False
        enemy_v3.on_death(world, root)
        mudlings = [e for e in world.enemies if e.kind == "mudling"]
        self.assertEqual(len(mudlings), 2)
        for child in mudlings:
            self.assertEqual((child.generation, child.route_id, child.stones), (1, 7, 0))
            self.assertAlmostEqual(child.max_hp, 72)
            self.assertAlmostEqual(child.base_speed, .9 * 1.15)
            child.alive = False
            enemy_v3.on_death(world, child)
        mudlets = [e for e in world.enemies if e.kind == "mudlet"]
        self.assertEqual(len(mudlets), 4)
        for child in mudlets:
            self.assertEqual((child.generation, child.route_id, child.stones), (2, 7, 0))
            self.assertAlmostEqual(child.max_hp, 14.4)
            self.assertAlmostEqual(child.base_speed, .9 * 1.15 * 1.3)
            enemy_v3.on_death(world, child)
        self.assertEqual(len(world.enemies), 7)
        enemy_v3.on_death(world, root)
        self.assertEqual(len(world.enemies), 7)  # death callback is idempotent

    def test_children_are_generic_and_ids_remain_unique(self):
        world = World()
        root = enemy_v3.spawn(world, "normal", 2)
        root.id = 500
        root.behavior["on_death_children"] = {"kind": "fast", "count": 1, "hp_mult": .3, "speed_mult": 1.6}
        enemy_v3.on_death(world, root)
        child = world.enemies[-1]
        self.assertEqual((child.kind, child.id, child.generation), ("fast", 501, 1))
        self.assertAlmostEqual(child.max_hp, root.max_hp * .3)
        self.assertAlmostEqual(child.base_speed, root.base_speed * 1.6)

    def test_support_aura_strongest_linger_and_self_boss_recipients(self):
        world = World()
        first = enemy_v3.spawn(world, "support", 0)
        second = enemy_v3.spawn(world, "support", 1)
        ally = enemy_v3.spawn(world, "boss", 1)
        ally.hp = 100
        enemy_v3.step(world, .1)
        enemy_v3.regenerate(ally, .1)
        self.assertAlmostEqual(ally.hp, 102.4)  # max HP 1200 * .02 * .1, never doubled
        self.assertAlmostEqual(ally.strongest_status_value("armor_up"), .08)
        self.assertTrue(first.has("blessed"))
        second.support["armor_up"] = .2
        enemy_v3.step(world, .1)
        self.assertAlmostEqual(ally.strongest_status_value("armor_up"), .2)
        second.x = 10
        ticker = CombatWorld([])
        ticker.tick_statuses(ally, .3)
        self.assertAlmostEqual(ally.strongest_status_value("armor_up"), .2)
        enemy_v3.step(world, .1)
        ticker.tick_statuses(ally, .31)
        self.assertAlmostEqual(ally.strongest_status_value("armor_up"), .08)
        first.alive = False
        before = ally.hp
        ticker.tick_statuses(ally, .29)
        self.assertGreater(ally.hp, before)  # regen continues for remaining linger
        ticker.tick_statuses(ally, .01)
        self.assertFalse(ally.has("blessed"))

    def test_support_regen_suppression_and_marching_status(self):
        world = World()
        nurse = enemy_v3.spawn(world, "support", 0)
        drummer = enemy_v3.spawn(world, "mage", 0)
        ally = enemy_v3.spawn(world, "normal", 2)
        ally.hp = 50
        ally.st["poison|x"] = {"left": 2, "op": {"params": {"heal_supp": .5}}}
        enemy_v3.step(world, .5)
        enemy_v3.regenerate(ally, .5)
        self.assertAlmostEqual(ally.hp, 50.5)
        self.assertAlmostEqual(ally.strongest_status_value("speed_up"), .15)
        self.assertAlmostEqual(ally.effective_control_resist(), .1)
        ally.x = 2.001
        before = ally.hp
        enemy_v3.step(world, .1)
        self.assertEqual(ally.hp, before)  # refresh itself never heals
        self.assertTrue(nurse.has("marching"))
        self.assertTrue(drummer.has("blessed"))

    def test_summon_pause_cadence_route_and_no_stones(self):
        world = CombatWorld([], hp=100, enemy_kinds=["necromancer"])
        caster = world.enemies[0]
        caster.route_id, caster.x = 4, 17.9
        caster.v3_state["summon_next_at"] = 6.
        world.t = 6.
        enemy_v3.step(world, .1)
        self.assertEqual(caster.v3_state["summon_cast_until"], 7.)
        self.assertEqual(world.cur_speed(caster), 0.)
        world.t = 7.
        enemy_v3.step(world, .1)
        rattles = [e for e in world.enemies if e.kind == "rattle"]
        self.assertEqual(len(rattles), 2)
        self.assertTrue(all(e.x == 17.99 and e.route_id == 4 and e.stones == 0 for e in rattles))
        self.assertGreater(world.cur_speed(caster), 0.)
        world.t = 12.
        enemy_v3.step(world, .1)
        self.assertEqual(caster.v3_state["summon_cast_until"], 13.)
        self.assertEqual(len(rattles), 2)
        world.t = 13.
        enemy_v3.step(world, .1)
        self.assertEqual(len([e for e in world.enemies if e.kind == "rattle"]), 4)

    def test_summon_respects_control_and_dead_caster(self):
        world = World()
        caster = enemy_v3.spawn(world, "necromancer", 1)
        caster.v3_state["summon_next_at"] = 0.
        caster.frozen_until = 1.
        enemy_v3.step(world, .1)
        self.assertNotIn("summon_cast_until", caster.v3_state)
        world.t = 1.
        enemy_v3.step(world, .1)
        caster.stun_until = 2.
        enemy_v3.step(world, .5)
        self.assertEqual(caster.v3_state["summon_cast_until"], 2.5)
        caster.alive = False
        world.t = 3.
        enemy_v3.step(world, .1)
        self.assertEqual(len(world.enemies), 1)

    def test_first_damage_triggers_haste_once(self):
        world = CombatWorld([], hp=100, enemy_kinds=["armadillo"])
        actor = world.enemies[0]
        ctx = Ctx(0, {"left": 10}, tower=0)
        world.deal(actor, 0., "physical", ctx)
        self.assertFalse(actor.first_hit_used)
        base_speed = world.cur_speed(actor)
        world.deal(actor, 1., "physical", ctx)
        self.assertAlmostEqual(world.cur_speed(actor), base_speed * 1.8)
        world.tick_statuses(actor, 2.)
        world.deal(actor, 1., "physical", ctx)
        self.assertEqual(actor.st[("haste", "first_hit")]["left"], 1.)
        world.tick_statuses(actor, 1.)
        world.deal(actor, 1., "physical", ctx)
        self.assertAlmostEqual(world.cur_speed(actor), base_speed)

    def test_oil_zone_inside_outside_strongest_and_expiry(self):
        world = World()
        oiler = enemy_v3.spawn(world, "oiler", 2)
        enemy_v3.on_death(world, oiler)
        ally = enemy_v3.spawn(world, "normal", 3.5)
        enemy_v3.step(world, .1)
        self.assertAlmostEqual(ally.strongest_status_value("speed_up"), .35)
        ally.x = 3.501
        enemy_v3.step(world, .1)
        self.assertEqual(ally.strongest_status_value("speed_up"), 0.)
        ally.x = 2
        ally.st[("haste", "first_hit")] = {"left": 3, "speed_up": .8}
        enemy_v3.step(world, .1)
        self.assertAlmostEqual(ally.strongest_status_value("speed_up"), .8)
        enemy_v3.step(world, 4.)
        self.assertEqual(world.enemy_v3_zones, [])
        self.assertFalse(any(k[1].startswith("zone_") for k in ally.st))

    def test_tower_slow_range_strongest_and_stop_charge(self):
        world = CombatWorld(["fire1"], enemy_kinds=["piper", "clockwright"], tower_xs=[1.])
        piper, clock = world.enemies
        piper.x, clock.x = 1., 1.
        enemy_v3.step(world, .1)
        self.assertEqual(world.tower_speed(0), .75)
        piper.x = 3.001
        enemy_v3.step(world, .1)
        self.assertEqual(world.tower_speed(0), 1.)
        clock.v3_state["tower_pulse_next_at"] = 0.
        enemy_v3.step(world, .1)
        timer = world.towers[0].timer
        world.towers[0].update(.2)
        self.assertEqual(world.towers[0].timer, timer)
        world.t = 1.21
        world.towers[0].update(.1)
        self.assertLess(world.towers[0].timer, timer)

    def test_portal_once_per_portal_route_expiry_and_cap(self):
        world = World()
        owner = enemy_v3.spawn(world, "portal", 2)
        enemy_v3.on_death(world, owner)
        walker = enemy_v3.spawn(world, "normal", 1.5)
        walker.route_id = 1
        walker.x = 2.2
        enemy_v3.after_move(world, walker, 1.5)
        self.assertEqual(walker.x, 2.2)
        walker.route_id = 0
        enemy_v3.after_move(world, walker, 1.5)
        self.assertEqual(walker.x, 6.)
        walker.x = 2.2
        enemy_v3.after_move(world, walker, 1.5)
        self.assertEqual(walker.x, 2.2)
        owner = enemy_v3.spawn(world, "portal", 17.)
        enemy_v3.on_death(world, owner)
        self.assertEqual(world.enemy_v3_portals[-1]["out"], 17.99)
        enemy_v3.step(world, 5.1)
        self.assertEqual(world.enemy_v3_portals, [])

    def test_portal_walking_stops_at_nearest_entry(self):
        world = CombatWorld([], count=1)
        walker = world.enemies[0]
        walker.x = 1.5
        owner = enemy_v3.spawn(world, "portal", 2.)
        enemy_v3.on_death(world, owner)
        self.assertEqual(enemy_v3.walking_distance(world, walker, 10.), .5)
        world.move(walker, 10., forced=False)
        self.assertEqual(walker.x, 6.)
        self.assertAlmostEqual(walker.natural_forward, .5)
        self.assertFalse(walker.leaked)

    def test_portal_relocation_skips_bleed_credit_and_intermediate_fields(self):
        world = CombatWorld([], count=1)
        walker = world.enemies[0]
        walker.x = 2.1
        walker.st[("bleed", "sentinel")] = {"left": 10}  # relocation must never read bleed payload
        owner = enemy_v3.spawn(world, "portal", 2)
        enemy_v3.on_death(world, owner)
        near = Field(2., .5, 10, [], [], 0, "test", 0)
        middle = Field(4., .5, 10, [], [], 0, "test", 0)
        far = Field(6., .5, 10, [], [], 0, "test", 0)
        for f in (near, middle, far):
            world.add_field(f, "test")
        hp, credit = walker.hp, walker.rewind_credit
        world.field_events.clear()
        enemy_v3.after_move(world, walker, 1.9)
        self.assertEqual(walker.x, 6.)
        self.assertEqual((walker.hp, walker.rewind_credit, walker.natural_forward), (hp, credit, 0.))
        self.assertEqual(world.stats["bleed_forced"], 0.)
        self.assertNotIn(walker.id, near.members)
        self.assertNotIn(walker.id, middle.members)
        self.assertIn(walker.id, far.members)
        self.assertFalse(walker.leaked)

    def test_director_actual_power_distinct_s_limits_and_all_compositions(self):
        data = camp_threat.KIND_RULES
        for biome, s_limit in ((1, 1), (2, 2)):
            for composition in data["compositions"]:
                for seed in range(1, 31):
                    row = camp_threat.director_wave({"id": 2, "composition": composition},
                        {"total": 50., "regular": 50., "champion": {}, "index": 2},
                        12 if biome == 1 else 20, seed, {}, data, biome)
                    self.assertLessEqual(row["s_count"], s_limit)
                    actual_sa = sum(camp_threat.THREAT_VALUES[k] for k in row["troops"] if data["kind_tiers"].get(k) in ("S", "A"))
                    self.assertAlmostEqual(row["sa_power"], actual_sa)
                    self.assertLessEqual(actual_sa, row["threat"] * .35 + 1e-7)
                    self.assertGreaterEqual(row["threat"], row["min_budget"])
                    self.assertLessEqual(row["threat"], row["max_budget"])
                    self.assertAlmostEqual(row["threat"], camp_threat.threat_of_army(row["troops"]))

    def test_director_wave_wide_s_kinds_and_first_biome(self):
        data = copy.deepcopy(camp_threat.KIND_RULES)
        data["compositions"]["probe"] = {"weights": {"normal": 1, "support": 99, "portal": 99, "necromancer": 99},
                                           "caps": {"support": 5, "portal": 5, "necromancer": 5}}
        for biome, prior in ((1, ["portal"]), (2, ["portal", "support"])):
            for seed in range(1, 20):
                row = camp_threat.director_wave({"id": 1, "composition": "probe"},
                    {"total": 100., "regular": 100., "champion": {}, "index": 1}, 20, seed, {}, data, biome, prior)
                self.assertTrue(set(row["s_kinds"]).issubset(prior))
                if biome == 1:
                    self.assertNotIn("necromancer", row["troops"])

    def test_director_spec_power_override_champion_escorts_and_distinct_counts(self):
        data = copy.deepcopy(camp_threat.KIND_RULES)
        data["compositions"]["probe"] = {"weights": {"normal": 1}, "caps": {"shielded": 3, "support": 3},
                                           "minimum": {"shielded": 3, "support": 2}}
        spec = {"waves": {"threat_values": {"normal": 1.2}}}
        row = camp_threat.director_wave({"id": 2, "composition": "probe"},
            {"total": 60., "regular": 40., "champion": {"escorts": ["shielded"]}, "index": 5},
            30, 10, spec, data, 2)
        self.assertEqual(row["special_counts"]["shielded"], 3)
        self.assertEqual(row["special_counts"]["support"], 2)
        self.assertEqual(row["s_count"], 1)  # two Agnes, one distinct S kind
        expected = sum(20. if k == "boss" else 1.2 if k == "normal" else camp_threat.THREAT_VALUES[k] for k in row["troops"])
        self.assertAlmostEqual(row["threat"], expected)
        self.assertLessEqual(row["sa_power"], row["threat"] * .35 + 1e-9)
        self.assertEqual(row["troops"][row["troops"].index("boss") - 1], "shielded")


if __name__ == "__main__":
    unittest.main()
