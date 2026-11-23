#!/usr/bin/env python3
"""BA18 B: coefficients.host_grade_scale scales grafted damage by host grade - donor grade (off by default)."""
import copy
import sys
import unittest
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import resolver


def ops(recipe, k):
    spec = copy.deepcopy(resolver.SPEC)
    spec['vnext']['pressure']['quality_host_grade'] = k
    spec['coefficients']['host_grade_scale'] = k
    spec['coefficients'].pop('v1', None)
    return resolver.compile_recipe(recipe, spec).ops


def damage(js):
    out = []
    def walk(op):
        if op.family == 'Damage':
            out.append((op.depth, op.grade, op.params['amount']))
        for kids in op.slots.values():
            for k in kids:
                walk(k)
    for op in js:
        walk(op)
    return out


class HostGradeScale(unittest.TestCase):
    def test_zero_is_identity(self):
        # 0 (or a missing key) must reproduce the base compiler without quality scaling.
        spec = copy.deepcopy(resolver.SPEC)
        spec['vnext']['pressure']['quality_host_grade'] = 0.0
        spec['coefficients'].pop('host_grade_scale', None)
        js = lambda o: [x.to_json() for x in o]
        self.assertEqual(js(ops('fire5{fire_hit:[ice2]}', 0.0)), js(resolver.compile_recipe('fire5{fire_hit:[ice2]}', spec).ops))

    def test_locked_value(self):
        self.assertEqual(resolver.SPEC['vnext']['pressure'].get('quality_host_grade', resolver.SPEC['coefficients'].get('host_grade_scale')), 0.15)

    def test_scales_grafts_only(self):
        base = damage(ops('fire5{fire_hit:[ice2]}', 0.0))
        up = damage(ops('fire5{fire_hit:[ice2]}', 0.2))
        self.assertEqual(len(base), len(up))
        for (d, g, a), (_, _, b) in zip(base, up):
            want = a if d == 0 else a * (1 + 0.2 * max(0, 5 - g))
            self.assertAlmostEqual(b, want, places=6)
        self.assertTrue(any(d > 0 for d, _, _ in base))

    def test_equal_or_higher_donor_unchanged(self):
        js = lambda o: [x.to_json() for x in o]
        self.assertEqual(js(ops('fire3{fire_hit:[ice3]}', 0.0)), js(ops('fire3{fire_hit:[ice3]}', 0.5)))
        self.assertEqual(js(ops('fire2{fire_hit:[ice4]}', 0.0)), js(ops('fire2{fire_hit:[ice4]}', 0.5)))

    def test_nested_uses_tower_host(self):
        base = damage(ops('electric5{chain:[fire3{fire_hit:[ice3]}]}', 0.0))
        up = damage(ops('electric5{chain:[fire3{fire_hit:[ice3]}]}', 0.1))
        deep = [(a, b) for (d, g, a), (_, _, b) in zip(base, up) if d == 2]
        self.assertTrue(deep)
        for a, b in deep:
            self.assertAlmostEqual(b, a * 1.2, places=2)


if __name__ == '__main__':
    unittest.main()
