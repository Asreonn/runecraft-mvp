"""Phase 1.5 profile evidence must be auditable, including failed decisions."""
import copy
import importlib.util
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location('profile_bot15', ROOT/'tools/profile_bot.py')
BOT = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(BOT)


def evidence():
    return {'schema': 2, 'initial_wallet': {'mana': 80, 'stones': 18},
            'earned': {'mana': 30, 'stones': 2}, 'spent': {'mana': 40, 'stones': 8},
            'final_wallet': {'mana': 70, 'stones': 12},
            'purchases': [{'map': 1, 'logical_wave': 1, 'kind': 'tower', 'reason': 'cover route'}],
            'decisions': [{'map': 1, 'wave': 1, 'success': True, 'reason': 'cover route'},
                          {'map': 1, 'wave': 1, 'success': False, 'reason': 'save for complete intent tree'}],
            'waves': [{'map': 1, 'wave': 1, 'purchase_range': [0, 1], 'decision_range': [0, 2],
                       'wallet_start': {'mana': 80, 'stones': 18},
                       'wallet_end': {'mana': 70, 'stones': 12},
                       'earned': {'mana': 30, 'stones': 2}, 'spent': {'mana': 40, 'stones': 8},
                       'sinks': {'towers': {'mana': 0, 'stones': 8}, 'runes': {'mana': 40, 'stones': 0}}}]}


class Profile15(unittest.TestCase):
    def test_accepts_success_and_failed_policy_decisions(self):
        BOT.validate(evidence())

    def test_rejects_purchase_without_reason(self):
        result = evidence()
        del result['purchases'][0]['reason']
        with self.assertRaises(ValueError): BOT.validate(result)

    def test_rejects_decision_without_reason(self):
        result = evidence()
        result['decisions'][1]['reason'] = ''
        with self.assertRaises(ValueError): BOT.validate(result)

    def test_rejects_wrong_wave_despite_valid_total_wallet(self):
        result = evidence()
        result['purchases'][0]['logical_wave'] = 2
        with self.assertRaises(ValueError): BOT.validate(result)

    def test_rejects_unattributed_tail(self):
        result = evidence()
        result['decisions'].append(copy.deepcopy(result['decisions'][0]))
        with self.assertRaises(ValueError): BOT.validate(result)

    def test_rejects_bad_sink_even_if_wallet_conserves(self):
        result = evidence()
        result['waves'][0]['sinks']['runes']['mana'] = 39
        with self.assertRaises(ValueError): BOT.validate(result)

    def test_rejects_bad_wave_even_if_final_wallet_conserves(self):
        result = evidence()
        result['waves'][0]['wallet_start']['mana'] = 81
        with self.assertRaises(ValueError): BOT.validate(result)

    def test_command_defaults_to_player_server_step(self):
        command = BOT.command('expert', 19, ROOT/'tests/artifacts/profile15.json')
        self.assertEqual(float(command[command.index('--dt')+1]), 1/60)
        self.assertIn('--headless', command)
        self.assertIn('nice', command)
        self.assertIn(str(BOT.LOCK), command)


if __name__ == '__main__':
    unittest.main(verbosity=2)
