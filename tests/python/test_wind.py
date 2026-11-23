#!/usr/bin/env python3
"""Wind route reference acceptance; never invokes Godot or alters F001–F130."""
import copy
import json
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "rules/python"))
import resolver
import sim_routes
from sim import Enemy, Field, World


def op(uid, family, **params):
    return resolver.Op(uid, family, params, "", 1, 0, [])


def damage(amount=10, element="fire"):
    return op("host.damage", "Damage", amount=amount, element=element)


def gather(dist=.3, radius=1):
    return op("gather", "PathGather", route_radius=radius, dist=dist, exclude_seed=True, carry_host=False)


def stream(**params):
    return op("stream", "PathStream", length=2, speed=2, front_width=.15, direction=-1, frac=.3, carry_host=True, **params)


def field(mode="converge", carry=True, **params):
    p = dict(shape="route_band", kind="route_vortex" if mode == "converge" else "route_current", route_radius=1.1,
             r=1.1, dur=2, tick_interval=.5, tick_slot="vortex", route_flow={"mode":mode,"dist":.1},
             carry_host=carry, frac=.15, native=[])
    p.update(params)
    return op("field." + mode, "CreateGroundField", **p)


def world(*positions):
    w = World([])
    w.enemies = [Enemy(i, x, 100000, 100000, armor=0) for i, x in enumerate(positions)]
    return w


def walk_ops(ops):
    for o in ops:
        yield o
        for children in o.slots.values():
            yield from walk_ops(children)


class Routes(unittest.TestCase):
    def test_gather_both_signs_anchor_exclusion_and_determinism(self):
        w = world(5, 4.8, 5.4, 7)
        w.run_event([gather(), damage()], w.enemies[0], 5, w.ctx_new(4))
        for e, expected in zip(w.enemies, [5, 5, 5.1, 7]):
            self.assertAlmostEqual(e.x, expected)
        self.assertEqual(w.enemies[0].hp, 99990)
        self.assertTrue(all(e.hp == 100000 for e in w.enemies[1:]))
        self.assertEqual(w.stats["prop.PathGather.hit"], 2)
        self.assertAlmostEqual(w.enemies[2].rewind_credit, .7)
        self.assertEqual(w.enemies[1].rewind_credit, 1)

    def test_empty_single_and_zero_distance_have_no_slot(self):
        for positions in ((5,), (5, 5), (5, 7)):
            w = world(*positions)
            p = gather()
            p.slots["gather"] = [damage()]
            w.run_event([p], w.enemies[0], 5, w.ctx_new(0))
            self.assertEqual(w.stats.get("prop.PathGather.hit", 0), 0)
            self.assertEqual(w.stats["damage_capped"], 0)

    def test_move_spawn_floor_end_shield_frozen_resistance_and_terminal(self):
        w = world(5)
        e = w.enemies[0]
        c = w.ctx_new(3)
        e.spawn_s = 4.9
        self.assertAlmostEqual(w.move_route(e, -2, c), -.1)
        self.assertAlmostEqual(e.x, 4.9)
        credit = e.rewind_credit
        self.assertEqual(w.move_route(e, -2, c), 0)
        self.assertEqual(e.rewind_credit, credit)
        self.assertAlmostEqual(w.move_route(e, 20, c), 13.08)
        self.assertEqual(w.move_route(e, -1, c), 0)  # terminal boundary never revives
        e.x = 6
        e.shield = 4
        self.assertEqual(w.move_route(e, -1, c), 0)
        e.shield = 0
        e.control_resist = .5
        e.frozen_until = 2
        before = e.x
        from sim import INTER
        self.assertAlmostEqual(abs(w.move_route(e, 1, c)), .5 * INTER["frozen_pushed_short"]["effect"]["dist_mult"])
        self.assertGreater(e.x, before)
        e.leaked = True
        self.assertEqual(w.move_route(e, -1, c), 0)
        e.leaked = False
        e.alive = False
        self.assertEqual(w.move_route(e, -1, c), 0)

    def test_pre_spawn_target_cannot_be_snapped_or_admitted(self):
        w = world(5, -.2)
        e = w.enemies[1]
        e.spawn_s = 0
        self.assertEqual(w.move_route(e, 1, w.ctx_new(0)), 0)
        self.assertEqual(w.move_route(e, -1, w.ctx_new(0)), 0)
        self.assertEqual((e.x, e.rewind_credit), (-.2, 1))
        self.assertEqual(sim_routes.members(w, 0, 1, 0), [])
        w.run_event([field("rewind", False, route_radius=10)], w.enemies[0], 5, w.ctx_new(0))
        self.assertNotIn(e.id, w.fields[0].members)

    def test_credit_shared_and_regen_only_natural_forward(self):
        w = world(5)
        e = w.enemies[0]
        self.assertEqual(w.move_route(e, -1, w.ctx_new(1)), -1)
        self.assertEqual(w.move_route(e, -1, w.ctx_new(2)), 0)
        w.move_route(e, 1, w.ctx_new(3))
        self.assertEqual(e.rewind_credit, 0)
        w.move(e, .8, False)
        self.assertAlmostEqual(e.rewind_credit, .2)
        self.assertAlmostEqual(w.move_route(e, -.5, w.ctx_new(7)), -.1)
        self.assertAlmostEqual(e.rewind_credit, .1)
        self.assertAlmostEqual(e.natural_forward, .8)

    def test_actual_abs_travel_drives_bleed_and_preserves_initiating_lineage(self):
        w = world(5)
        e = w.enemies[0]
        bleed = op("bleed", "ApplyStatus", status="bleed", element="blood", per_tile=4, dur=10, max_stacks=1, max_int=1)
        w.run_event([bleed], e, e.x, w.ctx_new(9))
        e.spawn_s = 4.8
        c = w.with_lineage(w.ctx_new(3), "initiator")
        c.propagation_lineage = frozenset({"initiator"})
        w.move_route(e, -1, c)
        self.assertAlmostEqual(w.stats["bleed_forced"], .8)
        self.assertAlmostEqual(w.stats["damage_capped"], .8)
        w.move_route(e, .2, c)
        self.assertAlmostEqual(w.stats["bleed_forced"], 1.6)
        self.assertAlmostEqual(w.stats["by_tower"][9], 1.6)

    def test_field_creation_zero_ticks_exact_boundary_four_and_center_payload(self):
        w = world(5, 4.5, 5.5)
        w.run_event([damage(), field()], w.enemies[0], 5, w.ctx_new(6))
        self.assertEqual(w.stats.get("route.field.tick", 0), 0)
        self.assertEqual(len(w.fields[0].members), 3)
        w.advance(2, dt=.2)
        self.assertEqual(w.stats["route.field.tick"], 4)
        self.assertEqual(w.stats["route.field.contact"], 12)
        self.assertEqual(w.fields, [])
        self.assertAlmostEqual(w.enemies[0].hp, 100000 - 10 - 4 * 1.5)
        self.assertAlmostEqual(w.enemies[1].x, 4.9)
        self.assertLess(w.enemies[2].x, 5.5)
        self.assertAlmostEqual(w.stats["by_tower"][6], 28)

    def test_field_refresh_preserves_anchor_phase_snapshot_and_uid(self):
        w = world(5, 5.5)
        p = field()
        w.run_event([damage(), p], w.enemies[0], 5, w.ctx_new(6))
        f = w.fields[0]
        w.advance(.3, dt=.1)
        w.enemies[0].x = 5.1
        w.run_event([damage(99), p], w.enemies[0], 5.1, w.ctx_new(6))
        self.assertIs(w.fields[0], f)
        self.assertEqual((f.anchor_s, f.next_tick, f.route_tick), (5, .5, 0))
        w.advance(.2, dt=.2)
        self.assertEqual(f.route_tick, 1)
        self.assertAlmostEqual(w.enemies[1].hp, 99998.5)
        self.assertEqual(w.stats["fields"]["route_vortex"], 1)

    def test_current_native_zero_damage_and_independent_source_fields(self):
        w = world(5, 5.4)
        p = field("rewind", False)
        w.run_event([p], w.enemies[0], 5, w.ctx_new(0))
        w.run_event([p], w.enemies[0], 5, w.ctx_new(1))
        self.assertEqual(len(w.fields), 2)
        w.advance(.5, dt=.5)
        self.assertEqual(w.stats["damage_capped"], 0)
        self.assertAlmostEqual(w.enemies[1].x, 5.21)
        self.assertAlmostEqual(w.enemies[1].rewind_credit, .81)

    def test_route_identity_exploration_and_no_route(self):
        w = world(5, 5.2, 5.3)
        w.enemies[1].route_id = 1
        w.enemies[2].explored = False
        w.run_event([gather(), field()], w.enemies[0], 5, w.ctx_new(0))
        w.advance(.5, dt=.5)
        self.assertEqual(w.enemies[1].x, 5.2)
        self.assertEqual(w.enemies[2].x, 5.3)
        self.assertEqual(set(w.fields[0].members), {0})
        w.route_active = False
        w.run_event([gather(), stream(), field()], w.enemies[0], 5, w.ctx_new(0))
        self.assertEqual(w.stats["route.no_route"], 3)
        w.advance(.5)
        self.assertEqual(w.fields, [])

    def test_stream_one_pass_dt_sweep_and_source_exclusion(self):
        results = []
        for dt in (.05, .2):
            w = world(5, 4.8, 4.1, 3.1, 5.2)
            w.run_event([damage(), stream()], w.enemies[0], 5, w.ctx_new(2))
            w.advance(1.2, dt=dt)
            results.append(([e.hp for e in w.enemies], w.stats["prop.PathStream.hit"]))
            self.assertEqual(w.route_streams, [])
        self.assertEqual(results[0], results[1])
        self.assertEqual(results[0], ([99990, 99997, 99997, 99997, 100000], 3))

    def test_stream_mark_slow_payload_and_no_retouch(self):
        w = world(5, 4.8, 4.2)
        slow = op("host.slow", "ApplyStatus", status="slow", pct=.2, dur=3)
        mark = op("host.mark", "ApplyStatus", status="mana_mark", mark_pct=.2, dur=3)
        w.run_event([slow, mark, stream()], w.enemies[0], 5, w.ctx_new(2))
        w.advance(.15, dt=.05)
        self.assertTrue(w.enemies[1].has("slow"))
        self.assertTrue(w.enemies[1].has("mana_mark"))
        w.enemies[1].x = 4.2
        w.advance(1, dt=.05)
        self.assertEqual(w.stats["prop.PathStream.hit"], 2)
        self.assertEqual(w.stats["damage_capped"], 0)

    def test_lethal_source_anchors_field_and_gather_without_corpse_damage(self):
        w = world(5, 5.4)
        w.enemies[0].hp = 1
        w.run_event([damage(), field(), gather()], w.enemies[0], 5, w.ctx_new(0))
        self.assertFalse(w.enemies[0].alive)
        self.assertEqual(w.fields[0].anchor_s, 5)
        self.assertAlmostEqual(w.enemies[1].x, 5.1)
        w.advance(.5)
        self.assertEqual(w.stats["route.field.contact"], 1)

    def test_owner_clear_cancels_stream_fields_and_membership(self):
        w = world(5, 4.5)
        w.run_event([damage(), field(), stream()], w.enemies[0], 5, w.ctx_new(2))
        w.clear_mini_owner(2)
        self.assertEqual(w.route_streams, [])
        self.assertEqual(w.fields, [])
        w.advance(2, dt=.1)
        self.assertEqual(w.enemies[1].hp, 100000)
        self.assertEqual(w.field_event_counts["field_exit.despawned"], 2)

    def test_membership_uses_final_position_and_pushed_out(self):
        w = world(5)
        w.run_event([field("rewind", False, route_radius=.1)], w.enemies[0], 5, w.ctx_new(0))
        w.move_route(w.enemies[0], .5, w.ctx_new(0))
        self.assertEqual(w.fields[0].members, {})
        self.assertEqual(w.field_event_counts["field_exit.pushed_out"], 1)

    def test_forced_bleed_gather_lineage_is_finite(self):
        w = world(5, 5.5)
        p = gather(dist=1)
        bleed = op("bleed", "ApplyStatus", status="bleed", element="blood", per_tile=0, dur=150, max_stacks=1, max_int=1)
        bleed.slots["move"] = [p]
        w.run_event([bleed], w.enemies[0], 5, w.ctx_new(1))
        w.run_event([bleed], w.enemies[1], 5.5, w.ctx_new(1))
        # Start near its movement threshold: forced bleed callback invokes the
        # same gather UID and must keep the initiating UID in its lineage.
        for e in w.enemies:
            e.get("bleed")[0]["acc"] = .9
        w.run_event([p], w.enemies[0], 5, w.ctx_new(1))
        self.assertEqual(w.stats["prop.PathGather.run"], 1)
        self.assertGreater(w.stats.get("lineage.blocked", 0), 0)

    def test_stream_chain_stream_cycle_is_finite(self):
        w = world(5, 4.5, 4, 3.5)
        p = stream()
        chain = op("nested.chain", "ChainTransfer", hops=2, power=1, range=2)
        p.slots["pass"] = [chain]
        chain.slots["jump"] = [p]
        w.run_event([damage(), p], w.enemies[0], 5, w.ctx_new(0))
        w.advance(2, dt=.05)
        self.assertEqual(w.stats["prop.PathStream.run"], 1)
        self.assertGreater(w.stats.get("lineage.blocked", 0), 0)
        self.assertEqual(w.route_streams, [])

    def test_field_self_cycle_blocked_but_natural_ticks_keep_branch(self):
        w = world(5)
        p = field()
        p.slots["vortex"] = [p, damage(1)]
        w.run_event([p], w.enemies[0], 5, w.ctx_new(2))
        w.advance(2, dt=.2)
        self.assertEqual(w.stats["fields"]["route_vortex"], 1)
        self.assertEqual(w.stats["route.field.tick"], 4)
        self.assertEqual(w.stats["lineage.blocked"], 4)
        self.assertAlmostEqual(w.stats["damage_capped"], 4)

    def test_field_enabler_precedes_move_shield_blocks_and_boss_moves_less(self):
        w = world(5, 5.5, 5.6)
        p = field("rewind", False)
        bleed = op("pre.bleed", "ApplyStatus", status="bleed", element="blood", per_tile=4,
                   dur=10, max_stacks=1, max_int=1, event_phase="before_force_move")
        p.slots["vortex"] = [bleed]
        w.enemies[0].shield = 100
        w.enemies[2].kind = "boss"
        w.enemies[2].control_resist = .5
        w.run_event([p], w.enemies[0], 5, w.ctx_new(2))
        w.advance(.5, dt=.5)
        self.assertEqual(w.enemies[0].x, 5)
        self.assertAlmostEqual(w.enemies[1].x, 5.4)
        self.assertAlmostEqual(w.enemies[2].x, 5.55)
        self.assertAlmostEqual(w.stats["bleed_forced"], .6)

    def test_contact_uid_and_delivery_shared_across_pre_carry_post(self):
        w = world(5)
        p = field()
        pre = damage(1)
        pre.params["event_phase"] = "before_force_move"
        p.slots["vortex"] = [pre, damage(2)]
        observations = []
        real = w.deal
        def record(e, amount, element, ctx, *args, **kwargs):
            observations.append((ctx.hit_uid, ctx.valid_hit_uid, ctx.delivery, ctx.tower))
            return real(e, amount, element, ctx, *args, **kwargs)
        w.deal = record
        w.run_event([damage(), p], w.enemies[0], 5, w.ctx_new(8))
        observations.clear()
        w.advance(.5, dt=.5)
        self.assertEqual(len(observations), 3)
        self.assertEqual(len(set(observations)), 1)
        self.assertIn("field:", observations[0][0])
        self.assertEqual(observations[0][0], observations[0][1])
        self.assertEqual(observations[0][3], 8)

    def test_120_seconds_credit_inequality_1_10_50_sources(self):
        for sources in (1, 10, 50):
            w = world(5)
            w.route_end = 1000
            e = w.enemies[0]
            for _ in range(1200):
                w.move(e, .1, False)
                for source in range(sources):
                    w.move_route(e, -.14, w.ctx_new(source))
            self.assertLessEqual(e.route_rewound, 1 + .25 * e.natural_forward + 1e-7)
            self.assertGreater(e.x, 90)


class RouteCorrections(unittest.TestCase):
    def test_realized_pressure_reduces_gather_and_field_movement(self):
        pr = {"node":"route", "n":1, "n0":1}
        w = world(5, 4.5)
        p = gather()
        p.params["pressure"] = pr
        moves = []
        for _ in range(10):
            w.enemies[1].x = 4.5
            w.run_event([p], w.enemies[0], 5, w.ctx_new(0))
            moves.append(w.enemies[1].x - 4.5)
        alpha = w.vnext["pressure"]["alpha"]
        self.assertAlmostEqual(moves[0], .3)
        self.assertAlmostEqual(moves[-1], .3 * 10 ** -alpha)
        self.assertEqual(w.pressure_realized(0, "route"), 10)
        w = world(5)
        p = field("rewind", False)
        p.params["pressure"] = {"node":"field", "n":.1, "n0":.1}
        w.run_event([p], w.enemies[0], 5, w.ctx_new(0))
        w.advance(.5, dt=.5)
        self.assertAlmostEqual(5 - w.enemies[0].x, .1 * 10 ** -alpha)
        self.assertEqual(w.pressure_realized(0, "field"), 1)

    def test_stream_same_node_route_factor_applies_exactly_once(self):
        w = world(5, 4.5, 4)
        p = stream()
        d = damage()
        pressure = {"node":"native.route", "n":1, "n0":1}
        p.params["pressure"] = pressure
        d.params["pressure"] = pressure
        # Direct producer setup excludes the initial root contact from the
        # expected two stream-contact receipts.
        c = sim_routes.capture(w, w.ctx_new(0), w.enemies[0], 5)
        sim_routes.stream(w, p, [d], w.enemies[0], 5, c)
        w.advance(.6, dt=.2)
        alpha = w.vnext["pressure"]["alpha"]
        self.assertAlmostEqual(100000 - w.enemies[1].hp, 3)
        self.assertAlmostEqual(100000 - w.enemies[2].hp, 3 * 2 ** -alpha)
        self.assertEqual(w.pressure_realized(0, "native.route"), 2)

    def test_compiled_scale_once_for_same_node_mixed_stream_and_field(self):
        pressure = {"node":"source", "n":100, "n0":100}
        for family in ("stream", "field"):
            w = world(5, 4.5)
            same = damage(5)  # already compiled from 10 by m=.5
            same.uid = "same.node"
            same.params["pressure"] = pressure
            other = damage(10)
            other.uid = "other.node"
            if family == "stream":
                p = stream()
                p.params.update(scale=.5, pressure=pressure)
                c = sim_routes.capture(w, w.ctx_new(0), w.enemies[0], 5)
                sim_routes.stream(w, p, [same, other], w.enemies[0], 5, c)
                w.advance(.4, dt=.2)
                self.assertAlmostEqual(100000 - w.enemies[1].hp, 3)
            else:
                p = field()
                p.params.update(scale=.5, pressure=pressure)
                c = sim_routes.capture(w, w.ctx_new(0), w.enemies[0], 5)
                c.route_payload = [same, other]
                w.make_field(5, p, c)
                w.advance(.5, dt=.5)
                self.assertAlmostEqual(100000 - w.enemies[1].hp, 1.5)

    def test_compiled_and_realized_stream_scales_each_apply_once(self):
        w = world(5, 4.5)
        p = stream()
        p.params.update(scale=.5, frac=.35, pressure={"node":"source", "n":1, "n0":1})
        d = damage(5)
        d.params["pressure"] = p.params["pressure"]
        w.pressure_window["0|source"] = {0:10}
        c = sim_routes.capture(w, w.ctx_new(0), w.enemies[0], 5)
        sim_routes.stream(w, p, [d], w.enemies[0], 5, c)
        w.advance(.4, dt=.2)
        self.assertAlmostEqual(100000 - w.enemies[1].hp,
                               5 * .35 * 11 ** -w.vnext["pressure"]["alpha"])
        self.assertEqual(w.pressure_realized(0, "source"), 11)

    def test_route_receipts_keep_distinct_payload_nodes(self):
        w = world(5, 4.5)
        p = stream()
        p.params["pressure"] = {"node":"route", "n":1, "n0":1}
        d = damage()
        d.params["pressure"] = {"node":"different.host", "n":1, "n0":1}
        c = sim_routes.capture(w, w.ctx_new(0), w.enemies[0], 5)
        sim_routes.stream(w, p, [d], w.enemies[0], 5, c)
        w.advance(.4, dt=.2)
        self.assertEqual(w.pressure_realized(0, "route"), 1)
        self.assertEqual(w.pressure_realized(0, "different.host"), 1)

    def test_carry_allowlist_preserves_supported_counter(self):
        w = world(5, 4.5)
        counter = op("counter", "ThresholdCounter", threshold=1, burst=2, element="fire")
        incoming = op("incoming", "ModifyIncomingDamage", pct=.1)
        payload = [counter, incoming, damage(), field(), gather(), stream()]
        self.assertEqual([o.family for o in sim_routes.route_payload(w, payload)],
                         ["ThresholdCounter", "ModifyIncomingDamage", "Damage"])
        p = stream()
        c = sim_routes.capture(w, w.ctx_new(0), w.enemies[0], 5)
        sim_routes.stream(w, p, [counter, incoming], w.enemies[0], 5, c)
        w.advance(.4, dt=.2)
        self.assertEqual(w.stats["threshold.counter"], 1)
        self.assertAlmostEqual(w.enemies[1].hp, 99998)

    def test_field_movement_exit_payload_runs_after_carry_and_slot(self):
        w = world(5)
        p = field("rewind", True, route_flow={"mode":"rewind", "dist":.3})
        post = damage(2)
        post.uid = "post"
        exit_op = damage(3)
        exit_op.uid = "exit"
        p.slots["vortex"] = [post]
        w.run_event([damage(), p], w.enemies[0], 5, w.ctx_new(0))
        watcher = Field(5, .1, 10, [], [], 0, "watcher", 0, next_tick=100,
                        event_ops={"field_exit":[exit_op]})
        w.add_field(watcher, "test")
        order = []
        deal = w.deal
        def record(e, amount, element, ctx, *args, **kwargs):
            order.append(kwargs.get("cause", ""))
            return deal(e, amount, element, ctx, *args, **kwargs)
        w.deal = record
        w.advance(.5, dt=.5)
        self.assertEqual(order, ["host.damage", "post", "exit"])
        self.assertEqual(w._route_defer_level, 0)
        self.assertEqual(w._route_field_transitions, [])
        self.assertEqual(watcher.members, {})

    def test_gather_post_is_per_target_and_movement_uses_snapshot_s(self):
        w = world(5, 4.9, 5.3)
        p = gather()
        p.slots["gather"] = [damage(1)]
        observed = []
        deal = w.deal
        def record(e, amount, element, ctx, *args, **kwargs):
            if e.id == 1:
                observed.append(w.enemies[2].x)
                w.enemies[2].x = 5.6
            return deal(e, amount, element, ctx, *args, **kwargs)
        w.deal = record
        w.run_event([p], w.enemies[0], 5, w.ctx_new(0))
        self.assertEqual(observed, [5.3])
        self.assertAlmostEqual(w.enemies[2].x, 5.3)

    def test_stream_post_precedes_next_snapshot_contact(self):
        w = world(5, 4.5, 4)
        p = stream()
        post = damage(1)
        post.uid = "post"
        p.slots["pass"] = [post]
        order = []
        deal = w.deal
        def record(e, amount, element, ctx, *args, **kwargs):
            cause = kwargs.get("cause", "")
            order.append((e.id, cause))
            if e.id == 1 and cause == "post":
                w.enemies[2].x = 8
            return deal(e, amount, element, ctx, *args, **kwargs)
        w.deal = record
        c = sim_routes.capture(w, w.ctx_new(0), w.enemies[0], 5)
        sim_routes.stream(w, p, [damage()], w.enemies[0], 5, c)
        w.advance(.6, dt=.6)
        self.assertEqual(order, [(1,"host.damage"), (1,"post"), (2,"host.damage"), (2,"post")])
        self.assertEqual(w.stats["prop.PathStream.hit"], 2)

    def test_pre_breaking_shield_does_not_admit_carried_status(self):
        w = world(5, 4.5)
        w.enemies[1].shield = 1
        p = stream()
        pre = damage(10)
        pre.params["event_phase"] = "pre_damage"
        p.slots["pass"] = [pre]
        slow = op("carried.slow", "ApplyStatus", status="slow", pct=.5, dur=3)
        c = sim_routes.capture(w, w.ctx_new(0), w.enemies[0], 5)
        sim_routes.stream(w, p, [slow], w.enemies[0], 5, c)
        w.advance(.4, dt=.2)
        self.assertEqual(w.enemies[1].shield, 0)
        self.assertFalse(w.enemies[1].has("slow"))


class Pressure(unittest.TestCase):
    def test_contacts_interval_and_slot_context(self):
        spec = copy.deepcopy(resolver.SPEC)
        spec["vnext"]["pressure"]["route_density"] = 1
        p = field().params
        self.assertEqual(resolver.contacts_per_trigger("CreateGroundField", p, spec), 8.8)
        self.assertEqual(resolver.contacts_per_trigger("PathGather", gather(radius=1.2).params, spec), 2.4)
        self.assertEqual(resolver.contacts_per_trigger("PathStream", stream().params, spec), 1.6)
        h = dict(rate=4, targets=1)
        self.assertEqual(resolver.slot_ctx(h, "field", p, spec)["rate"], 35.2)
        p["tick_interval"] = 1
        self.assertEqual(resolver.slot_ctx(h, "field", p, spec)["rate"], 17.6)

    def test_route_flow_selector_and_default_density(self):
        spec = copy.deepcopy(resolver.SPEC)
        spec["vnext"]["pressure"].pop("route_density", None)
        p = field().params
        p.pop("shape")
        self.assertEqual(resolver.contacts_per_trigger("CreateGroundField", p, spec), 8.8)
        self.assertEqual(resolver.slot_ctx({"rate":4}, "field", p, spec)["rate"], 35.2)
        self.assertEqual(resolver.slot_ctx({"rate":4}, "retarget", stream().params, spec)["rate"], 6.4)

    def test_control_scaling_is_capped_and_activation_is_unchanged(self):
        for m in (.2, 2):
            p = field()
            resolver._scale_op(p, m, 1, resolver.SPEC)
            self.assertEqual(p.params["route_flow"]["dist"], .1 * min(1, m))
            self.assertEqual((p.params["r"], p.params["dur"], p.params["tick_interval"]), (1.1, 2, .5))
            g = gather()
            resolver._scale_op(g, m, 1, resolver.SPEC)
            self.assertEqual(g.params["dist"], .3 * min(1, m))
            self.assertEqual(g.params["route_radius"], 1)


@unittest.skipUnless("wind" in resolver.SPEC["runes"], "Wind spec integration pending")
class Catalog(unittest.TestCase):
    def test_mode_c_wind_preserves_prepared_branches_and_grade_gate(self):
        prepared = "wind3{confluence:[fire2:burn],countercurrent:[ice2:chill]}"
        native = resolver.compile_recipe(prepared)
        replaced = resolver.compile_recipe(f"wind5=({prepared})")
        self.assertEqual(native.to_json()["ops"], replaced.to_json()["ops"])
        self.assertEqual(len(replaced.ops), 3)
        self.assertTrue(any(o.rune == "fire" for o in walk_ops(replaced.ops)))
        self.assertTrue(any(o.rune == "ice" for o in walk_ops(replaced.ops)))
        with self.assertRaises(resolver.RecipeError) as error:
            resolver.compile_recipe(f"wind2=({prepared})")
        self.assertEqual(error.exception.code, "root_grade_too_low")

    def test_fourteen_families_seventy_abilities_and_grade_locks(self):
        self.assertEqual(len(resolver.SPEC["runes"]), 14)
        self.assertEqual(sum(len(r["abilities"]) for r in resolver.SPEC["runes"].values()), 70)
        for g in range(1, 6):
            c = resolver.compile_recipe(f"wind{g}")
            self.assertEqual(len(c.ops), g)
        with self.assertRaises(resolver.RecipeError):
            resolver.parse("fire1{fire_hit:[wind1:confluence]}")

    def test_650_directed_compiles_and_ten_extra_matrix(self):
        recipes = json.loads((ROOT / "tests/fixtures/wind/parity_recipes_650.json").read_text())
        self.assertEqual(len(recipes), 650)
        self.assertEqual(len(set(recipes)), 650)
        for rec in recipes:
            c = resolver.compile_recipe(rec)
            self.assertFalse(c.rejected, rec)
        scenarios = json.loads((ROOT / "tests/fixtures/wind/scenarios_10.json").read_text())
        self.assertEqual(len(scenarios), 10)
        for row in scenarios:
            c = resolver.compile_recipe(row["recipe"])
            self.assertFalse(c.rejected, row["id"])
            for o in walk_ops(c.ops):
                if o.depth > 0 and o.family == "Damage" and row["id"] not in ("F131", "F132"):
                    self.assertNotEqual(o.params.get("element"), "wind", row["id"])
            w = world(5, 4.4, 5.4, 3.9, 4.8)
            for _ in range(5 if row["id"] == "F134" else 1):
                w.run_event(c.ops, w.enemies[0], 5, w.ctx_new(0))
            if row["id"] == "F136":
                for e in w.enemies:
                    w.move(e, 1.1, False)
            w.advance(3, dt=.05)
            tag = row["id"]
            self.assertGreater(w.stats["applications"], 0)
            if tag in ("F131", "F132"):
                self.assertGreater(w.stats["native_attack.invoke"], 0, tag)
                self.assertGreater(w.stats["by_element"].get("wind", 0), 0, tag)
                self.assertIn("route_current", w.stats["fields"], tag)
            else:
                self.assertNotIn("wind", w.stats["by_element"], tag)
            if tag in ("F133", "F134"):
                self.assertGreater(w.stats["prop.PathGather.hit"], 0, tag)
                if tag == "F134":
                    self.assertGreater(w.stats["frozen"], 0, tag)
            if tag in ("F135", "F136"):
                self.assertEqual(w.stats["fields"]["route_current"], 1, tag)
                self.assertGreater(w.stats["route.backward"], 0, tag)
                if tag == "F135":
                    self.assertGreater(w.stats["route.field.refresh"], 0, tag)
                else:
                    self.assertGreater(w.stats["bleed_forced"], 0, tag)
            if tag in ("F137", "F138"):
                self.assertGreater(w.stats["prop.PathStream.hit"], 0, tag)
            if tag in ("F139", "F140"):
                self.assertEqual(w.stats["fields"]["route_vortex"], 1, tag)
                self.assertEqual(w.stats["route.field.tick"], 4, tag)
                self.assertGreater(w.stats["route.forward"], 0, tag)
                self.assertGreater(w.stats["route.backward"], 0, tag)

    def test_mode_b_inherits_real_donor_grade_and_mode_a_only_mechanic(self):
        c = resolver.compile_recipe("fire1{fire_hit:[wind5:wind_hit]}")
        wrapper = next(o for o in c.ops if o.family == "InvokeNativeAttack")
        native = list(walk_ops(wrapper.slots["attack"]))
        self.assertEqual(len(wrapper.slots["attack"]), 5)
        self.assertTrue(any(o.family == "Damage" and o.params["element"] == "wind" for o in native))
        c = resolver.compile_recipe("fire3{fire_hit:[wind5:vortex]}")
        donors = [o for o in walk_ops(c.ops) if o.depth > 0]
        self.assertEqual([o.family for o in donors], ["CreateGroundField"])
        self.assertTrue(donors[0].params["carry_host"])

    def test_inverse_runtime_branches(self):
        for recipe in ("wind5{vortex:[fire2:burn]}", "wind5{vortex:[fire3:fire_hit]}", "wind3{countercurrent:[ice2:chill]}"):
            w = world(5, 5.5, 4.5)
            w.hit(recipe, w.enemies[0], tower=4)
            w.advance(2.1, dt=.05)
            self.assertGreater(w.stats.get("route.field.tick", 0), 0)
            self.assertGreater(w.stats["applications"], 1)


if __name__ == "__main__":
    unittest.main(verbosity=2)
