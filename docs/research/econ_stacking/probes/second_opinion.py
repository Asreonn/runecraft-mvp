#!/usr/bin/env python3
"""Reference checks and independent-stacking analytics; never edits the reference."""
import json, math, pathlib, sys
ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / 'repo/design/rune_mechanics/mechanics'))
import resolver, sim
micro = json.loads((ROOT/'results/micro.json').read_text())

def find_status(ops, status):
    for op in ops:
        if op.family == 'ApplyStatus' and op.params['status'] == status:
            return op
        for subs in op.slots.values():
            found = find_status(subs, status)
            if found is not None: return found

def independent(row):
    """Analytical hypothetical: preserve each application, with its own timer/owner.
    DoT one-second ticks; bleed constant walk; utility modifiers composited per instance.
    No gameplay damage/op parameters are modified.
    """
    apps = row['applications']
    status = row['status']
    if status in ('burn','poison'):
        return dict(damage=sum(math.floor(a['op']['params']['dur']+1e-9)*a['op']['params']['dps'] for a in apps), rule='independent one-second DoTs, one stack per application')
    if status == 'bleed':
        return dict(damage=sum(a['op']['params']['dur']*.5*a['op']['params']['per_tile'] for a in apps), rule='independent per-tile bleed at 0.5 tiles/s')
    # Match the five fixed strikes and expiration boundary, without using runtime totals.
    damage = 0.0
    mana = 0.0
    for t in [.75,1.75,2.75,3.75,4.75]:
        active = [a['op']['params'] for a in apps if a['time'] <= t < a['time']+a['op']['params'].get('dur',4)]
        amount = 10.0
        if status == 'wet': amount *= 1.5**len(active)
        elif status == 'shred': amount *= 1-max(0,.4-sum(p['pct'] for p in active))
        elif status == 'lit': amount *= math.prod(1+p['pct'] for p in active)
        if status == 'mana_mark': mana += sum(amount*p['mark_pct'] for p in active)
        damage += amount
    out = dict(damage=damage if row['probe_hits'] else 0, mana=mana, rule='independent utility instances; wet/lit multiplicative, shred additive, all marks pay (below caps here)')
    if status == 'slow':
        # Exact integration over piecewise constant slow effects.
        boundaries = sorted({0.,10.} | {a['time'] for a in apps} | {a['time']+a['op']['params']['dur'] for a in apps})
        distance = 0
        for a,b in zip(boundaries,boundaries[1:]):
            mid=(a+b)/2
            ps=[x['op']['params']['pct'] for x in apps if x['time'] <= mid < x['time']+x['op']['params']['dur']]
            distance += .5*(b-a)*max(.2,math.prod(1-p for p in ps))
        out['distance_tiles']=distance
    return out

rows=[]
armor=float(sim.REF['wave']['armor_pct'])
for row in micro['statuses']:
    w=sim.World([],hp=1000000,count=1)
    e=w.enemies[0]
    e.x=0
    selected=[find_status(resolver.compile_recipe(rec).ops,row['status']) for rec in row['recipes']]
    apps={round(a['time']*60):[] for a in row['applications']}
    for a in row['applications']: apps[round(a['time']*60)].append(a['tower'])
    for frame in range(600):
        w.t=frame/60
        for index in apps.get(frame,[]):
            w.apply_status(e,selected[index],sim.Ctx(0,{'left':16},tower=index))
        w.tick_statuses(e,1/60)
        if row['status']=='bleed': w.move(e,.5/60,False)
        if row['status'] in ('wet','shred','blind','lit','mana_mark') and frame in [45,105,165,225,285]:
            w.deal(e,10,'electric' if row['status']=='wet' else 'physical',sim.Ctx(0,{'left':16},tower=9))
    # Shred cannot be normalized by a single armor factor; retain it as an explicitly different fixture.
    comparable=row['status']!='shred'
    normalized=w.stats['damage_capped']/(1-armor) if comparable else None
    rows.append(dict(status=row['status'],case=row['case'],mode=row['mode'],stagger=row['stagger'],
        python_damage=w.stats['damage_capped'],python_base_armor=armor,
        python_damage_normalized_zero_armor=normalized,
        godot_damage=row['final']['damage'],normalized_agrees=(abs(normalized-row['final']['damage'])<1e-5 if comparable else None),
        independent_analytic=independent(row)))
(ROOT/'results/second_opinion.json').write_text(json.dumps(dict(rows=rows,
    note='Python uses a fixed armor from SPEC reference.wave; normalized for zero-armor Godot fixtures except shred. Tick/movement geometry and fractional endpoint differences are retained, Godot is authoritative.'),indent=2)+'\n')
print('Reference cases',len(rows),'normalized damage disagreements',[(x['status'],x['case'],x['mode'],x['godot_damage'],x['python_damage_normalized_zero_armor']) for x in rows if x['normalized_agrees'] is False])
