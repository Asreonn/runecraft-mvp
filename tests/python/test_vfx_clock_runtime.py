"""Exercise the actual stage entry point and measured clock without a GPU."""
import os
from pathlib import Path
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[2]
LOCK = '/home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock'


class StageClockTest(unittest.TestCase):
    def probe(self, fps):
        out = ROOT / 'tests/artifacts/vfx_stage/round_7/clock_runtime'
        out.mkdir(parents=True, exist_ok=True)
        env = dict(os.environ)
        for suffix in ('DATA', 'CONFIG', 'CACHE'):
            directory = ROOT / 'tests/artifacts' / ('xdg-' + suffix.lower())
            directory.mkdir(exist_ok=True)
            env['XDG_' + suffix + '_HOME'] = str(directory)
        command = ['flock', '-w', '120', LOCK, 'timeout', '45', 'nice', '-n', '10',
                   env.get('GODOT_BIN', '/usr/bin/godot'), '--headless', '--fixed-fps', str(fps),
                   '--path', str(ROOT), '--resolution', '1920x1080',
                   'res://tests/visual/vfx_stage.tscn', '--', '--shots', str(out / 'frames'),
                   '--only', 'area ', '--camera', 'both', '--clock-check-only']
        result = subprocess.run(command, cwd=ROOT, env=env, capture_output=True, text=True, timeout=170)
        log = result.stdout + result.stderr
        (out / f'fixed-{fps}.log').write_text(log)
        self.assertNotIn('SCRIPT ERROR', log)
        self.assertNotIn('Parse Error', log)
        if fps == 60:
            self.assertEqual(result.returncode, 0, log)
            self.assertIn('VFX_CAPTURE_CLOCK 8/8 deltas match 1/60', log)
            self.assertNotIn('ERROR:', log)
        else:
            self.assertEqual(result.returncode, 2, log)
            self.assertIn('VFX capture requires measured engine --fixed-fps 60', log)

    def test_stage_accepts_fixed_60(self):
        self.probe(60)

    def test_stage_rejects_fixed_30(self):
        self.probe(30)

    def test_stage_rejects_fixed_120(self):
        self.probe(120)


if __name__ == '__main__':
    unittest.main()
