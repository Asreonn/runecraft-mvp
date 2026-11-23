"""AO6 policy and compiler behavior, including economy isolation and single area scaling."""
import copy
from pathlib import Path
import sys
import unittest
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import resolver as r


class ArmyBalance(unittest.TestCase):
    def test_approved_coefficient_selection(self):
        c = r.SPEC['coefficients']
        # BA18 (user, 2026-11-06): no graft-depth damage penalty (0.80 -> 1.0); B host_grade_scale 0.15.
        self.assertEqual((c['depth_damage'], c['depth_economy'], c['width_decay'], c['depth_control']), (1.0, .72, .75, .85))
        self.assertEqual(c['host_grade_scale'], .15)
        self.assertEqual([r.SPEC['carriers'][x]['coef'] for x in ('dot_tick', 'status_apply', 'field', 'impact_area')], [.45, .60, .30, .60])

    def test_compiled_economy_rates_preserved(self):
        ops = r.compile_recipe('fire3{fire_hit:[mana3:mana_siphon]}').ops
        siphon = next(o for o in r._walk(ops) if o.family == 'ManaSiphon')
        # vNext/V4: Mode B mana_siphon invokes Mana's native attack; ManaSiphon keeps the single pressure econ scaling.
        self.assertAlmostEqual(siphon.params['siphon'], r.grade_stats(r.SPEC['runes']['mana'], 3)['siphon'] * siphon.params['pressure']['econ'])

    def test_area_applied_once_to_nested_field_and_not_direct_dot_or_radius(self):
        # vNext: area_secondary_damage is superseded by the pressure model;
        # parameters (r, dur, hops, n, dps, frac, amount) keep their authored design values without separate area scaling.
        spec = copy.deepcopy(r.SPEC)
        spec['coefficients']['area_secondary_damage'] = .6
        unscaled = copy.deepcopy(spec)
        unscaled['coefficients']['area_secondary_damage'] = 1.
        def walk(ops):
            for op in ops:
                yield op
                for children in op.slots.values(): yield from walk(children)
        for recipe in ['meteor3', 'fire3', 'volcano4', 'fire5{fire_hit:[fire3:fire_trail]}']:
            a = list(walk(r.compile_recipe(recipe, spec).ops))
            b = list(walk(r.compile_recipe(recipe, unscaled).ops))
            for op, old in zip(a, b):
                self.assertEqual(op.uid, old.uid)
                for key in ('r', 'dur', 'hops', 'n', 'dps', 'amount'):
                    self.assertEqual(op.params.get(key), old.params.get(key))
                if op.family == 'AreaImpact': self.assertAlmostEqual(op.params['frac'], old.params['frac'])
                if op.family == 'CreateGroundField':
                    for n, prior in zip(op.params['native'], old.params['native']):
                        if n['family'] == 'Damage': self.assertAlmostEqual(n['amount'], prior['amount'])
                if op.family == 'ApplyStatus' and 'trail_dps' in op.params:
                    self.assertAlmostEqual(op.params['trail_dps'], old.params['trail_dps'])


if __name__ == '__main__': unittest.main()
