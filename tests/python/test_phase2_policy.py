"""Phase 2 bot contracts that can be checked without occupying a Godot slot.

Rendered/native policy behavior still requires the measured campaign logs.
"""
import copy
import importlib.util
import os
from pathlib import Path
import re
import sys
import unittest
import tempfile

ROOT = Path(os.environ.get("RUNECRAFT_TEST_ROOT", Path(__file__).resolve().parents[2]))
sys.path[:0] = [str(ROOT / 'rules/python'), str(ROOT / 'tools')]
from resolver import parse
from craft_target import layout, quote
from balance_common import run_godot

SPEC = importlib.util.spec_from_file_location('phase2_profile', ROOT / 'tools/profile_bot.py')
PROFILE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PROFILE)
SOURCE = Path(os.environ.get('RUNECRAFT_POLICY_SOURCE', ROOT / 'tools/profile_bot.gd')).read_text()


def function(name):
    return SOURCE.split(f'func {name}(', 1)[1].split('\nfunc ', 1)[0]


def cave_evidence():
    """Two paid cave floors: +100 mana, then +8 stones, plus a free receipt."""
    actions = [
        {'kind': 'choose', 'map': 1, 'logical_wave': 3, 'reason': 'positive public value',
         'mana': 30, 'stones': 0, 'earned': {'mana': 100, 'stones': 0}},
        {'kind': 'choose', 'map': 1, 'logical_wave': 3, 'reason': 'second affordable floor',
         'mana': 55, 'stones': 2, 'earned': {'mana': 0, 'stones': 8}},
        {'kind': 'choose', 'map': 1, 'logical_wave': 3, 'reason': 'close native receipt',
         'mana': 0, 'stones': 0, 'earned': {'mana': 0, 'stones': 0}},
    ]
    return {'schema': 2, 'initial_wallet': {'mana': 100, 'stones': 10},
            'earned': {'mana': 100, 'stones': 8}, 'spent': {'mana': 85, 'stones': 2},
            'final_wallet': {'mana': 115, 'stones': 16}, 'purchases': actions,
            'decisions': [{'map': 1, 'wave': 3, 'reason': a['reason'], 'success': True}
                          for a in actions],
            'waves': [{'map': 1, 'wave': 3, 'purchase_range': [0, 3], 'decision_range': [0, 3],
                       'wallet_start': {'mana': 100, 'stones': 10},
                       'wallet_end': {'mana': 115, 'stones': 16},
                       'earned': {'mana': 100, 'stones': 8}, 'spent': {'mana': 85, 'stones': 2},
                       'sinks': {'structures': {'mana': 85, 'stones': 2}}}]}


class Phase2Policy(unittest.TestCase):
    def test_cursed_quotes_match_real_paid_native_operations(self):
        with tempfile.TemporaryDirectory(dir=ROOT/'tests/artifacts') as folder:
            result = run_godot('tests/fixtures/phase2_quote_probe.gd', Path(folder)/'quotes.json', timeout=120)
        self.assertEqual(result['total'], 37)
        self.assertEqual(result['passed'], result['total'])

    def test_expert_goal_is_the_measured_four_by_three_chain(self):
        recipe = re.search(r'const SYNERGY_4X3 := "([^"]+)"', SOURCE).group(1)
        actual = parse(recipe)
        measured = layout('C', 4, 3, 'chain', 'synergy')
        self.assertEqual(actual.to_json(), measured['recipes'][0])
        self.assertEqual((actual.size(), actual.depth() - 1), (4, 3))
        self.assertEqual(len(measured['recipes']), 4)
        self.assertGreater(quote(measured['recipes'])[0], quote([actual.to_json()])[0])

    def test_opening_reserve_precedes_grade_or_expansion_fallback(self):
        policy = function('_expert_shop')
        opening, later = policy.split('var need: Dictionary=_defence_need()', 1)
        self.assertIn('"recipe":game.rl.canonical(_opening_node(target))', opening)
        self.assertIn('for j in opening_count:', opening)
        self.assertIn('\n\t\treturn\n', opening)
        self.assertEqual(opening.count('"kind":"upgrade"'), 1)
        self.assertIn('if int(target.rune.grade)>=OPENING_GRADE: continue', opening)
        self.assertRegex(SOURCE, r'const OPENING_GRADE: int\s*=\s*2\b')
        self.assertLess(opening.index('"kind":"upgrade"'), opening.index('"kind":"build"'))
        self.assertIn('"kind":"upgrade"', later)

    def test_socketed_tree_determines_opening_completion(self):
        self.assertIn('_recipe_contains(tower.rune,game.rl.parse(SYNERGY_4X3))',
                      function('_intent_done'))
        self.assertIn('str(actual.get("pick",""))', function('_recipe_contains'))

    def test_novice_random_placement_requires_revealed_route_coverage(self):
        novice = function('_role_spot').split('if profile == "novice":', 1)[1].split('\n\t\t\telse:', 1)[0]
        self.assertLess(novice.index('if _coverage(c)<=0.0: continue'), novice.index('score=policy.randf()'))
        self.assertIn('game.cell_visible(p)', function('_coverage'))

    def test_scout_destination_uses_no_hidden_poi_or_route_target(self):
        scouting = function('_scout')
        self.assertNotIn('map.get("pois"', scouting)
        self.assertNotIn('poi_frontier', scouting)
        self.assertNotIn('score-=10000', scouting)
        self.assertIn('if game.cell_visible(p): visible_route[p]=true', scouting)
        self.assertIn('if not game.cell_visible(known): continue', scouting)
        self.assertIn('session.apply(command)', scouting)

    def test_structures_use_player_session_for_every_mutation(self):
        action = function('_structure_action')
        handling = function('_handle_structures')
        self.assertIn('session.apply(command)', action)
        for operation in ('interact', 'choose', 'cancel'):
            self.assertNotIn(f'game.structures.{operation}(', action + handling)
        self.assertIn('game.structures.expected_rewards(kind,depth)', function('_structure_evaluation'))
        self.assertNotIn('_rng(', handling)

    def test_paid_cave_rewards_keep_gross_spend_and_income(self):
        value = cave_evidence()
        PROFILE.validate(value)
        for currency in ('mana', 'stones'):
            self.assertEqual(sum(a[currency] for a in value['purchases']), value['spent'][currency])
            self.assertEqual(sum(a['earned'][currency] for a in value['purchases']), value['earned'][currency])
        action = function('_structure_action')
        self.assertIn('transaction.get("cost",0.0)', action)
        self.assertIn('transaction.get("stone_cost",0)', action)
        self.assertIn('"actual_mana_loss"', action)
        self.assertIn('"wallet_residual":residual', action)

    def test_gross_cave_cost_cannot_disappear_from_wave_sink(self):
        value = cave_evidence()
        value['waves'][0]['sinks']['structures']['mana'] = 0
        with self.assertRaises(ValueError):
            PROFILE.validate(value)

    def test_structure_choice_ranges_are_attributed_to_the_actual_wave(self):
        value = cave_evidence()
        value['purchases'][1]['logical_wave'] = 4
        with self.assertRaises(ValueError):
            PROFILE.validate(value)
        value = cave_evidence()
        value['decisions'].append(copy.deepcopy(value['decisions'][0]))
        with self.assertRaises(ValueError):
            PROFILE.validate(value)

    def test_emergency_is_generic_once_per_attempt_and_capped_at_grade_three(self):
        with tempfile.TemporaryDirectory(dir=ROOT/'tests/artifacts') as folder:
            result = run_godot('tests/fixtures/phase2_policy_v5_probe.gd', Path(folder)/'policy.json', timeout=120)
        self.assertEqual(result['passed'], result['total'])
        reasons = {row['reason'] for row in result['checks'] if row['pass']}
        self.assertTrue({'same attempt cannot repeat emergency upgrade',
                         'emergency host grade is capped at G3',
                         'emergency upgrade preserves paid deep tree',
                         'affordable first measured deep recipe precedes fourth body'}.issubset(reasons))

    def test_full_tree_plan_preserves_an_emergency_host_grade(self):
        self.assertIn('maxi(int(planned.grade),int(tower.rune.grade))', function('_opening_node'))
        self.assertIn('_recipe_operation(game.towers[j],_opening_node(game.towers[j])).mana_quote', function('_opening_reserve'))

    def test_exploration_has_currency_and_order_caps_and_protects_reserve(self):
        scout = function('_scout')
        self.assertRegex(SOURCE, r'const SCOUT_ORDER_CAP: int\s*=\s*4\b')
        self.assertRegex(SOURCE, r'const SCOUT_MANA_CAP: float\s*=\s*60\.0\b')
        self.assertIn('SCOUT_MANA_CAP-(float(sinks["scouting/light"].mana)-scout_mana_at_start)', scout)
        self.assertIn('40.0+(_opening_reserve() if profile=="expert" else 0.0)', scout)
        self.assertIn('if trip>available: continue', scout)
        self.assertIn('scout_sequence%3==0', scout)
        self.assertIn('"expected_new_cells":selected.gain', scout)
        self.assertIn('"revealed_delta"', function('_finish_scout'))

    def test_faster_polling_does_not_repeat_novice_trials_or_merchant_buys(self):
        self.assertIn('if novice_scout_trial: return', function('_scout'))
        self.assertIn('novice_scout_trial=true', function('_scout'))
        self.assertIn('if structure_trials.has(trial): continue', function('_handle_structures'))
        self.assertIn('if merchant_trials.has(visit): continue', function('_world_actions'))
        self.assertIn('next_world_action=game.now+WORLD_ACTION_INTERVAL', function('_world_actions'))
        self.assertRegex(SOURCE, r'const WORLD_ACTION_INTERVAL: float\s*=\s*2\.0\b')

    def test_finished_flight_can_trigger_another_order_during_combat(self):
        combat = function('_run').split('while game.wave_state in ["spawning","fighting"]:', 1)[1]
        self.assertIn('if game.wave_state in ["spawning","fighting"] and not game.world_rt.probe.moving():', combat)
        self.assertIn('\n\t\t\t\t_world_actions()', combat)
        self.assertLess(combat.index('_world_actions()'), combat.index('ledger.append('))

    def test_map_transition_is_inside_next_wave_accounting_window(self):
        run = function('_run')
        transition = run.index('await session.turn([],session.elapsed,false)')
        self.assertLess(run.index('var start_mana:'), transition)
        self.assertLess(run.index('var purchase_start:'), transition)
        self.assertLess(transition, run.index('var defence_start:'))
        self.assertIn('"map_transition"', run)
        self.assertIn('"wave currency conservation: "', run)


    def test_paid_root_incremental_recipe_native_accounting(self):
        with tempfile.TemporaryDirectory(dir=ROOT/'tests/artifacts') as folder:
            result=run_godot('tests/fixtures/phase2_policy_v6_probe.gd',Path(folder)/'policy-v6.json',timeout=180)
        self.assertEqual(result['passed'],result['total'])
        self.assertGreaterEqual(result['total'],81)
        self.assertEqual(len(result['receipts']),4)
        for row in result['receipts']:
            self.assertEqual(row['quoted'],row['paid'])
            self.assertIn('fire_trail',row['actual_recipe'])
            self.assertIn('water3:hydrostatic_head',row['actual_recipe'])

    def test_measured_core_class_and_actual_recipe_native(self):
        with tempfile.TemporaryDirectory(dir=ROOT/'tests/artifacts') as folder:
            result=run_godot('tests/fixtures/phase2_policy_v7_probe.gd',Path(folder)/'policy-v7.json',timeout=180)
        self.assertEqual(result['passed'],result['total'])
        self.assertEqual(len(result['cores']),4)
        for core in result['cores']:
            self.assertEqual(core['class'],'sharpshooter')
            self.assertIn('fire_trail',core['recipe'])
            self.assertIn('water3:hydrostatic_head',core['recipe'])

if __name__ == '__main__':
    unittest.main(verbosity=2)
