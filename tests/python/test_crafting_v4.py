#!/usr/bin/env python3
"""Python acceptance for the Crafting V4 architecture's T-01 through T-20."""

from copy import deepcopy
from dataclasses import replace
import json
from time import perf_counter
from types import SimpleNamespace
import unittest

from test_crafting_v4_130_matrix import (
    audit_no_pair_specific_code,
    cast,
    compare_control,
    compare_death,
    compare_geometry,
    compare_slam,
    controlled_world,
    read_matrix,
    stat,
)
import resolver
import rune_modes
import sim
import legacy_water
import sim_geometry


PREPARED_METEOR = "meteor3{meteor_area:[ice5:frost_nova],meteor_fragments:[poison1:poison_tick]}"


def op(uid, family, *, slots=None, **params):
    return resolver.Op(uid, family, params, "", 1, 0, [], slots=slots or {})


def send(world, ops, target=None, tower=-100, ctx=None):
    target = world.enemies[0] if target is None else target
    world.run_event(ops, target, target.x, ctx if ctx is not None else world.ctx_new(tower))


def step(world, seconds):
    for _ in range(round(seconds / world.dt)):
        world.step()


class CraftingV4(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        rows, cls.programs = read_matrix()
        cls.rows = {row["id"]: row for row in rows}

    def test_catalog_rejects_unknown_nested_family_and_support_operator(self):
        spec = deepcopy(resolver.SPEC)
        watch = spec["runes"]["ice"]["abilities"][3]["graft"]["ops"]["watch"]
        watch["then"][0]["family"] = "SpawnFragment"
        with self.assertRaisesRegex(resolver.RecipeError, r"catalog: ice\.ice_shards\.graft\.ops\.watch\.then\[0\].*SpawnFragment"):
            resolver.compile_recipe("ice5", spec)
        spec = deepcopy(resolver.SPEC)
        spec["runes"]["ice"]["abilities"][0]["v4"]["operator"] = "InvokeNativeAtack"
        with self.assertRaisesRegex(resolver.RecipeError, r"UNRESOLVED_SUPPORT_PROJECTION ice\.ice_hit.*InvokeNativeAtack"):
            resolver.compile_recipe("fire2{fire_hit:[ice1:ice_hit]}", spec)

    def test_t01_fusion_has_no_donor_attack_or_element(self):
        world = controlled_world([6.0, 6.4, 6.82])
        cast(world, self.programs["F083"])
        self.assertLess(world.enemies[2].hp, world.enemies[2].max_hp)
        self.assertEqual(set(world.stats["by_element"]), {"electric"})
        self.assertEqual(stat(world, "meteor.graft.scheduled"), 0)
        world = controlled_world([6.0, 6.4])
        cast(world, self.programs["F023"])
        self.assertFalse(world.enemies[1].has("burn"))
        world.advance(1.0)
        self.assertTrue(world.enemies[1].has("burn"))
        self.assertEqual(set(world.stats["by_element"]), {"fire"})

        world = controlled_world([6.0])
        program = resolver.compile_recipe("electric1{electric_hit:[water2:wet]}")
        cast(world, program)
        first_hit = world.damage_real
        world.t += 0.05                       # the next attack (a prime is never consumed in its own instant)
        cast(world, program)
        self.assertAlmostEqual(world.damage_real - first_hit, first_hit * 1.25)
        self.assertEqual(stat(world, "prime.consume"), 1)
        self.assertTrue(world.enemies[0].has("prime"))
        self.assertFalse(world.enemies[0].has("wet"))

    def test_t02_prepared_meteor_fires_once_per_real_bounce(self):
        recipe = f"electric2{{chain:[meteor3=({PREPARED_METEOR}):meteor_strike]}}"
        compiled = resolver.compile_recipe(recipe)
        world = controlled_world([6.0, 6.3])
        for count in (1, 2):
            cast(world, compiled)
            self.assertEqual(stat(world, "prop.ChainTransfer.hit"), count)
            self.assertEqual(stat(world, "meteor.graft.scheduled"), count)
            world.advance(1.5, dt=0.05)
            self.assertEqual(stat(world, "meteor.graft.impact"), count)
        self.assertTrue(world.enemies[0].has("poison"))
        self.assertGreater(stat(world, "prop.ExpandingRing.start"), 0)
        self.assertEqual(world.stats["summons"].get("meteor", 0), 0)

    def test_t03_replacement_grade_and_single_native_root(self):
        prepared = resolver.parse("meteor5{meteor_area:[ice5:frost_nova]}")
        saved = deepcopy(prepared.to_json())
        carrier = resolver.parse("meteor4")
        original = carrier.to_json()
        error = rune_modes.validate_root_replacement(resolver.SPEC, carrier, prepared)
        self.assertEqual(error, {"code": "root_grade_too_low", "need": 5, "have": 4, "reason": "grade"})
        with self.assertRaises(resolver.RecipeError) as rejected:
            resolver.compile_recipe("meteor4=(meteor5{meteor_area:[ice5:frost_nova]})")
        self.assertEqual(rejected.exception.code, error["code"])
        self.assertEqual(carrier.to_json(), original)
        self.assertEqual(prepared.to_json(), saved)
        for valid, grade in ((f"meteor3=({PREPARED_METEOR})", 3), ("meteor5=(meteor5)", 5),
                             ("meteor5=(meteor3)", 3)):
            compiled = resolver.compile_recipe(valid)
            calls = [o for o in compiled.ops if o.family == "MeteorCall"]
            self.assertEqual([o.grade for o in calls], [grade])
            self.assertEqual(sum(o.family == "Damage" for o in compiled.ops), 1)

    def test_t04_only_selected_branch_travels_in_modes_a_and_b(self):
        prepared = "meteor3{meteor_area:[ice2:chill],meteor_fragments:[poison1:poison_tick]}"
        native = resolver.compile_recipe(f"fire1{{fire_hit:[{prepared.replace('meteor3', 'meteor3:meteor_strike', 1)}]}}")
        fusion = resolver.compile_recipe(f"fire1{{fire_hit:[{prepared.replace('meteor3', 'meteor3:meteor_area', 1)}]}}")
        replacement = resolver.compile_recipe(f"meteor3=({prepared})")

        def depth_runes(program, depth):
            return {o.rune for o in resolver._walk(program.ops) if o.depth == depth}

        self.assertEqual(depth_runes(native, 2), set())
        self.assertEqual(depth_runes(fusion, 2), {"ice"})
        self.assertEqual(depth_runes(replacement, 1), {"ice", "poison"})

    def test_t05_thresholds_dedupe_contacts_and_control_has_gaps(self):
        fallback = SimpleNamespace()
        self.assertEqual(sim_geometry.make_hit_uid(fallback, "ring", "node", 4), "ring|node|4|1")
        self.assertEqual(sim_geometry.make_hit_uid(sim.World([]), "ring", "node", 4), "ring|4|1")
        for status, threshold_stat in (("cold", "frozen"), ("charge", "discharges")):
            with self.subTest(status=status):
                world = controlled_world([6.0, 6.5])
                target, other = world.enemies
                effect = op("counter", "ApplyStatus", status=status, threshold=3, freeze=0.5, max=3, burst=2)
                contacts = [world.contact_ctx(world.ctx_new(0), target.id) for _ in range(4)]
                for ctx in contacts[:2]:
                    send(world, [effect, effect], ctx=ctx)
                send(world, [effect], ctx=contacts[0])
                self.assertEqual(target.get(status)[0]["stacks"], 2)
                self.assertEqual(stat(world, threshold_stat), 0)
                send(world, [effect], other, ctx=contacts[1])
                self.assertEqual(other.get(status)[0]["stacks"], 1)
                send(world, [effect, effect], ctx=contacts[2])
                self.assertEqual(stat(world, threshold_stat), 1)
                send(world, [effect], ctx=contacts[3])
                self.assertEqual(target.get(status)[0]["stacks"], 1)
                world.advance(4.1, dt=0.05)
                send(world, [effect], ctx=contacts[0])
                self.assertFalse(target.has(status))
        compare_control(self.rows, self.programs)

    def test_t06_dot_delivers_carried_status_at_real_chain_contacts(self):
        world = controlled_world([6.0, 6.4, 6.8])
        cast(world, self.programs["F023"])
        world.advance(0.95, dt=0.05)
        self.assertEqual(stat(world, "prop.ChainTransfer.hit"), 0)
        world.advance(0.05, dt=0.05)
        self.assertEqual(stat(world, "prop.ChainTransfer.hit"), 2)
        self.assertEqual([len(e.get("burn")) for e in world.enemies], [1, 1, 1])
        self.assertEqual({e.get("burn")[0]["tower"] for e in world.enemies}, {-100})
        self.assertEqual(stat(world, "dmg.electric"), 0)

        world = controlled_world([6.0, 6.3])
        relay = next(o for o in resolver._walk(self.programs["F117"].ops) if o.family == "Relay")
        hit = op("payload", "Damage", element="arcane", amount=8)
        send(world, [hit, relay])
        first = world.enemies[0].hp
        send(world, [hit, relay], world.enemies[1])
        self.assertAlmostEqual(first - world.enemies[0].hp, 8 * relay.params["frac"])
        self.assertEqual(stat(world, "relay.network"), 2)
        self.assertEqual(set(world.stats["by_element"]), {"arcane"})
        world.advance(relay.params["network_ttl"] + 0.1, dt=0.05)
        self.assertFalse(world.relay_targets)

    def test_t07_poison_ring_disc_splash_and_ground_slam(self):
        compare_geometry(self.rows, self.programs)
        compare_slam(self.rows, self.programs)
        world = controlled_world([6.0, 6.4, 6.8])
        cast(world, self.programs["F019"])
        step(world, 2.5)
        self.assertEqual(stat(world, "prop.ExpandingRing.start"), 1)
        self.assertEqual(stat(world, "prop.ExpandingRing.hit"), 2)
        self.assertTrue(all(len(e.get("poison")) == 1 for e in world.enemies))
        self.assertFalse(any(e.has("slow") for e in world.enemies))

        world = controlled_world([6.0, 6.3])
        cold = op("frost", "ApplyStatus", status="cold", threshold=3, freeze=1)
        disc = op("disc", "AreaImpact", shape="disc", r=0.6, frac=1, slots={"area": [cold]})
        send(world, [cold, disc])
        self.assertEqual([e.get("cold")[0]["stacks"] for e in world.enemies], [1, 1])

    def test_t08_chain_area_centers_follow_each_hop(self):
        world = controlled_world([6.0, 7.0, 8.0, 8.34, 5.85])
        # Mark two distant hops as preferred; the off-chain victim is only in hop 2's disc.
        for enemy in world.enemies[1:3]:
            enemy.st["conductive"] = {"left": 3.0}
        cast(world, self.programs["F083"])
        self.assertEqual(stat(world, "prop.ChainTransfer.hit"), 2)
        self.assertEqual(stat(world, "prop.AreaImpact.run"), 2)
        self.assertLess(world.enemies[3].hp, world.enemies[3].max_hp)
        self.assertEqual(world.enemies[4].hp, world.enemies[4].max_hp)

        world = controlled_world([6.0, 6.3, 7.8])
        origin, nearest, linked = world.enemies
        mark = op("link", "ApplyStatus", status="conductive", dur=0.5, link_graph=True, link_range=2.0)
        for target in (origin, linked):
            send(world, [mark], target, tower=1)
        hit = op("payload", "Damage", element="electric", amount=5)
        chain = op("chain", "ChainTransfer", hops=1, power=1.0)
        send(world, [hit, chain], tower=1)
        self.assertEqual(stat(world, "chain.link_graph"), 1)
        self.assertEqual(nearest.hp, nearest.max_hp)
        self.assertLess(linked.hp, linked.max_hp)
        world.advance(0.6, dt=0.05)
        self.assertFalse(world.link_graph)
        send(world, [hit, chain], tower=1)
        self.assertLess(nearest.hp, nearest.max_hp)
        self.assertEqual(stat(world, "chain.link_graph"), 1)

    def test_t09_contagion_transfers_clocks_and_echo_restarts(self):
        compare_death(self.programs)
        world = controlled_world([6.0, 6.3, 6.6])
        cast(world, self.programs["F037"])
        dying = world.enemies[0]
        dying.get("burn")[0].update(stacks=2, left=2.5, stack_left=[0.5, 2.5])
        world.kill(dying, world.ctx_new(-100))
        self.assertEqual([e.get("burn")[0]["stack_left"] for e in world.enemies[1:]], [[0.5, 2.5]] * 2)
        self.assertIsNot(world.enemies[1].get("burn")[0]["stack_left"], world.enemies[2].get("burn")[0]["stack_left"])

    def test_t10_rupture_uses_source_target_and_contact_identity(self):
        world = controlled_world([6.0, 6.5])
        counter = next(o for o in resolver._walk(self.programs["F078"].ops) if o.family == "ThresholdCounter")
        enemy, other = world.enemies
        first = world.contact_ctx(world.ctx_new(0), enemy.id)
        send(world, [counter, counter], ctx=first)
        send(world, [counter], other, ctx=first)
        send(world, [counter], tower=1)
        send(world, [counter], tower=0)
        send(world, [counter], ctx=first)
        self.assertEqual(stat(world, "threshold.counter"), 0)
        send(world, [counter], tower=0)
        self.assertEqual(stat(world, "threshold.counter"), 1)
        self.assertEqual({key: record["count"] for key, record in world.threshold_counters.items()},
                         {(0, counter.uid, 0): 0, (0, counter.uid, 1): 1, (1, counter.uid, 0): 1})
        self.assertEqual(set(world.stats["by_element"]), {"water"})
        self.assertFalse(enemy.has("bleed"))

    def test_t11_ally_support_is_scoped_refreshed_and_resistible(self):
        world = controlled_world([6.0, 8.0])
        guard = op("guard", "Guard", pct=0.2, ally_only=True)
        intercept = op("ward", "Intercept", r=0.6, hold_dur=0.4, ally_only=True)
        aura = op("aura", "Aura", r=1, mult=0.8, ally_only=True, dedupe_by_uid=True)
        enemy, approaching = world.enemies
        world.run_event([guard], None, 6.0, world.ctx_new(1))
        self.assertEqual(world.castle_ward["pct"], 0.2)
        units = [{"tower": 1, "kind": kind, "x": 6.0} for kind in ("golem", "hive", "volcano", "helper")]
        foreign = {"tower": 2, "kind": "golem", "x": 6.0}
        world.minis = units + [foreign]
        send(world, [guard, intercept, aura], tower=1)
        self.assertTrue(all(unit["guard"]["pct"] == 0.2 for unit in units))
        self.assertNotIn("guard", foreign)
        original_aura = world.auras[0]
        world.advance(0.1, dt=0.05)
        send(world, [aura, intercept], tower=1)
        self.assertEqual(len(world.auras), 1)
        self.assertIs(world.auras[0], original_aura)
        self.assertEqual(world.aura_interval(1, 6.0), 0.8)
        self.assertEqual(world.aura_power(enemy, 1), 1.0)
        approaching.control_resist = 0.5
        world.move(approaching, 1.5, forced=True)
        self.assertAlmostEqual(approaching.stun_until - world.t, 0.2)
        self.assertFalse(enemy.st or approaching.st or world.fields)
        self.assertEqual(stat(world, "intercept.hold"), 2)
        world.advance(3.0, dt=0.05)
        self.assertFalse(world.auras or world.intercept_wards)

        world = controlled_world([6.0])
        for _ in range(3):
            world.hit("electric1{electric_hit:[volcano5:heating_crater]}", world.enemies[0], tower=1)
            world.advance(1.0, dt=0.05)
        self.assertGreater(world.tower_speed(1), 1.0)
        self.assertEqual(world.tower_speed(2), 1.0)
        self.assertFalse(world.minis)
        world.advance(5.0, dt=0.05)
        self.assertEqual(world.tower_speed(1), 1.0)

        world = controlled_world([6.0])
        cast(world, self.programs["F099"])
        status = world.enemies[0].get("burn")[0]
        before = world.dot_interval(status)
        world.advance(2.05, dt=0.05)
        self.assertLess(world.dot_interval(status), before)
        self.assertFalse(world.minis)

    def test_t12_field_entry_and_ticks_have_distinct_contact_ids(self):
        world = controlled_world([6.0])
        enemy = world.enemies[0]
        slow = op("entry", "ApplyStatus", status="slow", pct=0.2, dur=4)
        cold = op("pulse", "ApplyStatus", status="cold", threshold=3, freeze=1)
        field = op("field", "CreateGroundField", kind="test", r=0.5, dur=5,
                   slots={"field_enter": [slow], "field": [cold, cold]})
        send(world, [field])
        self.assertTrue(enemy.has("slow"))
        self.assertEqual(world.field_event_counts["field_enter"], 1)
        self.assertFalse(enemy.has("cold"))
        step(world, sim.REF["field_tick_s"] - world.dt)
        self.assertFalse(enemy.has("cold"))
        world.step()
        self.assertEqual(enemy.get("cold")[0]["stacks"], 1)
        step(world, sim.REF["field_tick_s"])
        self.assertEqual(enemy.get("cold")[0]["stacks"], 2)
        self.assertEqual(stat(world, "frozen"), 0)
        step(world, sim.REF["field_tick_s"])
        self.assertEqual(stat(world, "frozen"), 1)
        self.assertEqual(len(enemy.get("cold")[0]["hit_uids"]), 3)

    def test_t13_death_receipt_owner_and_brood_dot_child(self):
        world = controlled_world([6.0, 6.3, 6.6], hp=100)
        first, second, third = world.enemies
        poison = self.programs["F113"]
        cast(world, poison, first)
        first.hp = 0.5
        world.advance(1.0, dt=0.05)
        self.assertFalse(first.alive)
        self.assertEqual(stat(world, "onkill.child_event"), 1)
        self.assertEqual(second.get("poison")[0]["tower"], -100)
        self.assertEqual(stat(world, "unit.spawn.helper"), 0)
        world.kill(first, world.ctx_new(9))
        self.assertEqual(stat(world, "kills"), 1)
        second.hp = 0.5
        world.advance(1.0, dt=0.05)
        self.assertFalse(second.alive)
        self.assertTrue(third.has("poison"))
        self.assertEqual(stat(world, "onkill.child_event"), 2)
        self.assertEqual(set(world.stats["by_tower"]), {-100})

    def test_t14_realized_damage_and_crystal_are_counted_once(self):
        world = controlled_world([6.0], hp=10)
        target = world.enemies[0]
        harvest = op("harvest", "ApplyStatus", status="harvest", dur=3, mana=2)
        siphon = op("siphon", "ManaSiphon", siphon=0.5)
        weaker = op("other", "ManaSiphon", siphon=0.3)
        burns = [op(f"burn-{i}", "ApplyStatus", status="burn", element="fire", dur=3, crystal_chance=1)
                 for i in range(2)]
        send(world, [harvest, *burns], tower=1)
        hit = op("hit", "Damage", amount=100, element="arcane")
        send(world, [hit, siphon, siphon, weaker], tower=1)
        world.kill(target, world.ctx_new(1))
        self.assertEqual(world.stats["damage_capped"], 10)
        self.assertEqual(world.diag["mana_raw"], 5)
        self.assertEqual(stat(world, "harvest.mana"), 2)
        self.assertEqual(stat(world, "crystal.stone"), 1)
        self.assertEqual(stat(world, "kills"), 1)

        world = controlled_world([6.0])
        send(world, [harvest, hit], tower=1)
        self.assertEqual(stat(world, "harvest.mana"), 0)
        send(world, [harvest], tower=2)
        send(world, [hit, hit], tower=3)
        self.assertEqual(stat(world, "harvest.mana"), 2)
        send(world, [hit], tower=3)
        self.assertEqual(stat(world, "harvest.mana"), 4)

    def test_t15_bounces_count_meteors_and_pressure_scales_damage(self):
        program = self.programs["F081"]
        original = next(o for o in program.ops if o.family == "ChainTransfer")
        per_impact = []
        for count in (1, 8):
            world = controlled_world([5.0 + i * 0.8 for i in range(count + 1)])
            chain = replace(original, params=dict(original.params, hops=count))
            send(world, [chain if o is original else o for o in program.ops])
            self.assertEqual(stat(world, "prop.ChainTransfer.hit"), count)
            self.assertEqual(stat(world, "meteor.graft.scheduled"), count)
            world.advance(1.5, dt=0.05)
            self.assertEqual(stat(world, "meteor.graft.impact"), count)
            per_impact.append(stat(world, "dmg.impact") / count)
        self.assertGreater(per_impact[0], per_impact[1])
        self.assertGreater(per_impact[1], 0)

    def test_t16_sibling_order_leaves_the_compiled_event_graph_identical(self):
        siblings = ["poison2:toxic_stack", "blood2:intensity", "volcano5:heating_crater", "water2:wet"]
        forward = resolver.compile_recipe("fire5{burn:[" + ",".join(siblings) + "]}")
        reverse = resolver.compile_recipe("fire5{burn:[" + ",".join(reversed(siblings)) + "]}")
        self.assertEqual(forward.to_json(), reverse.to_json())
        a, b = (controlled_world([6.0, 6.5]) for _ in range(2))
        for world, program in ((a, forward), (b, reverse)):
            cast(world, program)
            step(world, 6.0)
        self.assertEqual(a.stats, b.stats)

    def test_t17_prepared_root_and_nested_recipe_roundtrip(self):
        recipe = (
            "fire5=(fire5{fire_hit:[ice3:freeze{freeze:[meteor2:meteor_area"
            "{meteor_area:[hive3:swarm_focus{swarm_focus:[water2:wet]}]}]}],"
            "burn:[electric2:chain],fire_trail:[mana2:harvest]})"
        )
        initial = resolver.parse(recipe)
        restored = resolver.Node.from_json(json.loads(json.dumps(initial.to_json())))
        self.assertEqual(restored.to_json(), initial.to_json())
        self.assertEqual(restored.size(), 8)
        self.assertGreaterEqual(restored.depth(), 5)
        initial_program, restored_program = map(resolver.compile_recipe, (initial, restored))
        self.assertEqual(initial_program.to_json(), restored_program.to_json())
        self.assertEqual(sim.simulate([initial_program.canonical]), sim.simulate([restored_program.canonical]))

    def test_t18_synthetic_rune_five_grades_on_all_65_host_abilities(self):
        spec = deepcopy(resolver.SPEC)
        hosts = [(rune["id"], ability) for rune in spec["runes"].values() for ability in rune["abilities"]]
        synthetic = deepcopy(spec["runes"]["stone"])
        synthetic.update(id="quartz_test", tr="14th rune probe", order=14, element="arcane")
        synthetic["ops"]["hit"]["element"] = "arcane"
        for ability in synthetic["abilities"]:
            ability["id"] = "quartz_" + ability["id"]
            ability["tr"] = "Quartz " + ability["tr"]
        synthetic["ability_by_id"] = {a["id"]: a for a in synthetic["abilities"]}
        spec["runes"]["quartz_test"] = synthetic
        runtime_stats = ("native_attack.invoke", "status.shred", "prop.SpawnFragments.hit", "prop.Line.hit", "stun")
        self.assertEqual(len(hosts), len(resolver.SPEC["runes"]) * 5)
        delivered = 0
        for rid, host in hosts:
            for picked, runtime_stat in zip(synthetic["abilities"], runtime_stats):
                donor = f"quartz_test{picked['grade']}:{picked['id']}"
                recipe = f"{rid}{host['grade']}{{{host['id']}:[{donor}]}}"
                with self.subTest(host=host["id"], pick=picked["id"]):
                    compiled = resolver.compile_recipe(recipe, spec)
                    self.assertFalse(compiled.rejected)
                    self.assertIn(picked["tr"], resolver.describe(compiled, spec))
                    selected = [o for o in resolver._walk(compiled.ops) if o.rune == "quartz_test" and picked["id"] in o.abilities]
                    self.assertTrue(selected)
                    world = controlled_world([6.0, 6.3, 6.6, 6.9])
                    context = world.ctx_new(0)
                    root = resolver.compile_recipe(f"{rid}{host['grade']}")
                    context.carried = [o for o in root.ops if o.family in ("Damage", "ApplyStatus")]
                    # Deliver at the selected slot so even death, guard and threshold hosts are exercised.
                    send(world, [selected[0]], ctx=context)
                    self.assertGreater(stat(world, runtime_stat), 0)
                    delivered += 1
        self.assertEqual(delivered, len(hosts) * 5)
        audit_no_pair_specific_code()
        print(f"Synthetic extension rune: {delivered}/{len(hosts)*5} deliveries and previews, 5 grades × {len(hosts)} host abilities")

    def test_t19_compatibility_rejection_has_reason_and_ally_fallback_is_visible(self):
        spec = deepcopy(resolver.SPEC)
        guard = spec["runes"]["golem"]["ability_by_id"]["stone_skin"]
        guard["v4"]["requires"] = ["strict_ally_unit"]
        ok, reasons = resolver.check_graft("fire1", "fire_hit", "golem2:stone_skin", spec)
        self.assertFalse(ok)
        self.assertEqual(reasons, ["uyumsuz: requires_ally_unit"])
        self.assertTrue(resolver.check_graft("hive1", "beetle_bite", "golem2:stone_skin", spec)[0])
        guard["v4"]["requires"] = ["ally_anchor"]
        fallback = rune_modes.resolve_adapter(spec, guard, {"carrier": "projectile_hit"})
        self.assertEqual((fallback["adapter"], fallback["anchor_fallback"]), ("ally_tower_castle", "tower_or_castle"))
        world = controlled_world([6.0])
        cast(world, resolver.compile_recipe("fire1{fire_hit:[golem2:stone_skin]}", spec))
        self.assertGreater(world.castle_ward["pct"], 0)

    def test_t20_fixed_timestep_determinism_and_real_dps_over_4096_contacts(self):
        recipes = ("fire3{burn:[electric2:chain]}", "electric1{electric_hit:[water2:wet]}")
        programs = [resolver.compile_recipe(recipe) for recipe in recipes]

        def replay():
            world = controlled_world([6.0 + i * 0.24 for i in range(16)], hp=10**8)
            start = perf_counter()
            for frame in range(256):
                for index, enemy in enumerate(world.enemies):
                    send(world, programs[frame % 2].ops, enemy, tower=index)
                world.step()
            elapsed = perf_counter() - start
            return world, elapsed

        a, elapsed = replay()
        b, _ = replay()
        self.assertAlmostEqual(a.t, 256 * a.dt)
        self.assertEqual((a.stats, a.enemies, a._hit_uid_seq), (b.stats, b.enemies, b._hit_uid_seq))
        self.assertGreaterEqual(a.stats["applications"], 4096)
        dps = a.damage_real / a.t
        self.assertGreater(dps, 0)
        self.assertAlmostEqual(a.damage_real, sum(e.max_hp - e.hp for e in a.enemies), places=3)
        print(f"T-20: 4096 root contacts, {a.stats['applications']} applications, "
              f"{dps:.2f} real DPS, {elapsed * 1000 / 256:.2f} ms/step (Python)")


class CombatParityRegressions(unittest.TestCase):
    def test_relay_forced_golem_strike_keeps_active_lineage(self):
        world = controlled_world([6.0], hp=10**6)
        target = world.enemies[0]
        cast(world, resolver.compile_recipe(
            "fire1{fire_hit:[golem1:golem_punch{golem_punch:[hive4:swarm_relay]}]}"
        ))
        self.assertEqual(len(world.minis), 1)
        world.advance(0.45, dt=0.05, minis=True)
        self.assertEqual(stat(world, "relay.unit"), 1)
        self.assertGreater(stat(world, "lineage.blocked"), 0)
        self.assertTrue(target.alive)
        self.assertEqual(world.minis[0]["n"], 2)

    def test_chain_transfer_does_not_perpetuate_poison(self):
        world = controlled_world([6.0, 6.3])
        program = resolver.compile_recipe("poison1{poison_tick:[electric2:chain]}")
        cast(world, program)
        world.advance(1.0, dt=0.05)
        self.assertTrue(all(enemy.has("poison") for enemy in world.enemies))
        self.assertEqual(stat(world, "prop.ChainTransfer.hit"), 1)
        world.advance(12.0, dt=0.05)
        self.assertTrue(all(not enemy.has("poison") for enemy in world.enemies))
        before_second = stat(world, "prop.ChainTransfer.hit")
        self.assertLessEqual(before_second, 4)  # only original cast's 4 ticks bounce; propagated copy never bounces back
        damage = world.damage_real
        world.advance(47.0, dt=0.05)
        self.assertEqual(world.damage_real, damage)
        cast(world, program, world.enemies[1])
        world.advance(1.0, dt=0.05)
        self.assertEqual(stat(world, "prop.ChainTransfer.hit"), before_second + 1)
        self.assertTrue(world.enemies[0].has("poison"))

    def test_backflow_replays_damage_once_on_hit_and_on_tick(self):
        direct = controlled_world([6.0])
        cast(direct, legacy_water.compile_recipe("fire1{fire_hit:[water4:backflow]}"))
        self.assertAlmostEqual(direct.damage_real, 8.0)
        direct.advance(0.95, dt=0.05)
        self.assertAlmostEqual(direct.damage_real, 10.8)
        self.assertEqual(stat(direct, "replay.fire"), 1)
        plain, replay = (controlled_world([6.0]) for _ in range(2))
        replay_prog = legacy_water.compile_recipe("poison1{poison_tick:[water4:backflow]}")
        replay_op = next(o for o in resolver._walk(replay_prog.ops) if o.family == "Replay")
        replay_mult = float(replay_op.params["frac"]) * float(replay_op.params.get("scale", 1.0))
        cast(plain, resolver.compile_recipe("poison1"))
        cast(replay, replay_prog)
        for world in (plain, replay):
            world.advance(1.95, dt=0.05)
        self.assertEqual(stat(replay, "replay.fire"), 1)
        tick_damage = stat(plain, "dmg.poison")
        self.assertGreater(tick_damage, 0.0)
        self.assertAlmostEqual(stat(replay, "dmg.poison"), tick_damage * (1.0 + replay_mult), places=5)
        self.assertEqual(stat(replay, "tick.poison"), 1)

    def test_volley_uses_host_carry_and_unique_shot_contacts(self):
        world = controlled_world([6.0])
        program = resolver.compile_recipe(
            "fire1{fire_hit:[volcano3:wide_eruption{wide_eruption:[ice3:freeze]}]}"
        )
        volley = next(o for o in resolver._walk(program.ops) if o.family == "Volley")
        self.assertTrue(volley.params["carry_host"])
        cast(world, program)
        self.assertAlmostEqual(world.damage_real, 8.0)
        world.advance(1.0, dt=0.05)
        self.assertEqual(stat(world, "prop.Volley.hit"), 2)
        self.assertAlmostEqual(world.damage_real, 8.0 + 2 * 8.0 * volley.params["frac"] * volley.params.get("scale", 1.0))
        cold_records = world.enemies[0].get("cold")
        self.assertTrue(cold_records or stat(world, "frozen") >= 1)
        if cold_records:
            self.assertEqual(len(cold_records[0]["hit_uids"]), 2)
        else:
            self.assertEqual(stat(world, "frozen"), 1)

    def test_lethal_chain_contact_emits_one_brood(self):
        world = controlled_world([6.0, 6.3, 6.6])
        origin, recipient, other = world.enemies
        recipient.hp = 0.5
        cast(world, resolver.compile_recipe("electric2{chain:[hive2:brood]}"), origin)
        self.assertFalse(recipient.alive)
        self.assertEqual(stat(world, "onkill.child_event"), 1)
        self.assertEqual(stat(world, "unit.spawn.helper"), 0)
        self.assertLess(other.hp, other.max_hp)

    def test_control_reapply_and_saturation_only_admit_real_freezes(self):
        world = controlled_world([6.0])
        target = world.enemies[0]
        freeze = op("freeze-probe", "ApplyStatus", status="cold",
                    slots={"freeze": [op("branch", "Damage", amount=2, element="ice")]})
        owner = world.ctx_new(1)
        other = world.ctx_new(2)
        world.freeze(target, freeze, 0.2, owner)
        resist = target.cc_res
        world.freeze(target, freeze, 10.0, other)
        self.assertEqual(target.cc_res, resist)
        self.assertEqual(target.frozen_tower, 1)
        self.assertEqual(stat(world, "frozen"), 1)
        self.assertAlmostEqual(world.damage_real, 2.0)
        world.t = target.frozen_until + 0.5
        world.control_dur(target, 10.0)
        grace = target.cc_grace_until
        self.assertAlmostEqual(grace, world.t + 10.0 * (1.0 - resist) + 0.5)
        world.freeze(target, freeze, 0.2, other)
        self.assertEqual(stat(world, "frozen"), 1)
        self.assertEqual(target.frozen_tower, 1)
        world.t = grace
        self.assertAlmostEqual(world.control_dur(target, 0.2), 0.2)

    def test_prime_matches_owner_and_element_and_dispatches_apply_slot(self):
        # 2026-11-24: a grafted wet keeps its own element; the prime is owner-matched only (any element of the owner).
        world = controlled_world([6.0])
        program = resolver.compile_recipe(
            "electric1{electric_hit:[water2:wet{wet:[fire1:fire_hit]}]}"
        )
        cast(world, program)
        target = world.enemies[0]
        self.assertGreater(stat(world, "native_attack.invoke"), 0)
        self.assertTrue(target.has("prime"))

        self.assertEqual(next(v for k, v in target.st.items() if isinstance(k, str) and k.startswith("prime|"))["element"], "water")
        for tower, element in ((1, "electric"), (1, "physical"), (1, "water")):
            before = world.damage_real
            send(world, [op("probe", "Damage", amount=4, element=element)], tower=tower)
            self.assertAlmostEqual(world.damage_real - before, 4.0)
            self.assertTrue(target.has("prime"))
        before = world.damage_real
        world.t += 0.05
        send(world, [op("probe", "Damage", amount=4, element="physical")])
        self.assertAlmostEqual(world.damage_real - before, 5.0)
        self.assertFalse(target.has("prime"))

    def test_cadence_distinguishes_uids_and_dispatches_steps(self):
        world = controlled_world([6.0])
        children = [op("step-pulse", "Damage", amount=2, element="arcane")]
        slow = op("slow-ramp", "CadenceRamp", ramp=0.3, step_s=1, cap=0.6, dur=4,
                  slots={"ramp": children})
        fast = op("fast-ramp", "CadenceRamp", ramp=0.2, step_s=0.5, cap=0.25, dur=4)
        send(world, [slow], tower=1)
        self.assertEqual(world.tower_speed(1), 1.0)
        world.advance(0.5, dt=0.05)
        send(world, [fast], tower=1)
        self.assertEqual(world.tower_speed(1), 1.0)
        world.advance(0.5, dt=0.05)
        self.assertAlmostEqual(world.tower_speed(1), 1.3)
        self.assertEqual(world.tower_speed(2), 1.0)
        self.assertAlmostEqual(world.damage_real, 2.0)
        world.advance(1.0, dt=0.05)
        self.assertAlmostEqual(world.tower_speed(1), 1.6)
        self.assertAlmostEqual(world.damage_real, 4.0)
        world.advance(1.0, dt=0.05)
        self.assertAlmostEqual(world.damage_real, 4.0, msg="The capped step cannot trigger again")

    def test_volley_focus_and_projected_prism_sector(self):
        world = controlled_world([6.0, 6.2, 6.5])
        origin, nearby, focused = world.enemies
        send(world, [op("focus", "ApplyStatus", status="focus", dur=3)], focused)
        volley = op("volley", "Volley", n=1, range=1, carry_host=True, frac=0.65)
        hit = op("hit", "Damage", amount=8, element="fire")
        send(world, [hit, volley], origin)
        world.advance(1.0, dt=0.05)
        self.assertEqual(nearby.hp, nearby.max_hp)
        self.assertAlmostEqual(focused.max_hp - focused.hp, 5.2)

        split = op("split", "Fork", shape="angle_split", angle_split=True, spread_deg=35,
                   range=2, k=2, frac=1)
        world = controlled_world([6.0, 6.5, 7.0])
        send(world, [hit, split], ctx=replace(world.ctx_new(1), dir=1.0))
        self.assertTrue(all(enemy.hp == enemy.max_hp for enemy in world.enemies[1:]))
        narrower = replace(split, params=dict(split.params, spread_deg=25))
        send(world, [hit, narrower], ctx=replace(world.ctx_new(1), dir=1.0))
        self.assertTrue(any(enemy.hp < enemy.max_hp for enemy in world.enemies[1:]))

    def test_propagator_slot_arterial_link_reflects_hop_damage(self):
        world = controlled_world([6.0, 6.4, 6.8, 7.2])
        cast(world, resolver.compile_recipe("electric5{chain:[blood5:arterial_link]}"), world.enemies[0])
        self.assertGreater(stat(world, "link.reflect"), 0.0)

    def test_lethal_dot_tick_still_dispatches_post_spreaders(self):
        world = controlled_world([6.0, 6.25, 6.5])
        cast(world, resolver.compile_recipe("fire5{burn:[electric5:chain]}"), world.enemies[0])
        world.enemies[0].hp = 1.0
        world.advance(1.5, dt=0.25)
        self.assertFalse(world.enemies[0].alive)
        self.assertTrue(world.enemies[1].has("burn") or world.enemies[2].has("burn"))


if __name__ == "__main__":
    unittest.main(verbosity=2)
