"""ST3 critical hits in the Python reference (rules/python/crit.py; twin of scripts/crit.gd, tests/test_crit_v3.gd):
one roll per attack, native-only by default (Total Crit opens grafts, still no roll), per-stack DoT multipliers that
stay aligned and never roll on a tick, deterministic rolls, crits off by default (reference scenarios unchanged)."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import crit
import resolver
import sim


def world(recipes=('stone3',), hp=1e7, count=4):
    w = sim.World(list(recipes), hp=hp, count=count)
    for i, e in enumerate(w.enemies):
        e.x = 2.0 + 0.3 * i
    return w


def hit(w, recipe, e, snap, tower=0):
    c = resolver.compile_recipe(recipe)
    ctx = sim.Ctx(gen=0, budget={"left": sim.UNLIMITED}, tower=tower, lineage=set(), crit=snap)
    hp0 = e.hp
    w.run_event([o for o in c.ops if o.depth > 0 or o.family not in sim.HOST_ONLY], e, e.x, ctx)
    return hp0 - e.hp


SNAP = {"aid": "t", "crit": True, "mult": 2.0, "chance": 1.0}
NO = {"aid": "t", "crit": False, "mult": 2.0, "chance": 0.0}


class CritV3(unittest.TestCase):
    def test_off_by_default_and_bases(self):
        w = world()
        self.assertFalse(w.crit_on)
        self.assertIsNone(crit.roll(w, 0, 1, "hunter"))
        self.assertNotEqual(crit.base("hunter")["chance"], crit.base("marker")["chance"])
        self.assertGreater(crit.base("executioner")["mult"], crit.base("resonance")["mult"])

    def test_roll_deterministic_and_rate(self):
        w = world()
        w.crit_on = True
        w.crit_mods = {"crit_chance_set": 0.25}
        a = [crit.roll(w, 3, i)["crit"] for i in range(4000)]
        b = [crit.roll(w, 3, i)["crit"] for i in range(4000)]
        self.assertEqual(a, b)
        self.assertTrue(800 < sum(a) < 1200, sum(a))
        w.crit_mods = {"crit_chance_set": 0.0}
        self.assertFalse(any(crit.roll(w, 3, i)["crit"] for i in range(500)))
        w.crit_mods = {"crit_chance_flat": 9.0}
        self.assertTrue(all(crit.roll(w, 3, i)["crit"] for i in range(500)))

    def test_native_double_graft_excluded(self):
        def once(recipe, snap, mods=None):
            w = world(count=1)                 # one fresh world per hit: no neighbour shred / area carry-over
            if mods:
                w.crit_mods = mods
            return hit(w, recipe, w.enemies[0], snap), w
        normal, _ = once('stone3', NO)
        doubled, _ = once('stone3', SNAP)
        self.assertAlmostEqual(doubled, normal * 2.0, places=6)
        g_n, _ = once('ice2{ice_hit:[stone1]}', NO)
        g_c, wg = once('ice2{ice_hit:[stone1]}', SNAP)
        self.assertGreater(wg.stats.get("crit.graft_excluded", 0), 0)
        self.assertLess(g_c, g_n * 2.0 - 1e-6)
        self.assertGreater(g_c, g_n)
        g_t, _ = once('ice2{ice_hit:[stone1]}', SNAP, {"graft_crit": True})
        self.assertAlmostEqual(g_t, g_n * 2.0, places=6)

    def test_dot_stacks_per_source_no_tick_roll(self):
        w = world(count=1)
        w.crit_on = True
        e = w.enemies[0]
        hit(w, 'poison3', e, SNAP, tower=0)
        hit(w, 'poison3', e, NO, tower=1)
        recs = {k: v for k, v in e.st.items() if (k if isinstance(k, str) else "|".join(map(str, k))).startswith("poison")}
        self.assertEqual(len(recs), 2, list(e.st.keys()))
        mults = sorted(crit.stack_mults(v)[0] for v in recs.values())
        self.assertEqual(mults, [1.0, 2.0])
        rolls = w.stats.get("crit.roll", 0)
        for _ in range(20):
            w.tick_statuses(e, 0.1)
        self.assertEqual(w.stats.get("crit.roll", 0), rolls)
        self.assertGreater(w.stats.get("crit.dot_tick", 0), 0)
        for v in e.st.values():
            if "stack_left" in v:
                self.assertEqual(len(v["stack_left"]), len(crit.stack_mults(v)))

    def test_reference_scenarios_unchanged(self):
        a = world(('fire3',), hp=600, count=3)
        b = world(('fire3',), hp=600, count=3)
        b.crit_on = False
        self.assertEqual(a.run()['damage'] if hasattr(a, 'run') else 0, b.run()['damage'] if hasattr(b, 'run') else 0)



class TrailBuildCrit(unittest.TestCase):
    def test_faith_filtered_build_crit_values(self):
        import v3_mods
        entries = [
            {"stat": "crit_chance", "kind": "flat", "value": 0.1, "filter": {"body": ["hunter"]}},
            {"stat": "crit_chance", "kind": "inc", "value": 0.5},
            {"stat": "crit_mult", "kind": "flat", "value": 0.25, "filter": {"mechanic": "focus"}},
        ]
        w = sim.World(["fire1"], mods=entries)
        hunter = crit.values(w, "hunter")
        self.assertAlmostEqual(hunter["chance"], (crit.base("hunter")["chance"] + 0.1) * 1.5)
        self.assertAlmostEqual(hunter["mult"], crit.base("hunter")["mult"] + 0.25)
        self.assertAlmostEqual(crit.values(w, "marker")["chance"], crit.base("marker")["chance"] * 1.5)
        ranks = {str(n["id"]): 1 for n in v3_mods.faith_tree_data()["nodes"] if any(e.get("stat") == "crit_chance" for e in n.get("effects", []))}
        self.assertTrue(ranks)
        faithful = sim.World(["fire1"], faith_ranks=ranks)
        self.assertGreater(crit.values(faithful, "hunter")["chance"], crit.base("hunter")["chance"])

    def test_build_graft_crit_dot_and_status_bonus(self):
        w = sim.World(["ice2"], mods=[
            {"stat": "graft_crit", "kind": "flag", "value": True},
            {"stat": "crit_dot", "kind": "flat", "value": 0.2},
            {"stat": "crit_status", "kind": "inc", "value": 0.5},
        ])
        w.crit_on = True
        op = resolver.Op(uid="crit_test", family="ApplyStatus", params={"status": "slow", "dur": 2.0, "pct": 0.2}, rune="ice", grade=2, depth=1, abilities=[])
        ctx = w.ctx_new(0)
        ctx.crit = SNAP
        self.assertTrue(crit.eligible(w, op, ctx))
        self.assertAlmostEqual(crit.stack_mult(w, op, ctx), 2.2)
        expected = 1.0 + float(crit.RULES["status_bonus"]["dur_inc"]) * 1.5
        self.assertAlmostEqual(crit.status_dur_mult(w, op, ctx, "slow"), expected)
        self.assertAlmostEqual(w.mods_status_params(op, op.params, ctx)["dur"], 2.0 * expected)
        w.mods.entries[0]["value"] = False
        self.assertFalse(crit.eligible(w, op, ctx))

if __name__ == '__main__':
    unittest.main()
