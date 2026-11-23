"""F7 UA05 artifact focus — Python twin of scripts/meta/spec_artifacts.gd scale_value (tests/test_meta_artifacts.gd)."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import artifacts
import sim


class Focus(unittest.TestCase):
    def test_scale_rule(self):
        self.assertAlmostEqual(artifacts.focus_scale('attack_speed_mult', 1.1, 1.2), 1.12)
        self.assertAlmostEqual(artifacts.focus_scale('shared_target_bonus', 0.2, 0.95), 0.19)
        self.assertEqual(artifacts.focus_scale('shared_target_window_s', 1.5, 1.2), 1.5)
        self.assertEqual(artifacts.focus_scale('rune_pool', ['fire'], 1.2), ['fire'])
        self.assertEqual(artifacts.focus_scale('flag', True, 1.2), True)

    def test_world_param(self):
        w = sim.World(['fire1'], artifacts=['C03', 'R07'])
        base = w.effects.param('R07', 'shared_target_bonus')
        w.spec_fx = {'artifact.focus': {'head': 1.2, 'others': 0.95}}
        self.assertAlmostEqual(w.effects.param('R07', 'shared_target_bonus'), base * 0.95)
        w.ua05_head = 'R07'
        self.assertAlmostEqual(w.effects.param('R07', 'shared_target_bonus'), base * 1.2)


if __name__ == '__main__':
    unittest.main(verbosity=1)
