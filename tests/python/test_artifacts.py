#!/usr/bin/env python3
"""Artifact scenarios and exact Godot/reference result parity (shared synthetic ops).
The full reference keeps its documented 1D targeting and unscaled runtime model.
"""
import copy
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import tempfile
import sys
import unittest
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'rules/python'))
from sim import World, Ctx, Field, BUD
from resolver import Op, compile_recipe, SPEC
from artifacts import DATA

def op(s,**extra):
    p=dict(status=s,dur=4.0)
    p.update({'burn':dict(dps=10.0),'poison':dict(dps=10.0,max_stacks=8,stack_bonus=.5),
              'mana_mark':dict(r=1.0),'cold':dict(per_hit=1,threshold=4,freeze=2.0),'charge':dict(max=5,burst=1.0),
              'bleed':dict(max_int=5,per_tile=2.0,int_step=.25)}.get(s,{}))
    p.update(extra)
    return Op('fixture.'+s,'ApplyStatus',p,'',1,0,[])

def damage(depth=0): return Op('fixture.damage','Damage',dict(amount=10.0,element='physical'),'',1,depth,[])
def ground(native=()): return Op('fixture.field','CreateGroundField',dict(r=.1,dur=4.0,kind='fixture',native=list(native)),'',1,0,[])
def status(e, s):
    for k, v in e.st.items():
        name = k[0] if isinstance(k, tuple) else k.split('|')[0]
        if name == s:
            return v
    return {}
def ctx(tower=0,**kw): return Ctx(0,dict(left=BUD['applications_per_root_event']),tower=tower,**kw)
def world(ids=()):
    w=World(['stone1'],count=2,hp=1e6,artifacts=ids);w.t=10
    for i,e in enumerate(w.enemies): e.id=i+1;e.x=8+i*.2;e.armor=0;e.control_resist=0
    return w

ROWS={}
class ArtifactTests(unittest.TestCase):
    def test_R02(self):
        w=world(['R02']);e=w.enemies[0]
        for s in ('burn','poison','bleed','cold','charge','slow','wet','shred','blind','lit','mana_mark'):
            e.st.clear();w.apply_status(e,op(s),ctx());self.assertAlmostEqual(status(e,s)['left'],4.8)
        w.freeze(e,op('cold'),2,ctx());self.assertAlmostEqual(e.frozen_until-w.t,2.4)
        ROWS['R02']=dict(status_duration=4.8,freeze_duration=e.frozen_until-w.t)
    def test_R03(self):
        w=world(['R03']);w.make_field(0,ground(),ctx());self.assertEqual(len(w.fields),2);self.assertEqual(w.fields[1].x,1)
        # Path topology is tested by Godot; reference successor remains x+1 (documented).
        ROWS['R03']=dict(fields=len(w.fields))
    def test_R04(self):
        w=world(['R04']);e=w.enemies[0];w.make_field(0,ground(),ctx());w.apply_status(e,op('burn'),ctx())
        self.assertEqual(w.fields[0].left,5);self.assertEqual(status(e,'burn')['left'],4)
        ROWS['R04']=dict(field_duration=w.fields[0].left,status_duration=status(e,'burn')['left'])
    def test_R07(self):
        w=world(['R07']);e=w.enemies[0]
        for owner in (1,1,2): w.run_event([damage()],e,e.x,ctx(owner,direct_hit=True))
        self.assertEqual(w.stats['damage'],31)
        ROWS['R07']=dict(damage=w.stats['damage'],bonuses=w.stats['artifact.shared_target'])
        w.run_event([damage()],e,e.x,ctx(3));self.assertEqual(w.stats['damage'],41)
    def test_E01(self):
        w=world(['E01']);e,n=w.enemies;w.apply_status(e,op('poison'),ctx(),5);w.apply_status(e,op('slow'),ctx())
        w.kill(e,ctx());v=status(n,'poison');self.assertEqual(v['stacks'],3);self.assertEqual(v['left'],2)
        ROWS['E01']=dict(stacks=v['stacks'],duration=v['left'],transfers=w.stats['artifact.mirage'])
        w.apply_status(n,op('slow'),ctx());w.kill(n,ctx());self.assertEqual(w.stats['artifact.mirage'],1)
        for control in ('frozen','stun'):
            w=world(['E01']);e,n=w.enemies;e.id=0;w.apply_status(e,op('poison'),ctx())
            if control=='frozen':w.freeze(e,op('cold'),2,ctx())
            else:w.apply_status(e,op('stun'),ctx())
            w.kill(e,ctx())
            remaining=(n.frozen_until if control=='frozen' else n.stun_until)-w.t
            self.assertAlmostEqual(remaining,1 if control=='frozen' else 2)
            ROWS['E01'][control+'_duration']=remaining
        w=World(['stone1'],count=3,hp=1e6,artifacts=['E01']);w.t=10
        e,shielded,valid=w.enemies
        for i,target in enumerate(w.enemies): target.id=i+1;target.x=8+i*.2
        shielded.shield=100
        w.apply_status(e,op('poison'),ctx(),5);w.apply_status(e,op('slow'),ctx())
        w.kill(e,ctx())
        self.assertFalse(shielded.st)
        self.assertEqual(status(valid,'poison')['stacks'],3)
        ROWS['E01']['shield_skip_stacks']=status(valid,'poison')['stacks']
    def test_E02(self):
        w=world(['E02']);e=w.enemies[0]
        for _ in range(3): w.run_event([damage(1)],e,e.x,ctx())
        self.assertEqual(w.stats['damage'],40);self.assertEqual(w.towers[0].artifact_echo_count,3)
        ROWS['E02']=dict(damage=w.stats['damage'],count=w.towers[0].artifact_echo_count,repeats=w.stats['artifact.echo_seed_repeat'])
        denied=ctx();denied.budget['left']=0;w.run_event([damage(1)],e,e.x,denied);self.assertEqual(w.towers[0].artifact_echo_count,3)
        w.towers[0].artifact_echo_count=2;one=ctx();one.budget['left']=1
        w.run_event([damage(1)],e,e.x,one);self.assertEqual(w.stats['damage'],60);self.assertEqual(one.budget['left'],0)
        self.assertEqual(w.towers[0].artifact_echo_count,2)
        shield=op('poison');shield.depth=1;e.shield=10
        w.run_event([shield],e,e.x,ctx());self.assertEqual(w.towers[0].artifact_echo_count,2)
        grouped=world(['E02']);target=grouped.enemies[0]
        companion=damage(1);companion.uid='fixture.other'
        for _ in range(3): grouped.run_event([damage(1),companion],target,target.x,ctx())
        self.assertEqual(grouped.towers[0].artifact_echo_count,3)
        self.assertEqual(grouped.stats['artifact.echo_seed_repeat'],1)
        self.assertEqual(grouped.stats['damage'],80)
    def test_E03(self):
        w=world(['E03']);w.make_field(0,ground(),ctx());f=w.fields[0];w.remove_field(f,'field_expired');w.effects.field_expired(f)
        self.assertEqual(len(w.fields),1);child=w.fields[0]
        ROWS['E03']=dict(duration=child.left,power=child.power,generation=child.gen)
        self.assertEqual((child.left,child.power),(2,.5))
        w.remove_field(child,'field_expired');w.effects.field_expired(child);self.assertFalse(w.fields)
        e=w.enemies[0];c=ctx(artifact_status_mult=.5);w.apply_status(e,op('poison'),c);w.tick_statuses(e,1)
        self.assertEqual(w.stats['damage'],5)
    def test_E05(self):
        w=world(['E05']);e=w.enemies[0];w.towers[0].timer=5
        w.apply_status(e,op('poison'),ctx());w.tick_statuses(e,4.1)
        self.assertEqual(w.towers[0].timer,0)
        ROWS['E05']=dict(cooldown=w.towers[0].timer,resets=w.stats['artifact.spark'])
        w.towers[0].timer=5;w.t+=3;w.apply_status(e,op('poison'),ctx());w.tick_statuses(e,4.1);self.assertEqual(w.towers[0].timer,5)
        w.apply_status(e,op('slow'),ctx());w.tick_statuses(e,4.1);self.assertEqual(w.towers[0].timer,5)
    def test_L01(self):
        w=world(['L01']);e=w.enemies[0]
        for _ in range(15):w.apply_status(e,op('poison'),ctx())
        self.assertEqual(status(e,'poison')['stacks'],10);self.assertEqual(w.stats['artifact.chill'],10);self.assertGreater(w.stats['frozen'],0)
        ROWS['L01']=dict(poison=status(e,'poison')['stacks'],chill=w.stats['artifact.chill'],freezes=w.stats['frozen'])
        w.tick_statuses(e,1);self.assertEqual(w.stats['artifact.chill'],10)
    def test_E05_owner_and_exclusions(self):
        w=World(['stone1','stone1'],count=4,hp=1e6,artifacts=['E05']);w.t=10
        first,last=w.towers
        e,blocked,dead,consumed=w.enemies
        first.timer=5;last.timer=7
        w.apply_status(e,op('poison',dur=4),ctx(first.id))
        w.apply_status(e,op('poison',dur=3),ctx(last.id))
        w.tick_statuses(e,3.1)
        self.assertEqual((first.timer,last.timer),(5,7))
        w.tick_statuses(e,1)
        self.assertEqual((first.timer,last.timer),(5,0))
        last.timer=7
        w.apply_status(blocked,op('poison'),ctx(last.id));w.tick_statuses(blocked,4.1)
        self.assertEqual(last.timer,7,'tower ICD blocks another target')
        w.t+=3
        w.apply_status(dead,op('poison'),ctx(last.id));w.kill(dead,ctx());w.tick_statuses(dead,4.1)
        self.assertEqual(last.timer,7,'death does not reset')
        w.apply_status(consumed,op('cold'),ctx(last.id));status(consumed,'cold')['stacks']=0
        w.tick_statuses(consumed,4.1)
        self.assertEqual(last.timer,7,'consumed real stacks do not expire again')
    def test_L02(self):
        w=world(['L02']);e=w.enemies[0]
        for _ in range(2):w.apply_status(e,op('cold'),ctx())
        self.assertEqual(w.stats['frozen'],1);self.assertEqual(status(e,'cold')['stacks'],0)
        ROWS['L02']=dict(freezes=w.stats['frozen'],cold=status(e,'cold')['stacks'])
    def test_L03(self):
        w=world(['L03']);e=w.enemies[0]
        summon=Op('fixture.golem','SummonGolem',dict(mini=1,hp=SPEC["runes"]["golem"]["grades"]["1"]["hp"],life=4.,icd=6.,attack_s=1.,speed=1.),'',1,1,[],slots=dict(attack=[damage()]))
        w.spawn_mini(summon,e,e.x,ctx());self.assertEqual(len(w.minis),3);self.assertEqual(w.mini_ctx(0).power,.67)
        ROWS['L03']=dict(units=len(w.minis),power=w.mini_ctx(0).power)
        w.run_event(w.minis[0]['nat'],e,e.x,w.mini_ctx(0))
        self.assertAlmostEqual(w.stats['damage'],6.7)
        ROWS['L03']['attack_damage']=w.stats['damage']
        for _ in range(10):w.spawn_mini(summon,e,e.x,ctx())
        self.assertEqual(len(w.minis),24)
        for rid in ('golem','volcano','hive','meteor'):
            native=World([rid+'3'],artifacts=['L03'],count=1,hp=1e6)
            native.enemies[0].x=native.towers[0].x
            native.towers[0].timer=0
            native.towers[0].update(.01)
            expected_units = 9 if rid == 'hive' else 3
            self.assertEqual(native.active_units(0),expected_units,rid)
    def test_L04(self):
        w=world(['L04']);e=w.enemies[0];w.apply_status(e,op('poison'),ctx(),5)
        for _ in range(3): w.apply_status(e,op('cold',threshold=20),ctx())
        w.tick_statuses(e,1)
        ROWS['L04']=dict(total=w.effects.shared_total(e),poison=status(e,'poison')['stacks'],cold=status(e,'cold')['stacks'],damage=w.stats['damage'])
        self.assertEqual(ROWS['L04'],dict(total=8,poison=5,cold=3,damage=80.0))
        w.apply_status(e,op('cold'),ctx());self.assertEqual(w.stats['frozen'],1)
        w.apply_status(e,op('charge'),ctx());self.assertEqual(w.stats['discharges'],1)
        w.apply_status(e,op('bleed',rupture=2),ctx());self.assertEqual(status(e,'bleed')['int'],1)
    def test_L05(self):
        w=world(['L05']);e,n=w.enemies;n.x=e.x;w.apply_status(e,op('burn'),ctx());w.kill(e,ctx())
        f=w.fields[0];w.run_event(f.native,n,n.x,ctx(artifact_child=True))
        ROWS['L05']=dict(fields=len(w.fields),gardens=w.stats['artifact.garden'],child=status(n,'burn')['artifact_child'])
        w.kill(n,ctx());self.assertEqual(w.stats['artifact.garden'],1)
    def test_combination_bounds(self):
        w=world(['R02','R03','R04','E03','L01','L02','L04','L05']);e=w.enemies[0]
        for _ in range(30):w.apply_status(e,op('poison'),ctx())
        self.assertEqual(status(e,'poison')['stacks'],10);self.assertEqual(w.stats['artifact.chill'],10)
        w.make_field(0,ground(),ctx());self.assertTrue(all(f.left==5 for f in w.fields))
        roots=list(w.fields)
        for f in roots:w.remove_field(f,'field_expired');w.effects.field_expired(f)
        for f in list(w.fields):w.remove_field(f,'field_expired');w.effects.field_expired(f)
        self.assertFalse(w.fields)
    def test_no_artifact_matches_original(self):
        baseline=ROOT/'tests/fixtures/artifact_no_owned_python.json'
        recipes=['fire3{burn:[poison3]}','ice3{freeze:[fire1]}','golem3','hive3','volcano3','electric3{chain:[poison1]}']
        actual=[World([r],count=6,seconds=6,artifacts=[]).run() for r in recipes]
        # Keep the frozen pre-artifact combat baseline: D6 adds summon telemetry;
        # route control adds only a natural-walking distance counter to these recipes.
        # SUMMON-REWORK (DECISION.md, 2026-12-03): only the hive3 row was refreshed
        # for the approved initial pair. Playtest 2026-12-09 (G2/H14): only row 0
        # (fire3{burn:[poison3]}) was refreshed for continuous fire_trail strips.
        # The fire row also includes the no-artifact combat already shipped in repo_base.
        # The other five frozen rows stay unchanged.
        # No-artifact defaults must continue matching explicit artifacts=[].
        legacy=[{k:v for k,v in row.items() if not k.startswith("golem.") and k != "route.walked"} for row in actual]
        self.assertEqual(json.loads(json.dumps(legacy)),json.loads(baseline.read_text()))
        self.assertEqual(actual,[World([r],count=6,seconds=6).run() for r in recipes])
    def test_L04_limits_combo(self):
        w=world(['L01','L02','L04']);e=w.enemies[0];e.hp=30
        poison=op('poison')
        poison.slots['tick']=[Op('fixture.mana.siphon','ManaSiphon',dict(siphon=.1),'',1,1,[])]
        for _ in range(10): w.apply_status(e,poison,ctx())
        w.tick_statuses(e,1)
        self.assertEqual(w.stats['kills'],1);self.assertEqual(w.stats['damage_capped'],30)
        self.assertLessEqual(w.diag['mana_raw'],w.stats['damage_capped']*.1)
        ROWS['L04'].update(real_damage=w.stats['damage_capped'],converted_hp=w.diag['mana_raw']/.1,kills=w.stats['kills'])

    def test_compiler_unchanged(self):
        rec='fire3{burn:[poison3]}'
        self.assertEqual(compile_recipe(rec).to_json(),compile_recipe(rec,artifacts=list(DATA['artifacts'])).to_json())
    def test_Z_godot_parity(self):
        artifacts = ROOT / 'tests/artifacts'
        artifacts.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(prefix='artifact-parity-', dir=artifacts) as run:
            path = Path(run) / 'godot.json'
            with (artifacts / 'artifact-parity-refresh.log').open('w') as log:
                completed = subprocess.run(
                    ['timeout', '1800', 'flock', '/home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock',
                     'timeout', '1200', 'nice', '-n', '10', 'bash', 'tests/run.sh', '--', '--only', 'test_artifacts',
                     '--artifact-parity-out', str(path)],
                    cwd=ROOT, stdout=log, stderr=subprocess.STDOUT, timeout=1810,
                )
            self.assertEqual(completed.returncode, 0, 'Godot parity generation failed; see artifact-parity-refresh.log')
            self.assertTrue(path.is_file(), 'Godot artifact scenarios did not produce fresh parity results')
            expected = json.loads(path.read_text())
        combat_ids = {key for key, row in DATA['artifacts'].items() if row.get('kind') == 'combat' and not row.get('roads_only')}
        self.assertEqual(set(ROWS), combat_ids)
        self.assertIsInstance(expected, dict)
        self.assertEqual(set(expected), combat_ids)
        for aid,values in ROWS.items():
            self.assertEqual(set(values),set(expected[aid]))
            for key,value in values.items():
                with self.subTest(artifact=aid,value=key):
                    if isinstance(value,float):self.assertAlmostEqual(value,expected[aid][key],places=6)
                    else:self.assertEqual(value,expected[aid][key])

if __name__=='__main__':
    result=unittest.TextTestRunner(verbosity=2).run(unittest.defaultTestLoader.loadTestsFromTestCase(ArtifactTests))
    (ROOT/'tests/artifacts/artifact-parity-python.json').write_text(json.dumps(ROWS,indent=2)+'\n')
    print(f'ARTIFACT_PARITY {len(ROWS)}/13 artifacts; {sum(map(len,ROWS.values()))} compared values')
    sys.exit(not result.wasSuccessful())
