"""Counter probe manifest contracts; never starts an engine."""
import sys
import unittest
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools'))
import phase2_counters as probe

class CounterTools(unittest.TestCase):
    def test_matrix_pairs_grades_and_prices(self):
        cases=probe.build_cases([3,7,11,19,23],.05)
        self.assertEqual(len(cases),75)
        self.assertEqual(len({c['id'] for c in cases}),75)
        for c in cases:
            self.assertEqual([r['grade'] for r in c['recipes']],[3]*6)
            self.assertEqual(c['ladder'],[1.0])
            self.assertEqual(c['graft_nodes'],0)
            self.assertEqual((c['phase20_part'],c['wave_cap']),('layers',5))
            self.assertLessEqual(c['quote_mana'],c['mana_budget'])
            self.assertEqual(c['quote_stones'],c['stone_budget'])
        for mix in probe.MIXES:
            self.assertEqual(sum(c['mix']==mix for c in cases),25)

    def test_only_known_shutdown_diagnostics_are_classified(self):
        known=['ERROR: Pages in use exist at exit in PagedAllocator: N20RasterizerSceneDummy21GeometryInstanceDummyE',
               "ERROR: 7 RID allocations of type 'SomeDummy' were leaked at exit."]
        fatal=['SCRIPT ERROR: bad op','ERROR: invalid call']
        self.assertEqual(probe.unexpected_errors(known+fatal),fatal)

    def test_exact_replaced_slot(self):
        cases=probe.build_cases([3],1/60)
        base=cases[0]['recipes']
        for c in cases[:5]:
            self.assertEqual(c['recipes'][1:],base[1:])
            self.assertEqual(c['recipes'][0]['rune'],'electric' if c['layout']=='baseline' else c['layout'])

    def test_summary_rejects_unpaired_cells(self):
        def row(layout,cell):
            return dict(id=layout,seed=3,mix='armored',layout=layout,pair_id='3-armored',affordable=True,
                        purchases=[dict(cell=cell)],rungs=[dict(hp_mult=1,host_grades=[3]*6,
                        complete_band=True,mix_counts={'brute':20},**{k:0 for k in probe.METRICS})])
        baseline=row('baseline',[1,2]); other=row('water',[1,2])
        summary,paired,means=probe.summarise([baseline,other])
        self.assertTrue(all(r['exposure_equal'] for r in paired))
        other['purchases'][0]['cell']=[2,2]
        with self.assertRaisesRegex(ValueError,'Unpaired tower placement'):
            probe.summarise([baseline,other])

if __name__=='__main__':unittest.main(verbosity=2)
