"""Chosen donor exports preserve legacy recipes and field safety invariants."""
import json
import sys
import unittest
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'rules/python'))
import resolver as r
import sim

class CraftingV3(unittest.TestCase):
    def test_picked_description_and_unchanged_ingredient_cost(self):
        picked = 'fire1{fire_hit:[fire3:burn]}'
        legacy = 'fire1{fire_hit:[fire3]}'
        self.assertEqual(r.cost(picked), r.cost(legacy))
        text = r.describe('fire5:burn')
        self.assertIn(r.SPEC['runes']['fire']['ability_by_id']['burn']['tr'], text)
        self.assertNotIn('• '+r.SPEC['runes']['fire']['ability_by_id']['fire_trail']['tr']+':', text)
        with self.assertRaises(r.RecipeError) as error:
            r.parse('fire1:fire_trail')
        self.assertIn('G3', str(error.exception))

    def test_parser_round_trip_and_serialization(self):
        text = 'ice4{freeze:[fire3:fire_trail{fire_trail:[ice2:chill]}]}'
        self.assertEqual(r.canonical(r.parse(text.replace("{fire_trail:","{trail:"))), text)
        n = r.parse(text)
        self.assertEqual(r.canonical(n), text)
        self.assertEqual(r.canonical(r.Node.from_json(n.to_json())), text)
        self.assertEqual(r.Node('fire', 1, {}).pick, '')
        for text, code in [('fire1:burn','locked_on_donor'), ('fire5:missing','unknown_ability')]:
            with self.assertRaises(r.RecipeError) as e: r.parse(text)
            self.assertEqual(e.exception.code, code)

    def test_every_row_exports_only_its_definitions(self):
        for rid, rune in r.SPEC['runes'].items():
            for a in rune['abilities']:
                with self.subTest(rune=rid, ability=a['id']):
                    c = r.compile_recipe(f'{rid}5:{a["id"]}')
                    self.assertEqual(len(c.ops),len(a['graft_export']))
                    for op in c.ops:
                        key = op.uid.rsplit('.',1)[1]
                        definition = a['graft_export'][key]
                        self.assertEqual(op.family, definition['family'])
                        self.assertEqual(set(op.params)-{'event_phase','event_order','tick_slot'},set(definition)-{'family'})
                        self.assertEqual(op.abilities,[a['id']])

    def test_table_semantics_independent_of_export_metadata(self):
        def own(rid, pick):
            return r.compile_recipe(f'{rid}5:{pick}').ops
        expectations = {
            ('fire','fire_hit'): [('Damage',None)], ('fire','burn'): [('ApplyStatus','burn')],
            ('fire','fire_trail'): [('CreateGroundField',None)],
            ('ice','chill'): [('ApplyStatus','slow')], ('ice','freeze'): [('ApplyStatus','cold')],
            ('ice','ice_shards'): [('ApplyStatus','cold')], ('ice','frost_nova'): [('ApplyStatus','cold')],
            ('electric','chain'): [('ChainTransfer',None)], ('electric','overload'): [('ApplyStatus','charge')],
            ('water','wave'): [('AreaImpact',None)], ('stone','fragments'): [('SpawnFragments',None)],
            ('light','pierce'): [('Pierce',None)], ('meteor','meteor_area'): [('AreaImpact',None)],
            ('meteor','meteor_fragments'): [('SpawnFragments',None)], ('meteor','meteor_shower'): [('MultiImpact',None)],
            ('volcano','lava_pool'): [('CreateGroundField',None)], ('golem','stone_skin'): [('ModifyIncomingDamage',None)],
            ('mana','mana_siphon'): [('Damage',None),('ManaSiphon',None)],
            ('mana','mana_mark'): [('ApplyStatus','mana_mark')], ('mana','crystallize'): [('ApplyStatus','mana_mark')],
        }
        for (rid,pick), expected in expectations.items():
            with self.subTest(rune=rid,pick=pick):
                self.assertCountEqual([(o.family,o.params.get('status')) for o in own(rid,pick)],expected)
        cold = own('ice','freeze')[0].params
        self.assertTrue({'per_hit','threshold','freeze'} <= cold.keys())
        self.assertFalse({'shards','shard_dmg','nova_r'} & cold.keys())
        shards = own('ice','ice_shards')[0].params
        self.assertTrue({'per_hit','threshold','freeze','shards','shard_dmg'} <= shards.keys())
        self.assertNotIn('nova_r',shards)
        self.assertNotIn('crystal',own('mana','mana_mark')[0].params)
        self.assertGreater(own('mana','crystallize')[0].params['crystal'],0)
        self.assertNotIn('rupture',own('blood','bleed')[0].params)
        self.assertNotIn('contagion',own('poison','poison_tick')[0].params)

    def test_other_slot_children_do_not_travel(self):
        c = r.compile_recipe('fire5{fire_hit:[ice5:chill{chill:[water1:water_hit],freeze:[mana1:mana_siphon]}]}')
        ops = list(r._walk(c.ops))
        self.assertFalse(any(o.rune == 'mana' for o in ops))
        self.assertTrue(any(o.rune == 'water' for o in ops))
        # Default mode (picked_plus_hit): the picked ability plus the donor's own G1 element
        # hit ride along as sibling depth-1 ops (decision: a picked field/trail should be
        # worth picking, so its donor's hit is never silently dropped).
        burn = r.compile_recipe('fire5{fire_hit:[fire5:burn]}')
        graft = [o for o in burn.ops if o.depth == 1]
        self.assertEqual(len(graft),2)
        status = next(o for o in graft if o.family == 'ApplyStatus')
        hit = next(o for o in graft if o.family == 'Damage')
        self.assertNotIn('trail_dps',status.params)
        self.assertGreater(hit.params['amount'],0)
        # Explicit legacy coverage: `picked` alone still exports only the chosen ability.
        original = r.SPEC.get('graft_pick_mode')
        try:
            r.SPEC['graft_pick_mode'] = 'picked'
            legacy = r.compile_recipe('fire5{fire_hit:[fire5:burn]}')
            legacy_graft = [o for o in legacy.ops if o.depth == 1]
            self.assertEqual(len(legacy_graft),1)
            self.assertNotIn('trail_dps',legacy_graft[0].params)
        finally:
            if original is None:
                r.SPEC.pop('graft_pick_mode', None)
            else:
                r.SPEC['graft_pick_mode'] = original

    def test_example_freeze_creates_field_and_slows_inside(self):
        rec = 'ice4{freeze:[fire3:fire_trail{fire_trail:[ice2:chill]}]}'
        w = sim.World([rec], count=2, hp=10000)
        e = w.enemies[0]
        e.x = w.enemies[1].x = 0
        ops = w.towers[0].compiled.ops if hasattr(w.towers[0],'compiled') else r.compile_recipe(rec).ops
        for _ in range(4): w.run_event(ops,e,0,sim.Ctx(0,{'left':sim.BUD['applications_per_root_event']}))
        self.assertTrue(w.fields)
        self.assertEqual(w.fields[0].kind,'fire_field')
        w.step()
        self.assertTrue(e.get('slow'))

    def test_field_null_dead_budget_generation_power(self):
        c = r.compile_recipe('fire5{fire_hit:[fire3:fire_trail]}')
        op = next(o for o in c.ops if o.family == 'CreateGroundField')
        w = sim.World([], count=1)
        for target in (None, w.enemies[0]):
            if target is not None: target.hp = 0
            before = len(w.fields)
            ctx = sim.Ctx(0, {'left':1}, power=.25)
            w.run_event([op],target,2,ctx)
            self.assertEqual(len(w.fields),before+1)
            self.assertEqual(ctx.budget['left'],0)
            self.assertEqual(w.fields[-1].power,.25)
        before = len(w.fields)
        w.run_event([op],None,0,sim.Ctx(8,{'left':64}))
        w.run_event([op],None,0,sim.Ctx(0,{'left':0}))
        self.assertEqual(len(w.fields),before)

    def test_field_ticks_share_budget_and_obey_generation(self):
        from unittest.mock import patch
        w = sim.World([], count=3, hp=1000)
        for e in w.enemies: e.x = 0
        op = next(o for o in r.compile_recipe('fire5{fire_hit:[fire3:fire_trail]}').ops if o.family == 'CreateGroundField')
        w.run_event([op],None,0,sim.Ctx(0,{'left':64}))
        before = w.stats['applications']
        with patch.dict(sim.BUD, applications_per_root_event=1):
            w.step()
        self.assertEqual(w.stats['applications']-before,1)
        w.fields[0].gen = sim.BUD['max_generation_hard']
        w.fields[0].next_tick = 0
        before = w.stats['applications']
        w.step()
        self.assertEqual(w.stats['applications'],before)

    def test_picked_off_carrier_icd_and_mini_upgrade(self):
        c = r.compile_recipe('fire3{burn:[water5:push]}')
        # picked_plus_hit also rides the donor's G1 water hit alongside the picked push;
        # the off_carrier ICD belongs to the picked ForceMove op specifically.
        op = next(o for o in r._walk(c.ops) if o.rune == 'water' and o.family == 'ForceMove')
        self.assertEqual(op.params['off_carrier'],2)
        w = sim.World([],count=1,hp=1000)
        e = w.enemies[0]
        w.run_event([op], e,e.x,sim.Ctx(0,{'left':64}))
        x = e.x
        w.run_event([op], e,e.x,sim.Ctx(0,{'left':64}))
        self.assertEqual(e.x,x)
        for rid,pick,param in [('volcano','wide_eruption','blobs'),('golem','ground_slam','slam_r')]:
            ops = r.compile_recipe(f'fire5{{fire_hit:[{rid}5:{pick}]}}').ops
            mini = next(o for o in ops if o.params.get('mini'))
            self.assertGreater(mini.params[param],0)

    def test_picked_mini_upgrades_execute(self):
        def setup(rid,pick,count=3,hp=10000):
            w = sim.World([],count=count,hp=hp)
            for e in w.enemies: e.x = 0
            o = next(o for o in r.compile_recipe(f'fire5{{fire_hit:[{rid}5:{pick}]}}').ops if o.params.get('mini'))
            w.spawn_mini(o,w.enemies[0],0,sim.Ctx(0,{'left':64}))
            m = w.minis[0]; m['x'] = 0; m['cd'] = 0
            return w,o,m
        w,o,m = setup('volcano','wide_eruption')
        w.update_minis(.01)
        self.assertEqual(len(w.timers), int(o.params['blobs']))
        w,o,m = setup('golem','ground_slam')
        m['n'] = int(o.params['slam_every'])-1
        w.update_minis(.01)
        self.assertTrue(all(e.hp < e.max_hp for e in w.enemies))
        w,o,m = setup('hive','brood',hp=1)
        w.update_minis(.01)
        self.assertEqual(len(w.minis),2)
        self.assertEqual(m['brood_state']['extra'],1)
        self.assertIs(w.minis[1]['brood_state'],m['brood_state'])
        self.assertTrue(w.minis[1]['pending_birth'] is not m['pending_birth'])
        w,o,m = setup('hive','swarm_focus')
        marker = r.Op('focus-marker','ApplyStatus',{'status':'slow','pct':.1,'dur':1},'ice',2,2,[])
        o.slots['mark'] = [marker]
        w.update_minis(.01)
        self.assertIs(m['brood_state']['mark'],w.enemies[0])
        self.assertTrue(w.enemies[0].get('slow'))
        for pick in ('poison_tick','heal_suppression','contagion'):
            poison = r.compile_recipe('poison5:'+pick).ops[0]
            self.assertEqual(poison.params['max_stacks'],2)
            self.assertEqual(poison.params['stack_bonus'],.5)
        self.assertEqual(r.compile_recipe('poison5:toxic_stack').ops[0].params['max_stacks'],r.grade_stats(r.SPEC['runes']['poison'],5)['max_stacks'])

    def test_nested_picked_mini_slots_execute_on_the_summon(self):
        for rid,pick,slot in [('volcano','wide_eruption','extra_blobs'),('golem','ground_slam','slam'),('hive','brood','birth'),('hive','swarm_focus','mark')]:
            with self.subTest(pick=pick):
                rec = f'fire5{{fire_hit:[{rid}5:{pick}{{{pick}:[ice2:chill]}}]}}'
                o = next(o for o in r.compile_recipe(rec).ops if o.params.get('mini'))
                self.assertIn(slot,o.slots)
                self.assertTrue(o.slots[slot])
                w = sim.World([],count=3,hp=10000)
                for e in w.enemies: e.x = 0
                w.spawn_mini(o,w.enemies[0],0,sim.Ctx(0,{'left':64}))
                m = w.minis[0]; m['x']=0; m['cd']=0
                if pick == 'ground_slam': m['n']=int(o.params['slam_every'])-1
                w.update_minis(.01)
                if pick == 'wide_eruption':
                    for _,_,callback in list(w.timers): callback()
                self.assertTrue(any(e.get('slow') for e in w.enemies))

    def test_picked_field_sources_deliver_independent_subprograms(self):
        rec = 'ice4{freeze:[fire3:fire_trail{trail:[ice2:chill]},fire3:fire_trail{trail:[water2:wet]}]}'
        fields = [o for o in r._walk(r.compile_recipe(rec).ops) if o.family == 'CreateGroundField']
        w = sim.World([],count=1,hp=10000)
        e = w.enemies[0]; e.x=0
        for o in fields: w.run_event([o],e,0,sim.Ctx(0,{'left':64}))
        w.step()
        self.assertTrue(e.get('slow'))
        self.assertTrue(e.get('wet'))
        self.assertEqual(len({f.source_uid for f in w.fields}),2)
        # A future lifecycle slot attached to the selected tick slot executes only on entry.
        field_op = fields[0]
        field_op.slot_meta['trail']['carrier'] = 'field_enter'
        w = sim.World([],count=1,hp=10000); w.enemies[0].x=0
        w.run_event([field_op],None,0,sim.Ctx(0,{'left':64}))
        self.assertFalse(w.fields[0].subs)
        self.assertIn('field_enter',w.fields[0].event_entries)

if __name__ == '__main__': unittest.main()
