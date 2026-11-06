"""Phase 1.5 layout, affordability and deterministic replay contracts."""
import copy
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tools'))
import craft_value_v2 as C


class Layout15Tests(unittest.TestCase):
    def test_twelve_real_graft_edges_and_exact_tower_count(self):
        for form in C.FORMS:
            for recipe_set in ('generic','synergy'):
                layout=C.layout(*form,recipe_set)
                self.assertEqual(len(layout['recipes']),form[1])
                self.assertEqual(sum(C.Node.from_json(n).size()-1 for n in layout['recipes']),12)
                for node in layout['recipes']:
                    compiled=C.compile_recipe(C.Node.from_json(node))
                    self.assertTrue(compiled.ops)

    def test_chain_branch_pairs_keep_same_rune_grade_multiset(self):
        def inventory(n):
            return sorted([(n['rune'],n['grade'])]+[v for kids in n['grafts'].values() for ch in kids for v in inventory(ch)])
        for letter,count,layers in [('C',4,3),('D',3,4)]:
            for recipe_set in ('generic','synergy'):
                chain=C.layout(letter,count,layers,'chain',recipe_set)
                branch=C.layout(letter,count,layers,'branch',recipe_set)
                self.assertEqual(inventory(chain['recipes'][0]),inventory(branch['recipes'][0]))
                self.assertEqual(chain['max_depth'],layers)
                self.assertEqual(branch['max_depth'],1)
                self.assertEqual(branch['max_width'],layers)
                self.assertEqual(C.quote(chain['recipes'])[0],C.quote(branch['recipes'])[0])

    def test_generic_is_all_g1_and_every_new_graft_selects_one_ability(self):
        def visit(n):
            self.assertEqual(n['grade'],1)
            for kids in n['grafts'].values():
                for child in kids:
                    self.assertTrue(child.get('pick'))
                    visit(child)
        for form in C.FORMS:
            for n in C.layout(*form,'generic')['recipes']:visit(n)

    def test_native_price_growth_and_combine_fee_are_paid(self):
        simple=dict(rune='fire',grade=1,grafts={})
        q,s=C.quote([simple])
        self.assertEqual(q,40)
        q,s=C.quote([simple,simple])
        second=40+round(40*json.loads((ROOT/'data/rune_mechanics_v1.json').read_text())['economy']['shop']['rune_price_growth'])
        self.assertEqual(q,second) # Native round(40*growth) second purchase (growth is balance data, BA18 1.09).
        n=dict(rune='fire',grade=2,grafts={})
        self.assertEqual(C.quote([n]),(second+10,dict(runes=second,combine=10,grafts=0)))
        graft=dict(rune='fire',grade=1,grafts={'fire_hit':[dict(rune='stone',grade=1,grafts={},pick='stone_hit')]})
        self.assertEqual(C.quote([graft])[0],100)

    def test_manifest_is_deterministic_and_has_both_budget_models(self):
        budget=dict(profile='average',seed=3,map_index=1,start_wave=1,end_wave=5,available=True,mana_budget=80,stone_budget=18)
        first=C.manifest([budget],mixes=('native','fast','armored','crowd'))
        again=C.manifest([copy.deepcopy(budget)],mixes=('native','fast','armored','crowd'))
        self.assertEqual(first,again)
        cases=first['cases']
        self.assertEqual(len(cases),192)
        self.assertEqual({c['budget_model'] for c in cases},{'wallet','matched'})
        self.assertEqual({c['rarity_policy'] for c in cases},{'common','realistic'})
        self.assertTrue(all(c['dt']==1/60 and c['wave_cap']==5 for c in cases))
        self.assertTrue(all(c['mana_budget']==80 and c['stone_budget']==18 for c in cases))
        self.assertEqual(len({c['id'] for c in cases}),len(cases))

    def test_measured_checkpoint_wallet_is_source_and_missing_is_explicit(self):
        raw=dict(complete=True,dt=1/60,waves=[dict(map=1,wave=5,wallet_start=dict(mana=34,stones=9),wallet_end=dict(mana=117.25,stones=18))])
        with patch.object(Path,'read_text',return_value=json.dumps(raw)),patch.object(Path,'read_bytes',return_value=b'actual-source'):
            rows=C.checkpoint_budgets(ROOT/'tests/artifacts/profiles',[3])
        self.assertEqual(len(rows),12)
        source=rows[0]
        self.assertEqual(source['mana_budget'],117.25)
        self.assertEqual(source['stone_budget'],18)
        self.assertEqual(source['wallet_start']['mana'],34)
        self.assertEqual(source['source_sha256'],hashlib.sha256(b'actual-source').hexdigest())
        self.assertFalse(rows[1]['available'])
        self.assertNotIn('mana_budget',rows[1])

    def test_incomplete_or_non60hz_profiles_are_rejected(self):
        for raw in [dict(complete=False,dt=1/60),dict(complete=True,dt=.05)]:
            with patch.object(Path,'read_text',return_value=json.dumps(raw)):
                with self.assertRaises(ValueError):C.checkpoint_budgets(ROOT/'tests/artifacts/profiles',[3])

    def test_runtime_contract_rejects_partial_layout_and_unpaid_cost(self):
        row=dict(id='x',affordable=True,graft_node_instances=12,towers=3,purchases=[{}, {}, {}],spent_mana=100,unspent_mana=10,mana_budget=110,spent_stones=18,unspent_stones=2,stone_budget=20,fired_graft_node_instances=4)
        C.validate_rows([row])
        for key,value in [('graft_node_instances',11),('spent_mana',111),('fired_graft_node_instances',13)]:
            bad=dict(row,**{key:value})
            with self.assertRaises(AssertionError):C.validate_rows([bad])

    def test_replay_evidence_when_requested(self):
        path=os.environ.get('RUNECRAFT_CRAFT15_EVIDENCE')
        if not path:self.skipTest('Run CLI --repeat-first then supply RUNECRAFT_CRAFT15_EVIDENCE for real headless replay evidence')
        result=json.loads(Path(path).read_text())
        self.assertTrue(result['metadata']['complete'])
        self.assertTrue(result['metadata']['determinism_replay']['equal'])
        C.validate_rows(result['rows'])
        key=result['metadata']['determinism_replay']['id']
        original=next(r for r in result['rows'] if r['id']==key)
        replay=json.loads((Path(path).parent/'repeat/craft15.json').read_text())['rows'][0]
        self.assertEqual(original,replay)
        self.assertTrue(original['waves'])

if __name__=='__main__':unittest.main()
