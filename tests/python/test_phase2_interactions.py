"""Run after apply, or run staged directly with project resolver and staged sim."""
import json
from pathlib import Path
import sys
import unittest
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'rules/python'))
import resolver
import sim
rows = json.loads((ROOT/'tests/fixtures/phase2_interaction_rows.json').read_text())


def op(family, params, slots=None):
    return resolver.Op('test',family,params,'',1,0,[],slots=slots or {})

class Interactions(unittest.TestCase):
    def setUp(self):
        self.saved_inter = dict(sim.INTER)
        sim.INTER.update({r['id']:r for r in rows})
    def tearDown(self):
        sim.INTER.clear();sim.INTER.update(self.saved_inter)

    def setup_world(self, frozen=()):
        w=sim.World([],hp=10000,count=8)
        for i,e in enumerate(w.enemies):
            e.x=i*.25;e.frozen_until=10 if i in frozen else -1
        return w,sim.Ctx(0,{'left':100})
    def test_burn_multiplier_only_for_shred_and_no_mutation(self):
        w,c=self.setup_world();p=op('ApplyStatus',{'status':'shred','pct':.2,'dur':3})
        w.enemies[0].st[('burn','x')]={'left':5}
        w.apply_status(w.enemies[0],p,c);w.apply_status(w.enemies[1],p,c)
        self.assertAlmostEqual(w.enemies[0].get('shred')[0]['pct'],.3)
        self.assertAlmostEqual(w.enemies[1].get('shred')[0]['pct'],.2)
        self.assertEqual(p.params['pct'],.2)
    def test_shred_strongest_wins_and_expired_is_ignored(self):
        w,c=self.setup_world();e=w.enemies[0]
        e.st[('shred','a')]={'pct':.02,'left':3}
        e.st[('shred','b')]={'pct':.03,'left':3}
        e.st[('shred','expired')]={'pct':.9,'left':0}
        self.assertAlmostEqual(e.effective_armor(),max(0.,sim.REF['wave']['armor_pct']-.03))
    def test_lit_strongest_wins_and_expired_is_ignored(self):
        w,c=self.setup_world();e=w.enemies[0]
        e.st[('lit','one')]={'pct':.1,'left':3}
        e.st[('lit','two')]={'pct':.15,'left':3}
        e.st[('lit','expired')]={'pct':.9,'left':0}
        before=e.hp;w.deal(e,10,'physical',c)
        self.assertAlmostEqual(before-e.hp,10*(1-sim.REF['wave']['armor_pct'])*1.15)
    def test_shared_limit_with_pierce_and_nested_propagators(self):
        w,c=self.setup_world(range(8));d=op('Damage',{'amount':10,'element':'light'})
        p=op('Pierce',{'n':6,'power':.9},{'pierce':[op('Pierce',{'n':2,'power':.8})]})
        w.run_event([d,p],w.enemies[0],0,c)
        state=c.budget['interaction_retargets']['frozen_refracts']
        self.assertEqual(state['left'],0);self.assertFalse(state['busy'])
        self.assertEqual(w.stats['hops'].get('kırılır'),2)
        self.assertLessEqual(len(state['visited']),8)
    def test_stops_from_nonfrozen_and_no_revisit(self):
        w,c=self.setup_world([0]);d=op('Damage',{'amount':10,'element':'light'})
        w.run_event([d],w.enemies[0],0,c)
        state=c.budget['interaction_retargets']['frozen_refracts']
        self.assertEqual(state['left'],1);self.assertEqual(state['visited'],{0,1})
        self.assertEqual(w.stats['hops']['kırılır'],1)
    def test_native_chain_never_rehits_refraction_targets(self):
        w,c=self.setup_world(range(8));d=op('Damage',{'amount':10,'element':'light'})
        chain=op('ChainTransfer',{'hops':5,'power':1.})
        hits=[];original=w.deal
        def record(e,*args,**kwargs):
            hits.append(e.id);return original(e,*args,**kwargs)
        w.deal=record
        w.run_event([d,chain],w.enemies[0],0,c)
        self.assertEqual(len(hits),len(set(hits)))
        self.assertEqual(w.stats['hops']['kırılır'],2)
    def test_range_and_generation(self):
        w, c = self.setup_world(range(8))
        for e in w.enemies[1:]:
            e.x += 10
        w.run_event([op('Damage', {'amount': 10, 'element': 'light'})], w.enemies[0], 0, c)
        self.assertNotIn('kırılır', w.stats['hops'])
        # vNext: no generation cap on refraction (lineage instead)
        self.assertGreaterEqual(sim.gen_limit({'depth': 40}), sim.UNLIMITED)
    def test_lethal_frozen_source_can_refract(self):
        w,c=self.setup_world([0]);w.enemies[0].hp=.01
        w.run_event([op('Damage',{'amount':10,'element':'light'})],w.enemies[0],0,c)
        self.assertEqual(w.stats['hops']['kırılır'],1)
    def test_freeze_in_same_payload_requires_next_delivery(self):
        w,c=self.setup_world()
        # Direct freeze opcode precedes light damage but pre-delivery predicate must stay false.
        original=w.apply_status
        def freeze(e,o,ctx,stacks=1):e.frozen_until=10
        w.apply_status=freeze
        w.run_event([op('ApplyStatus',{'status':'cold'}),op('Damage',{'amount':10,'element':'light'})],w.enemies[0],0,c)
        self.assertNotIn('kırılır',w.stats['hops'])
        w.apply_status=original

    def test_budget_and_decay(self):
        w, c = self.setup_world(range(8))
        d = op('Damage', {'amount': 10, 'element': 'light'})
        before = w.stats['hops'].get('kırılır', 0)
        w.run_event([d], w.enemies[0], 0, c)
        # vNext: no application budget; the refraction is bounded by its own data (max_bounces) only.
        maxb = int(sim.INTER['frozen_refracts']['effect']['retarget']['max_bounces'])
        refracts = w.stats['hops'].get('kırılır', 0) - before
        self.assertTrue(1 <= refracts <= maxb)
        self.assertAlmostEqual((10000 - w.enemies[1].hp) / (10000 - w.enemies[0].hp), .7)
    def test_unfrozen_or_wrong_element_does_not_refract(self):
        for frozen,element in [((), 'light'),(range(8),'fire')]:
            w,c=self.setup_world(frozen)
            w.run_event([op('Damage',{'amount':10,'element':element})],w.enemies[0],0,c)
            self.assertNotIn('kırılır',w.stats['hops'])
if __name__=='__main__':unittest.main()
