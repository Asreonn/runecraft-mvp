"""Altar power is a single terminal-strength modifier, not a per-graft multiplier."""
import copy
import sys
import unittest
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'rules/python'))
import resolver as r
import sim


class AltarBlessing(unittest.TestCase):
    def test_identity_round_trip_and_one_time(self):
        node = r.parse('fire3{burn:[electric3:chain]}')
        self.assertTrue(r.bless(node))
        self.assertFalse(r.bless(node))
        text = 'fire3!{burn:[electric3:chain]}'
        self.assertEqual(r.canonical(node), text)
        self.assertEqual(r.canonical(r.parse(text)), text)
        self.assertEqual(r.Node.from_json(node.to_json()), node)
        node.blessed = 1
        with self.assertRaises(r.RecipeError):
            r.validate(node)

    def test_costs_and_activation_unchanged(self):
        for rid in r.SPEC['runes']:
            for grade in range(1, 6):
                text = f'{rid}{grade}'
                self.assertEqual(r.cost(text), r.cost(text + '!'))
                plain, blessed = r.compile_recipe(text), r.compile_recipe(text + '!')
                for a, b in zip(r._walk(plain.ops), r._walk(blessed.ops)):
                    for key, value in a.params.items():
                        if key not in r.BLESSING['damage_params'] + r.BLESSING['main_effect_params'] + ['native']:
                            self.assertEqual(value, b.params[key], (text, key))

    def test_all_damage_once_including_fields_and_minis(self):
        recipes = ['fire5{burn:[electric3{chain:[ice3]}]}',
                   'fire5{fire_hit:[golem3{golem_punch:[fire3:fire_trail]}]}',
                   'volcano5{lava_blob:[hive3{beetle_bite:[blood3]}]}']
        for recipe in recipes:
            node = r.parse(recipe)
            plain = r.compile_recipe(node)
            r.bless(node)
            blessed = r.compile_recipe(node)
            seen = 0
            def compare(a, b):
                nonlocal seen
                for key, value in a.items():
                    if key in r.BLESSING['damage_params'] and isinstance(value, (int, float)):
                        self.assertAlmostEqual(b[key], value * r.BLESSING['multiplier'])
                        seen += 1
                    elif key == 'native':
                        for x, y in zip(value, b[key]): compare(x, y)
            for a, b in zip(r._walk(plain.ops), r._walk(blessed.ops)):
                compare(a.params, b.params)
            self.assertGreater(seen, 1)

    def test_nested_blessings_form_union_without_exponential_power(self):
        plain = 'fire3!{burn:[electric3{chain:[ice3]}]}'
        nested = 'fire3!{burn:[electric3!{chain:[ice3!]}]}'
        self.assertEqual([o.to_json() for o in r.compile_recipe(plain).ops],
                         [o.to_json() for o in r.compile_recipe(nested).ops])

    def test_blessed_donor_does_not_buff_host_or_sibling(self):
        plain = r.compile_recipe('fire3{fire_hit:[ice3,water3]}')
        blessed = r.compile_recipe('fire3{fire_hit:[ice3!,water3]}')
        for a, b in zip(r._walk(plain.ops), r._walk(blessed.ops)):
            if a.rune in ('fire', 'water'):
                self.assertEqual(a.to_json(), b.to_json())
            if a.rune == 'ice' and a.family == 'Damage':
                self.assertAlmostEqual(b.params['amount'], a.params['amount'] * r.BLESSING['multiplier'])

    def test_main_strength_and_live_description(self):
        for recipe, family, key in [('ice3', 'ApplyStatus', 'pct'), ('mana3', 'ManaSiphon', 'siphon')]:
            plain = next(o for o in r.compile_recipe(recipe).ops if o.family == family and key in o.params)
            blessed = next(o for o in r.compile_recipe(recipe + '!').ops if o.family == family and key in o.params)
            expected = plain.params[key] * r.BLESSING['multiplier']
            self.assertAlmostEqual(blessed.params[key], min(expected, 1) if key == 'pct' else expected)
        compiled = r.compile_recipe('fire3!')
        self.assertIn(r.op_text(compiled.ops[0]), r.describe(compiled))

    def test_damage_monotonicity_in_reference_simulation(self):
        recipes = [f'{rid}3' for rid in r.SPEC['runes']]
        recipes += ['fire3{burn:[electric3{chain:[ice3]}]}',
                    'fire3{fire_hit:[golem3{golem_punch:[ice3]}]}',
                    'ice3{freeze:[fire3:fire_trail]}']
        for recipe in recipes:
            node = r.parse(recipe)
            baseline = sim.World([recipe], hp=1e7, count=8, seconds=12).run()
            r.bless(node)
            result = sim.World([r.canonical(node)], hp=1e7, count=8, seconds=12).run()
            self.assertGreaterEqual(result['damage'] + 1e-6, baseline['damage'], recipe)
        print(f'altar monotonicity: {len(recipes)} recipes, zero damage drops')


if __name__ == '__main__':
    unittest.main(verbosity=2)
