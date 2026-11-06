#!/usr/bin/env python3
"""Static contracts for Phase 2.0 craft matrix generation; no Godot or simulations."""
from pathlib import Path
import importlib.util
import sys
import json
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / 'tools'), str(ROOT / 'rules/python')]
MODULE = ROOT / 'tools/craft_target.py'
spec = importlib.util.spec_from_file_location('phase2_craft_target', MODULE)
ct = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ct)


class Phase2Craft(unittest.TestCase):
    def test_native_batches_release_slot_and_resume_completed_batches(self):
        cases = [dict(id=str(i), ladder=[1.0], dt=0.05) for i in range(9)]
        with tempfile.TemporaryDirectory(dir=ROOT / 'tests/artifacts') as folder:
            out = Path(folder)
            directory = out / 'shard0/batch0'
            directory.mkdir(parents=True)
            (directory/'craft_target.json').write_text(json.dumps({'rows':[{**cases[0], 'rungs':[{'complete_band':True}]}]}))
            sizes = []
            def probe(script, plan, directory, stem, timeout, lock):
                sizes.append(len(plan['cases']))
                return {'rows':[{**c, 'rungs':[{'complete_band':True}]} for c in plan['cases']]}
            with patch.object(ct, 'run_probe', side_effect=probe):
                rows=ct.run_shards(cases,out,1,30,'craft_target',resume=True,batch_size=3)
            self.assertEqual(sizes,[3,3,2])
            self.assertEqual([r['id'] for r in rows],[str(i) for i in range(9)])
            self.assertTrue(list(directory.glob('craft_target.checkpoint-*.json')))

    def test_resume_accepts_native_json_rounding_but_rejects_new_budget_or_step(self):
        case = dict(mana_budget=10056.93361138925, dt=0.05, recipes=[{'grade': 5}])
        self.assertTrue(ct.same_native_plan({**case, 'mana_budget':10056.9336113892}, case))
        self.assertFalse(ct.same_native_plan({**case, 'mana_budget':10056.94}, case))
        self.assertFalse(ct.same_native_plan({**case, 'dt':1/60}, case))
        self.assertFalse(ct.same_native_plan({**case, 'recipes':[{'grade':4}]}, case))

    def test_resume_reuses_only_complete_rows_with_matching_plan(self):
        cases = [dict(id='a', ladder=[1.0], dt=0.05), dict(id='b', ladder=[1.0], dt=0.05),
                 dict(id='c', ladder=[1.0, 2.0], dt=0.05)]
        with tempfile.TemporaryDirectory(dir=ROOT / 'tests/artifacts') as folder:
            out = Path(folder)
            (out / 'shard0').mkdir()
            (out / 'shard0/craft_target.json').write_text(json.dumps({'rows': [
                {**cases[0], 'rungs': [{'complete_band': True}]},
                {**cases[1], 'dt': 1/60, 'rungs': [{'complete_band': True}]},
                {**cases[2], 'rungs': [{'complete_band': True}]}]}))
            (out / 'recovered.json').write_text(json.dumps([
                dict(id='unrelated', ladder=[1.0], rungs=[{'complete_band': True}])]))
            seen = []
            def probe(script, plan, directory, stem, timeout, lock):
                seen.extend(c['id'] for c in plan['cases'])
                return {'rows': [{**c, 'rungs': [{'complete_band': False}]} for c in plan['cases']]}
            with patch.object(ct, 'run_probe', side_effect=probe):
                rows = ct.run_shards(cases, out, 1, 30, 'craft_target', resume=True)
            self.assertEqual(seen, ['b', 'c'])
            self.assertEqual([r['id'] for r in rows], ['a', 'b', 'c'])
            self.assertEqual([r['id'] for r in json.loads((out / 'recovered.json').read_text())], ['a'])

    def test_relative_profile_directory_keeps_source_provenance(self):
        with tempfile.TemporaryDirectory(dir=ROOT / 'tests/artifacts') as folder:
            directory = Path(folder)
            (directory / 'average-3.json').write_text(json.dumps({
                'dt': 0.05, 'initial_wallet': {'mana':80,'stones':18},
                'waves':[{'map':1,'wave':1,'wallet_start':{'mana':80,'stones':18},'sinks':{}}]}))
            rows = ct.affordability(directory.relative_to(ROOT), [3], profiles=('average',), allowed_profile_steps=(0.05,))
            self.assertEqual(len(rows),8)
            self.assertTrue(all(row['source'].endswith('/average-3.json') for row in rows))
            self.assertTrue(all(len(row['source_sha256'])==64 for row in rows))

    def test_layer_pairs_keep_tower_count_and_host_grade(self):
        pairs = ((ct.PHASE20_FORMS[0], ct.PHASE20_FORMS[1]),
                 (ct.PHASE20_FORMS[2], ct.PHASE20_FORMS[3]))
        for recipe_set in ('generic', 'synergy'):
            for lower, upper in pairs:
                a = ct.layout(*lower, recipe_set)
                b = ct.layout(*upper, recipe_set)
                self.assertEqual(a['towers'], b['towers'])
                self.assertEqual(a['layers'] + 1, b['layers'])
                self.assertEqual(a['graft_nodes'] // a['towers'], a['layers'])
                self.assertEqual(b['graft_nodes'] // b['towers'], b['layers'])
                roots_a = {(n['rune'], n['grade']) for n in a['recipes']}
                roots_b = {(n['rune'], n['grade']) for n in b['recipes']}
                self.assertEqual(roots_a, roots_b)

    def test_pair_manifest_holds_host_grade_and_tower_count(self):
        cond = dict(profile='average', seed=3, map_index=1, start_wave=16, phase20_part='layers')
        rows = []
        for recipe_set in ('generic', 'synergy'):
            for form in ct.PHASE20_LAYER_FORMS:
                rows.append({**cond, 'recipe_set': recipe_set, 'layout': form[0], 'shape': form[3],
                             'mana_budget': 10000, 'stone_budget': 1000, 'cash': {}, 'invested': {},
                             'quote_mana': 100, 'quote_stones': 20})
        cases = ct.build_cases(rows, [cond], 0.05, [1.0], forms=ct.PHASE20_LAYER_FORMS,
                               phase20=True, phase20_parts=('layers',))
        for recipe_set in ('generic', 'synergy'):
            for pair in ('L4x2-L4x3', 'L3x3-L3x4'):
                left, right = [c for c in cases if c['pair_id'].startswith('layers|' + pair + '|' + recipe_set)]
                self.assertEqual(left['towers'], right['towers'])
                self.assertEqual(left['host_grade'], right['host_grade'])
                self.assertEqual(left['shape'], right['shape'])
                self.assertTrue(left['paired_host_grade_available'])
                self.assertLessEqual(left['quote_mana'], left['mana_budget'])
                self.assertLessEqual(right['quote_mana'], right['mana_budget'])
                self.assertEqual(left['paired_host_grade'], right['paired_host_grade'])
                self.assertEqual(left['host_grade'], ct.choose_shared_layer_host_grade(
                    left['layout'], recipe_set, left['mana_budget'], left['stone_budget'])['host_grade'])

    def test_layer_pair_selects_highest_shared_affordable_grade(self):
        selected = ct.choose_shared_layer_host_grade('L4x3', 'synergy', 9000, 100)
        self.assertIsNotNone(selected)
        self.assertEqual(selected['host_grade'], 4)  # G5 makes L4x3 exceed 9000
        self.assertTrue(all(cost <= 9000 for cost in selected['quote_mana_by_layout'].values()))
        above = {
            layout_id: ct.quote(ct.layout(*next(f for f in ct.PHASE20_LAYER_FORMS if f[0] == layout_id),
                                          'synergy', host_grade=5)['recipes'])[0]
            for layout_id in selected['pair_layouts']
        }
        self.assertGreater(max(above.values()), 9000)

    def test_mix_is_scheduled_before_admission_and_push_has_distance_units(self):
        gd = (ROOT / 'tools/craft_target.gd').read_text()
        trace = (ROOT / 'tools/balance_trace_combat.gd').read_text()
        schedule = gd[gd.index('func wave_schedule(n: int)'):gd.index('# Test-only toughness')]
        spawn = gd[gd.index('func _spawn(kind: String'):gd.index('var spend: Dictionary')]
        self.assertIn('super.wave_schedule(n)', schedule)
        self.assertIn('return [kinds, gaps]', schedule)
        self.assertNotIn('kind = "boss"', spawn)
        self.assertIn('push_trace_stack', trace)
        self.assertIn('node_push_tiles', trace)
        self.assertIn('"node_push_tiles"', gd)

    def test_boss_retry_is_recorded_as_loss_not_cleared_wave(self):
        gd = (ROOT / 'tools/craft_target.gd').read_text()
        self.assertIn('var attempted_wave: int = game.wave + 1', gd)
        self.assertIn('var champion_leaked: bool = ended_wave != attempted_wave', gd)
        self.assertIn('"champion_leaked": champion_leaked', gd)
        self.assertIn('var cleared: bool = game.wave_state in ["build", "travel"] and not champion_leaked', gd)

    def test_same_count_placement_policy_does_not_read_layer_count(self):
        gd = (ROOT / 'tools/craft_target.gd').read_text()
        body = gd[gd.index('func _best_cell(c: Dictionary)'):gd.index('## Spend the rest of the budget')]
        self.assertNotIn('c.layers', body)
        self.assertNotIn('c.graft_nodes', body)
        self.assertIn('game.can_place(cell)', body)

    def test_phase20_uses_natural_early_cases_and_all_four_late_mixes(self):
        conditions = [
            dict(profile='average', seed=3, map_index=1, start_wave=6, phase20_part='early'),
            dict(profile='average', seed=3, map_index=1, start_wave=11, phase20_part='early'),
            dict(profile='average', seed=3, map_index=1, start_wave=16, phase20_part='layers'),
            dict(profile='average', seed=3, map_index=1, start_wave=16, phase20_part='mixes'),
        ]
        rows = []
        for cond in conditions:
            for recipe_set in ('generic', 'synergy'):
                for form in ct.PHASE20_FORMS + ct.LAYOUTS:
                    rows.append({**cond, 'recipe_set': recipe_set, 'layout': form[0], 'shape': form[3],
                                 'mana_budget': 10000, 'stone_budget': 1000, 'cash': {}, 'invested': {},
                                 'quote_mana': 100, 'quote_stones': 20})
        cases = ct.build_cases(rows, conditions, 0.05, [1.0], forms=ct.PHASE20_FORMS,
                               mixes=ct.PHASE20_MIXES, phase20=True,
                               phase20_parts=('early', 'layers', 'mixes'))
        early = [c for c in cases if c['start_wave'] in (6, 11)]
        late = [c for c in cases if c['start_wave'] == 16 and c['layout'].startswith('L')]
        mixes = [c for c in cases if c['start_wave'] == 16 and c['layout'] in {'A', 'B', 'C', 'D'}]
        self.assertEqual(len(early), 2 * 4 * 2)  # two bands, four forms, two recipe sets
        self.assertEqual(len(late), 4 * 2)       # four paired forms, two recipe sets
        self.assertEqual({c['mix'] for c in early}, {'natural'})
        self.assertEqual(len(mixes), 4 * 2 * 4)
        self.assertEqual({c['mix'] for c in mixes}, set(ct.PHASE20_MIXES))


if __name__ == '__main__':
    unittest.main(verbosity=2)
