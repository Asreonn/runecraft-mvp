"""Prove the orchestrator hook's real engine command line selects whole groups.

The hook captures every group with `--only "GROUP "` (a trailing space, quoting the
whole group from name-fragment matching). Round 7's GPU artifact proved that a text
match can leak foreign samples into an index ("beam " also matched "pierce beam");
this regression runs the actual engine CLI headlessly for all twelve groups and
asserts the selection equals the inventory's group membership exactly.
"""
import json
import os
from pathlib import Path
import re
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[2]
LOCK = '/home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock'
GROUPS = ['area', 'burst', 'status', 'death', 'projectile', 'chain', 'beam',
          'tower', 'summon', 'field', 'tick', 'enemy']


def selection(command, out: Path) -> list:
    env = dict(os.environ)
    for suffix in ('DATA', 'CONFIG', 'CACHE'):
        directory = ROOT / 'tests/artifacts' / ('xdg-' + suffix.lower())
        directory.mkdir(exist_ok=True)
        env['XDG_' + suffix + '_HOME'] = str(directory)
    result = subprocess.run(command, cwd=ROOT, env=env, capture_output=True, text=True, timeout=300)
    log = result.stdout + result.stderr
    out.write_text(log)
    assert result.returncode == 0, log
    assert 'SCRIPT ERROR' not in log and 'Parse Error' not in log, log
    match = re.search(r'^VFX_SELECTION (\[.*\])$', log, re.M)
    assert match, log
    return json.loads(match.group(1))


class CliSelectionTest(unittest.TestCase):
    def hook_selection(self, group: str) -> list:
        """The orchestrator's exact per-group arguments (after_impl.sh)."""
        out_dir = ROOT / 'tests/artifacts/vfx_stage/round_8/cli'
        out_dir.mkdir(parents=True, exist_ok=True)
        command = ['flock', '-w', '120', LOCK, 'timeout', '240', 'nice', '-n', '10',
                   env_bin(), '--headless', '--fixed-fps', '60', '--path', str(ROOT),
                   '--resolution', '1920x1080', 'res://tests/visual/vfx_stage.tscn', '--',
                   '--shots', str(out_dir / (group + '-shots')), '--only', group + ' ',
                   '--camera', 'both', '--selection-check-only']
        return selection(command, out_dir / f'{group}-only.log')

    def test_every_group_boundary_selects_exactly_the_group(self):
        inventory = json.loads((ROOT / 'tests/visual/vfx_inventory.json').read_text())
        for group in GROUPS:
            with self.subTest(group=group):
                rows = self.hook_selection(group)
                self.assertTrue(rows, group + ': empty selection')
                names = sorted(row['name'] for row in rows)
                expected = sorted(inventory['groups'][group])
                self.assertEqual(names, expected,
                                 group + ': selection must be the whole group and nothing else')
                for row in rows:
                    self.assertEqual(row['group'], group,
                                     group + ': foreign sample leaked into the group index')


def env_bin() -> str:
    return os.environ.get('GODOT_BIN', '/usr/bin/godot')


if __name__ == '__main__':
    unittest.main()
