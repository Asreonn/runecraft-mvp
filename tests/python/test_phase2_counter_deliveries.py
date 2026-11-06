import sys,unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools'))
import phase2_counters as m
class Grades(unittest.TestCase):
 def test_grade5_exact_and_funded(self):
  for c in m.build_cases([3,7,11,19,23],.05,grade=5):
   self.assertEqual(c['host_grade'],5)
   self.assertEqual([r['grade'] for r in c['recipes']],[5]*6)
   self.assertLessEqual(c['quote_mana'],c['mana_budget'])
 def test_default_preserves_grade3(self):
  self.assertEqual(m.build_cases([3],.05),m.build_cases([3],.05,grade=3))
 def test_graft_keeps_hosts_and_pays_for_counter(self):
  cases=m.build_cases([3],.05,grade=4,delivery='graft')
  base=cases[0]
  for c in cases[:5]:
   self.assertEqual([r['rune'] for r in c['recipes']],['electric']*4+['ice']*2)
   self.assertEqual([r['grade'] for r in c['recipes']],[4]*6)
   self.assertEqual(c['graft_nodes'],0 if c['layout']=='baseline' else 1)
   if c['layout']!='baseline':
    self.assertGreater(c['quote_mana'],base['quote_mana'])
    donor=c['recipes'][0]['grafts']['chain'][0]
    self.assertEqual(donor['rune'],c['layout'])
    self.assertEqual(donor['grade'],3)
if __name__=='__main__':unittest.main()
