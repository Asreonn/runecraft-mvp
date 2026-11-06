"""A short engine cap cannot consume the independent lock queue allowance."""
import importlib.util
import os
from pathlib import Path
from unittest.mock import patch
import unittest
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('p2runner',ROOT/'tools/profile_bot.py')
runner=importlib.util.module_from_spec(spec);spec.loader.exec_module(runner)
class QueueBudget(unittest.TestCase):
    def test_wait_and_engine_have_distinct_hard_caps(self):
        with patch.dict(os.environ,{'RUNECRAFT_BALANCE_LOCK_WAIT':'333'}):
            c=runner.command('novice',3,ROOT/'tests/artifacts/queue-budget.json',timeout_s=120)
        self.assertEqual(c[2],str(120+333+15))
        self.assertEqual(c[c.index('flock')+1:c.index('flock')+3],['-w','333'])
        second=c.index('timeout',1)
        self.assertEqual(c[second+2],'120')
        self.assertEqual(c[c.index('--wall-seconds')+1],'105')
        self.assertIn('--headless',c)
if __name__=='__main__':unittest.main(verbosity=2)
