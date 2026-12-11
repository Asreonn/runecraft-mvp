"""Combat artifact runtime; data and event contracts mirror artifact_effects.gd.

The reference path is one dimensional (successor x+1). Ownership, acquisition,
slots and rewards are deliberately outside this module.
"""
from __future__ import annotations
import copy
import math
from dataclasses import replace
from pathlib import Path
from data_override import load_data

DATA = load_data(Path(__file__).resolve().parents[2] / 'data/artifacts_v1.json')

def focus_scale(key, v, k):
    """F7 UA05 (Godot scripts/meta/spec_artifacts.gd scale_value): only bonus-like params scale — the bonus part of
    *_mult keys, and *_frac / *_bonus / *_pct / *discount* keys; counts, lists and flags never."""
    if isinstance(v, bool) or not isinstance(v, (int, float)) or k == 1.0:
        return v
    if key.endswith('_mult'):
        return 1.0 + (float(v) - 1.0) * k
    if key.endswith(('_frac', '_bonus', '_pct')) or 'discount' in key:
        return float(v) * k
    return v


class Effects:
    def __init__(self, world):
        self.w = world
        self.hits, self.hit_icd, self.sparks, self.spark_icd = {}, {}, {}, {}
        self.last_appliers = {}
        self.echo_counts, self.death_seq = {}, 0

    def has(self, aid):
        return aid in self.w.artifacts

    def param(self, aid, key, default=None):
        if not self.has(aid):
            return default
        v = DATA['artifacts'].get(aid, {}).get('params', {}).get(key, default)
        fx = getattr(self.w, 'spec_fx', {}).get('artifact.focus')
        if fx is None:
            return v
        head = getattr(self.w, 'ua05_head', None) or (self.w.artifacts[0] if self.w.artifacts else None)
        return focus_scale(key, v, float(fx.get('head', 1.2)) if aid == head else float(fx.get('others', 0.95)))

    def duration(self, value):
        return value * self.param('R02', 'status_duration_mult', 1.0)

    def status_op(self,o,ctx):
        if ctx.artifact_status_mult==1.0: return o
        out=copy.deepcopy(o)
        from resolver import SPEC
        for key in SPEC['coefficients']['damage_params']:
            if key in out.params: out.params[key]*=ctx.artifact_status_mult
        return out

    def status_params(self, o):
        if not self.w.artifacts:
            return o.params
        p = dict(o.params)
        if 'dur' in p: p['dur'] = self.duration(p['dur'])
        if p['status'] == 'cold':
            p['per_hit'] = p.get('artifact_stacks', p['per_hit'] * self.param('L02', 'chill_cold_mult', 1))
            p['threshold'] += self.param('L01', 'freeze_threshold_bonus', 0)
        if p['status'] == 'poison': p['max_stacks'] = p.get('max_stacks', 1) + self.param('L01', 'poison_cap_bonus', 0)
        return p

    @staticmethod
    def real(v):
        if v.get('left', 0) <= 0:
            return 0
        stacks = int(v.get('stacks', v.get('int', 0)))
        if getattr(v.get('op'), 'params', {}).get('status') == 'bleed':
            stacks += max(0, int(v.get('int', 1)) - 1)
        return stacks

    def shared_total(self, e):
        return sum(self.real(v) for v in e.st.values())

    def effective(self, e, actual, cap=0):
        if not self.has('L04') or actual <= 0: return actual
        total = self.shared_total(e)
        return min(cap, total) if cap > 0 else total

    def applied(self, e, o, ctx, before):
        if not self.w.artifacts: return
        s = o.params['status']
        if s=='stun' and e.stun_until>self.w.t: e.artifact_stun_source=dict(op=o,tower=ctx.tower,artifact_child=ctx.artifact_child or o.params.get('artifact_child',False))
        key = (s, ctx.tower, o.uid) if s in ('burn','poison','bleed','mana_mark') else (s,o.uid)
        v = e.st.get(key)
        if v is None:
            s_key = f"{s}|t{ctx.tower}|{o.uid}" if s in ('burn','poison','bleed','mana_mark') else f"{s}|{o.uid}"
            v = e.st.get(s_key)
        if v is None: return
        v['tower'] = ctx.tower
        if self.has('E05') and ('stacks' in v or 'int' in v): self.last_appliers[(e.id,s)]=ctx.tower
        if o.params.get('artifact_child') or ctx.artifact_child: v['artifact_child'] = True
        if 'artifact_left' in o.params: v['left'] = o.params['artifact_left']
        if s == 'bleed' and 'artifact_stacks' in o.params: v['int'] = o.params['artifact_stacks']
        if s == 'poison' and self.has('L01'):
            added = max(0, v['stacks'] - before)
            if added and e.alive:
                from resolver import Op
                p = DATA['artifacts']['L01']['params']
                chill = Op('artifact.chill.'+o.uid, 'ApplyStatus',
                           dict(status='cold', per_hit=p['poison_chill'], threshold=p['cold_threshold'],
                                freeze=p['cold_freeze_s'], artifact_child=v.get('artifact_child',False)), '',1,0,[])
                for _ in range(added):
                    if not e.alive: break
                    uid = self.w.next_hit_uid("artifact.chill", e.id)
                    self.w.apply_status(e, chill, replace(ctx, hit_uid=uid, valid_hit_uid=uid))
                self.count('artifact.chill', added)

    def count(self, key, n=1):
        self.w.stats[key] = self.w.stats.get(key,0)+n

    def expiring(self,e,key,v):
        if not self.has('E05') or not e.alive or v.get('stacks',v.get('int',0)) <= 0: return
        s_name = key[0] if isinstance(key, tuple) else key.split('|')[0]
        if any(k != key and (k[0] if isinstance(k, tuple) else k.split('|')[0]) == s_name and self.real(x)>0 for k,x in e.st.items()): return
        guard=(e.id, s_name); owner=next((t for t in self.w.towers if t.id==self.last_appliers.get(guard,v.get('tower',-1))),None)
        if guard in self.sparks or owner is None or self.w.t < self.spark_icd.get(owner.id,-math.inf): return
        self.sparks[guard]=True
        self.spark_icd[owner.id]=self.w.t+self.param('E05','spark_icd_s')
        owner.timer=0.0
        self.count('artifact.spark')

    def hit_bonus(self,e,ctx):
        if not self.has('R07') or not ctx.direct_hit or ctx.artifact_repeat or ctx.gen != 0 or ctx.mini_attack: return 1.0
        prev=self.hits.get(e.id); bonus=1.0
        if prev and prev[0]!=ctx.tower and self.w.t-prev[1]<=self.param('R07','shared_target_window_s') and self.w.t>=self.hit_icd.get(ctx.tower,-math.inf):
            bonus+=self.param('R07','shared_target_bonus')
            self.hit_icd[ctx.tower]=self.w.t+self.param('R07','shared_target_icd_s')
            self.count('artifact.shared_target')
        self.hits[e.id]=(ctx.tower,self.w.t)
        return bonus

    def graft(self,o,target,ctx):
        if o.params.get('mini') and not self.w.can_spawn(ctx.tower): return
        if not self.has('E02') or o.depth<=0 or ctx.artifact_repeat or ctx.budget.get('artifact_repeating') or ctx.budget['left'] <= 0 or ctx.gen>=self.w.bud.get('max_generation_hard', 1 << 40): return
        node=o.uid.rsplit('.',1)[0] if '.' in o.uid else o.uid
        if node in ctx.artifact_grafts:
            ctx.artifact_grafts[node][0].append(o)
            return
        group=([o],target,ctx)
        ctx.artifact_grafts[node]=group
        owner=next((t for t in self.w.towers if t.id==ctx.tower),None)
        n=(owner.artifact_echo_count if owner else self.echo_counts.get(ctx.tower,0))+1
        self.echo_counts[ctx.tower]=n
        if owner: owner.artifact_echo_count=n
        if n % self.param('E02','echo_every')==0: ctx.artifact_repeats.append(group)

    def flush(self,ctx):
        if ctx.budget.get('artifact_repeating'): return
        from sim import Ctx
        pending=ctx.artifact_repeats
        while pending:
            ops,e,source=pending.pop(0)
            if ctx.budget['left']<=0 or (e is not None and not e.alive): continue
            c=Ctx(source.gen,ctx.budget,power=source.power,tower=source.tower,artifact_repeat=True,artifact_status_mult=source.artifact_status_mult,artifact_child=source.artifact_child)
            ctx.budget['artifact_repeating']=True
            self.count('artifact.echo_seed_repeat')
            self.w.run_event(ops,e,source.artifact_position if source.artifact_position is not None else (e.x if e is not None else 0.0),c)
            ctx.budget.pop('artifact_repeating',None)

    def prepare_field(self,f):
        if f.artifact_prepared: return
        f.artifact_prepared=True
        f.left*=self.param('R04','field_duration_mult',1.0)
        f.duration=f.left

    def clone_field(self,f,**kw):
        return replace(f,instance_id=0,admitted={},members={},reentry_until={},**kw)

    def extend_field(self,f,origin,budget):
        if not self.has('R03') or (f.artifact_child and f.kind!='artifact_garden') or f.r03_child: return
        for i in range(self.param('R03','field_cells_add')):
            self.w.add_field(self.clone_field(f,x=f.x+i+1,r03_child=True),origin,event_budget=budget)
            self.count('artifact.field_extend')

    def field_expired(self,f):
        if not self.has('E03') or f.artifact_child or f.gen>=self.w.bud.get('max_generation_hard', 1 << 40): return
        dur=f.duration*self.param('E03','echo_dur_mult')
        echo=self.clone_field(f,x=f.x+1,left=dur,duration=dur,power=f.power*self.param('E03','echo_power_mult'),
                              gen=f.gen+1,artifact_child=True,next_tick=self.w.t,artifact_status_mult=f.artifact_status_mult*self.param('E03','echo_power_mult'))
        self.w.add_field(echo,'artifact_echo')
        self.count('artifact.field_echo')

    def snapshot(self,e):
        seen=set(); out=[]
        for key,v in e.st.items():
            family=key[0] if isinstance(key, tuple) else key.split('|')[0]
            if 'op' not in v or family=='trailing' or family in seen or v.get('left',0)<=0: continue
            if ('stacks' in v or 'int' in v) and self.real(v)<=0: continue
            seen.add(family); out.append((family,copy.deepcopy(v)))
        if self.w.t<e.frozen_until and e.frozen_by is not None:
            out.append(('frozen',dict(op=copy.deepcopy(e.frozen_by),left=e.frozen_until-self.w.t,tower=e.frozen_tower,
                                      artifact_child=getattr(e,'artifact_frozen_child',False))))
        if self.w.t<e.stun_until and hasattr(e,'artifact_stun_source'):
            v=copy.deepcopy(e.artifact_stun_source);v['left']=e.stun_until-self.w.t;out.append(('stun',v))
        return out

    def death(self,e,snap,ctx):
        if not snap or ctx.artifact_child or any(v.get('artifact_child') for _,v in snap): return
        if ctx.gen>=self.w.bud.get('max_generation_hard', 1 << 40) or ctx.budget['left']<=0: return
        from sim import Field
        self.death_seq+=1
        family,rec=snap[((e.id*1103515245+self.death_seq*12345)%2147483647)%len(snap)]
        op=copy.deepcopy(rec['op']); op.params['artifact_child']=True; op.slots={}
        owner=rec.get('tower',ctx.tower)
        if family=='frozen':op.params=dict(status='cold',per_hit=1,threshold=1,freeze=rec['left']/self.param('R02','status_duration_mult',1.0),artifact_child=True)
        if self.has('L05'):
            dur=self.param('L05','garden_dur')
            seed_op = copy.deepcopy(op)
            if 'dur' in seed_op.params:
                seed_op.params['dur'] = rec['left'] / self.param('R02', 'status_duration_mult', 1.0)
            tags = {"rune": str(seed_op.rune), "kind": "artifact_garden"}
            radius = self.param('L05', 'garden_radius') * self.w.mods.value("field_radius", 1.0, tags)
            dur *= self.w.mods.value("field_duration", 1.0, tags)
            self.w.add_field(Field(e.x,radius,dur,[seed_op],[],ctx.gen+1,'artifact_garden',owner,
                                   next_tick=self.w.t,artifact_child=True),'artifact_garden',event_budget=ctx.budget)
            self.count('artifact.garden')
        if self.has('E01') and len(snap)>=2:
            excluded={e.id} | {candidate.id for candidate in self.w.enemies if candidate.shield>0}
            target=self.w.nearest(e.x,exclude=excluded,within=self.param('E01','mirage_radius'))
            if target is None: return
            c=replace(ctx,gen=ctx.gen+1,power=1.0,tower=owner,artifact_child=True)
            ctx.budget['left']-=1
            frac=self.param('E01','mirage_frac')
            op.params['dur']=rec['left']*frac/self.param('R02','status_duration_mult',1.0)
            op.params['artifact_left']=rec['left']*frac
            stacks=max(1,math.ceil(rec.get('stacks',rec.get('int',1))*frac))
            op.params['artifact_stacks']=stacks
            if family=="frozen":self.w.freeze(target,op,rec["left"]*frac/self.param("R02","status_duration_mult",1.0),c)
            else:self.w.apply_status(target,op,c,stacks)
            self.count('artifact.mirage')

    def summon_units(self): return self.param('L03','summon_units',1)
    def summon_damage(self): return self.param('L03','summon_damage_mult',1.0)
