#!/usr/bin/env python3
"""Finite targeted v4 matrix, reused v3 real-process timeout/PID harness."""
import argparse
import concurrent.futures
import json
from run_personas import run_one, WORK

SCENARIOS = ['ice4_chain', 'ice5_chain', 'ice5_area', 'mini_golem', 'mini_hive', 'mini_volcano', 'mini_meteor', 'control', 'fields']
ARMS = ['root', 'shallow', 'depth2', 'deep']
SEEDS = [3,17,42,1,7,11,23,31,59,73]


def invoke(name, args, reuse=False):
    receipt = WORK/'runs'/f'{name}.process.json'
    if reuse and receipt.exists():
        r = json.loads(receipt.read_text())
        if r.get('valid_result'):
            return r
    script = 'graft_checkpoint_probe.gd' if args[args.index('--arm')+1] == 'baseline' else 'graft_targeted_spend.gd'
    return run_one(name,args,script,seconds=180)


def main():
    p=argparse.ArgumentParser()
    p.add_argument('--seeds',type=int,nargs='+',default=SEEDS)
    p.add_argument('--scenarios',nargs='+',default=SCENARIOS,choices=SCENARIOS)
    p.add_argument('--checkpoints',type=int,nargs='+',default=[10,15,20])
    p.add_argument('--jobs',type=int,default=4)
    p.add_argument('--tag',default='targeted')
    p.add_argument('--reuse',action='store_true')
    p.add_argument('--baselines-only',action='store_true')
    a=p.parse_args()
    baseline_tasks=[(s,w,grade) for s in a.seeds for w in a.checkpoints for grade in [4,5]]
    def baseline(task):
        s,w,g=task
        checkpoint=WORK/'runs'/f'{a.tag}-base-g{g}-s{s}-w{w}.save.json'
        args=['--world','classic','--seed',s,'--waves',25,'--origin-wave',w,'--checkpoint',checkpoint,'--budget-cap',1600,'--scenario',f'ice{g}_chain','--arm','baseline']
        name=f'{a.tag}-base-g{g}-s{s}-w{w}'
        r=invoke(name,args,a.reuse)
        return task,r
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as pool:
        base=dict(pool.map(baseline,baseline_tasks))
    if a.baselines_only:
        (WORK/'runs'/f'{a.tag}-baseline-manifest.json').write_text(json.dumps({'seeds':a.seeds,'checkpoints':a.checkpoints,'results':list(base.values())},indent=2))
        return 0 if all(r.get('valid_result') and r['result']['completed']==task[1] for task,r in base.items()) else 1
    tasks=[(s,w,scenario,arm) for s in a.seeds for w in a.checkpoints for scenario in a.scenarios for arm in ARMS if arm != 'root' or scenario in ['ice4_chain','ice5_chain']]
    aliases=[{'scenario':sc,'origin_wave':w,'seed':sd,'source':str(WORK/'runs'/f'{a.tag}-ice5_chain-w{w}-root-s{sd}.json')} for sd in a.seeds for w in a.checkpoints for sc in a.scenarios if sc not in ['ice4_chain','ice5_chain']]
    def intervention(task):
        s,w,scenario,arm=task
        g=4 if scenario=='ice4_chain' else 5
        b=base[s,w,g]
        if not b.get('valid_result') or b['result']['completed']!=w:
            return {'valid_result':False,'blocked_checkpoint':task,'baseline':b}
        checkpoint=WORK/'runs'/f'{a.tag}-base-g{g}-s{s}-w{w}.save.json'
        return invoke(f'{a.tag}-{scenario}-w{w}-{arm}-s{s}', ['--world','classic','--seed',s,'--waves',25,'--origin-wave',w,'--checkpoint',checkpoint,'--budget-cap',1600,'--scenario',scenario,'--arm',arm],a.reuse)
    results=list(base.values())
    manifest=WORK/'runs'/f'{a.tag}-manifest.json'
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as pool:
        for r in pool.map(intervention,tasks):
            results.append(r)
            manifest.write_text(json.dumps({'design':'separate earned W10/W15/W20 saves; 1600 mana each; freeze after paid setup','seeds':a.seeds,'scenarios':a.scenarios,'checkpoints':a.checkpoints,'root_aliases':aliases,'results':results},indent=2))
    return 0 if all(r.get('valid_result') for r in results) else 1

if __name__=='__main__':
    raise SystemExit(main())
