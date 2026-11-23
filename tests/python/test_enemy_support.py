"""Support pulses: bounded cadence, healing suppression, cleanse and temporary buffs."""
import sys
import unittest
from pathlib import Path
from types import SimpleNamespace
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import sim
import enemy_support as support


class EnemySupport(unittest.TestCase):
    def actors(self, **cfg):
        source = sim.Enemy(10, 0, 50, 100)
        source.support = dict(period=2, radius=2, heal_fraction=.1, heal_flat=2,
                              status_shorten=.25, armor_up=.15, control_resist_up=.2,
                              buff_duration=3, **cfg)
        ally = sim.Enemy(11, 2, 50, 100)
        return source, ally

    def test_radius_self_dead_leaked_and_hp_cap(self):
        source, ally = self.actors()
        dead = sim.Enemy(12, 0, 0, 100, alive=False)
        leaked = sim.Enemy(13, 0, 40, 100, leaked=True)
        far = sim.Enemy(14, 2.001, 40, 100)
        self.assertEqual(support.pulse(source, [source, ally, dead, leaked, far], 0), 1)
        self.assertEqual([source.hp, ally.hp, dead.hp, leaked.hp, far.hp], [50,62,0,40,40])
        ally.hp = 99
        support.pulse(source, [ally], 0)
        self.assertEqual(ally.hp, 100)

    def test_heal_uses_strongest_active_poison_before_cleanse(self):
        source, ally = self.actors()
        for name, suppression, left in [('a',.3,5),('b',.4,5),('expired',1,0)]:
            ally.st[('poison',name)] = {'op':SimpleNamespace(params={'heal_supp':suppression}), 'left':left}
        source.support['status_shorten'] = 1
        support.pulse(source, [ally], 0)
        self.assertAlmostEqual(ally.hp,57.2)
        self.assertEqual(ally.st[('poison','a')]['left'],0)

    def test_shortens_remaining_once_on_pulse_and_keeps_buffs(self):
        source, ally = self.actors()
        ally.st[('slow','x')]={'left':8,'pct':.5}
        ally.st[('poison','p')]={'left':6,'stack_left':[4.0, 6.0],'stacks':2}
        ally.st[('support_buff','old')]={'left':10,'armor_up':.3}
        ally.frozen_until, ally.stun_until = 14, 12
        support.pulse(source,[ally],10)
        self.assertEqual(ally.st[('slow','x')]['left'],6)
        self.assertEqual(ally.st[('poison','p')]['left'],4.5)
        self.assertEqual(ally.st[('poison','p')]['stack_left'],[3.0, 4.5])
        self.assertEqual(ally.st[('support_buff','old')]['left'],10)
        self.assertEqual((ally.frozen_until,ally.stun_until),(13,11.5))

    def test_timer_delays_first_cast_preserves_overshoot_and_bounds_backlog(self):
        source, ally = self.actors()
        self.assertEqual(support.step(source,[ally],0),0)
        self.assertEqual(support.step(source,[ally],1.9),0)
        self.assertEqual(support.step(source,[ally],2.05),1)
        self.assertEqual(source.support_next_at,4)
        self.assertEqual(support.step(source,[ally],2.05),0)
        self.assertEqual(support.step(source,[ally],100),1)
        self.assertEqual(source.support_next_at,102)
        self.assertEqual(support.step(source,[ally],100),0)

    def test_buff_refresh_does_not_compound_and_normal_tick_expires(self):
        source, ally = self.actors()
        for _ in range(5): support.pulse(source,[ally],0)
        buff = ally.st[('support_buff','10')]
        self.assertEqual(buff,dict(left=3,armor_up=.15,control_resist_up=.2))
        world=sim.World(['fire1'],count=1)
        world.tick_statuses(ally,3.1)
        self.assertNotIn(('support_buff','10'),ally.st)

    def test_allied_buffs_take_strongest_and_keep_base_traits(self):
        source, ally = self.actors()
        ally.control_resist = .1
        base_armor = ally.effective_armor()
        support.pulse(source,[ally],0)
        other, _ = self.actors()
        other.id = 20
        other.support['armor_up'] = .05
        other.support['control_resist_up'] = .3
        support.pulse(other,[ally],0)
        self.assertAlmostEqual(ally.effective_armor(),base_armor+.15)
        self.assertAlmostEqual(ally.effective_control_resist(),.4)
        self.assertEqual(ally.control_resist,.1)
        world=sim.World(['fire1'],count=1)
        world.tick_statuses(ally,3.1)
        self.assertAlmostEqual(ally.effective_armor(),base_armor)
        self.assertAlmostEqual(ally.effective_control_resist(),.1)

    def test_stats_count_actual_healing_and_counterfactual_suppression(self):
        source, ally = self.actors()
        ally.st[('poison','x')] = {'left':10,'op':SimpleNamespace(params={'heal_supp':.5})}
        stats={}
        support.pulse(source,[source,ally],0,stats)
        self.assertEqual(stats,{'support.casts':1,'support.affected':1,'support.healed':6,'support.heal_suppressed':6})
        ally.hp=98
        support.pulse(source,[ally],0,stats)
        self.assertEqual(stats['support.healed'],8)
        self.assertEqual(stats['support.heal_suppressed'],6) # reduced heal still fills missing HP
        ally.hp=92
        support.pulse(source,[ally],0,stats)
        self.assertEqual(stats['support.healed'],14)
        self.assertEqual(stats['support.heal_suppressed'],8)

    def test_control_blocks_pulses_without_catchup_burst(self):
        source, ally=self.actors()
        stats={}
        support.step(source,[ally],0,0,stats)
        source.frozen_until=50
        source.stun_until=60
        self.assertEqual(support.step(source,[ally],3,0,stats),0)
        self.assertEqual(support.pulse(source,[ally],51,stats),0)
        self.assertEqual(stats,{})
        self.assertEqual(support.step(source,[ally],60,0,stats),1)
        self.assertEqual(source.support_next_at,62)
        self.assertEqual(support.step(source,[ally],60,0,stats),0)
        self.assertEqual(stats['support.casts'],1)

    def test_disabled_and_dead_sources(self):
        source, ally=self.actors()
        source.support['period']=0
        self.assertEqual(support.step(source,[ally],100),0)
        source.alive=False
        self.assertEqual(support.pulse(source,[ally],100),0)
        self.assertEqual(ally.hp,50)

if __name__ == '__main__': unittest.main(verbosity=2)
