"""Hydrostatic Head contracts in the Python reference combat engine."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "rules" / "python"))
import sim


class HydrostaticHeadTests(unittest.TestCase):
    def test_g3_head_ramp_amplification_douse_and_expiry(self):
        world = sim.World([])
        enemy = sim.Enemy(0, 6.0, 5000.0, 5000.0, armor=0.0, base_speed=0.0)
        world.enemies = [enemy]
        world.hit("water3", enemy)
        self.assertEqual(enemy.wet_head, 1)
        for _ in range(25):
            world.tick_statuses(enemy, 0.1)
        self.assertEqual(enemy.wet_head, 5)
        before = enemy.hp
        world.hit("water3", enemy)
        self.assertAlmostEqual(before - enemy.hp, 28.0 * 1.25)
        world.hit("fire2", enemy)
        self.assertFalse(enemy.has("wet"))
        self.assertEqual(world.stats["water.head_douse_reset"], 1)
        world.hit("water3", enemy)
        self.assertEqual(enemy.wet_head, 1)
        world.tick_statuses(enemy, 4.0)
        self.assertFalse(enemy.has("wet"))

    def test_weak_wet_and_overlapping_sources_share_one_clock(self):
        world = sim.World([])
        enemy = sim.Enemy(0, 6.0, 5000, 5000, armor=0)
        world.enemies = [enemy]
        world.hit("water2", enemy)
        world.tick_statuses(enemy, 1.75)
        self.assertEqual(enemy.wet_head, 4)
        world.hit("water3", enemy)
        world.tick_statuses(enemy, 1.26)
        self.assertEqual(len(enemy.get("wet")), 1)
        self.assertEqual(enemy.wet_head, 5)
        world.hit("fire2", enemy)
        self.assertEqual(enemy.wet_head, 0)

    def _check_decompression(self, grade, per_head):
        world = sim.World([])
        offsets = (0.0, 0.69, 0.60, 0.50, 0.55, 0.75, 1.19, 1.21, 0.30, 0.40)
        world.enemies = [
            sim.Enemy(i, 8.0 + i, 5000.0, 5000.0, armor=0.0, base_speed=0.0, control_resist=1.0)
            for i in range(len(offsets))
        ]
        source, wet, capped, plain, expired, dry, edge, outside, leaked, dead = world.enemies
        for enemy in (source, wet, capped, expired):
            world.hit(f"water{grade}", enemy)
        world.hit("water2", plain)
        for enemy, offset in zip(world.enemies, offsets):
            enemy.x = offset
            enemy.hp = 5000.0
        leaked.leaked = True
        dead.alive = False
        neighbor_wet = wet.get("wet")[0]
        source.wet_head = 4
        wet.wet_head = 2
        capped.wet_head = 5
        expired_wet = expired.get("wet")[0]
        expired_wet["left"] = 0.0
        neighbor_left = neighbor_wet["left"]
        ctx = sim.Ctx(tower=-100, direct_hit=True)
        ops = [o for o in sim.compile_recipe(f"water{grade}").ops
               if o.family in ("Damage", "HeadReader", "Decompression")]
        base = sim.SPEC["runes"]["water"]["grades"][str(grade)]["hit"]

        world.run_event(ops, source, source.x, ctx)
        self.assertAlmostEqual(5000.0 - source.hp, base * (1.0 + 4.0 * per_head))
        self.assertEqual(world.stats.get("water.decompression", 0), 0)
        self.assertEqual(wet.hp, 5000.0)

        source.hp = 5000.0
        source.wet_head = 5
        world.run_event(ops, source, source.x, ctx)
        direct = base * (1.0 + 5.0 * per_head) * 1.35
        splash = direct * 0.35
        self.assertAlmostEqual(5000.0 - source.hp, direct)
        self.assertEqual(source.wet_head, 5)
        self.assertEqual(world.stats["water.decompression"], 1)
        self.assertAlmostEqual(5000.0 - capped.hp, splash)
        self.assertAlmostEqual(5000.0 - wet.hp, splash)
        self.assertAlmostEqual(5000.0 - plain.hp, splash)
        self.assertEqual(plain.wet_head, 2 if grade == 5 else 1)
        self.assertAlmostEqual(5000.0 - expired.hp, splash)
        self.assertEqual((expired.wet_head, expired_wet["left"]), (1, 0.0))
        for enemy in (dry, edge):
            self.assertAlmostEqual(5000.0 - enemy.hp, splash if grade == 5 else 0.0)
            self.assertFalse(enemy.has("wet"))
        for enemy in (outside, leaked, dead):
            self.assertEqual(enemy.hp, 5000.0)
        self.assertEqual(wet.wet_head, 3 if grade == 5 else 2)
        self.assertEqual(capped.wet_head, 5)
        self.assertEqual(neighbor_wet["left"], neighbor_left)
        self.assertEqual(world.stats.get("water.pressure_wave_spread", 0), 2 * int(grade == 5))

    def test_g4_decompression(self):
        self._check_decompression(4, 0.06)

    def test_g5_pressure_wave(self):
        self._check_decompression(5, 0.07)

    def test_donors_highest_rate_takes_priority_and_non_direct_never_reads(self):
        world = sim.World([])
        enemy = sim.Enemy(0, 0, 5000, 5000, armor=0)
        world.enemies = [enemy]
        recipe = "wind1{wind_hit:[water3:hydrostatic_head,water5:hydrostatic_head]}"
        world.hit(recipe, enemy)
        self.assertFalse(enemy.has("wet"))
        self.assertEqual(enemy.wet_head, 0)
        world.hit("water2", enemy)
        world.tick_statuses(enemy, 2.0)
        self.assertEqual(enemy.wet_head, 5)
        ops = sim.compile_recipe(recipe).ops
        base = next(o.params["amount"] for o in ops if o.family == "Damage")
        for flags, factor in ((dict(direct_hit=True), 1.35), ({}, 1.0),
                              (dict(direct_hit=True, is_dot=True), 1.0),
                              (dict(direct_hit=True, mini_attack=True), 1.0),
                              (dict(direct_hit=True, non_decompressive=True), 1.0)):
            before = enemy.hp
            world.run_event(ops, enemy, enemy.x, sim.Ctx(**flags))
            self.assertAlmostEqual(before - enemy.hp, base * factor)

    def test_burst_delivery_and_three_level_nested_no_loop(self):
        world = sim.World([])
        target, near, far = world.enemies = [
            sim.Enemy(index, x, 5000, 5000, armor=0) for index, x in enumerate((0, 0.5, 1.0))]
        for enemy in world.enemies:
            world.hit("water2", enemy)
            world.tick_statuses(enemy, 2.0)
            enemy.hp = enemy.max_hp
        recipe = ("wind1{wind_hit:[water4:decompression{decompression:[ice2:chill,"
                  "water5:pressure_wave{pressure_wave:[ice2:chill]}]},water5:pressure_wave]}")
        world.hit(recipe, target)
        hit = sim.SPEC["runes"]["wind"]["grades"]["1"]["hit"] * 1.35
        self.assertAlmostEqual(5000 - target.hp, hit)
        self.assertAlmostEqual(5000 - near.hp, hit * 0.35)
        self.assertAlmostEqual(5000 - far.hp, hit * 0.35)
        self.assertTrue(near.has("slow"))
        self.assertFalse(far.has("slow"))
        self.assertEqual(world.stats["water.decompression"], 1)
        self.assertAlmostEqual(world.stats["by_element"].get("wind"), hit * 1.7)
        child = world.child_ctx(sim.Ctx(non_decompressive=True), 2, 1.0)
        self.assertTrue(child.non_decompressive)

    def test_composite_direct_damage_decompresses_once(self):
        world = sim.World([])
        a, b = world.enemies = [sim.Enemy(i, x, 5000, 5000, armor=0) for i, x in enumerate((0, 0.4))]
        world.hit("water2", a)
        world.tick_statuses(a, 2.0)
        compiled = sim.compile_recipe("wind1{wind_hit:[water4:decompression,water5:pressure_wave]}")
        damage = next(op for op in compiled.ops if op.family == "Damage")
        before = a.hp
        world.run_event(compiled.ops + [damage], a, a.x, sim.Ctx(direct_hit=True))
        self.assertEqual(world.stats["water.decompression"], 1)
        self.assertAlmostEqual(before - a.hp, float(damage.params["amount"]) * 2.35)
        self.assertAlmostEqual(b.max_hp - b.hp, float(damage.params["amount"]) * 1.35 * 0.35)

    def test_donor_carried_on_attacker_root_event(self):
        world = sim.World([])
        enemy = sim.Enemy(0, 0, 5000, 5000, armor=0)
        world.enemies = [enemy]
        world.hit("water2", enemy)
        world.tick_statuses(enemy, 2.0)
        program = sim.compile_recipe("wind1{wind_hit:[water5:hydrostatic_head]}")
        hit, carried = program.ops
        before = enemy.hp
        world.run_event([hit], enemy, enemy.x, sim.Ctx(direct_hit=True, carried=[carried]))
        self.assertAlmostEqual(before - enemy.hp, hit.params["amount"] * 1.35)

    def test_legacy_recipe_alias_keeps_all_children(self):
        program = sim.compile_recipe("water5{push:[blood1:bleed],wave:[ice2:chill],"
                                     "backflow:[water4:backflow],hydrostatic_head:[wind2:confluence]}")
        self.assertEqual(program.root.size(), 5)
        self.assertEqual(set(program.root.grafts), {"hydrostatic_head", "decompression", "pressure_wave"})
        self.assertEqual(program.root.grafts["decompression"][0].pick, "decompression")


if __name__ == "__main__":
    unittest.main()
