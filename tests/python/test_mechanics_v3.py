"""Focused event-local regressions for the mechanics-v3 runtime contract."""
from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "rules" / "python"))
import resolver
import sim
import legacy_water


def find_op(ops, *, family=None, status=None, element=None, predicate=None):
    for op in resolver._walk(ops):
        p = op.params
        if family is not None and op.family != family:
            continue
        if status is not None and p.get("status") != status:
            continue
        if element is not None and p.get("element") != element:
            continue
        if predicate is not None and not predicate(op):
            continue
        return op
    raise AssertionError(f"missing op family={family} status={status} element={element}")


def target(world, *, hp=1_000_000.0, x=0.0):
    e = world.enemies[0]
    e.x = x
    e.hp = e.max_hp = hp
    e.alive = True
    e.leaked = False
    return e


def prime_cold(e, op):
    e.st[f"cold|{op.uid}"] = {
        "op": op,
        "stacks": int(op.params["threshold"]) - 1,
        "left": 4.0,
    }


class MechanicsV3Tests(unittest.TestCase):
    def test_c23_lethal_chain_hit_includes_nested_cold_once(self):
        recipe = "ice5{ice_shards:[electric3{chain:[ice3]}]}"
        world = sim.World([recipe], count=2)
        compiled = resolver.compile_recipe(recipe)
        chain = find_op(compiled.ops, family="ChainTransfer")
        cold = find_op(chain.slots["jump"], family="ApplyStatus", status="cold")
        shard_owner = find_op(compiled.ops, family="ApplyStatus", status="cold")
        carry = [op for op in shard_owner.slots["shards"] if op.family in resolver.PAYLOAD]
        origin, victim = world.enemies
        origin.x, origin.hp = 0.0, 1000000.0
        victim.x, victim.hp, victim.armor = 0.4, 1.0, 0.0
        prime_cold(victim, cold)
        ctx = world.towers[0].root_ctx()
        world.propagate(chain, carry, origin, origin.x, ctx)
        self.assertFalse(victim.alive)
        self.assertGreater(victim.frozen_until, world.t)
        self.assertEqual(world.stats["statuses"]["cold"], 1)
        self.assertEqual(world.stats["applications"], 1, "pre-phase and carried damage share one target application")
        self.assertEqual(ctx.budget["left"], sim.UNLIMITED - 1)

    def test_c31_lethal_hit_freezes_and_resolves_mana_once(self):
        compiled = resolver.compile_recipe("ice5{freeze:[mana1]}")
        cold = find_op(compiled.ops, family="ApplyStatus", status="cold")
        mana = find_op(compiled.ops, family="ManaSiphon")
        self.assertEqual(cold.params.get("event_phase"), "pre_damage")
        world = sim.World(["ice5{freeze:[mana1]}"], hp=1.0, count=1)
        e = target(world, hp=1.0)
        prime_cold(e, cold)
        world.run_event(compiled.ops, e, e.x, world.towers[0].root_ctx())
        self.assertFalse(e.alive)
        self.assertGreater(e.frozen_until, world.t)
        self.assertEqual(world.stats["statuses"]["cold"], 1)
        self.assertGreater(world.stats["mana_siphon"], 0.0, f"{mana.uid}: {world.stats}")
        self.assertEqual(world.stats["applications"], 2, "one root payload and one freeze reward")

    def test_c40_lethal_burn_tick_applies_cold_before_damage(self):
        recipe = "fire3{burn:[ice3]}"
        compiled = resolver.compile_recipe(recipe)
        burn = find_op(compiled.ops, family="ApplyStatus", status="burn")
        cold = find_op(burn.slots["tick"], family="ApplyStatus", status="cold")
        self.assertEqual(cold.params.get("event_phase"), "pre_tick_damage")
        world = sim.World([recipe], hp=1.0, count=1)
        e = target(world, hp=1.0)
        world.apply_status(e, burn, world.towers[0].root_ctx())
        prime_cold(e, cold)
        world.tick_statuses(e, 1.0)
        self.assertFalse(e.alive)
        self.assertGreater(e.frozen_until, world.t)
        self.assertEqual(world.stats["phase.pre_tick_damage"], 1)
        self.assertEqual(world.stats["statuses"]["cold"], 1)

    def test_c19_first_push_applies_bleed_before_forced_motion(self):
        recipe = "water3{push:[blood3]}"
        compiled = legacy_water.compile_recipe(recipe)
        push = find_op(compiled.ops, family="ForceMove")
        world = sim.World([recipe], count=1)
        e = target(world, hp=1_000_000.0, x=8.0)
        world.run_event([push], e, e.x, world.towers[0].root_ctx())
        self.assertEqual(world.stats["push.with_bleed"], 1)
        self.assertEqual(world.stats["push.without_bleed"], 0)
        self.assertGreater(world.stats["phase.before_force_move"], 0)
        self.assertGreater(world.stats["bleed_forced"], 0.0)

    def test_c41_native_wet_and_grafted_prime_have_separate_multipliers(self):
        recipe = "electric5{electric_hit:[water2:wet]}"
        compiled = resolver.compile_recipe(recipe)
        prime = find_op(compiled.ops, family="ApplyStatus", status="prime")
        wet = find_op(resolver.compile_recipe("water2").ops, family="ApplyStatus", status="wet")
        electric = find_op(compiled.ops, family="Damage", element="electric")
        self.assertEqual(prime.params.get("event_phase"), "status")
        dry_world = sim.World([recipe], count=1)
        wet_world = sim.World([recipe], count=1)
        dry_enemy, wet_enemy = target(dry_world), target(wet_world)
        lead = [op for op in compiled.ops if op in (electric, prime)]
        dry_world.run_event(lead, dry_enemy, dry_enemy.x, dry_world.towers[0].root_ctx())
        dry = dry_world.stats["damage_capped"]
        self.assertTrue(dry_enemy.has("prime"))
        self.assertFalse(dry_enemy.has("wet"))
        dry_world.t += 0.05                   # the next attack (2026-11-24: a prime is never consumed in its own instant)
        dry_world.run_event(lead, dry_enemy, dry_enemy.x, dry_world.towers[0].root_ctx())
        self.assertAlmostEqual((dry_world.stats["damage_capped"] - dry) / dry, 1 + prime.params["prime_bonus"])
        wet_world.run_event([wet, electric], wet_enemy, wet_enemy.x, wet_world.towers[0].root_ctx())
        amplified = wet_world.stats["damage_capped"]
        expected = sim.INTER["wet_conducts"]["effect"]["damage_mult"]
        self.assertAlmostEqual(amplified / dry, expected, places=6)

    def test_shred_is_not_promoted_to_pre_damage(self):
        shred = find_op(resolver.compile_recipe("stone3").ops, family="ApplyStatus", status="shred")
        self.assertNotEqual(shred.params.get("event_phase"), "pre_damage")

    def test_c17_birth_with_nearby_target_delivers_immediately_once(self):
        recipe = "hive3{brood:[ice3]}"
        world = sim.World([recipe], count=1)
        enemy = target(world)
        hive = find_op(world.towers[0].c.ops, family="SummonHive")
        pending = world.birth_pending(hive, enemy.x, world.towers[0].root_ctx("birth"))
        self.assertFalse(pending)
        self.assertEqual(world.stats["birth.delivered_at_birth"], 1)
        self.assertEqual(world.stats["statuses"]["cold"], 1)
        unit = {"pending_birth": pending}
        world.first_contact(unit, enemy, world.towers[0].root_ctx("birth"))
        self.assertEqual(world.stats["statuses"]["cold"], 1)

    def test_c17_birth_pending_waits_for_first_valid_contact_once(self):
        recipe = "hive3{brood:[ice3]}"
        compiled = resolver.compile_recipe(recipe)
        hive = find_op(compiled.ops, family="SummonHive")
        world = sim.World([recipe], count=1)
        ops = world.birth_pending(hive, -1000.0, world.towers[0].root_ctx("birth"))
        self.assertTrue(ops)
        unit = {"pending_birth": ops}
        world.first_contact(unit, None, world.towers[0].root_ctx("birth"))
        self.assertTrue(unit["pending_birth"])
        e = target(world)
        world.first_contact(unit, e, world.towers[0].root_ctx("birth"))
        world.first_contact(unit, e, world.towers[0].root_ctx("birth"))
        self.assertFalse(unit["pending_birth"])
        self.assertEqual(world.stats["birth.delivered_first_contact"], 1)
        self.assertEqual(world.stats["statuses"]["cold"], 1)

    def test_abandoned_birth_payload_drops_for_dead_native_and_expired_mini(self):
        # Native Hive birth payload is separately exercised through C17; model death is explicit here.
        hive_recipe = "hive3{brood:[ice3]}"
        hive = find_op(resolver.compile_recipe(hive_recipe).ops, family="SummonHive")
        world = sim.World([hive_recipe], count=1)
        pending = world.birth_pending(hive, -1000.0, world.towers[0].root_ctx("birth"))
        dead_native = {"pending_birth": pending, "alive": False}
        e = target(world)
        world.first_contact(dead_native, e, world.towers[0].root_ctx("birth"))
        self.assertFalse(dead_native["pending_birth"], "dead native unit must discard pending birth payload")
        self.assertEqual(world.stats["birth.delivered_first_contact"], 0)

        mini_recipe = "fire3{fire_hit:[hive3{brood:[ice3]}]}"
        world = sim.World([mini_recipe], count=1)
        mini_hive = find_op(world.towers[0].hit_ops, family="SummonHive", predicate=lambda op: op.params.get("mini"))
        world.spawn_mini(mini_hive, None, -10.0, world.towers[0].root_ctx())
        record = world.minis[0]
        record["pending_birth"] = list(pending)
        self.assertTrue(record["pending_birth"])
        # Summon wear now ends at zero HP; the old lifetime timer is gone.
        record["hp"] = 0.0
        world.update_minis(0.01)
        self.assertNotIn(record, world.minis)
        self.assertFalse(record["pending_birth"], "expired mini must discard its pending birth payload")
        self.assertEqual(world.stats["birth.delivered_first_contact"], 0)

    def test_c45_mini_attack_owns_cold_and_keeps_caps(self):
        recipe = "fire3{fire_hit:[golem3{golem_punch:[ice3]}]}"
        world = sim.World([recipe], count=1)
        tower = world.towers[0]
        mini = find_op(tower.hit_ops, family="SummonGolem", predicate=lambda op: op.params.get("mini"))
        attack = mini.slots.get("attack", [])
        self.assertTrue(any(op.family == "ApplyStatus" and op.params.get("status") == "cold"
                            for op in resolver._walk(attack)))
        e = target(world, x=0.0)
        ctx = tower.root_ctx()
        world.run_event([mini], e, e.x, ctx)
        self.assertEqual(world.stats.get("mini_payload.status.cold", 0), 0,
                         "summon birth alone is not an attack payload")
        world.run_event([mini], e, e.x, ctx)
        self.assertEqual(world.stats["summons"].get("mini_golem", 0), 2, "vNext: no node ICD blocks next spawn")
        for _ in range(80):
            world.update_minis(0.05)
        self.assertGreater(world.stats["mini_payload.attack"], 0)
        self.assertGreater(world.stats["mini_payload.status.cold"], 0)
        self.assertEqual(set(world.stats["by_tower"]), {tower.id})
        cold_before = world.stats["statuses"].get("cold", 0)
        world.run_event(attack, e, e.x, tower.root_ctx())
        self.assertGreater(world.stats["statuses"].get("cold", 0), cold_before, "vNext: unit attacks never budget blocked")
        self.assertGreaterEqual(sim.gen_limit({"depth": 40}), sim.UNLIMITED)

    def test_nested_propagators_respect_generation_and_budget_caps(self):
        recipe = "fire3{burn:[electric5{chain:[electric5{chain:[ice3]}]}]}"
        compiled = resolver.compile_recipe(recipe)
        chains = [op for op in resolver._walk(compiled.ops) if op.family == "ChainTransfer"]
        self.assertTrue(chains)
        self.assertTrue(all(sim.gen_limit(op) >= sim.UNLIMITED for op in chains))
        result = sim.simulate(recipe)
        self.assertGreater(result["damage"], 0)
        world = sim.World([recipe], count=2)
        origin, victim = world.enemies
        origin.x, origin.hp = 0.0, 1000.0
        victim.x, victim.hp = 0.4, 1000.0
        ctx = world.towers[0].root_ctx()
        ctx.lineage.add(str(chains[0].uid))
        world.run_event([chains[0]], origin, origin.x, ctx)
        self.assertFalse(world.stats.get("hops"))
        self.assertGreater(world.stats.get("lineage.blocked", 0), 0)

    def test_hive_initial_pair_and_normal_spawn_interval(self):
        world = sim.World(["hive5"], hp=1_000_000, count=1, tower_xs=[0.0])
        tower = world.towers[0]
        tower.timer = 0
        tower.update_hive(0)
        self.assertEqual(len(tower.beetles), 2)
        self.assertEqual(tower.summon.params["initial_beetles"], 2)
        self.assertEqual(tower.summon.params["bite_s"], .5)
        self.assertAlmostEqual(tower.summon.params["mother"], .85)
        target = world.enemies[0]
        for beetle in tower.beetles:
            beetle["x"], beetle["t"], beetle["cd"] = target.x, target, 0.0
        tower.update_hive(0)
        self.assertAlmostEqual(tower.beetles[0]["cd"], .5 * .85,
                               msg="native G5 bite cadence applies the mother multiplier")
        tower.update_hive(.01)
        self.assertEqual(len(tower.beetles), 2, "remaining beetles wait through the first spawn interval")
        tower.update_hive(1.5)
        self.assertEqual(len(tower.beetles), 3, "one later beetle spawns on the normal interval")


if __name__ == "__main__":
    unittest.main(verbosity=2)
