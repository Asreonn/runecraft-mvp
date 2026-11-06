import json, sys, unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'rules/python'))
import camp_threat as ct
from resolver import SPEC
class Contract(unittest.TestCase):
    def test_native_identical_stream(self):
        p=ROOT/'tests/artifacts/phase2-camp-native.json'
        if not p.exists():self.skipTest('run native camp contract first')
        for row in json.loads(p.read_text()):
            actual=ct.generate_wave(row['camp'],row['wi'],row['camp']*5+row['wi'],row['seed'],SPEC,1.3)  # same live spec as the Godot run
            self.assertEqual(actual['troops'],row['result']['troops'])
            self.assertAlmostEqual(actual['threat'],row['result']['threat'])
    def test_override_teaching_and_scaled_budget(self):
        spec=json.loads((ROOT/'tests/fixtures/phase2_iter13_mechanics.json').read_text())  # Phase 2 candidate 13 (was work/balance_p2/iter/13.json)
        for seed in [3,7,11,19,23]:
            for camp in range(6):
                for wi in range(1,6):
                    r=ct.generate_wave(camp,wi,camp*5+wi,seed,spec,1.08)
                    self.assertTrue(r['min_budget']-1e-9 <= r['threat'] <= r['max_budget']+1e-9)
                    self.assertTrue(all(n<=r['caps'][k] for k,n in r['special_counts'].items()))
                    if camp==1 and wi>=4:self.assertEqual(r['special_counts']['mage'],1)
                    if camp==4:self.assertLessEqual(sum(n>0 for n in r['special_counts'].values()),2)
if __name__=='__main__':unittest.main()
