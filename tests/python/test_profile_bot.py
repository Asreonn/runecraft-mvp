"""Validate policy runner's safety and accounting independently of Godot."""
import importlib.util
import json
from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import patch

SPEC = importlib.util.spec_from_file_location('profile_bot', Path(__file__).resolve().parents[2] / 'tools/profile_bot.py')
BOT = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(BOT)


class ProfileRunnerTests(unittest.TestCase):
    def test_command_uses_shared_lock_headless_and_full_horizon(self):
        command = BOT.command('expert', 7, BOT.ROOT / 'tests/artifacts/profile.json')
        self.assertIn('--headless', command)
        self.assertIn(str(BOT.LOCK), command)
        self.assertEqual(command[command.index('--attempts')+1], '120')
        self.assertIn('nice', command)

    def test_script_diagnostics_are_fatal_but_renderer_is_reported(self):
        with patch.object(Path, 'read_text', return_value='SCRIPT ERROR: Parse Error: bad\nERROR: RID leaked\nWARNING: cleanup\n'):
            result = BOT.diagnostics(Path('unused'))
        self.assertEqual(len(result['fatal']), 1)
        self.assertEqual(len(result['engine_errors']), 1)
        self.assertEqual(len(result['warnings']), 1)

    def test_external_output_rejected(self):
        with self.assertRaises(ValueError):
            BOT.project_output('/tmp/profile')

    def test_accounting_checks_actual_residual(self):
        result = {'waves': [{}], 'initial_wallet': {'mana': 80, 'stones': 6},
                  'earned': {'mana': 20, 'stones': 4}, 'spent': {'mana': 90, 'stones': 9},
                  'final_wallet': {'mana': 10, 'stones': 1}}
        BOT.validate(result)
        result['final_wallet']['stones'] = 2
        with self.assertRaises(ValueError):
            BOT.validate(result)

    def test_same_seed_repeats_real_campaign_policy(self):
        out = BOT.ROOT / 'tests/artifacts/profile-determinism'
        subprocess.run([sys.executable, str(BOT.ROOT/'tools/profile_bot.py'),
                        '--smoke', '--profiles', 'average', '--seeds', '3',
                        '--repeat-check', '--out', str(out)], cwd=BOT.ROOT,
                       check=True, capture_output=True, text=True, timeout=1200)
        first = json.loads((out/'average-3.json').read_text())
        repeat = json.loads((out/'average-3-repeat.json').read_text())
        self.assertEqual(first, repeat)
        self.assertTrue(first['waves'])


if __name__ == '__main__':
    unittest.main()
