#!/usr/bin/env python3
"""Validate raw measurements, derive tables, and rebuild REPORT.md."""
import collections, hashlib, json, math, pathlib, re, statistics
ROOT=pathlib.Path(__file__).resolve().parents[1]
R=ROOT/'results'
def read(p): return json.loads(p.read_text())
def write(p,x): p.write_text(json.dumps(x,indent=2)+'\n')
def mean(xs): return statistics.mean(xs)
def f(x): return f'{x:,.1f}'
def table(headers,rows):
    return '\n'.join(['| '+' | '.join(headers)+' |','|'+'|'.join(['---']*len(headers))+'|']+['| '+' | '.join(map(str,row))+' |' for row in rows])
raw=sorted([read(p) for p in R.glob('[AB]_*.json')],key=lambda x:x['config']['id'])
assert len(raw)==108,len(raw)
assert all(len(x['waves'])==8 and x['final']['hp']>0 and x['final']['wave']==8 and x['final']['state']=='build' for x in raw)
a=[];b=[]
for x in raw:
    cfg=x['config'];fin=x['final']
    assert abs(sum(fin['damage_by_tower'].values())-fin['damage_real'])<1e-6,cfg
    assert abs(sum(fin['income_by_tower'].values())-fin['rune_mana'])<1e-6,cfg
    assert abs(sum(fin['income_by_source'].values())-fin['rune_mana'])<1e-6,cfg
    assert abs(fin['total_mana']-(3*fin['time']+2*fin['kills']+fin['rune_mana']+125))<1e-6,cfg
    row=dict(id=cfg['id'],seed=cfg['seed'],placement=cfg['placement'],recipe=cfg['recipe'],count=cfg['count'],final=fin,waves=x['waves'],placements=x['placements'])
    if cfg['section']=='A':
        none=next(y for y in raw if y['config']['section']=='A' and y['config']['seed']==cfg['seed'] and y['config']['placement']==cfg['placement'] and y['config']['recipe']=='none')
        row['pct_vs_none']=100*(fin['total_mana']/none['final']['total_mana']-1)
        a.append(row)
    else: b.append(row)
summary={'A':a,'B':b,'notes':{'percent':'per-seed relative change in total mana versus the same placement none control','mana':'rune_mana is siphon+mark, excludes passive/kill mana and crystal stones','damage':'real HP removed; nominal overkill is retained separately in raw files'}}
write(R/'summary.json',summary)
micro=read(R/'micro.json');second=read(R/'second_opinion.json');extra=read(R/'extra.json');density=read(R/'density.json')
assert not micro['failures'] and len(micro['statuses'])==126 and len(density['rows'])==96
assert all(abs(row['windows'][-1]['t']-20)<1e-8 for row in density['rows'])
assert all(x['normalized_agrees'] is not False for x in second['rows'])
for row in extra['caps']:
    expected=min(12,row['cap'])+.25*max(0,12-row['cap'])
    assert abs(sum(row['same_node_two_requests_6'])-expected)<1e-8
    assert abs(row['separate_tower_request_12']-expected)<1e-8
    assert abs(row['next_second_request_12']-expected)<1e-8
for row in extra['donor_width']:
    if row['count']>=3:
        assert abs(row['damage']-(21.625+.875*row['count']))<1e-8
        assert abs(row['mana']-(7.33828125*row['count']+.11484375*row['count']**2))<1e-8
for ax in a:
    if ax['placement']=='front' and ax['recipe']=='mana3':
        bx=next(x for x in b if x['id']==f'B_s{int(ax["seed"])}_mana3_n1')
        assert abs(ax['final']['rune_mana']-bx['final']['rune_mana'])<1e-8
status_rows=[]
for s in dict.fromkeys(x['status'] for x in micro['statuses']):
    for case in ['identical','different_grade','different_hosts','simultaneous_identical']:
        matches=[x for x in micro['statuses'] if x['status']==s and x['case']==case]
        if not matches: continue
        pair=next(x for x in matches if x['mode']=='pair')
        analytic=next(x['independent_analytic'] for x in second['rows'] if x['status']==s and x['case']==case and x['mode']=='pair')
        singles={x['mode']:x['final'] for x in matches if x['mode'] in ['single_a','single_b']}
        status_rows.append(dict(status=s,case=case,recipes=pair['recipes'],applications=pair['applications'],final=pair['final'],
          single=singles,analytic=analytic,tick_events=len(pair['tick_events']),distance_tiles=pair['distance_tiles'],
          after_last_application=next(x['snapshot'] for x in reversed(pair['trace']) if x['event']=='apply')))
write(R/'status_summary.json',status_rows)
# Retain and classify production diagnostics instead of claiming a clean run.
log_audit=[]
for x in raw:
    p=R/'logs'/(x['config']['id']+'.log')
    text=p.read_text()
    script_errors=[line for line in text.splitlines() if re.search(r'SCRIPT ERROR:|Parse Error:',line)]
    assert not script_errors,(p,script_errors)
    errors=[line for line in text.splitlines() if line.startswith('ERROR:')]
    lambda_errors=[line for line in errors if re.fullmatch(r'ERROR: Lambda capture at index [0-9]+ was freed\. Passed "null" instead\.',line)]
    unexpected=[line for line in errors if line not in lambda_errors and not re.fullmatch(r'ERROR: (Pages in use exist at exit in PagedAllocator: .*|[0-9]+ RID allocations .*were leaked at exit\.)',line)]
    assert not unexpected,(p,unexpected)
    log_audit.append(dict(id=x['config']['id'],completed='PROBE_DONE '+x['config']['id']+' ' in text,lambda_diagnostics=len(lambda_errors),shutdown_errors=len(errors)-len(lambda_errors)))
assert all(x['completed'] for x in log_audit)
write(R/'run_audit.json',dict(wave_runs=log_audit,complete_runs=len(raw),density_cases=96,status_cases=126,shop_failures=micro['failures'],
       python_reference_damage_cases_comparable=sum(x['normalized_agrees'] is True for x in second['rows']),
       python_reference_shred_cases_different_armor=sum(x['normalized_agrees'] is None for x in second['rows']),
       source_integrity_file='source_integrity.json'))
# Built-in calibration from its original, rounded stdout.
cal=[]
for m in re.finditer(r'ECON mana3 wave=(\d+) rune_mana=([\d.]+) total_mana_gain=([\d.]+) hp=(\d+) dmg=([\d.]+)',(R/'logs/builtin_mana3.log').read_text()):
    cal.append(dict(wave=int(m[1]),rune_mana=float(m[2]),total_mana=float(m[3]),hp=int(m[4]),damage_real=float(m[5])))
assert len(cal)==8
write(R/'builtin_calibration.json',dict(waves=cal,rune_mana=sum(x['rune_mana'] for x in cal),total_mana=sum(x['total_mana'] for x in cal),note='Sums of stdout rounded to 0.1; this uses the original --econ placement, not the new A/B layout.'))

arows=[];wrows=[]
for placement in ['front','middle','back']:
    for recipe in ['none','mana1','mana3','mana5']:
        xs=sorted([x for x in a if x['placement']==placement and x['recipe']==recipe],key=lambda x:x['seed'])
        arows.append([placement,recipe,f(mean(x['final']['rune_mana'] for x in xs)),f(mean(x['final']['total_mana'] for x in xs)),
            f'{mean(x["pct_vs_none"] for x in xs):+.1f}%', '/'.join(str(x['final']['hp']) for x in xs),f(mean(x['final']['damage_real'] for x in xs))])
        if recipe!='none': wrows.append([placement+' '+recipe]+[f(mean(x['waves'][i]['rune_mana'] for x in xs)) for i in range(8)])
brows=[];bwave=[];bgrowth=[]
labels={'mana3':'Mana G3','two_donors':'Fire G3 + 2 Mana G3','nested_chain':'Fire→Electric chain→Mana','fire_trail':'Fire G4 trail→Mana','volcano':'Volcano G3 lava_blob→Mana','hive':'Hive G3 beetle_bite→Mana'}
for label,name in labels.items():
    xs=[x for x in b if f'_{label}_n' in x['id']]
    vals=[mean(x['final']['rune_mana'] for x in xs if x['count']==n) for n in [1,2,4,6]]
    two=[x for x in xs if x['count']==2]
    per=[mean(x['final']['income_by_tower'].get(str(t),0) for x in two) for t in [3,4]]
    brows.append([name]+[f(v) for v in vals]+[f'{per[0]:.1f} / {per[1]:.1f}',f'{vals[-1]/vals[0]:.2f}×'])
    bwave.append([name]+[f(mean(x['waves'][i]['rune_mana'] for x in xs if x['count']==1)) for i in range(8)])
    ones=[x for x in xs if x['count']==1]
    m1=mean(x['waves'][0]['rune_mana'] for x in ones); m8=mean(x['waves'][7]['rune_mana'] for x in ones)
    d1=mean(x['waves'][0]['damage_real'] for x in ones); d8=mean(x['waves'][7]['damage_real'] for x in ones)
    bgrowth.append([name,f'{m8/m1:.2f}×',f'{d8/d1:.2f}×',f'{m1/d1:.3f}',f'{m8/d8:.3f}'])
dr=[]
for label,name in labels.items():
    xs=[x for x in density['rows'] if x['label']==label]
    one=[next(x['rune_mana'] for x in xs if x['count']==1 and x['enemy_count']==e) for e in [1,4,16,64]]
    six=next(x['rune_mana'] for x in xs if x['count']==6 and x['enemy_count']==64)
    dr.append([name]+[f(v) for v in one]+[f(six)])
# Compact D comparison: utility rows include the fixed strikes, not inherent DoT damage.
sr=[]
for s in dict.fromkeys(x['status'] for x in status_rows):
    ident=next(x for x in status_rows if x['status']==s and x['case']=='identical')
    diff=next((x for x in status_rows if x['status']==s and x['case']=='different_grade'),None)
    graft=next(x for x in status_rows if x['status']==s and x['case']=='different_hosts')
    def pairtext(x): return '—' if x is None else f'{x["final"]["damage"]:.3f} / {x["analytic"]["damage"]:.3f}'
    sr.append([s,f'{ident["single"]["single_a"]["damage"]:.3f}',pairtext(ident),str(ident['tick_events']),pairtext(diff),pairtext(graft)])
shop=micro['shop']
market=[]
for rid,r in shop['runes'].items():
    market.append([rid,', '.join(str(x['paid']) for x in r['purchases']),', '.join(f'{x["k"]}:{x["price"]}' for x in r['cooling'])])
source='https://github.com/Asreonn/runecraft-mvp/blob/5065a12c7e3afd63c90af3e1e395711dc87101c0/'
def link(path,line): return f'[{path}:{line}]({source}{path}#L{line})'
lambda_runs=sum(x['lambda_diagnostics']>0 for x in log_audit);lambda_count=sum(x['lambda_diagnostics'] for x in log_audit)
report=f'''# RuneCraft economy and status measurements

Commit **5065a12c7e3afd63c90af3e1e395711dc87101c0**, Godot **4.7.2.stable.arch_linux.ed1daf0bf**. Measurement only: no tracked game source, rule or number changed. Date: 2026-10-31.

## Method and coverage

- **108 complete eight-wave runs**: A = 36 (seeds **3, 17, 42** × 3 placements × none/G1/G3/G5); B = 72 (the same seeds × 6 recipes × 1/2/4/6 carrying towers). Every run cleared wave 8; no truncated/lost run is averaged in.
- Full production `game.gd`, towers, combat, summons, projectile timing, VFX and wave loop at `--headless --fixed-fps 60`, simulation speed 3×. External subclasses only call `super` and accumulate observations. No scripted purchases/upgrades during waves; test runes/builds are fixtures. This measures production income, **not net return after acquiring high-grade grafts**.
- A/B support towers are Fire G3 / Ice G3 / Electric G3 near path indices 30% / 55% / 80%. Variant anchors are 8% / 50% / 92%. Candidate cells must be ≤√2 cells from the path; ties are deterministic. Raw files record cell, path index, level, range, full recipe and compiler output. Support positions stay fixed across variants on each seed. These placements differ from the historical probe.
- B carriers occupy the nearest free cells around the front anchor; the two-carrier pairs are truly adjacent: seed 3 `(4,5)/(4,4)`, seed 17 `(1,2)/(1,3)`, seed 42 `(3,8)/(3,9)`. Towers 0–2 are support, carriers start at id 3.
- Separate **96 controlled density fixtures**, **126 isolated status cases**, caps/attribution/recipe-width probes and actual shop operations. Fixture enemies use high HP to prevent overkill and vary input density; production spec/handlers remain unchanged. Fixtures are explicitly separate from the eight-wave game runs.
- `rune_mana` = siphon + marks. `total_mana` also includes passive +3/s, +2/kill and early-call bonuses (20 + 7×15 = 125); G5 crystals are **stones**, separately recorded. Damage is actual HP removed, excluding overkill. Per-wave rune income, duration, damage, kills and per-tower income are in every raw A/B JSON.
- Calibration of the original `--econ mana3 --front --seed 3 --waves 8` reproduced **{sum(x['rune_mana'] for x in cal):.1f} rune mana / {sum(x['total_mana'] for x in cal):.1f} total**, HP **{cal[-1]['hp']}**, matching the historical rounded 689 / 2467 / HP 17. See `results/builtin_calibration.json` and its stdout log.

## A. Placement and grade

Means over the three seeds; HP lists are **seed 3 / 17 / 42**. Percent is the mean of each seed's total-mana change versus its matched none control. A shorter clear loses some passive income, so total-mana gain need not equal rune income.

{table(['Placement','Rune','Rune mana','Total mana','vs none','Castle HP (3/17/42)','Damage'],arows)}

Rune mana per wave (three-seed means):

{table(['Placement + rune']+[f'W{{i}}'.format(i=i) for i in range(1,9)],wrows)}

Every seed-level number and percent is in `results/summary.json` → `A`; full precision and time denominators are in the individual `A_*.json` files. The front/back G3 income ratio is **{mean(x['final']['rune_mana'] for x in a if x['placement']=='front' and x['recipe']=='mana3')/mean(x['final']['rune_mana'] for x in a if x['placement']=='back' and x['recipe']=='mana3'):.2f}×** in this layout.

## B. Multiple Mana nodes and carriers

Eight-wave rune mana, means over seeds 3/17/42. `N=2 credit` is mean income of carrier ids **3 / 4**, not income divided equally after the fact. All per-tower and per-node totals for N=1/2/4/6 are retained in `summary.json` and each raw B file.

{table(['Recipe','N=1','N=2','N=4','N=6','N=2 credit (3 / 4)','N6 / N1'],brows)}

Exact recipes: `mana3`; `fire3{{fire_hit:[mana3,mana3]}}`; `fire3{{fire_hit:[electric3{{chain:[mana3]}}]}}`; `fire4{{fire_trail:[mana3]}}`; `volcano3{{lava_blob:[mana3]}}`; `hive3{{beetle_bite:[mana3]}}`.

**Naming gaps:** `fire4{{burning_ground:[mana3]}}` and `volcano3{{lava_shot:[mana3]}}` are rejected as unknown abilities in this commit (errors saved in `micro.json`). The measured alternatives are the existing **burn trail field** and **lava_blob**. The requested nonexistent recipes themselves have no runtime result. The trail is generated by movement of a burned enemy; it is not a newly invented Fire ground ability.

Growth across waves, N=1 rune mana (means):

{table(['Recipe']+[f'W{{i}}'.format(i=i) for i in range(1,9)],bwave)}

{table(['N=1 recipe','W8 / W1 rune mana','W8 / W1 HP damage','W1 mana / HP damage','W8 mana / HP damage'],bgrowth)}

Some recipes grow faster than the wave index (nested chain, trail and hive exceed 8× from W1 to W8). This is **input/exposure growth**, not demonstrated economic compounding: each wave increases base enemy HP ×1.22 and the enemy count grows; longer-lived targets also unlock more ticks, jumps and trail cells. In this experiment the tower tree never grows and earned mana is never reinvested. Damage-normalized yield separates this from a resource feedback loop; trail yield does rise as enemies survive longer. Eight waves alone do not prove asymptotic stability.

Fixed recipes are sublinear from 1 to 6 towers in the eight-wave runs: the finite enemy HP pool is shared and faster kills remove mark/field time. Burn ownership also prevents every identical Fire carrier from creating its own trail. This is a design/ownership effect, not a lost arithmetic sum.

### Density and duration controls

Seed 3, 20 simulated seconds, no support towers, high-HP normal enemies, base speed 0.06; positions and field crossings use the real map/curve. Game and VFX are manually stepped in production order, dt=0.05. These are throughput controls, not ordinary waves. Income per carrier and four 5-second windows are in `density.json`.

{table(['Recipe','1 tower, E=1','E=4','E=16','E=64','6 towers, E=64'],dr)}

The chain has zero income with one enemy because it has no jump recipient. Area/field income rises with available targets and then throughput/caps limit it. A few two-tower fixtures are mildly superlinear (largest normalized uplift: **4.62% above 2×**, Mana G3, E≥4), consistent with shared marks/timing (inference from the handlers); this is finite synergy, not an accelerating feedback loop. The largest enemy-count multiplier from E=1 to 64 for a nonzero N=1 baseline is **{max(next(x['rune_mana'] for x in density['rows'] if x['label']==label and x['count']==1 and x['enemy_count']==64)/next(x['rune_mana'] for x in density['rows'] if x['label']==label and x['count']==1 and x['enemy_count']==1) for label in labels if label!='nested_chain'):.2f}×**, below 64×. Twenty-second windows have no resource reinvestment, so the test cannot establish late-game purchasing balance.

The Mana limits are **soft**, not hard ceilings: for requests X in one second, income is `min(X,C) + 0.25 max(0,X-C)`. Requesting 12 yields **4.875 / 6 / 7.5 / 9 / 11.25** at G1–G5. Two requests from siphon+mark share one node's bucket; the same recipe on another tower gets a separate bucket; buckets reset at integer simulation seconds (`extra.json`). See {link('scripts/economy.gd',72)} and {link('scripts/combat.gd',101)}.

### Additional exploit risk: unbounded recipe width

**A blanket “no runaway” claim would be incorrect.** An extra production-compiler/runtime test widened one Fire G3 `fire_hit` from 1 to 64 Mana G3 donors, one hit on one high-HP enemy, no preexisting mark:

{table(['Mana G3 donors','HP damage','Rune mana','Mana per donor'],[[x['count'],f(x['damage']),f(x['mana']),f(x['per_donor'])] for x in extra['donor_width']])}

From the fourth same-element donor onward, the Damage multiplier stays at 0.125. For n≥3, `D(n)=21.625+0.875n`. Every donor siphons **the whole event's** D at 0.525, into a separate C=6 bucket. Thus `M(n)=n×(4.5+0.13125D(n)) = 7.33828125n + 0.11484375n²` for this first-hit fixture. This is a **measured superlinear recipe-width risk** (64 donors give 134.4× the one-donor mana), not an infinite event recursion or a demonstrated profitable acquisition loop. The 16-application/2-generation budget bounds propagation, not the number of sibling ops inside one payload. It arises at {link('scripts/rune_lib.gd',360)} (minimum sibling multiplier), {link('scripts/combat.gd',93)} (each siphon converts aggregate event damage), and {link('scripts/economy.gd',81)} (25% excess). This task does not change these rules.

## C. Shop loops

Actual `buy_rune`, `combine`, `try_build` and `sell_tower` calls, paused game. Purchase counts are independent per rune; amounts are rounded integers. Cap reached on purchase **9** (k=8 before the buy).

{table(['Rune','Prices paid, purchases 1–20','After successive cleared waves, k:price'],market)}

Six towers cost **4, 5, 6, 8, 10, 12** (45 stones total):

{table(['Sale order','Refunds in sale order','Total refund','Net loss'],[[x['order'],', '.join(str(y['refund']) for y in x['sales']),sum(y['refund'] for y in x['sales']),45-sum(y['refund'] for y in x['sales'])] for x in shop['sale_orders']])}

- Ten build/sell cycles at zero owned towers each paid 4 and refunded 2: **20 stones lost**, no profit. A further **448** count/paid refund fixtures (owned=1…64; paid=0/1/4/5/12/100/100000) passed. Analytically `refund=floor(0.5 min(paid,rebuild)) < rebuild` for positive rebuild, so every sell→rebuy loses stones; build→sell cannot increase wealth. Oldest/newest changes losses, not the sign.
- Buy Mana G1 twice (40+46), combine (10), socket and sell the chassis: **96 mana spent**, **0 mana returned**, **2 stones refunded**, the **Mana G2 is returned intact to inventory**. No rune-sale API exists; UI/source search found only tower sale. A tower's rune value is not included in its refund.
- Poor/full-inventory purchase failures did not charge or increment purchase count. No shop profit exploit was found in these operations. Inventory overflow, save/load manipulation and huge numeric-overflow counts are outside this measurement.
- Code: {link('scripts/economy.gd',28)}, {link('scripts/economy.gd',41)}, {link('scripts/economy.gd',57)}, {link('scripts/game.gd',683)}, {link('scripts/game.gd',876)}, {link('scripts/rune_store.gd',99)}.

## D. Same-status behavior and credit

Controlled isolated status applications on one high-HP enemy: A at t=0, B at t=0.5; dt=1/60, ten seconds total. Only the named compiled status is applied (host direct damage and unrelated native effects excluded). This makes the status rule measurable without projectile/kill interference. Bleed moves at 0.5 tiles/s. Wet/shred/blind/lit/mark receive five fixed 10-damage test strikes at t=.75/1.75/2.75/3.75/4.75; shred uses armor=.4, the other fixtures armor=0. Independent values below are **analytically computed**, not a modified game run.

Each `pair / independent` cell compares the current runtime against one independent status per application with its own duration/tick clock/source. Utility independent rule: slow factors multiply (floor 0.2), wet multipliers multiply, shred adds, lit multiplies, each mark pays; blind has no implemented combat consequence. These are explicitly hypothetical rules, not current mechanics.

{table(['Status','One A alone','Identical pair / independent','Identical tick events','Different grade pair / independent','Different hosts pair / independent'],sr)}

`One A` and all table values are total HP damage in the fixture; the utility rows' damage comes from the fixed test attacker (tower 9), **not the status applying tower**. Damage-credit sums conserve HP removed. Mana marks change income, not HP damage. `lit` (Light G5 amplification) was measured as an extra status; there is no `heat` status, and no different-grade `lit` because only G5 applies it.

### Duration, strength, tick and ownership rules

- **Identity:** key = `status|op.uid`, with **no tower id** ({link('scripts/combat.gd',184)}). Compiler UID includes node path, rune id and grade ({link('scripts/rune_lib.gd',290)}), so different grades and different graft routes normally coexist. Different complete recipes can still collide when their native status node has the same path/rune/grade: `fire3{{burn:[mana3]}}` and `fire3{{burn:[water1]}}` both use `r.fire3.burn`. The retained first burn also retains its graft slots; the second burn's tick payload is not merged. This is recipe-identity behavior requiring a design decision, not evidence of an arithmetic accounting failure.
- **Burn:** same key keeps max(remaining,new duration), max DPS, existing one-second clock and **first tower/op**. G3 pair = DPS 3, expiry ≈3.5 s, three ticks, 9 damage, all to A; reverse order gives all to B. Different grades (G2/G3) tick independently for 7.5+9=16.5. Distinct graft hosts each use depth-scaled DPS 2.1 for 3 s, total 12.6. Paths: {link('scripts/combat.gd',196)}, {link('scripts/combat.gd',299)}.
- **Poison:** same key adds stacks up to grade cap, replaces duration, preserves tick clock and **first tower/op**. Two G3 applications: stacks=2, DPS `7×1.5=10.5`, expiry ≈4.5 s, four ticks, 42 credited entirely to A (one alone 28, independent two=56). G2/G3 are separate 5.5 and 7 DPS instances. Paths: {link('scripts/combat.gd',256)}, {link('scripts/combat.gd',317)}.
- **Bleed:** same key adds intensity up to cap, replaces duration, preserves distance accumulator and **first tower/op**. G3 pair: intensity 2, damage/tile 9.375 after B, expiry ≈4.5 s. Total 20.625 (one=15, independent two=30), all to A. Damage occurs on movement, not a one-second tick. Simultaneous pair: 18.75. Paths: {link('scripts/combat.gd',269)}, {link('scripts/combat.gd',338)}.
- **Slow/chill:** slow replaces same-key strength/duration (G3 30%, 2 s → expires ≈2.5 s after B). Across keys the **strongest slow wins**, floor speed=20%; two identical slows do not multiply. Cold counters share the same key and reset their 4 s lifetime on a hit. Three alternating G3 hits at 0/.1/.2 freeze until t=1.2; the same sequence split G3/G4 leaves counters 2+1, no freeze. Cold itself has no damage/ticks/credit; freeze slots use the threshold-triggering tower. Paths: {link('scripts/enemy.gd',132)}, {link('scripts/combat.gd',223)}, {link('scripts/combat.gd',290)}.
- **Wet:** same-key duration overwrite (3 s → expiry ≈3.5); different-grade/host keys coexist but electric checks **a boolean**, so overlapping wet marks do not repeatedly multiply damage. Each affected 10-point strike deals 15 once. No DoT ticks or status-owner damage credit. Burn consumes wet and halves burn duration; that cross-status interaction is read from code, not part of this pair fixture. Paths: {link('scripts/combat.gd',116)}, {link('scripts/combat.gd',190)}, {link('scripts/combat.gd',203)}.
- **Armor shred:** same-key replace, G3 12% for 3 s; different keys **sum** their fractions, armor floored at zero. At .4 armor a single/identical G3 changes a 10 strike to 7.2; G2+G3 during overlap gives 8.0; distinct graft hosts give 8.04. Credit belongs to the damaging tower 9; the status record stores no tower. Paths: {link('scripts/combat.gd',111)}, {link('scripts/combat.gd',203)}.
- **Blind:** same-key overwrite (30%, 1.5 s → expiry ≈2.0). Distinct keys coexist, but the runtime has no blind consumer that changes damage/attacks, so five test strikes remain 50 and there is no status damage credit. This test cannot evaluate enemy attack accuracy, which is unimplemented.
- **Mana mark:** same key overwrites owner/op/duration: G3 pair expiry ≈4.5 s and the last tower B receives **all 8 mana**, versus one=8 and independent marks=16. Different-grade G3/G4 picks the strongest (G4): **10 mana**, all B (independent 18). Two different host routes keep both mark records but equal-strength selection keeps the **first enumerated** mark: **5.6 mana**, all A (independent 11.2). Each node's siphon+mark share a bucket. No extra damage or duplicated mark payment occurs. Paths: {link('scripts/combat.gd',121)}, {link('scripts/combat.gd',208)}.
- **Lit (extra, not heat):** same-key refresh, 15% for 3 s; distinct keys multiply incoming damage. Two grafted 12.75% instances multiply to 1.27125625 while overlapping; source damage stays with attacker 9. Paths: {link('scripts/combat.gd',114)}, {link('scripts/combat.gd',203)}.

The raw application and post-application snapshots include each exact duration, strength, UID, tick timer, retained op, owner, and subsequent tick/credit changes, including reversed order and simultaneous controls (`micro.json`, compact `status_summary.json`). Slow pairs travel 4.625 / 4.638 / 4.681 tiles in the identical / different-grade / different-host cases, versus analytical independently multiplying slows at 4.468 / 4.524 / 4.539 tiles (no slow: 5 tiles). Absolute expiration has at most one dt of scheduling tolerance. Isolated status tests intentionally exclude burn trails and unrelated host damage; full eight-wave B tests include them.

### Clear accounting bugs, separate from stacking design

1. **Poison contagion changes owner to the killer.** Tower 10 applies Poison G4, tower 20 kills the target: the transferred poison stores `tower=20`, and its next 8-damage tick is recorded to 20. With `poison4{{contagion:[mana3]}}`, the 7 graft damage and **3.675 Mana** also go to 20, under a falsely reassigned `20|r.contagion0.mana3` income bucket. Root cause: `kill()` creates the root context from the **killing** tower ({link('scripts/combat.gd',140)}) and reuses it instead of `v.tower` for contagion ({link('scripts/combat.gd',164)}–165). This is lost provenance, not a refresh-vs-stack preference.
2. **Frozen-death shards use the killer's credit.** Tower 10 freezes with Ice G4; tower 20 kills: an adjacent target's **10 shard damage** is credited to 20. With `ice4{{ice_shards:[mana3]}}`, **14.2 secondary HP damage and 2.205 Mana** are credited to 20; tower 10 receives none. `freeze()` stores only the op, losing the source tower ({link('scripts/combat.gd',292)}); shard contexts inherit the killer's root at {link('scripts/combat.gd',153)}–156. The same inherited context affects its graft Mana cap/source. Repros: `micro.json` → `attribution`, `extra.json` → `attribution_with_mana`.

These are **misattribution**, not double-counted HP or lost total money. First-owner burn/poison/bleed credit under an identical-key refresh, last-owner mark replacement and strongest-mark selection are listed as **current design rules**; changing those is a design choice. No arithmetic credit-sum discrepancy occurred in A/B. Crystal graft callbacks also inherit the killer context at {link('scripts/combat.gd',176)}; this is a static related risk, **not reproduced** here.

## Alternatives (proposals only)

| Rule | DPS / economy | Readability | Runaway risk |
|---|---|---|---|
| **Recommended:** per-tower status instances keyed by `(status,tower,node path)`; refreshing one's own instance keeps its clock; retain that source through all descendants. Keep strongest-only slow/wet/mark selection and existing per-node Mana limits. | Identical Fire pair: 9→18 isolated damage; Poison pair: 42→56; bleed pair: 20.625→30 in this fixture. Credit becomes attributable. Cold counters stop pooling across towers unless explicitly kept shared; marks still pay once per damage event with a deterministic source tie-break. | One aggregated icon with source count, expanded source breakdown; consistent across grades and graft routes. | Roughly linear tower contribution; per-node Mana soft caps alone do **not** fix unbounded donor-width growth. Measure/rebalance separately before adoption. |
| One global strongest status per enemy, independent of recipe/grade; refresh duration and explicitly select/retain a winning source. Poison/bleed keep an explicit shared stack ledger with contribution credit. | Lower duplicate-tower DPS; no incentive to vary grades/routes solely to bypass UID collisions. | Simplest HUD; winner/tie rule must be visible and deterministic. | Low for status count; still must handle donor aggregate siphon separately. |
| Independent application stacks with a small global per-enemy cap, each carrying its own owner/timer; strongest-only utility. | Highest DoT uptime/burst until cap; predictable saturation afterwards. | Needs stack count and expiry display; more timers to explain. | Controlled by the global cap; uncapped independent applications can grow strongly with attack rate, density and graft fan-out. |

No alternative was applied. Recommendations about identity/credit do not authorize changing the fixed shop/Mana numbers.

## Verification, commands and limits

Run from `docs/research/econ_stacking/` (see README for import/bootstrap and exact environment):

```sh
python3 probes/reproduce.py --jobs 3 --force
python3 probes/summarize.py
```

- Source SHA-256 manifest and `git diff HEAD` verification: `results/source_integrity.json`. Godot-generated **untracked** UID/import/cache files are expected; tracked game files are unchanged. No push/commit and no access to Claude staging.
- Python reference suite: **130/130 passed**. Isolated reference comparisons: **{sum(x['normalized_agrees'] is True for x in second['rows'])} comparable damage cases agree** after normalizing its fixed .1 armor to the zero-armor Godot fixture; **{sum(x['normalized_agrees'] is None for x in second['rows'])} shred cases** intentionally have different armor and are not claimed as numerical parity. Independent-stacking analytics live in `second_opinion.py` and raw `second_opinion.json`.
- A/B audit: all 108 completion markers, 8 cleared waves each, per-tower/source income sums, per-tower damage sums, and the total-mana identity checked. Logs are preserved. **{lambda_runs}/108** runs emitted **{lambda_count}** production freed-lambda diagnostics from VFX callbacks (`vfx.gd:510`, target references freed after death); they are classified, not silently removed. The headless dummy renderer also emits shutdown allocator/RID/ObjectDB warnings. The baseline and fixtures are **not error-free graphical runs**; no screenshot/visual acceptance is claimed.
- No long-horizon campaign, randomized recipe-tree fuzzing, net acquisition ROI, save/load exploit search, enemy attacks/healing, or real display rendering was measured. Density has one map seed and a controlled 20-second window. The two unknown ability names and `heat` have no supported runtime implementation in this commit. No universal absence-of-exploits claim is made.
'''
(ROOT/'REPORT.md').write_text(report)
artifact_paths=[ROOT/'REPORT.md',ROOT/'README.md']+list((ROOT/'probes').glob('*.py'))+list((ROOT/'probes').glob('*.gd'))+list(R.glob('*.json'))+list((R/'configs').glob('*.json'))+list((R/'logs').glob('*.log'))+list((R/'logs').glob('*.execution.json'))
artifact_hashes={str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(set(artifact_paths)) if p.name!='artifact_manifest.json'}
write(R/'artifact_manifest.json',dict(commit='5065a12c7e3afd63c90af3e1e395711dc87101c0',sha256=artifact_hashes))
print('Validated 108 eight-wave runs, 96 density fixtures, 126 status fixtures; REPORT.md rebuilt.')
