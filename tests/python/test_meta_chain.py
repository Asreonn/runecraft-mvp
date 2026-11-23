"""F7 Specialization — electric chain nodes UE01–UE08, UE10 (Python twin of tests/test_meta_chain.gd).
Hop counts, per-hop power, first-hop / late-hop factors, recent-hit and recent-chain memories, bridge search and the
graft seal must match the Godot runtime (scripts/combat.gd chain_mods / _chain_pick)."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import sim


def line(fx=None, gap=0.5, n=6, recipe='electric3'):
    """Six standing enemies on a line with `gap` tiles between them; one electric tower."""
    w = sim.World([recipe], hp=1e9, count=n)
    for i, e in enumerate(w.enemies):
        e.x, e.base_speed = i * gap, 0.0
    w.spec_fx = {k: dict(v) for k, v in (fx or {}).items()}
    return w


def chain(w, target=None):
    t = w.towers[0]
    ops = [o for o in t.hit_ops if o.family == 'ChainTransfer']
    before = dict(w.stats)
    hp0 = {e.id: e.hp for e in w.enemies}
    w.run_event(t.hit_ops, target or w.enemies[0], (target or w.enemies[0]).x, t.root_ctx())
    hit = [e.id for e in w.enemies if e.hp < hp0[e.id]]
    hops = w.stats.get('prop.ChainTransfer.hit', 0) - before.get('prop.ChainTransfer.hit', 0)
    dmg = {e.id: hp0[e.id] - e.hp for e in w.enemies}
    return ops[0] if ops else None, hops, hit, dmg


class Chain(unittest.TestCase):
    def test_baseline(self):
        w = line()
        op, hops, hit, _ = chain(w)
        self.assertIsNotNone(op)
        self.assertEqual(hops, int(op.params['hops']))

    def test_spread_focus_storm_hop_counts(self):
        base = int(chain(line())[0].params['hops'])
        self.assertEqual(chain(line({'chain.spread': {'hops_add': 1, 'hop_power_mult': 0.9}}))[1], base + 1)
        self.assertEqual(chain(line({'chain.focus': {'hops_add': -1, 'hop_power_add': 0.1, 'min_hops': 1}}))[1], max(1, base - 1))
        self.assertEqual(chain(line({'chain.storm_net': {'hops_add': 2, 'decay_after_2': 0.15}}, n=10))[1], base + 2)

    def test_first_hop_power(self):
        _, _, _, d0 = chain(line())
        _, _, _, d1 = chain(line({'chain.first_hop': {'power': 1.1}}))
        first = 1                                  # enemies[1] is the first hop from enemies[0]
        self.assertAlmostEqual(d1[first] / d0[first], 1.1, places=6)
        self.assertAlmostEqual(d1[2], d0[2], places=6)

    def test_storm_net_decay_after_second_hop(self):
        fx = {'chain.storm_net': {'hops_add': 2, 'decay_after_2': 0.15}}
        _, _, _, d0 = chain(line(n=10))
        _, _, _, d1 = chain(line(fx, n=10))
        self.assertAlmostEqual(d1[2], d0[2], places=6)               # hop 2 untouched
        self.assertAlmostEqual(d1[3] / d0[3], 0.85, places=6)        # hop 3 ×0.85

    def test_prefer_unhit(self):
        fx = {'chain.prefer_unhit': {'window_s': 1.5}}
        w = line(fx, gap=0.3)
        # the tower hit enemy 2 a moment ago: from 1, the second hop prefers 3 over the nearer 2
        t = w.towers[0]
        w.deal(w.enemies[2], 1.0, 'electric', t.root_ctx())
        _, _, hit, _ = chain(w)
        self.assertIn(3, hit)
        self.assertGreaterEqual(w.stats.get('chain.prefer_unhit', 0), 1)

    def test_track_load_first_hop(self):
        w = line({'chain.prefer_unhit': {'window_s': 1.5}}, gap=0.3)
        w.deal(w.enemies[1], 1.0, 'electric', w.towers[0].root_ctx())
        self.assertIn(1, chain(w)[2])                 # UE01 alone: the first hop still takes the nearest
        w = line({'chain.prefer_unhit': {'window_s': 1.5}, 'chain.track_load': {'window_s': 3.0}}, gap=0.3)
        w.deal(w.enemies[1], 1.0, 'electric', w.towers[0].root_ctx())
        self.assertNotIn(1, chain(w)[2])              # UE05: from hop 1 on

    def test_no_recent(self):
        fx = {'chain.no_recent': {'window_s': 0.5}}
        w = line(fx)
        _, _, hit1, _ = chain(w)
        _, hops2, hit2, _ = chain(w)
        self.assertTrue(set(hit2) - set(hit1) or hops2 < len(hit1))  # the second chain avoids the first chain's jumps

    def test_bridge(self):
        w = line(gap=3.0)                           # nobody within the chain range
        self.assertEqual(chain(w)[1], 0)
        rng = float(sim.BUD.get('chain_range_tiles', 1.5))
        w = line({'chain.bridge': {'range_mult': 1.5}}, gap=rng * 1.3)
        _, hops, _, _ = chain(w)
        self.assertEqual(hops, 1)                   # one wider search per chain
        self.assertEqual(w.stats.get('chain.bridge'), 1)

    def test_graft_seal(self):
        recipe = 'electric4{chain:[fire2:burn]}'
        w = line(recipe=recipe)
        chain(w)
        burned0 = sum(1 for e in w.enemies if e.has('burn'))
        w = line({'chain.graft_seal': {'power': 1.25}}, recipe=recipe)
        chain(w)
        burned1 = sum(1 for e in w.enemies if e.has('burn'))
        self.assertGreater(burned0, 1)
        self.assertEqual(w.stats.get('chain.graft_seal'), 1)
        self.assertLessEqual(burned1, 2)            # the graft fires on the first hop only (+ the host target)


if __name__ == '__main__':
    unittest.main(verbosity=1)
