#!/usr/bin/env python3
"""Standalone V4 geometry acceptance using the real Python combat world."""

from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "rules" / "python"))

from resolver import Op
from sim import Enemy, World
import sim_geometry as geo


def op(uid, family, **params):
    return Op(uid=uid, family=family, params=params, rune="", grade=1, depth=0, abilities=[])


def damage(uid="host", amount=10.0, **params):
    return op(uid, "Damage", amount=amount, element="arcane", **params)


class GeometryWorld(World):
    def __init__(self, *positions):
        super().__init__([])
        self.enemies = [Enemy(i, x, 200, 200, armor=0.0) for i, x in enumerate(positions)]
        self.calls = []
        self.hits = []
        self.control_calls = []
        self.ctx = self.ctx_new(0)

    def apply_payload(self, payload, e, ctx, *args, **kwargs):
        if payload:
            self.calls.append(("payload", e.id, [o.uid for o in payload], ctx.hit_uid))
        return super().apply_payload(payload, e, ctx, *args, **kwargs)

    def deal(self, e, amount, element, ctx, *args, **kwargs):
        # Real World.apply_payload has already replaced the context here.
        assert ctx.hit_uid == ctx.valid_hit_uid and ctx.hit_uid
        self.hits.append((self.t, e.id, amount, ctx.hit_uid))
        return super().deal(e, amount, element, ctx, *args, **kwargs)

    def run_event(self, ops, target, pos, ctx, carrier="hit"):
        self.calls.append(("event", target.id, [o.uid for o in ops], ctx.hit_uid))
        return super().run_event(ops, target, pos, ctx, carrier)

    def control_dur(self, e, d):
        self.control_calls.append((e.id, d))
        return super().control_dur(e, d)

    def tick_waves(self, dt):
        self.t += dt
        geo.step_waves(self, dt)

    def advance_timers(self, seconds):
        # World.advance runs the real scheduler without moving the enemies.
        self.advance(seconds, dt=0.01)

    def hit_ids(self):
        return [hit[1] for hit in self.hits]


class GeometryTests(unittest.TestCase):
    def test_focus_priority_nearest_fallback_and_eid_ties(self):
        w = GeometryWorld(-0.3, 0.3, 0.1, 1.5)
        a, b, c, d = w.enemies
        d.st["focus"] = {"left": 1.0}
        a.st["conductive"] = {"left": 1.0}
        shuffled = [b, d, a, c]
        self.assertEqual(geo.focus_prioritize(shuffled, 0), [d, c, a, b])
        self.assertEqual(geo.focus_prioritize(shuffled, 0, ["conductive", "focus"]), [a, d, c, b])
        self.assertEqual(geo.focus_prioritize(shuffled, 0, []), [c, a, b, d])
        self.assertEqual(shuffled, [b, d, a, c])

    def test_hit_uid_delegates_and_fallback_is_unique_in_same_frame(self):
        from types import SimpleNamespace
        fallback = SimpleNamespace()
        ids = [geo.make_hit_uid(fallback, "ring", "node", 4) for _ in range(3)]
        self.assertEqual(len(set(ids)), 3)
        self.assertTrue(all(uid.startswith("ring|node|4|") for uid in ids))
        other = SimpleNamespace()
        self.assertEqual(geo.make_hit_uid(other, "ring", "node", 4), ids[0])
        w = GeometryWorld()
        world_ids = [geo.make_hit_uid(w, "ring", "node", 4) for _ in range(3)]
        self.assertEqual(len(set(world_ids)), 3)
        self.assertTrue(all(uid.startswith("ring|4|") for uid in world_ids))
        w.next_hit_uid = lambda tag, eid: f"runtime:{tag}:{eid}"
        self.assertEqual(geo.make_hit_uid(w, "wave", "node", 7), "runtime:wave:7")

    def test_ring_sweeps_center_and_distances_once_each(self):
        w = GeometryWorld(2.0, -0.6, 0.0, 0.6, 4.0)
        p = op("ring", "ExpandingRing", r=2.5, speed=1.0, front_width=0.2)
        geo.expanding_ring(w, p, p.params, [damage()], None, 0, w.ctx, [], [], "arcane", 1.0)
        self.assertEqual(w.stats["prop.ExpandingRing.start"], 1)
        self.assertNotIn("ring.scheduled", w.stats)
        self.assertEqual(w.hit_ids(), [])
        w.tick_waves(0.1)
        self.assertEqual(w.hit_ids(), [2])
        w.tick_waves(0.5)
        self.assertEqual(w.hit_ids(), [2, 1, 3])
        for dt in (0.1, 0.7, 0.7, 0.8, 0.1):
            w.tick_waves(dt)
        self.assertEqual(w.hit_ids(), [2, 1, 3, 0])
        self.assertLess(w.hits[2][0], w.hits[3][0])
        self.assertEqual(len({hit[3] for hit in w.hits}), 4)
        self.assertEqual(w.stats["prop.ExpandingRing.hit"], 4)
        self.assertEqual(w.active_waves, [])

    def test_ring_delay_center_exclusion_and_late_graft(self):
        w = GeometryWorld(0.1, 0.5, 0.6)
        w.spec_fx["graft.delayed_warning"] = {"power": 2.0, "delay_s": 0.25}
        p = op("delayed-ring", "ExpandingRing", r=1.0, center_exclude=0.5, delay=0.25)
        p.depth = 1
        geo.expanding_ring(w, p, p.params, [damage()], None, 0, w.ctx, [], [], "arcane", 1.0)
        self.assertEqual(w.stats["ring.scheduled"], 1)
        w.advance_timers(0.49)
        self.assertNotIn("prop.ExpandingRing.start", w.stats)
        w.advance_timers(0.01)
        self.assertEqual(w.stats["prop.ExpandingRing.start"], 1)
        self.assertEqual(w.stats["graft.delayed_warning"], 1)
        w.tick_waves(0.01)
        self.assertEqual(w.hit_ids(), [])
        w.tick_waves(0.65)
        self.assertEqual(w.hit_ids(), [1, 2])
        self.assertEqual([hit[2] for hit in w.hits], [10.0, 10.0])

    def test_scheduled_and_active_waves_cancel_by_owner_epoch(self):
        w = GeometryWorld(0.4)
        delayed = op("later", "ExpandingRing", delay=0.2)
        immediate = op("wave", "TravelingWave")
        geo.expanding_ring(w, delayed, delayed.params, [damage()], None, 0, w.ctx, [], [], "arcane", 1.0)
        geo.traveling_wave(w, immediate, immediate.params, [damage()], None, 0, w.ctx, [], [], "arcane", 1.0)
        w.mini_owner_epochs[0] = 1
        w.advance_timers(0.25)
        w.tick_waves(0.2)
        self.assertEqual(w.active_waves, [])
        self.assertEqual(w.hit_ids(), [])
        self.assertNotIn("prop.ExpandingRing.start", w.stats)

    def test_wave_uses_target_origin_and_sweeps_forward_once(self):
        w = GeometryWorld(10, 8, 9.6, 10.4, 7)
        w.ctx.dir = (-2, 0.2)
        p = op("wave", "TravelingWave", shape="fan", length=2.25, speed=1.0, front_width=0.2)
        geo.traveling_wave(w, p, p.params, [damage()], w.enemies[0], 0, w.ctx, [], [], "arcane", 1.0)
        self.assertEqual(w.stats["prop.TravelingWave.start"], 1)
        self.assertEqual(w.hit_ids(), [])
        w.tick_waves(0.5)
        self.assertEqual(w.hit_ids(), [2])
        w.tick_waves(0.2)
        w.tick_waves(1.4)
        self.assertEqual(w.hit_ids(), [2, 1])
        self.assertLess(w.hits[0][0], w.hits[1][0])
        self.assertEqual(w.stats["prop.TravelingWave.hit"], 2)
        w.tick_waves(0.3)
        self.assertEqual(w.active_waves, [])

    def test_strip_origin_can_opt_in_and_travel_has_no_intrinsic_stun(self):
        w = GeometryWorld(1.0, 1.2)
        p = op("strip", "TravelingWave", shape="strip", exclude_origin_target=False, stun=5.0)
        geo.traveling_wave(w, p, p.params, [damage()], w.enemies[0], 0, w.ctx, [], [], "arcane", 1.0)
        w.tick_waves(0.1)
        self.assertEqual(w.hit_ids(), [0, 1])
        self.assertEqual([e.stun_until for e in w.enemies], [-1.0, -1.0])

    def test_wave_merges_pre_phase_and_defers_nested_events_until_batch_end(self):
        w = GeometryWorld(0.5, 0.6)
        p = op("ring", "ExpandingRing")
        carry = [damage(event_order=20)]
        pre = damage("pre", event_phase="pre_damage", event_order=10)
        native = damage("native")
        post = damage("post")
        geo.expanding_ring(w, p, p.params, carry, None, 0, w.ctx, [native], [pre, post], "arcane", 1.0)
        carry.clear()
        w.tick_waves(0.5)
        first, second = w.calls[0][3], w.calls[2][3]
        self.assertNotEqual(first, second)
        self.assertEqual(w.calls, [
            ("payload", 0, ["pre", "host"], first),
            ("payload", 0, ["native"], first),
            ("payload", 1, ["pre", "host"], second),
            ("payload", 1, ["native"], second),
            ("event", 0, ["post"], first),
            ("payload", 0, ["post"], first),
            ("event", 1, ["post"], second),
            ("payload", 1, ["post"], second),
        ])

    def test_scatter_offset_timing_and_no_meteor_effects(self):
        # n=3, spread=1, tower=0 projects to x offsets +0.45, -0.50, -0.225.
        w = GeometryWorld(5, 4.5, 4.775, 5.45, 8)
        w.enemies[4].st["focus"] = {"left": 1.0}
        p = op("scatter", "ScatteredImpacts", n=3, spread=1, r=0.06, delay=0.2, stagger_s=0.1)
        geo.scattered_impacts(w, p, p.params, [damage()], w.enemies[0], 0, w.ctx, [], [], "arcane", 1.0)
        w.enemies[0].x = 10
        self.assertEqual(w.stats["prop.ScatteredImpacts.scheduled"], 3)
        self.assertEqual(w.hit_ids(), [])
        w.advance_timers(0.19)
        self.assertEqual(w.hit_ids(), [])
        w.advance_timers(0.01)
        self.assertEqual(w.hit_ids(), [3])
        w.advance_timers(0.1)
        self.assertEqual(w.hit_ids(), [3, 1])
        w.advance_timers(0.1)
        self.assertEqual(w.hit_ids(), [3, 1, 2])
        self.assertEqual([round(hit[0], 4) for hit in w.hits], [0.2, 0.3, 0.4])
        self.assertEqual(w.stats["prop.ScatteredImpacts.impact"], 3)
        self.assertEqual(w.stats["prop.ScatteredImpacts.hit"], 3)
        self.assertFalse(any("meteor" in key for key in w.stats))
        self.assertEqual(w.pending_meteors, {})

    def test_scatter_shared_target_gets_unique_uids_without_compounding_power(self):
        w = GeometryWorld(0)
        w.spec_fx["graft.delayed_warning"] = {"power": 2.0, "delay_s": 0.1}
        p = op("scatter", "ScatteredImpacts", spread=0, delay=0, stagger_s=0, frac=0.5)
        p.depth = 1
        geo.scattered_impacts(w, p, p.params, [damage()], None, 0, w.ctx, [], [], "arcane", 1.0)
        w.advance_timers(0.1)
        self.assertEqual(w.hit_ids(), [0, 0, 0])
        self.assertEqual(len({hit[3] for hit in w.hits}), 3)
        self.assertEqual([hit[2] for hit in w.hits], [10.0] * 3)
        self.assertEqual(w.stats["graft.delayed_warning"], 3)

    def test_scatter_epoch_cancels_remaining_impacts(self):
        w = GeometryWorld(0)
        p = op("scatter", "ScatteredImpacts", spread=0, delay=0.1, stagger_s=0.1)
        geo.scattered_impacts(w, p, p.params, [damage()], None, 0, w.ctx, [], [], "arcane", 1.0)
        w.advance_timers(0.1)
        w.clear_mini_owner(0)
        w.advance_timers(0.25)
        self.assertEqual(w.stats["prop.ScatteredImpacts.impact"], 1)
        self.assertEqual(w.hit_ids(), [0])

    def test_splash_caps_targets_and_prioritizes_local_focus(self):
        w = GeometryWorld(0, 0.1, 0.3, 0.6, 0.4, 3)
        for i in (0, 3, 4, 5):
            w.enemies[i].st["focus"] = {"left": 1.0}
        p = op("splash", "AreaImpact", shape="splash", max_targets=2, r=1.0, frac=0.5)
        geo.area_impact_v4(w, p, p.params, [damage()], w.enemies[0], 0, w.ctx, [], {0, 4}, [], [], "arcane", 1.0)
        self.assertEqual(w.hit_ids(), [3, 1])
        self.assertEqual(w.stats["prop.AreaImpact.splash"], 1)
        self.assertEqual(w.stats["prop.AreaImpact.hit"], 2)

    def test_disc_is_instant_and_visited_origin_keeps_native_and_slot_only(self):
        w = GeometryWorld(0, 0.1, 1.1)
        p = op("disc", "AreaImpact", r=1.0, frac=0.6)
        deferred = []
        geo.area_impact_v4(w, p, p.params, [damage()], w.enemies[0], 0, w.ctx, deferred, {0},
                           [damage("native", 2)], [damage("post")], "arcane", 1.0)
        self.assertEqual([call[1:3] for call in w.calls], [(0, ["native"]), (1, ["host"]), (1, ["native"])])
        self.assertEqual([e.id for _, e, _ in deferred], [0, 1])
        self.assertEqual(deferred[0][2].carried, [])
        self.assertEqual(w.stats["prop.AreaImpact.hit"], 1)
        self.assertEqual(w.t, 0.0)

    def test_ground_slam_skips_airborne_and_uses_control_resistance(self):
        w = GeometryWorld(0.1, 0.3, 0.5, 2)
        grounded, airborne, lethal, far = w.enemies
        airborne.airborne = True
        lethal.hp = 1.0
        grounded.control_resist = 0.25
        p = op("slam", "AreaImpact", shape="ground_slam", grounded_only=True, stagger_dur=0.4, r=1, frac=0.5)
        geo.area_impact_v4(w, p, p.params, [damage()], None, 0, w.ctx, [], set(), [], [], "arcane", 1.0)
        self.assertEqual(w.hit_ids(), [0, 2])
        self.assertEqual(len(w.control_calls), 1)
        self.assertEqual(w.control_calls[0][0], grounded.id)
        self.assertAlmostEqual(w.control_calls[0][1], 0.3)
        self.assertAlmostEqual(grounded.stun_until, 0.3)
        self.assertEqual([airborne.stun_until, lethal.stun_until, far.stun_until], [-1.0] * 3)
        self.assertEqual(w.stats["prop.AreaImpact.ground_slam"], 1)
        self.assertEqual(w.stats["stun.ground_slam"], 1)

    def test_repeated_ground_slam_does_not_extend_stun_indefinitely(self):
        w = GeometryWorld(0.1)
        p = op("slam", "AreaImpact", shape="ground_slam", stagger_dur=0.4, r=1)
        for i in range(12):
            w.t = 0.2 * i
            geo.area_impact_v4(w, p, p.params, [], None, 0, w.ctx, [], set(), [], [], "arcane", 1.0)
        self.assertLess(w.enemies[0].stun_until, w.t + 0.2)
        self.assertGreater(w.stats["control.resisted"], 0.0)

    def test_pierce_follows_ray_and_hop_power_with_eid_ties(self):
        w = GeometryWorld(3, 2, 2.6, 2.6, 3.1, 0)
        w.ctx.dir = (-1, 0)
        p = op("ray", "Pierce", n=3, range=2.5, power=0.5)
        p.slots["pierce"] = [damage("pierce-slot")]
        deferred = []
        visited = {0}
        geo.pierce_v4(w, p, p.params, [damage()], w.enemies[0], 0, w.ctx, deferred, visited, [], 1.0, "arcane")
        self.assertEqual(w.hit_ids(), [2, 3, 1])
        self.assertEqual([hit[2] for hit in w.hits], [5.0, 2.5, 1.25])
        self.assertEqual([e.id for _, e, _ in deferred], [2, 3, 1])
        self.assertEqual([c.dir for _, _, c in deferred], [-1.0] * 3)
        self.assertEqual(w.stats["prop.Pierce.hit"], 3)
        self.assertEqual(visited, {0, 1, 2, 3})

    def test_nondirectional_pierce_keeps_nearest_fallback(self):
        w = GeometryWorld(0, -0.2, 0.4, 1.1)
        p = op("fallback", "Pierce", directional=False, n=3)
        geo.pierce_v4(w, p, p.params, [damage()], w.enemies[0], 0, w.ctx, [], set(), [], 1.0, "arcane")
        self.assertEqual(w.hit_ids(), [1, 2])
        self.assertEqual(w.stats["prop.Pierce.no_target"], 1)

    def test_prism_selects_distinct_preferred_targets_across_1d_sectors(self):
        w = GeometryWorld(0, 0.1, 0.4, 0.5, -0.2, 2.1)
        w.enemies[2].st["conductive"] = {"left": 1.0}
        w.enemies[3].st["focus"] = {"left": 1.0}
        w.enemies[4].st["focus"] = {"left": 1.0}
        # Default +-35 deg spread exceeds the 30 deg sector cone for collinear forward targets.
        default_prism = op("prism-default", "Fork")
        geo.angle_split_fork(w, default_prism, default_prism.params, [damage()], w.enemies[0], 0, w.ctx, [], set(), [], [], "arcane", 1.0)
        self.assertEqual(w.hit_ids(), [])
        p = op("prism", "Fork", spread_deg=25)
        visited = set()
        geo.angle_split_fork(w, p, p.params, [damage()], w.enemies[0], 0, w.ctx, [], visited, [], [], "arcane", 1.0)
        self.assertEqual(w.hit_ids(), [3, 2])
        self.assertEqual(visited, {0, 2, 3})
        self.assertEqual(w.stats["prop.Prism.hit"], 2)
        self.assertEqual(w.stats["prop.Fork.hit"], 2)

    def test_prism_single_sector_and_wide_reverse_projection(self):
        w = GeometryWorld(0.5, -0.3)
        p = op("single", "Fork", k=1)
        w.ctx.dir = -1.0
        geo.angle_split_fork(w, p, p.params, [damage()], None, 0, w.ctx, [], set(), [], [], "arcane", 1.0)
        self.assertEqual(w.hit_ids(), [1])
        w.ctx.dir = 1.0
        p = op("wide", "Fork", k=3, spread_deg=150)
        geo.angle_split_fork(w, p, p.params, [damage()], None, 0, w.ctx, [], set(), [], [], "arcane", 1.0)
        self.assertEqual(w.hit_ids(), [1, 1, 0])
        self.assertEqual(w.stats["prop.Fork.miss"], 1)


if __name__ == "__main__":
    unittest.main(verbosity=2)
