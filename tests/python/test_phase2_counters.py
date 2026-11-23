"""Utility counter potency, duration and poison-only tick armour bypass."""
import os
import sys
import unittest
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
os.environ.setdefault('RUNECRAFT_BALANCE_OVERRIDE', str(ROOT / 'tests/fixtures/phase2_counters_override.json'))
sys.path.insert(0, str(ROOT / 'rules/python'))
import sim
import resolver

class Counters(unittest.TestCase):
    def world(self):
        w = sim.World(['fire1'], hp=10000, count=1)
        return w, w.enemies[0], sim.Ctx(0, {'left': 100}, tower=0)

    def op(self, recipe, status):
        return next(o for o in resolver._walk(resolver.compile_recipe(recipe).ops) if o.params.get('status') == status)

    def test_shared_strongest_counter_and_additive_buff(self):
        w,e,c = self.world()
        e.control_resist=.7
        for recipe,status in [('water2','wet'),('light2','blind')]:
            w.apply_status(e,self.op(recipe,status),c)
        self.assertAlmostEqual(e.effective_control_resist(),.5)
        e.st[('buff','one')]={'control_resist_up':.15}
        self.assertAlmostEqual(e.effective_control_resist(),.65)
        e.st[('buff','two')]={'control_resist_up':.1}
        self.assertAlmostEqual(e.effective_control_resist(),.65)

    def test_clamp_after_counter(self):
        e=sim.Enemy(0,0,1,1,control_resist=.8)
        e.st[('buff','a')]={'control_resist_up':.5}
        e.st[('wet','b')]={'control_resist_down':.2}
        self.assertEqual(e.effective_control_resist(),1)
        e.st[('wet','b')]['control_resist_down']=2
        self.assertEqual(e.effective_control_resist(),0)

    def test_blind_slow_and_expiry(self):
        w,e,c=self.world();e.x=6;w.towers.clear()
        op=self.op('light2','blind');w.apply_status(e,op,c)
        w.step()
        self.assertAlmostEqual(e.x-6,sim.REF['wave']['speed_tiles_s']*w.dt*.95)
        self.assertAlmostEqual(e.get('blind')[0]['left'],op.params['dur']-w.dt)

    def test_exported_control_attenuation(self):
        # vNext: control numbers are never normalized by depth or pressure (control saturation happens on the target).
        op = self.op('fire3{fire_hit:[light2:dazzle]}', 'blind')
        self.assertAlmostEqual(op.params['control_resist_down'], .2)
        self.assertAlmostEqual(op.params['slow_pct'], .05)

    def test_poison_tick_only_bypasses_armor(self):
        for bypass in [0,.5,1]:
            w,e,c=self.world()
            op=self.op('poison1','poison');op.params['armor_bypass']=bypass
            w.apply_status(e,op,c)
            before=e.hp
            w.tick_statuses(e,1)
            expected=op.params['dps']*(1-sim.REF['wave']['armor_pct']*(1-bypass))
            self.assertAlmostEqual(before-e.hp,expected)
            before=e.hp
            w.deal(e,10,'poison',c)
            self.assertAlmostEqual(before-e.hp,10*(1-sim.REF['wave']['armor_pct']))

if __name__=='__main__':unittest.main(verbosity=2)
