"""Terminal measurements distinguish actual TTK, failed kills and residual censoring."""
import copy
import json
import os
from pathlib import Path
import sys
import unittest
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tools'))
from phase15_ttk import summarize

class TerminalMetrics(unittest.TestCase):
    def rows(self):
        return [dict(terminal_reason='killed',ttk_measured_s=35.25,elapsed_s=35.25,failed_kill=False,
                     status_at_20s='time_censored',unresolved_time_censored=False,ttk_null_at_20s=True),
                dict(terminal_reason='leaked',ttk_measured_s=None,elapsed_s=80,failed_kill=True,
                     status_at_20s='time_censored',unresolved_time_censored=False,ttk_null_at_20s=True),
                dict(terminal_reason='time_guard',ttk_measured_s=None,elapsed_s=1200,failed_kill=True,
                     status_at_20s='time_censored',unresolved_time_censored=True,ttk_null_at_20s=True)]

    def test_kill_leak_and_guard_have_different_denominators(self):
        v=summarize(self.rows())
        self.assertEqual((v['rows'],v['killed'],v['failed_kills'],v['leaked']),(3,1,2,1))
        self.assertEqual((v['null_ttk_before'],v['null_ttk_after'],v['newly_resolved_kills']),(3,2,1))
        self.assertEqual(v['time_censored_share_before'],1)
        self.assertEqual(v['time_censored_share_after'],1/3)

    def test_failed_kill_cannot_be_a_long_ttk(self):
        for index in (1,2):
            rows=self.rows();rows[index]['ttk_measured_s']=rows[index]['elapsed_s']
            with self.assertRaises(ValueError):summarize(rows)

    def test_failed_kills_must_not_be_silently_dropped(self):
        rows=self.rows();rows[1]['failed_kill']=False
        with self.assertRaises(ValueError):summarize(rows)

    def test_kill_must_be_observed_inside_window(self):
        for ttk in (0,36):
            rows=self.rows();rows[0]['ttk_measured_s']=ttk
            with self.assertRaises(ValueError):summarize(rows)

    def test_real_smoke_evidence_has_terminal_targets(self):
        path=ROOT/'tests/artifacts/balance_v15/ttk-smoke/metrics.json'
        if not path.exists():self.skipTest('Explicit real-engine smoke evidence not present')
        value=json.loads(path.read_text());self.assertTrue(value['metadata']['complete'])
        summary=summarize(value['rows'])
        self.assertEqual(summary['time_censored_after'],0)
        self.assertEqual(summary['rows'],len(value['rows']))

if __name__=='__main__':unittest.main(verbosity=2)
