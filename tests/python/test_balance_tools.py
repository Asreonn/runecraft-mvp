#!/usr/bin/env python3
"""Regression contract: in-memory overlays and source provenance, no data writes."""
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / 'rules/python'), str(ROOT / 'tools')]
from data_override import deep_merge, load_data, patches
from balance_common import fingerprints, run_godot
from balance_audit import json_lines, inventory
from balance_suite import comparables, snapshot


class BalanceTools(unittest.TestCase):
    def setUp(self):
        (ROOT / 'tests/artifacts').mkdir(exist_ok=True)
        self.temp = tempfile.TemporaryDirectory(prefix='balance-regression-', dir=ROOT / 'tests/artifacts')
        self.directory = Path(self.temp.name)
        self.before = fingerprints()
        self.old_env = patch.dict(os.environ)
        self.old_env.start()
        os.environ.pop('RUNECRAFT_BALANCE_OVERRIDE', None)

    def tearDown(self):
        self.assertEqual(self.before, fingerprints())
        self.old_env.stop()
        self.temp.cleanup()

    def overlay(self, value):
        path = self.directory / 'overlay.json'
        path.write_text(json.dumps(value))
        os.environ['RUNECRAFT_BALANCE_OVERRIDE'] = str(path)
        return path

    def test_recursive_merge_replaces_array_without_mutation(self):
        base = {'x': {'a': 1, 'b': [2, 3]}, 'y': 9}
        self.assertEqual(deep_merge(base, {'x': {'b': [4]}}), {'x': {'a': 1, 'b': [4]}, 'y': 9})
        self.assertEqual(base['x']['b'], [2, 3])

    def test_named_multiple_files_and_bare_mechanics(self):
        self.overlay({'economy': {'mana_regen_per_s': 987.25}})
        self.assertEqual(load_data(ROOT / 'data/rune_mechanics_v1.json')['economy']['mana_regen_per_s'], 987.25)
        self.overlay({'files': {'data/towers_v1.json': {'classes': {'volley': {'targets': 17}}}}})
        self.assertEqual(load_data(ROOT / 'data/towers_v1.json')['classes']['volley']['targets'], 17)
        self.assertNotEqual(load_data(ROOT / 'data/rune_mechanics_v1.json')['economy']['mana_regen_per_s'], 987.25)

    def test_invalid_targets_rejected(self):
        for value in ({'data/../secret.json': {}}, {'data/missing.json': {}}, {'files': []}, [], {'files': {}, 'economy': {}}):
            self.overlay(value)
            with self.assertRaises(ValueError): patches()

    def test_no_override_is_identity(self):
        for path in (ROOT / 'data').glob('*.json'):
            self.assertEqual(load_data(path), json.loads(path.read_text()))

    def test_exact_inline_json_line_provenance(self):
        self.assertEqual(json_lines('{\n "a": [1,\n2], "b": {"c": 3}\n}'), {'a[0]': 2, 'a[1]': 3, 'b.c': 3})

    def test_deltas_require_same_time_window_and_step(self):
        value = {'metrics': {'metadata': {'dt_s':0.05,'seconds_limit':20},
                             'rows':[{'rune':'ice','grade':3,'dps_measured':5}]}}
        before = comparables(value)
        value['metrics']['metadata']['seconds_limit']=12
        self.assertFalse(set(before) & set(comparables(value)))

    def test_failed_stage_does_not_reuse_stale_success(self):
        directory=self.directory/'audit'; directory.mkdir()
        (directory/'numbers.json').write_text(json.dumps({'numbers':[{'origin':'data','id':'old','value':123}]}))
        self.assertEqual(snapshot(self.directory,successful=set())['numbers'],{})

    def test_profile_deltas_exclude_wall_censor_and_different_budgets(self):
        value = {'profiles': {'dt':0.05, 'engine_timeout_seconds':120, 'mode':'full_campaign', 'map_limit':3, 'attempt_limit':120,
                              'runs':[{'profile':'expert','seed':3,'stop':'castle_lost','castle_hp':0}],
                              'details':{'expert|3':{'dt':0.05,'stop':'castle_lost','spent':300}}}}
        before = comparables(value)
        self.assertTrue(before)
        value['profiles']['engine_timeout_seconds'] = 1800
        self.assertFalse(set(before) & set(comparables(value)))
        value['profiles']['engine_timeout_seconds'] = 120
        value['profiles']['map_limit'] = 1
        self.assertFalse(set(before) & set(comparables(value)))
        value['profiles']['runs'][0]['stop'] = 'wall_time_cap'
        value['profiles']['details']['expert|3']['stop'] = 'wall_time_cap'
        self.assertEqual(comparables(value), {})

    def test_inventory_covers_grade5_freeze_and_passives(self):
        rows = inventory()
        keys = [r['key'] for r in rows if r['origin'] == 'data']
        self.assertTrue(any(k.startswith('runes.ice.grades.5.') for k in keys))
        self.assertTrue(any(k.startswith('passives.echo.') for k in keys))
        self.assertTrue(all(r['line'] is not None for r in rows))

    def test_godot_python_overlay_parity_and_unchanged_files(self):
        self.overlay({'files': {
            'data/rune_mechanics_v1.json': {'economy': {'mana_regen_per_s': 987.25}, 'coefficients': {'depth_damage': 0.321}, 'enemies': {'brute': {'hp': 3.14}}},
            'data/towers_v1.json': {'classes': {'volley': {'targets': 17}}},
            'data/world_v1.json': {'campaign': {'ramp': {'per_map': {'hp': 1.2345}}}},
            'data/shop_v1.json': {'prices': {'passive_mult': 1.765}},
            'data/merchants_v1.json': {'_measurement_probe': [3, 8, {'nested': 2}]},
            'data/structures_v1.json': {'tribe': {'stones_cost': 42}},
        }})
        actual = run_godot('tools/balance_override_dump.gd', self.directory / 'godot.json', timeout=120)
        self.assertEqual(actual.pop('_readers'), {'mana_regen':987.25, 'depth_damage':0.321,
                          'volley_targets':17, 'passive_mult':1.765, 'map_hp':1.2345,
                          'merchant_probe':[3,8,{'nested':2}], 'structure_cost': 42,
                          'enemy_brute_hp': 3.14})
        for name, data in actual.items():
            self.assertEqual(data, load_data(ROOT / name), name)


if __name__ == '__main__': unittest.main(verbosity=2)
