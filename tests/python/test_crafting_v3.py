"""Chosen donor exports preserve legacy recipes and field safety invariants."""
import json
import sys
import unittest
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'rules/python'))
import resolver as r
import sim
import legacy_water


def step_to_first_field_tick(world):
    for _ in range(round(sim.REF["field_tick_s"] / world.dt)):
        world.step()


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
        # vNext: a grafted (picked) ability compiles exactly its spec graft definition
        bookkeeping = {'event_phase', 'event_order', 'pressure', 'scale', 'mini', 'picked', 'tick_slot', 'birth_delivery'}
        for rid, rune in r.SPEC['runes'].items():
            for a in rune['abilities']:
                g = a['graft']
                if str(g.get('mode')) != 'add' or 'summon_patch' in g:
                    continue
                aid = a['id']
                with self.subTest(rune=rid, ability=aid):
                    c = r.compile_recipe(f'ice5{{ice_hit:[{rid}5:{aid}]}}')
                    top = [o for o in c.ops if o.depth == 1]
                    want = [sorted([k for k in d if k not in bookkeeping | {'family', 'under', 'attack', 'impact', 'then'}]) for d in g['ops'].values()]
                    got = [sorted([k for k in op.params if k not in bookkeeping]) for op in top]
                    self.assertEqual(got, want)
                    for op in top:
                        self.assertEqual(op.abilities, [aid])

    def test_table_semantics_independent_of_export_metadata(self):
        def own(rid, pick):
            return [o for o in r.compile_recipe(f'ice5{{ice_hit:[{rid}5:{pick}]}}').ops if o.depth == 1]
        expectations = {
            ('fire','fire_hit'): [('InvokeNativeAttack',None)], ('fire','burn'): [('ApplyStatus','burn')],
            ('fire','fire_trail'): [('CreateGroundField',None)],
            ('ice','chill'): [('ApplyStatus','slow')], ('ice','freeze'): [('ApplyStatus','cold')],
            ('ice','ice_shards'): [('OnDeath',None)], ('ice','frost_nova'): [('ExpandingRing',None)],
            ('electric','chain'): [('ChainTransfer',None)], ('electric','overload'): [('ApplyStatus','charge')],
            ('water','pressure_wave'): [('Decompression',None)], ('stone','fragments'): [('SpawnFragments',None)],
            ('light','pierce'): [('Pierce',None)], ('meteor','meteor_area'): [('AreaImpact',None)],
            ('meteor','meteor_fragments'): [('SpawnFragments',None)], ('meteor','meteor_shower'): [('ScatteredImpacts',None)],
            ('volcano','lava_pool'): [('CreateGroundField',None)], ('golem','stone_skin'): [('Guard',None)],
            ('mana','mana_siphon'): [('InvokeNativeAttack',None)],
            ('mana','mana_mark'): [('ApplyStatus','mana_mark')], ('mana','crystallize'): [('ApplyStatus','mana_mark')],
        }
        for (rid,pick), expected in expectations.items():
            with self.subTest(rune=rid,pick=pick):
                self.assertCountEqual([(o.family,o.params.get('status')) for o in own(rid,pick)],expected)
        cold = own('ice','freeze')[0].params
        self.assertTrue({'per_hit','threshold','freeze'} <= cold.keys())
        self.assertFalse({'shards','shard_dmg','nova_r'} & cold.keys())
        shards = own('ice','ice_shards')[0].slots['then'][0].params
        self.assertTrue({'n','frac','native'} <= shards.keys())
        self.assertNotIn('crystal_chance',own('mana','mana_mark')[0].params)
        self.assertGreater(own('mana','crystallize')[0].params['crystal_chance'],0)
        native_bleed = next(o for o in own('blood','bleed')[0].slots['attack'] if o.params.get('status') == 'bleed')
        native_poison = own('poison','poison_tick')[0].slots['attack'][0]
        self.assertGreater(native_bleed.params['rupture'], 0)
        self.assertGreater(native_poison.params['contagion_n'], 0)
        self.assertEqual(native_poison.params['max_stacks'], r.SPEC['runes']['poison']['grades']['5']['max_stacks'])
        self.assertEqual(r.compile_recipe('poison5:toxic_stack').ops[0].params['max_stacks'], r.SPEC['runes']['poison']['grades']['5']['max_stacks'])

    def test_other_slot_children_do_not_travel(self):
        c = r.compile_recipe('fire5{fire_hit:[ice5:chill{chill:[water1:water_hit],freeze:[mana1:mana_siphon]}]}')
        ops = list(r._walk(c.ops))
        self.assertFalse(any(o.rune == 'mana' for o in ops))
        self.assertTrue(any(o.rune == 'water' for o in ops))
        # vNext (picked only): only the picked ability travels (no donor G1 hit)
        burn = r.compile_recipe('fire5{fire_hit:[fire5:burn]}')
        graft = [o for o in burn.ops if o.depth == 1]
        self.assertEqual(len(graft), 1)
        status = graft[0]
        self.assertEqual(status.family, 'ApplyStatus')
        self.assertNotIn('trail_dps', status.params)

    def test_example_freeze_creates_field_and_slows_inside(self):
        rec = 'ice4{freeze:[fire3:fire_trail{fire_trail:[ice2:chill]}]}'
        w = sim.World([rec], count=2, hp=10000)
        e = w.enemies[0]
        e.x = w.enemies[1].x = 0
        ops = w.towers[0].compiled.ops if hasattr(w.towers[0],'compiled') else r.compile_recipe(rec).ops
        for _ in range(4): w.run_event(ops, e, 0, w.ctx_new(0))
        self.assertTrue(w.fields)
        self.assertEqual(w.fields[0].kind, 'fire_field')
        step_to_first_field_tick(w)
        self.assertTrue(e.get('slow'))

    def test_field_null_dead_budget_generation_power(self):
        c = r.compile_recipe('fire5{fire_hit:[fire3:fire_trail]}')
        op = next(o for o in c.ops if o.family == 'CreateGroundField')
        w = sim.World([], count=1)
        for target in (None, w.enemies[0]):
            if target is not None: target.hp = 0
            before = len(w.fields)
            ctx = sim.Ctx(0, {'left': 1}, power=.25)
            w.run_event([op], target, 2, ctx)
            self.assertEqual(len(w.fields), before + 1)
            self.assertEqual(w.fields[-1].power, .25)
        # vNext: running on a new position creates a new field; running on the same cell refreshes it
        before = len(w.fields)
        w.run_event([op], None, 10, sim.Ctx(8, {'left': 64}))
        self.assertEqual(len(w.fields), before + 1)
        w.run_event([op], None, 10, sim.Ctx(0, {'left': 0}))
        self.assertEqual(len(w.fields), before + 1)

    def test_field_ticks_share_budget_and_obey_generation(self):
        w = sim.World([], count=3, hp=1000)
        for e in w.enemies: e.x = e.base_speed = 0
        op = next(o for o in r.compile_recipe('fire5{fire_hit:[fire3:fire_trail]}').ops if o.family == 'CreateGroundField')
        w.run_event([op], None, 0, sim.Ctx(0, {'left': 64}))
        before = w.stats['applications']
        w.step()
        self.assertEqual(w.stats['applications'], before)
        for _ in range(round(sim.REF["field_tick_s"] / w.dt) - 1):
            w.step()
        # One deferred field tick reaches the whole crowd.
        self.assertEqual(w.stats['applications'] - before, 3)
        self.assertGreaterEqual(sim.gen_limit({'depth': 40}), sim.UNLIMITED)

    def test_picked_off_carrier_icd_and_mini_upgrade(self):
        c = legacy_water.compile_recipe('fire3{burn:[water5:push]}')
        # vNext: a push on a burn tick is an ordinary graft without off-carrier ICD
        op = next(o for o in r._walk(c.ops) if o.rune == 'water' and o.family == 'ForceMove')
        self.assertNotIn('off_carrier', op.params)
        w = sim.World([], count=1, hp=1000)
        e = w.enemies[0]
        w.run_event([op], e, e.x, sim.Ctx(0, {'left': 64}))
        x = e.x
        w.run_event([op], e, e.x, sim.Ctx(0, {'left': 64}))
        self.assertLess(e.x, x)
        for rid, pick, param in [('volcano', 'wide_eruption', 'n'), ('golem', 'ground_slam', 'r')]:
            ops = r.compile_recipe(f'fire5{{fire_hit:[{rid}5:{pick}]}}').ops
            grafted = [o for o in ops if o.depth == 1]
            self.assertFalse(any(o.params.get('mini') for o in grafted))
            target_op = next(o for o in grafted if o.family in ('Volley', 'AreaImpact'))
            self.assertGreater(target_op.params[param], 0)

    def test_picked_mini_upgrades_execute(self):
        # 1. wide_eruption delivers blobs
        w = sim.World([], count=3, hp=10000)
        for e in w.enemies: e.x = 0
        o = next(o for o in r.compile_recipe('fire5{fire_hit:[volcano5:wide_eruption]}').ops if o.family == 'Volley')
        w.run_event([o], w.enemies[0], 0, w.ctx_new(0))
        self.assertEqual(len(w.timers), int(o.params['n']))

        # 2. ground_slam runs every Nth event (N from the spec; VN2 2026-11-18: 3 -> 2)
        w = sim.World([], count=3, hp=10000)
        for e in w.enemies: e.x = 0
        o = next(o for o in r.compile_recipe('fire5{fire_hit:[golem5:ground_slam]}').ops if o.family == 'AreaImpact')
        every = int(o.params['every'])
        for _ in range(every - 1):
            w.run_event([o], w.enemies[0], 0, w.ctx_new(0))
        self.assertEqual(w.stats.get('prop.AreaImpact.run', 0), 0)
        w.run_event([o], w.enemies[0], 0, w.ctx_new(0))
        self.assertEqual(w.stats.get('prop.AreaImpact.run', 0), 1)

        # 3. Brood sends a host-carried child hit on kill.
        w = sim.World([], count=3, hp=10000)
        for e in w.enemies: e.x = 0
        w.enemies[0].hp = 1
        rec = 'fire5{fire_hit:[hive5:brood]}'
        w.run_event(r.compile_recipe(rec).ops, w.enemies[0], 0, w.ctx_new(0))
        self.assertEqual(w.stats.get('onkill.child_event', 0), 1)
        self.assertLess(w.enemies[1].hp, w.enemies[1].max_hp)
        self.assertFalse(w.minis)

        # 4. swarm_focus applies focus mark
        w = sim.World([], count=3, hp=10000)
        for e in w.enemies: e.x = 0
        rec = 'fire5{fire_hit:[hive5:swarm_focus]}'
        w.run_event(r.compile_recipe(rec).ops, w.enemies[0], 0, w.ctx_new(0))
        self.assertTrue(w.enemies[0].has('focus'))

        # Poison: poison_tick carries donor grade cap and full dps (no stack_bonus)
        native = next(o for o in r.compile_recipe('fire5{fire_hit:[poison5:poison_tick]}').ops
                      if o.family == 'InvokeNativeAttack')
        ptick = next(o for o in native.slots['attack'] if o.params.get('status') == 'poison')
        self.assertEqual(ptick.params['max_stacks'], 8)
        self.assertNotIn('stack_bonus', ptick.params)
        # corrosion and contagion transform the host status (heal suppression is poison's own nature since 9 Dec 2026;
        # an old 'heal_suppression' pick migrates to 'corrosion')
        on_burn_h = next(o for o in r.compile_recipe('fire5{burn:[poison5:corrosion]}').ops if o.params.get('status') == 'burn')
        self.assertEqual(on_burn_h.params['acid_shred'], 0.03)
        migrated = next(o for o in r.compile_recipe('fire5{burn:[poison5:heal_suppression]}').ops if o.params.get('status') == 'burn')
        self.assertEqual(migrated.params['acid_shred'], 0.03)
        self.assertEqual(r.compile_recipe('poison1').ops[0].params['heal_supp'], 0.2)
        on_burn_c = next(o for o in r.compile_recipe('fire5{burn:[poison5:contagion]}').ops if o.params.get('status') == 'burn')
        self.assertEqual(on_burn_c.params['contagion_n'], 2)
        self.assertEqual(r.compile_recipe('poison5:toxic_stack').ops[0].params['max_stacks'], r.SPEC['runes']['poison']['grades']['5']['max_stacks'])

    def test_nested_picked_mini_slots_execute_on_the_summon(self):
        for rid, pick, slot in [('volcano', 'wide_eruption', 'extra_blobs'), ('golem', 'ground_slam', 'slam'), ('hive', 'brood', 'birth'), ('hive', 'swarm_focus', 'mark')]:
            with self.subTest(pick=pick):
                rec = f'fire5{{fire_hit:[{rid}5:{pick}{{{pick}:[ice2:chill]}}]}}'
                c = r.compile_recipe(rec)
                top = [o for o in c.ops if o.depth == 1]
                self.assertFalse(any(o.params.get('mini') for o in top))
                o = top[0]
                self.assertIn(slot, o.slots)
                self.assertTrue(o.slots[slot])
                w = sim.World([], count=3, hp=10000)
                for e in w.enemies: e.x = 0
                if pick == 'brood':
                    w.enemies[0].hp = 0.01
                    w.run_event(c.ops, w.enemies[0], 0, w.ctx_new(0))
                    w.enemies[1].hp = 1e9
                    w.step()
                    self.assertTrue(any(e.has('slow') for e in w.enemies))
                elif pick == 'wide_eruption':
                    w.run_event(c.ops, w.enemies[0], 0, w.ctx_new(0))
                    for _, _, cb in list(w.timers): cb()
                    self.assertTrue(any(e.has('slow') for e in w.enemies))
                elif pick == 'ground_slam':
                    for _ in range(3):
                        w.run_event(c.ops, w.enemies[0], 0, w.ctx_new(0))
                    self.assertTrue(any(e.has('slow') for e in w.enemies))
                elif pick == 'swarm_focus':
                    w.run_event(c.ops, w.enemies[0], 0, w.ctx_new(0))
                    self.assertTrue(w.enemies[0].has('focus'))
                    self.assertTrue(w.enemies[0].has('slow'))

    def test_picked_field_sources_deliver_independent_subprograms(self):
        rec = 'ice4{freeze:[fire3:fire_trail{trail:[ice2:chill]},fire3:fire_trail{trail:[water2:wet]}]}'
        fields = [o for o in r._walk(r.compile_recipe(rec).ops) if o.family == 'CreateGroundField']
        w = sim.World([],count=1,hp=10000)
        e = w.enemies[0]; e.x=e.base_speed=0
        for o in fields: w.run_event([o],e,0,sim.Ctx(0,{'left':64}))
        step_to_first_field_tick(w)
        self.assertTrue(e.get('slow'))
        self.assertGreater(w.stats.get('status.prime', 0), 0)
        self.assertFalse(e.has('wet'))
        self.assertEqual(len({f.source_uid for f in w.fields}),2)
        # A future lifecycle slot attached to the selected tick slot executes only on entry.
        field_op = fields[0]
        field_op.slot_meta['trail']['carrier'] = 'field_enter'
        w = sim.World([],count=1,hp=10000); w.enemies[0].x=0
        w.run_event([field_op],None,0,sim.Ctx(0,{'left':64}))
        self.assertFalse(w.fields[0].subs)
        self.assertIn('field_enter',w.fields[0].event_entries)

if __name__ == '__main__': unittest.main()
